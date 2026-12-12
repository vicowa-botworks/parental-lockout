# Farm provisioning (bottestfarm)

One script, manual, and no CI can run it: the farm is external, the token lives
in an operator's environment, and a gate that needs a live Proxmox node fails on
a fresh clone — which is the shape `check-denies.py` set the precedent for.
Read the script's header before the first run; it is the `--help`, and it
carries the measured farm facts the budgets come from.

| subcommand | what it does | what it costs |
|---|---|---|
| `create [NAME]` | clone `plock-kde-tmpl` (vmid 9001) into pool `testlab`, tag it `farm-harness`, start it, wait for the guest agent | a 16 GiB disk on the farm node, and a booted VM until you destroy it |
| `status VMID` | one read of config, run state, and agent state | nothing |
| `console VMID` | a VNC ticket for a running instance the harness created | a one-shot password, written to a mode-600 file, never the transcript |
| `destroy VMID` | graceful shutdown (budgeted), force stop as the measured fallback, purge, then verify zero residue | the VM — only one this harness tagged |

## Running it

```sh
export PM_API_TOKEN_ID=...          # from your secrets; the script never
export PM_API_TOKEN_SECRET=...      # stores them and never prints them
testing/farm/farm-provision.sh create farm-demo
testing/farm/farm-provision.sh status <vmid>
testing/farm/farm-provision.sh console <vmid>
testing/farm/farm-provision.sh destroy <vmid>
```

Output lands in `runs/<timestamp>/transcript.txt` — gitignored, like the e2e
runs. The transcript is the deliverable and is quotable in a PR; the console
password is deliberately NOT in it (see the guards below).

## The measured farm facts, 2026-12-12

Every budget and guard below is a measurement, not a guess. The probes were
bounded clone-and-destroy runs against the live farm, zero residue each time,
verified twice.

* The node is Proxmox VE 9.3.1 (`bottestfarm`, 192.168.6.161) and its HTTPS
  certificate verifies without `-k` (Let's Encrypt, `*.internal.vicowa.com`).
* Pool `testlab` ("bot-managed test environments") holds the project's assets:
  template `plock-kde-tmpl` (9001, "Clone me, never run me"), `debian13-tmpl`
  (9000), running `kid-desktop` (100), stopped `probe-vm` (9997).
* The API token's write scope, measured by probe: clone, config, destroy
  (purge), power (start+stop), and console (vncproxy) all granted. Reading its
  own user object is refused (Sys scope; not needed).
* Guests sit on isolated `vmbr1` (10.77.0.0/24), **Network unreachable from
  this host**: the PVE API is the only channel. No SSH, no file push. This is
  why there is no `deliver` subcommand.
* A fresh clone's graceful shutdown does **not** complete within 120 s for a
  hung guest (probe4 timed out at 120 s, guest unresponsive to ACPI; force
  stop landed in ~9 s), while the healthy clone's shutdown completed in 10 s
  (live run). Hence `FARM_DESTROY_WAIT` budgets the graceful attempt and the
  force stop is a designed fallback, not an error path.
* The clone task is thin: `qmclone` answers `exitstatus: "OK"` in ~3 s
  (probes 2-4) -- there is no 16 GiB data copy to wait for at clone time.
  The harness starts on the task's completion, and the UPID it polls keeps
  its trailing colon: stripped, the task-status endpoint answers 400
  "unable to parse worker upid" (measured), and the UPID's user field
  carries the token's `user@realm!name` shape.
* A fresh clone's **early boot is intermittent**, and not a start-timing
  artifact: of five clones of 9001 on 2026-12-12, two verified in 13 s
  (agent answering, DHCP address 10.77.0.91 on vmbr1, graceful shutdown in
  10 s -- the harness's create leg, twice), while three hung: probe2 (start
  ~3 s after acceptance) saw no agent in 420 s; probe4 (start after the task
  answered OK, start response 200) saw no agent in 900 s, its final read
  having the VM `running`, uptime 969 s, guest **cpu 0** -- the hung guest
  never reaches userland and ignores ACPI (graceful shutdown timed out at
  120 s; force stop landed in ~9 s). `kid-desktop` (100), same image and
  same bootstrap snippet, answers its agent. The root cause is not
  reachable through the API (a hung guest has no agent channel; the VNC
  port refuses from this host; the web UI needs human credentials), so
  `create` verifies or fails loudly on the agent, and the boot-console look
  is owed to a person on #539. Five clones is a small sample: the hang rate
  (3 of 5) is a measurement, not a law.
* Snippet upload is unavailable to this token: six shapes measured refused on
  2026-12-12 — raw POST answers a schema rejection (`filename`, `vmid`,
  `size` properties it will not accept), multipart is 506 "not implemented",
  PUT is 501, and direct :8006 is unreachable. Content download is refused
  and the snippets schema endpoint answers 501: the snippets store is opaque
  to this token in both directions.
* Time-to-guest-agent on a fresh clone is **unmeasured**. `FARM_AGENT_WAIT`
  (420 s) is a guess with headroom; the first real run should measure it and
  re-point the budget at the number.
* VNC tickets are not revocable via the API (`DELETE /access/tickets/…`
  answers 501), and a direct connect to the ticketed port was refused from
  this host (probe3) with the vncproxy task logging `connection timed out`;
  the node's web UI on 443 answers (200). Tickets are short-lived one-shots
  that cannot be killed — so the password goes to a mode-600 file in the run
  directory and the transcript only says where.

## The guards, and what each refuses

| guard | refuses | because |
|---|---|---|
| source check | cloning a VM whose config does not say `template=1` | a clone of a running VM is a copy of a state nobody meant as an image |
| name check | creating a second resource with an existing name | two instances, one name, one transcript: two subjects for one evidence file |
| destroy existence check | purging a VMID that does not exist | "destroyed 9999" when 9999 never existed is the false report the harness exists to prevent |
| destroy template check | purging a template | the farm's templates are shared ground |
| destroy tag check | purging a VM without the `farm-harness` tag | this script purges only what this script created; an untagged VM is a guess about ownership |
| residue verification | calling a destroy successful when the config is still present, the vmid still in cluster resources, or a `vm-<id>` volume still on storage | a destroy that cannot verify has not succeeded, and names what remains |
| token channel | nothing — it just works | the token reaches curl through a stdin config, so `ps` reads no token in argv, and it never reaches the transcript |
| input charset | a VMID that is not digits, a NAME outside letters/digits/dashes | nothing else reaches a URL from this script |

## What v1 deliberately does not do

**Deliver `plock` into the guest.** The two candidate paths are both unready,
and a delivery that guesses would be the second signal agreeing with itself:

* SSH/file push is measured unreachable (isolated bridge).
* The cloud-init snippet path — uploading a bootstrap snippet the template
  consumes at first boot — is measured unavailable to this token: six shapes
  refused on 2026-12-12, and the store is opaque in both directions (content
  download refused, schema endpoint 501). Delivery needs a farm-side answer —
  a token with a snippet-write path, or an operator with node access — and
  until then the harness says so instead of pretending a delivery happened.

Also not wired: `make verify` and CI. The scripts are still linted
(`scripts/check-shell.sh` derives its list from `git ls-files`) and shape-
guarded (`scripts/check-scripts.py` walks `testing/`), so a regression in the
harness's own shell is red before it is ever run against the farm.

## The runs this unit made, and what is owed after them

Two full create → status → console → destroy cycles ran through this harness
against the live farm (2026-12-12), and they are why the code reads the way
it does.

The first cycle (22:48 UTC) verified every lifecycle leg -- clone and task in
~5 s, tag, start, the agent answering in 13 s with a DHCP address on vmbr1 --
but its `destroy` judged a perfectly clean farm NOT CLEAN: the residue
predicate read an empty volume list (`[]` -- a value, not an absence) as
residue, and trusted HTTP 200 where a purged config answers 500 with
`data:null`. Both predicates were fixed and unit-tested against the measured
response shapes; an independent sweep confirmed the farm was clean the whole
time. The same run's transcript also carries one phantom FAIL line after a
verified create -- an artifact of this harness file being edited while that
run was executing (the file's mtime sits inside the run's window), not a code
path; the second run, on an untouched file, is free of it.

The second cycle (22:52 UTC) passed end-to-end: `create` rc=0 (agent in 13 s),
`status` rc=0, `console` rc=0 (ticket to a mode-600 file), `destroy` rc=0 --
graceful shutdown in 10 s, RESIDUE: CLEAN in ~5 s -- and the independent
residue sweep afterwards listed exactly the pre-run farm.

What is owed after them, in order:

1. A person with PVE web credentials looks at a hung fresh clone's boot
   console and records why early boot stalls (the #539 question: 3 of 5
   clones hung -- running, guest cpu 0, no agent, ACPI ignored; 2 verified in
   13 s). Until that is answered, whether `create` verifies on a given clone
   is luck, and the harness can only tell you which.
2. The farm-side delivery answer: a token with a snippet-write path, or an
   operator with node access (the upload measurement above rules out this
   token).
3. Whether a clone self-configures at first boot from the bootstrap snippet
   -- no API-visible answer yet: a healthy guest has an agent channel but the
   harness ships nothing into it to check against, so 2 comes first.