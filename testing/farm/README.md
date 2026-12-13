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
| `deliver VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN]` | give a harness-created guest its own network config inline, reboot a running guest to apply it, verify the delivered address through the agent | a reboot of that guest; the template pins one static address every clone would otherwise inherit |
| `destroy VMID` | graceful shutdown (budgeted), force stop as the measured fallback, purge, then verify zero residue | the VM — only one this harness tagged |

## Running it

```sh
export PM_API_TOKEN_ID=...          # from your secrets; the script never
export PM_API_TOKEN_SECRET=...      # stores them and never prints them
testing/farm/farm-provision.sh create farm-demo
testing/farm/farm-provision.sh status <vmid>
testing/farm/farm-provision.sh deliver <vmid> 10.77.0.201/24 10.77.0.1   # its own address, off the template's static pin
testing/farm/farm-provision.sh console <vmid>
testing/farm/farm-provision.sh destroy <vmid>
```

Output lands in `runs/<timestamp>/transcript.txt` — gitignored, like the e2e
runs. The transcript is the deliverable and is quotable in a PR; the console
password is deliberately NOT in it (see the guards below).

## The measured farm facts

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
  this host**: the PVE API is the only channel. No SSH, no file push -- so
  software cannot be pushed in -- but the network config is settable through the
  API itself, which is what `deliver` does.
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
  PUT is 501, and direct :8006 is unreachable. Listing the store answers 200
  (2026-12-13), so it is not opaque to reads — but upload, the only direction a
  snippet-based delivery needs, is not offered.
* Network config is deliverable inline, software is not (measured 2026-12-13 on
  a throwaway clone): a config PUT setting `ipconfig0`/`nameserver`/
  `searchdomain` applies when the guest reboots -- eth0 moved to the delivered
  address -- so `deliver` reboots a running guest and verifies the new address
  through the agent. The user-data half does not apply: the template's
  `cicustom` snippet overrides inline `ciuser` (the guest never creates the
  user), and there is no snippet-upload path, so `deliver` delivers addressing,
  not software.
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
| deliver template check | reconfiguring a template | deliver reconfigures a guest, not a shared image |
| deliver tag check | reconfiguring a VM without the `farm-harness` tag | deliver reconfigures only what this harness created |
| deliver verify | calling a delivery successful when the agent does not report the delivered address after the reboot | a delivery that cannot verify has not landed |
| token channel | nothing — it just works | the token reaches curl through a stdin config, so `ps` reads no token in argv, and it never reaches the transcript |
| input charset | a VMID that is not digits, a NAME outside letters/digits/dashes, a deliver CIDR/gateway that is not valid IPv4, a search domain outside letters/digits/dots/dashes | nothing else reaches a URL from this script |

## Delivery: network config yes, software no

`deliver` gives a clone its own network config -- `ipconfig0`, `nameserver`,
`searchdomain` -- set inline through the API, applied by rebooting a running
guest, and verified through the agent (measured 2026-12-13). This is the half
of cloud-init the PVE API can set without a snippet upload, and it is what
breaks a clone free of the template's static `10.77.0.91` that every clone
would otherwise inherit.

What `deliver` does NOT do is deliver software or user-data into the guest.
Both candidate paths are measured out:

* SSH/file push is unreachable (isolated bridge), so nothing can be pushed in.
* The cloud-init user-data path has no API route: the template's `cicustom`
  snippet overrides inline `ciuser` (measured -- the guest never creates the
  user), and snippet upload is not available over the PVE API at any privilege,
  so there is no way to hand a clone arbitrary user-data. Software delivery
  needs a farm-side answer -- a snippet-write path, or an operator with node
  access -- and until then the harness says so instead of pretending a delivery
  happened. This stays owed on #554.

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
2. The farm-side SOFTWARE delivery answer: a snippet-write path, or an operator
   with node access. Network config no longer needs one -- `deliver` sets it
   inline -- but arbitrary user-data (installing `plock`, creating users) has
   no API route, and snippet upload is not offered (measured above).
3. Whether a clone's bootstrap snippet self-configures beyond the guest agent.
   The snippet is confirmed consumed at first boot -- it is the user-data
   cloud-init runs, and it overrides inline `ciuser` (measured 2026-12-13) --
   but the harness ships nothing software-side into a guest to check a fuller
   self-configuration against, so 2 comes first.