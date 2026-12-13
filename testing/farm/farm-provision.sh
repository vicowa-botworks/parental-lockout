#!/usr/bin/env bash
# farm-provision.sh -- create, inspect, console, and destroy throwaway test
# instances on the bottestfarm Proxmox node, over its API and nothing else.
# deliver gives a clone its own identity -- network config, and on request the
# cloud-init user (name, ssh key, password): the template pins one static
# address (10.77.0.91) that every clone would otherwise inherit and collide on,
# and its cicustom snippet replaces the generated user-data, so inline user
# options apply only once --replace-user-data clears that override.
#
# Why this exists (#539): the farm is provisioned for this project's e2e
# testing -- pool `testlab`, template `plock-kde-tmpl` -- and nothing in this
# repository could use it. Measured 2026-12-12 by four bounded probes with
# zero residue each: the token's clone/config/destroy/power/console scope
# works; the guests sit on an isolated bridge unreachable from this host, so
# the API is the only channel; the clone task is thin and answers in ~3 s;
# and a fresh clone's early boot is intermittent: two of five clones verified
# in 13 s (the harness's create leg, twice -- agent answering, DHCP address on
# vmbr1), while three hung in early boot -- no agent in 420-900 s with the VM
# running and guest cpu at 0 at 969 s -- though kid-desktop on the same image
# answers. create verifies or fails loudly on the agent either way; the
# boot-console look is owed to a person on #539 (the VNC port refuses from
# this host; the web UI on 443 answers). Graceful shutdown lands in 10 s for
# the healthy clone and needs the force-stop fallback for the hung one.
# Every one of those facts is a guard or a budget below, not a comment.
#
# What it costs: `create` clones a 16 GiB disk from the template and boots it
# on the farm node; `destroy` purges exactly that VM and verifies nothing of it
# remains. It never touches a VM it did not tag, and never touches a template.
#
#   export PM_API_TOKEN_ID=...        # required, from your secrets; never
#   export PM_API_TOKEN_SECRET=...    # stored or printed by this script
#   testing/farm/farm-provision.sh create [NAME]
#   testing/farm/farm-provision.sh status VMID
#   testing/farm/farm-provision.sh console VMID
#   testing/farm/farm-provision.sh deliver VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN] [--ciuser NAME] [--sshkey "TYPE BLOB"] [--cipassword] [--replace-user-data]
#   testing/farm/farm-provision.sh destroy VMID
#
# Environment (all optional except the two tokens):
#   PM_API_URL          default https://bottestfarm.internal.vicowa.com/api2/json
#   FARM_NODE           default bottestfarm
#   FARM_TEMPLATE       default 9001 (plock-kde-tmpl: "Clone me, never run me")
#   FARM_POOL           default testlab, the pool this project's instances belong in
#   FARM_STORAGE        default local-lvm, where the template's disks live
#   FARM_CLONE_WAIT     seconds to wait for the clone task to finish (120)
#   FARM_AGENT_WAIT     seconds to wait for the guest agent after start (420)
#   FARM_DESTROY_WAIT   seconds to wait for a graceful shutdown before forcing (120)
#   FARM_RESIDUE_WAIT   seconds to wait for a purge to finish verifying (90)
#   FARM_POLL           seconds between polls (5)
#   FARM_CIPASSWORD     the cloud-init password for deliver --cipassword; read
#                       from the environment, never stored, never printed; the
#                       guest gets its hashed form, and this host never sees the
#                       value on a command line (it reaches curl from a file)
#
# Output: testing/farm/runs/<timestamp>-<pid>/transcript.txt, gitignored like
# the e2e runs. The pid keeps two subcommands called in the same second from
# sharing -- and truncating -- one transcript (measured 2026-12-12: console
# and destroy in one second lost console's lines). A console ticket's
# one-shot password is written to a mode-600 file
# in the run directory instead of the transcript, so the transcript stays
# quotable in a PR and the secret stays out of it.
#
# Guards, each a measured farm fact encoded as a refusal:
#   * create clones only from a VM whose config says template=1.
#   * destroy refuses a template and any VM whose tags do not include
#     `farm-harness`: this script purges only what this script created.
#   * destroy verifies residue after purge -- config gone, vmid absent from
#     cluster resources, no vm-<id> volumes on storage -- and exits non-zero
#     naming what remains. A destroy that cannot verify has not succeeded.
#   * deliver refuses a template and any VM without the `farm-harness` tag --
#     it reconfigures only what this harness created -- and after rebooting a
#     running guest it verifies the delivered address through the agent, or says
#     it did not verify.
#   * deliver's user half refuses while the template's user-data snippet is set
#     unless --replace-user-data is given: the snippet owns the guest's
#     user-data, so inline ciuser/sshkeys/cipassword are stored but never
#     applied while it is (measured). Replacing the snippet is the operator's
#     call, so it takes an explicit flag -- and the flag alone is refused: it
#     needs a user option to generate with.
#   * the API token reaches curl through a stdin config, so `ps` reads no token
#     in argv, and it never reaches the transcript; the scratch files live in
#     the run directory and die with an EXIT trap.
#   * a VMID argument must be digits; a NAME must be letters, digits and dashes;
#     deliver's CIDR and gateway must parse as IPv4, its search domain must be
#     letters, digits, dots and dashes, its --ciuser must be a lowercase
#     username, and its --sshkey must parse as type + base64 blob. Nothing else
#     reaches a URL here.
#
# What deliver does NOT do: it does not hand a clone an arbitrary user-data
# document -- and by decision (2026-12-13, #554 closed as not planned) it does
# not need to. The delivery model on the record: deliver creates the
# testing-environment user with a password and an ssh key, and from there
# everything else is done over ssh. The measured facts behind the drop stand:
# the PVE API has no snippet-upload route at any privilege (Bugzilla #2208),
# and this host cannot reach the guest network (isolated bridge). See README.

set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
RUNDIR=${RUNDIR:-$HERE/runs/$(date +%Y%m%d-%H%M%S)-$$}
TRANSCRIPT=${TRANSCRIPT:-$RUNDIR/transcript.txt}

API=${PM_API_URL:-https://bottestfarm.internal.vicowa.com/api2/json}
NODE=${FARM_NODE:-bottestfarm}
TEMPLATE=${FARM_TEMPLATE:-9001}
POOL=${FARM_POOL:-testlab}
STORAGE=${FARM_STORAGE:-local-lvm}
TAG=farm-harness
CLONE_WAIT=${FARM_CLONE_WAIT:-120}
AGENT_WAIT=${FARM_AGENT_WAIT:-420}
DESTROY_WAIT=${FARM_DESTROY_WAIT:-120}
RESIDUE_WAIT=${FARM_RESIDUE_WAIT:-90}
POLL=${FARM_POLL:-5}

say() { printf '%s %s\n' "$(date +%H:%M:%S)" "$*" | tee -a "$TRANSCRIPT"; }
die() { printf 'FAIL: %s\n' "$*" | tee -a "$TRANSCRIPT" >&2; exit 1; }

mkdir -p "$RUNDIR" || { printf 'cannot create %s\n' "$RUNDIR" >&2; exit 1; }
: >"$TRANSCRIPT" || { printf 'cannot write %s\n' "$TRANSCRIPT" >&2; exit 1; }
RESPONSE=$RUNDIR/.response
CODE_FILE=$RUNDIR/.code
trap 'rm -f -- "$RESPONSE" "$CODE_FILE"' EXIT INT TERM

require_auth() {
	# The if form, not `[ -n A ] && [ -n B ] || die`: the linter the CI
	# pins (shellcheck v0.10.0) reads the `&&`-`||` shape as SC2015, and
	# the version drift is measured -- 0.11.0 passes what 0.10.0 refuses,
	# so a local lint green proved nothing here (D-0115).
	if [ -z "${PM_API_TOKEN_ID:-}" ] || [ -z "${PM_API_TOKEN_SECRET:-}" ]; then
		die "PM_API_TOKEN_ID and PM_API_TOKEN_SECRET must be exported first; this script never stores them and never prints them"
	fi
}

require_vmid() {
	case ${1:-} in
	'' | *[!0-9]*) die "VMID must be digits; got '${1:-}' -- nothing else reaches a URL from this script" ;;
	esac
}

require_name() {
	case ${1:-} in
	'' | *[!A-Za-z0-9-]*) die "NAME must be letters, digits and dashes; got '${1:-}'" ;;
	esac
}

# deliver's address guards. The script's other charset guards are case globs;
# an IP address needs structure -- octets in range, a CIDR prefix -- so these
# ask python's ipaddress, which the script already depends on for jprint. A
# value that parses is a value that cannot break the fixed jprint expression it
# is later interpolated into, and cannot carry a character that would change
# what --data-urlencode encodes. The search domain keeps the case-glob shape:
# letters, digits, dots and dashes, nothing else reaches a URL from this script.
require_ipv4cidr() {
	if ! python3 -c 'import ipaddress, sys; ipaddress.IPv4Network(sys.argv[1], strict=False)' \
		"$1" 2>/dev/null; then
		die "the address must be an IPv4 CIDR (e.g. 10.77.0.201/24); got '${1:-}'"
	fi
}

require_ipv4() {
	if ! python3 -c 'import ipaddress, sys; ipaddress.IPv4Address(sys.argv[1])' \
		"$1" 2>/dev/null; then
		die "must be an IPv4 address; got '${1:-}'"
	fi
}

require_domain() {
	case ${1:-} in
	'' | *[!A-Za-z0-9.-]*) die "the search domain must be letters, digits, dots and dashes; got '${1:-}'" ;;
	esac
}

# deliver's user guards. require_ciuser keeps the case-glob shape: the value
# later interpolates into fixed python expressions (the /etc/passwd and shadow
# reads), so it must be lowercase letters, digits, dashes and underscores --
# the shape cloud-init user names carry, and nothing that can change an
# expression. require_sshkey parses the line (type, base64 blob, optional
# comment) and keeps the case-glob shape on the two words that later
# interpolate into a fixed expression judging the guest's authorized_keys; the
# comment, if any, rides through --data-urlencode and is never interpolated,
# but it must stay single-line so it cannot inject a second authorized_keys
# entry. A public key is type + whitespace-separated blob + anything after.
require_ciuser() {
	case ${1:-} in
	'' | *[!a-z0-9_-]*) die "the cloud-init user name must be lowercase letters, digits, dashes and underscores; got '${1:-}'" ;;
	esac
}

require_sshkey() {
	local rest type after blob
	rest=${1:-}
	case $rest in
	*$'\n'*) die "the ssh key must be a single line (type + base64 blob); got a multi-line value" ;;
	esac
	case $rest in
	*' '*) ;;
	*) die "the ssh key must be a full public-key line (type + base64 blob), e.g. 'ssh-ed25519 AAAAC3...'; got '${1:-}'" ;;
	esac
	type=${rest%% *}
	after=${rest#* }
	blob=${after%% *}
	case $type in
	'' | *[!A-Za-z0-9-]*) die "the ssh key type must be letters, digits, dashes (e.g. ssh-ed25519); got '$type'" ;;
	esac
	case $blob in
	'' | *[!A-Za-z0-9+/=]*) die "the ssh key blob must be base64 (letters, digits, +, /, =); got '$blob'" ;;
	esac
}

# api_raw <METHOD> <path> [curl args...] -- one PVE API call: the response body
# on stdout, the HTTP code in the code file, and nothing written to the
# transcript. The code travels in a file rather than a variable because every
# caller reads the body through $( ), and a variable set inside a subshell dies
# with it. The token rides in a curl stdin config, so `ps` reads no token in
# argv. Polling loops call this and stay silent; one-shot calls check the code
# and say the reason the API gave, because a refusal with its reason is
# actionable and a code alone is not.
api_raw() {
	local method=$1 path=$2
	shift 2
	: >"$RESPONSE" || return 1
	printf 'header = "Authorization: PVEAPIToken=%s=%s"\n' \
		"$PM_API_TOKEN_ID" "$PM_API_TOKEN_SECRET" |
		curl -sS --max-time 30 -X "$method" --config - \
			-o "$RESPONSE" -w '%{http_code}' "$@" "$API$path" >"$CODE_FILE" ||
		{ : >"$CODE_FILE"; return 1; }
	cat -- "$RESPONSE"
}

code() { cat -- "$CODE_FILE" 2>/dev/null; }

# api_error -- the message the API itself gave in $RESPONSE, or the raw body.
api_error() {
	python3 -c '
import json, sys
raw = sys.stdin.read()
try:
    m = (json.loads(raw).get("message") or "").strip()
except ValueError:
    m = ""
print(m if m else raw[:200])
'
}

# jprint <python expression over d> -- parse the JSON body on stdin and print
# one value. The expression is this script's own text at a fixed call site,
# never an operator's input; values that must reach an expression are validated
# first (digits, name charset) so they can only interpolate into a fixed
# expression. A body that is not JSON refuses with the reason: an empty line
# would read as an answer.
jprint() {
	python3 -c '
import json, os, sys
raw = sys.stdin.read()
try:
    d = json.loads(raw)
except ValueError:
    sys.exit("jprint: the response body is not JSON; refusing to read a field from it")
try:
    v = eval(sys.argv[1], {"d": d, "os": os})
except Exception as exc:
    sys.exit("jprint: %s -- in %r" % (exc, sys.argv[1]))
if v is not None:
    print(v)
' "$1"
}

# refuse <what> -- say the API's own refusal for the last call and exit. The
# reason the API gave is the transcript's, not a guess at it.
refuse() {
	die "the API refused ${1}: HTTP $(code) -- $(api_error <"$RESPONSE")"
}

# vm_config <vmid> -- the config JSON on stdout, refusing loudly when the read
# itself fails. A vmid that does not exist answers data:null with HTTP 200, so
# "absent" is a value here, not an error; callers judge it.
vm_config() {
	local body
	body=$(api_raw GET "/nodes/$NODE/qemu/$1/config") ||
		die "cannot read the config of VM $1 (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "reading the config of VM $1"
	printf '%s\n' "$body"
}

# vm_status <vmid> -- the run state ("running", "stopped", ...), or nothing.
vm_status() {
	local body
	body=$(api_raw GET "/nodes/$NODE/qemu/$1/status/current") ||
		die "cannot read the status of VM $1 (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "reading the status of VM $1"
	printf '%s' "$body" | jprint 'str(d["data"].get("status", ""))'
}

# ---------------------------------------------------------------- subcommands

cmd_create() {
	local name
	name=${1:-"farm-$(date -u +%Y%m%d-%H%M%S)"}
	local body newid upid exitcode waited=0 ips
	require_name "$name"
	require_auth

	# The source must be a template. "Clone me, never run me" is the template's
	# own description, and a clone of a running VM is a copy of a state nobody
	# meant as an image.
	body=$(vm_config "$TEMPLATE") || exit 1
	printf '%s' "$body" | jprint 'd["data"].get("template") in (1, "1")' |
		grep -qx True ||
		die "source $TEMPLATE is not a template (its config does not say template=1); refusing to clone a VM that was never meant as an image"

	# A name collision is refused before anything is created, not reconciled
	# after: two instances with one name are two subjects for one transcript.
	# The name is interpolated into the expression only because require_name
	# already limited its charset -- an env var would not survive the pipeline
	# to the python process at all.
	body=$(api_raw GET /cluster/resources) ||
		die "cannot list cluster resources (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "listing cluster resources"
	if printf '%s' "$body" |
		jprint "any(r.get(\"name\") == \"$name\" for r in d[\"data\"])" |
		grep -qx True; then
		die "a resource named $name already exists; create refuses to share a name"
	fi

	body=$(api_raw GET /cluster/nextid) ||
		die "cannot ask the cluster for a free vmid (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "asking the cluster for a free vmid"
	newid=$(printf '%s' "$body" | jprint 'str(d["data"])')
	require_vmid "$newid"

	body=$(api_raw POST "/nodes/$NODE/qemu/$TEMPLATE/clone" \
		--data-urlencode "newid=$newid" \
		--data-urlencode "name=$name" \
		--data-urlencode "pool=$POOL" \
		--data-urlencode "description=parental-lockout farm-harness instance; throwaway -- destroy purges it") ||
		die "cannot clone $TEMPLATE as $newid (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "cloning $TEMPLATE as $newid ($name)"

	# The clone answer is a task UPID, and the start waits on the TASK. The
	# UPID keeps its trailing colon -- stripped, the status endpoint answers
	# 400 "unable to parse worker upid" (measured 2026-12-12) -- and carries
	# the token's `user@realm!name` shape, so @ and ! belong to the charset.
	upid=$(printf '%s' "$body" | jprint 'str(d["data"])')
	case $upid in
	UPID:*) ;;
	*) die "the clone answer carried no task UPID; refusing to start a clone whose task cannot be waited on: $(printf '%s' "$body" | head -c 200)" ;;
	esac
	case $upid in
	*:);; *) upid="$upid:" ;;
	esac
	case $upid in
	*[^A-Za-z0-9._:@!-]*) die "the clone task UPID carries characters that do not belong in a URL: $upid" ;;
	esac
	say "clone of $TEMPLATE accepted as vmid $newid ($name), task $upid; waiting up to $CLONE_WAIT s for the task"

	waited=0
	while :; do
		body=$(api_raw GET "/nodes/$NODE/tasks/$upid/status" 2>/dev/null) || body=
		if [ "$(code)" = 200 ]; then
			exitcode=$(printf '%s' "$body" | jprint 'd["data"].get("exitstatus")' 2>/dev/null) || exitcode=
			if [ -n "$exitcode" ]; then
				# PVE reports success as the string "OK", not 0 (measured).
				[ "$exitcode" = OK ] ||
					die "the clone task for $newid finished with exitstatus $exitcode; the VM may exist -- check with 'status $newid', and destroy purges it"
				break
			fi
		fi
		[ "$waited" -lt "$CLONE_WAIT" ] ||
			die "the clone task for $newid has not finished within $CLONE_WAIT s; the VM may exist -- check with 'status $newid' before retrying anything"
		sleep "$POLL"
		waited=$((waited + POLL))
	done
	say "clone task for $newid finished after ~${waited}s"

	# The tag is what makes this VM destroyable by this script, so a failed tag
	# is not a cosmetic failure: an untagged VM is one the destroy guard will
	# (correctly) refuse, and the operator is owed the exact recovery.
	waited=0
	while :; do
		body=$(api_raw PUT "/nodes/$NODE/qemu/$newid/config" --data-urlencode "tags=$TAG" 2>/dev/null) || body=
		[ "$(code)" = 200 ] && break
		[ "$waited" -lt "$CLONE_WAIT" ] ||
			die "the clone exists as $newid but tagging it with $TAG failed (HTTP $(code)); destroy refuses untagged VMs, so purge it deliberately (DELETE /nodes/$NODE/qemu/$newid?purge=1) or tag it by hand, then retry destroy"
		sleep "$POLL"
		waited=$((waited + POLL))
	done
	say "clone $newid tagged $TAG"

	body=$(api_raw POST "/nodes/$NODE/qemu/$newid/status/start") ||
		die "the clone exists as $newid but starting it failed (the curl call failed; see the terminal); destroy it or start it by hand"
	[ "$(code)" = 200 ] || refuse "starting $newid"
	say "started $newid; waiting up to $AGENT_WAIT s for the guest agent"

	waited=0
	while [ "$waited" -lt "$AGENT_WAIT" ]; do
		body=$(api_raw GET "/nodes/$NODE/qemu/$newid/agent/network-get-interfaces" 2>/dev/null) || body=
		if [ "$(code)" = 200 ] &&
			printf '%s' "$body" | jprint 'isinstance(d["data"].get("result"), list)' 2>/dev/null |
			grep -qx True; then
			break
		fi
		sleep "$POLL"
		waited=$((waited + POLL))
	done
	if [ "$waited" -ge "$AGENT_WAIT" ]; then
		say "WARN: the guest agent did not answer within $AGENT_WAIT s; VM $newid exists, is running, and carries $TAG, but it is NOT verified ready"
		die "create did not verify: guest agent silent on $newid within $AGENT_WAIT s -- investigate via console, or destroy $newid"
	fi
	ips=$(printf '%s' "$body" |
		jprint '", ".join(a["ip-address"] for i in d["data"]["result"] for a in i.get("ip-addresses", []) if a.get("ip-address-type") == "ipv4")' 2>/dev/null) || ips=
	say "VM $newid ($name) created and verified: running, agent answering, addresses ${ips:-none-reported}"
	say "next: console it with '$0 console $newid'; when done, 'destroy $newid' purges it and verifies zero residue"
	say "transcript: $TRANSCRIPT"
}

cmd_status() {
	local vmid=$1 body st
	require_auth
	body=$(vm_config "$vmid") || exit 1
	printf '%s' "$body" | jprint 'd["data"] is not None' | grep -qx True ||
		die "VM $vmid does not exist (the config read answered data:null)"
	st=$(vm_status "$vmid") || exit 1
	say "VM $vmid: status=$st template=$(printf '%s' "$body" | jprint 'd["data"].get("template") in (1, "1")') tags=$(printf '%s' "$body" | jprint '(d["data"].get("tags") or "")') ipconfig=$(printf '%s' "$body" | jprint '(d["data"].get("ipconfig0") or "")')"
	body=$(api_raw GET "/nodes/$NODE/qemu/$vmid/agent/network-get-interfaces" 2>/dev/null) || body=
	if [ "$(code)" = 200 ]; then
		say "VM $vmid: guest agent answers; addresses $(printf '%s' "$body" | jprint '", ".join(a["ip-address"] for i in d["data"]["result"] for a in i.get("ip-addresses", []) if a.get("ip-address-type") == "ipv4")' 2>/dev/null)"
	else
		say "VM $vmid: guest agent does not answer (HTTP $(code 2>/dev/null || echo curl-failed))"
	fi
}

cmd_console() {
	local vmid=$1 body st ticket port
	require_auth
	body=$(vm_config "$vmid") || exit 1
	printf '%s' "$body" | jprint 'd["data"] is not None' | grep -qx True ||
		die "VM $vmid does not exist (the config read answered data:null)"
	printf '%s' "$body" | jprint 'd["data"].get("template") in (1, "1")' |
		grep -qx True &&
		die "VM $vmid is a template; its own description says never run it, and a console ticket is the first step toward running it"
	st=$(vm_status "$vmid") || exit 1
	[ "$st" = running ] ||
		die "VM $vmid is not running (status: ${st:-unknown}); a ticket against a stopped VM is a guess -- start it first"
	body=$(api_raw POST "/nodes/$NODE/qemu/$vmid/vncproxy") ||
		die "cannot request a console ticket for $vmid (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "requesting a console ticket for $vmid"
	ticket=$(printf '%s' "$body" | jprint 'str(d["data"].get("ticket", ""))')
	port=$(printf '%s' "$body" | jprint 'str(d["data"].get("port", ""))')
	{ [ -n "$ticket" ] && [ -n "$port" ]; } ||
		die "the vncproxy answer carried no ticket or port; it was not a ticket answer: $(printf '%s' "$body" | head -c 200)"
	# The password is a secret for this session only and the transcript must
	# stay quotable, so it goes to a mode-600 file in the run directory and the
	# transcript says where, not what.
	printf '%s\n%s\n%s\n' "$ticket" "$port" "$(printf '%s' "$body" | jprint 'str(d["data"].get("password", ""))')" \
		>"$RUNDIR/vnc-ticket-$vmid.txt"
	chmod 600 "$RUNDIR/vnc-ticket-$vmid.txt"
	say "VM $vmid console: VNC port $port on the farm node; the ticket and its one-shot password are in $RUNDIR/vnc-ticket-$vmid.txt (mode 600, gitignored, not in this transcript)"
	say "measured 2026-12-12: the ticket is granted, but a direct connect to the port was refused from the dev host and the vncproxy task logged 'connection timed out'; the node's web UI on 443 answers. Use the node's web console, or a host that can reach the VNC port. Tickets are not revocable via the API (DELETE answers 501)."
}

# cmd_deliver -- give one harness-created guest its own identity: network and,
# on request, user. The template pins a static ipconfig0 (10.77.0.91 on the farm
# node's vmbr1) and every clone inherits it, so clones collide on one address;
# the network half is set inline -- ipconfig0/nameserver/searchdomain. The user
# half (--ciuser/--sshkey/--cipassword) is the same inline route, but only once
# the template's cicustom user= part is replaced with --replace-user-data: while
# that snippet is set, inline ciuser/sshkeys are stored but never applied,
# because the snippet owns the guest's user-data. Measured 2026-12-13 on a
# throwaway clone: the network half applies through a reboot, and so does the
# replaced user-data -- cloud-init on this image re-applies changed user-data on
# every start, so the user is created, the URL-encoded key is decoded into
# authorized_keys, and the password is hashed into shadow. A running guest is
# rebooted to apply; the delivered address is verified through the agent and the
# user half through the agent's file-read, or the run says it did not verify. A
# stopped guest gets the config for its next start. It never touches a template
# or a VM this script did not tag.
cmd_deliver() {
	local vmid=$1 cidr=$2 gw=$3
	local nameserver='' searchdomain='' ciuser='' sshkey='' use_pw='' replace_ud=''
	local body st cidr_ip ipconfig0 enc_key cicustom rest snippet keytype keyblob
	local nl=$'\n'
	local waited=0 has matched='' np=0 miss='' got='' usermsg skset
	require_auth
	require_vmid "$vmid"
	require_ipv4cidr "$cidr"
	require_ipv4 "$gw"
	[ -z "$nameserver" ] || require_ipv4 "$nameserver"
	[ -z "$searchdomain" ] || require_domain "$searchdomain"

	# Positionals beyond the required three: at most NAMESERVER and
	# SEARCHDOMAIN, in order, stopping at the first flag. An empty positional
	# still counts -- the old contract allowed "" placeholders -- so the
	# slot is a counter, not an emptiness test.
	shift 3
	while [ "$#" -gt 0 ] && [ "${1:0:2}" != "--" ]; do
		case $np in
		0) nameserver=$1 ;;
		1) searchdomain=$1 ;;
		*) die "deliver takes at most VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN] positionally; got an extra '$1'" ;;
		esac
		np=$((np + 1))
		shift
	done
	while [ "$#" -gt 0 ]; do
		case $1 in
		--ciuser)
			if [ "$#" -lt 2 ] || [ -z "${2:-}" ]; then
				die "--ciuser needs a username"
			fi
			ciuser=$2
			shift 2
			;;
		--sshkey)
			if [ "$#" -lt 2 ] || [ -z "${2:-}" ]; then
				die "--sshkey needs a public-key line"
			fi
			sshkey=$2
			shift 2
			;;
		--cipassword)
			use_pw=yes
			shift
			;;
		--replace-user-data)
			replace_ud=yes
			shift
			;;
		*)
			die "deliver: unknown option '$1' -- the usage line above is the full contract"
			;;
		esac
	done

	[ -z "$ciuser" ] || require_ciuser "$ciuser"
	[ -z "$sshkey" ] || require_sshkey "$sshkey"

	# The user options hang off a named user: PVE assigns the password to
	# ciuser, and the key lands in that user's authorized_keys.
	if [ -n "$use_pw" ] && [ -z "$ciuser" ]; then
		die "--cipassword needs --ciuser: PVE assigns the password to the cloud-init user, and no user is named"
	fi
	if [ -n "$sshkey" ] && [ -z "$ciuser" ]; then
		die "--sshkey needs --ciuser: the key lands in the named user's authorized_keys, and no user is named"
	fi
	if [ -n "$replace_ud" ] && [ -z "$ciuser$sshkey$use_pw" ]; then
		die "--replace-user-data replaces the template's user-data snippet with generated user-data; give it --ciuser, --sshkey or --cipassword to generate, or drop the flag"
	fi
	if [ -n "$use_pw" ]; then
		if [ -z "${FARM_CIPASSWORD:-}" ]; then
			die "--cipassword reads the password from FARM_CIPASSWORD, which is not set; export it -- never stored, never printed -- or drop the flag"
		fi
		case $FARM_CIPASSWORD in
		*"$nl"*) die "--cipassword's value must be a single line" ;;
		esac
	fi

	# Guard 1: it must exist. An absence is a refusal, not a success.
	body=$(vm_config "$vmid") || exit 1
	printf '%s' "$body" | jprint 'd["data"] is not None' | grep -qx True ||
		die "VM $vmid does not exist (the config read answered data:null)"

	# Guard 2: never a template. deliver reconfigures a guest, not a shared image.
	printf '%s' "$body" | jprint 'd["data"].get("template") in (1, "1")' |
		grep -qx True &&
		die "VM $vmid is a template; deliver reconfigures a guest, not a shared image"

	# Guard 3: it must carry this harness's tag. A VM without the tag was not
	# created by this script, and reconfiguring it would be a guess about ownership.
	if ! printf '%s' "$body" |
		jprint "\"$TAG\" in (d[\"data\"].get(\"tags\") or \"\").split(\";\")" |
		grep -qx True; then
		die "VM $vmid does not carry the $TAG tag; deliver reconfigures only what this harness created"
	fi

	# Guard 4, the user half only: the template's user-data snippet. A
	# cicustom user= part replaces the generated user-data, so inline
	# ciuser/sshkeys/cipassword are stored but never applied while it is set
	# (measured 2026-12-13: the guest never creates the inline user).
	# Replacing it is the operator's call, so it takes an explicit flag --
	# the snippet's contents stop applying to this clone, and on the current
	# template that is measured to be package_update plus a
	# qemu-guest-agent install the base image already carries (README).
	cicustom=$(printf '%s' "$body" | jprint 'str(d["data"].get("cicustom") or "")')
	case ",$cicustom," in
	*",user="*) snippet=yes ;;
	esac
	if [ -n "$snippet" ] && [ -z "$replace_ud" ] && [ -n "$ciuser$sshkey$use_pw" ]; then
		die "VM $vmid carries a user-data snippet (cicustom '$cicustom'); inline ciuser/sshkeys/cipassword are stored but do not apply while it is set -- measured: the snippet replaces the generated user-data and the guest never sees the inline options. Re-run with --replace-user-data to replace the snippet with PVE-generated user-data from these options; the snippet's contents then stop applying to this clone"
	fi
	if [ -n "$replace_ud" ] && [ -z "$snippet" ]; then
		die "VM $vmid carries no user-data snippet (cicustom has no user= part; it is '$cicustom'); there is nothing for --replace-user-data to replace"
	fi
	rest=$cicustom
	if [ -n "$replace_ud" ]; then
		# Drop the user= part(s), keep any other cicustom part(s). Only on an
		# explicit --replace-user-data: a network-only deliver leaves the
		# snippet in place (measured bug, caught live 2026-12-13: keying this
		# on the snippet's presence cleared it on every deliver).
		rest=$(python3 -c '
import sys
parts = [p for p in sys.argv[1].split(",") if p.strip()]
print(",".join(p for p in parts if not p.strip().startswith("user=")))
' "$cicustom")
	fi

	ipconfig0="ip=$cidr,gw=$gw"
	cidr_ip=${cidr%%/*}

	# Set the config -- network and, on request, user -- in one PUT, so the
	# write is atomic: no half-delivered clone. Each value reached
	# --data-urlencode only after the guards above limited its charset.
	local put_args=(--data-urlencode "ipconfig0=$ipconfig0")
	[ -z "$nameserver" ] || put_args+=(--data-urlencode "nameserver=$nameserver")
	[ -z "$searchdomain" ] || put_args+=(--data-urlencode "searchdomain=$searchdomain")
	if [ -n "$replace_ud" ]; then
		put_args+=(--data-urlencode "cicustom=$rest")
	fi
	if [ -n "$ciuser$sshkey$use_pw" ]; then
		[ -z "$ciuser" ] || put_args+=(--data-urlencode "ciuser=$ciuser")
		if [ -n "$use_pw" ]; then
			# The password never rides argv -- the token precedent above:
			# it goes to a mode-600 scratch file in the run directory and
			# curl reads it with name@file. The file dies with the trap.
			rm -f -- "${PWFILE:-}" 2>/dev/null || true
			PWFILE=$RUNDIR/.cipassword
			(umask 077; printf '%s' "$FARM_CIPASSWORD" >"$PWFILE") ||
				die "cannot write the password scratch file in $RUNDIR"
			trap 'rm -f -- "$RESPONSE" "$CODE_FILE" "$PWFILE"' EXIT INT TERM
			put_args+=(--data-urlencode "cipassword@$PWFILE")
		fi
		if [ -n "$sshkey" ]; then
			# PVE types sshkeys as a URL-encoded string (measured
			# 2026-12-13: a raw key is refused "invalid format - invalid
			# urlencoded string"); the guest receives the decoded key.
			# require_sshkey limited the charset, so this encodes once.
			enc_key=$(python3 -c 'import urllib.parse, sys; print(urllib.parse.quote(sys.argv[1], safe=""))' "$sshkey") ||
				die "cannot URL-encode the ssh key for the API's sshkeys parameter"
			put_args+=(--data-urlencode "sshkeys=$enc_key")
		fi
	fi
	body=$(api_raw PUT "/nodes/$NODE/qemu/$vmid/config" "${put_args[@]}") ||
		die "cannot set the config of $vmid (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "setting the config of $vmid"
	say "network config set on $vmid: ipconfig0=$ipconfig0${nameserver:+ nameserver=$nameserver}${searchdomain:+ searchdomain=$searchdomain}"
	if [ -n "$replace_ud" ]; then
		say "user-data snippet replaced: cicustom was '$cicustom', now '$rest' -- the snippet's contents stop applying to this clone"
	fi
	if [ -n "$ciuser$sshkey$use_pw" ]; then
		say "user config set on $vmid: ciuser=${ciuser:-none}${sshkey:+ sshkeys=<set>}${use_pw:+ cipassword=<set from FARM_CIPASSWORD, never printed>}"
	fi

	# Read it back: a config write that cannot be read back has not been confirmed.
	body=$(vm_config "$vmid") || exit 1
	skset='unset'
	if [ -n "$(printf '%s' "$body" | jprint '(d["data"].get("sshkeys") or "")')" ]; then
		skset='set'
	fi
	say "read-back: ipconfig0=$(printf '%s' "$body" | jprint '(d["data"].get("ipconfig0") or "")') nameserver=$(printf '%s' "$body" | jprint '(d["data"].get("nameserver") or "")') searchdomain=$(printf '%s' "$body" | jprint '(d["data"].get("searchdomain") or "")') cicustom=$(printf '%s' "$body" | jprint '(d["data"].get("cicustom") or "")') ciuser=$(printf '%s' "$body" | jprint '(d["data"].get("ciuser") or "")') sshkeys=$skset"

	st=$(vm_status "$vmid") || exit 1
	if [ "$st" != running ]; then
		say "VM $vmid is ${st:-unknown}; the config is set and applies when it is next started"
		if [ -n "$ciuser$sshkey$use_pw" ]; then
			say "the user half applies at the next start too: PVE regenerates the cloud-init drive from the config at every start, and cloud-init on this image re-applies changed user-data on every start (measured 2026-12-13 on a started clone -- user, key and password all landed)"
		fi
		say "transcript: $TRANSCRIPT"
		return
	fi

	# A running guest keeps its current network until it restarts. Measured
	# 2026-12-13: a guest reboot applies the new ipconfig0 (eth0 moved to the
	# delivered address), so reboot and verify rather than leave the config inert.
	say "VM $vmid is running; rebooting it so cloud-init applies the new config"
	body=$(api_raw POST "/nodes/$NODE/qemu/$vmid/status/reboot") ||
		die "the config is set on $vmid but the reboot to apply it failed (the curl call failed; see the terminal); check with 'status $vmid'"
	[ "$(code)" = 200 ] || refuse "rebooting $vmid to apply the config"

	# Wait for the guest to come back with the delivered address. Polling for the
	# address, not just for the agent, rides out the reboot: an agent that answers
	# before the restart still has the OLD address, and breaking on it would report
	# a delivery that has not landed.
	waited=0
	while [ "$waited" -lt "$AGENT_WAIT" ]; do
		body=$(api_raw GET "/nodes/$NODE/qemu/$vmid/agent/network-get-interfaces" 2>/dev/null) || body=
		if [ "$(code)" = 200 ] &&
			printf '%s' "$body" | jprint 'isinstance(d["data"].get("result"), list)' 2>/dev/null |
			grep -qx True; then
			# cidr_ip passed require_ipv4cidr, so it is digits, dots and a slash
			# prefix and interpolates into this fixed expression without changing it.
			has=$(printf '%s' "$body" |
				jprint "any(a.get('ip-address') == '$cidr_ip' for i in d['data'].get('result', []) if i.get('name') != 'lo' for a in i.get('ip-addresses', []) if a.get('ip-address-type') == 'ipv4')" 2>/dev/null) || has=
			if [ "$has" = True ]; then
				matched=yes
				break
			fi
		fi
		sleep "$POLL"
		waited=$((waited + POLL))
	done
	if [ -z "$matched" ]; then
		say "WARN: the guest agent did not report $cidr_ip on $vmid within $AGENT_WAIT s; the config is set and the guest was rebooted, but the delivered address is NOT verified"
		die "deliver did not verify: $cidr_ip was not observed on $vmid within $AGENT_WAIT s -- investigate via 'status $vmid' or console, or destroy $vmid"
	fi

	# The user half is verified through the agent the same way the address is:
	# a delivery that cannot be read back has not landed. Measured
	# 2026-12-13: cloud-init on this image re-applies changed user-data on a
	# reboot, so the user, key and password exist by the time the agent
	# answers; the loop still polls to the budget, and a miss is loud.
	if [ -n "$ciuser$sshkey$use_pw" ]; then
		if [ -n "$sshkey" ]; then
			keytype=${sshkey%% *}
			local after_type=${sshkey#* }
			keyblob=${after_type%% *}
		fi
		waited=0
		while [ "$waited" -lt "$AGENT_WAIT" ]; do
			miss=
			# ciuser passed require_ciuser -- lowercase letters, digits,
			# dashes, underscores -- and the key's type and blob passed
			# require_sshkey's charset, so they interpolate into these
			# fixed expressions without changing them. The shadow check
			# judges the field's shape, never its value: the hash stays
			# out of the transcript.
			body=$(api_raw GET "/nodes/$NODE/qemu/$vmid/agent/file-read?file=/etc/passwd" 2>/dev/null) || body=
			if [ "$(code)" = 200 ]; then
				got=$(printf '%s' "$body" | jprint "any(l.startswith('$ciuser:') for l in (d['data'].get('content') or '').splitlines())" 2>/dev/null) || got=
				[ "$got" = True ] || miss="user $ciuser not in /etc/passwd"
			else
				miss="agent file-read of /etc/passwd unreadable (HTTP $(code))"
			fi
			if [ -z "$miss" ] && [ -n "$sshkey" ]; then
				body=$(api_raw GET "/nodes/$NODE/qemu/$vmid/agent/file-read?file=/home/$ciuser/.ssh/authorized_keys" 2>/dev/null) || body=
				if [ "$(code)" = 200 ]; then
					got=$(printf '%s' "$body" | jprint "any(l.split()[:2] == ['$keytype', '$keyblob'] for l in (d['data'].get('content') or '').splitlines() if l.strip())" 2>/dev/null) || got=
					[ "$got" = True ] || miss="the delivered key is not in /home/$ciuser/.ssh/authorized_keys"
				else
					miss="agent file-read of /home/$ciuser/.ssh/authorized_keys unreadable (HTTP $(code))"
				fi
			fi
			if [ -z "$miss" ] && [ -n "$use_pw" ]; then
				body=$(api_raw GET "/nodes/$NODE/qemu/$vmid/agent/file-read?file=/etc/shadow" 2>/dev/null) || body=
				if [ "$(code)" = 200 ]; then
					got=$(printf '%s' "$body" | jprint "next((l.split(':')[1] for l in (d['data'].get('content') or '').splitlines() if l.startswith('$ciuser:')), '')" 2>/dev/null) || got=
					case $got in
					'' | '!' | '*' | '!!') miss="no password hash was set for $ciuser in /etc/shadow" ;;
					\$*) ;;
					*) miss="the shadow field for $ciuser is not a password hash" ;;
					esac
				else
					miss="agent file-read of /etc/shadow unreadable (HTTP $(code))"
				fi
			fi
			[ -z "$miss" ] && break
			[ "$waited" -lt "$AGENT_WAIT" ] || break
			sleep "$POLL"
			waited=$((waited + POLL))
		done
		if [ -n "$miss" ]; then
			say "WARN: the user half is NOT verified on $vmid within $AGENT_WAIT s: $miss; the config is set and the guest was rebooted, but the delivery did not land"
			die "deliver did not verify: $miss -- investigate via 'status $vmid' or console, or destroy $vmid"
		fi
		usermsg="the delivered user $ciuser exists"
		if [ -n "$sshkey" ]; then
			usermsg="$usermsg, its key is in authorized_keys"
		fi
		if [ -n "$use_pw" ]; then
			usermsg="$usermsg, its password hash is set (the password itself cannot be tested over this farm's only channel -- the isolated bridge)"
		fi
		say "$usermsg"
	fi

	say "VM $vmid rebooted and verified: the guest agent answers and reports $cidr_ip, the address delivered"
	say "transcript: $TRANSCRIPT"
}

cmd_destroy() {
	local vmid=$1 body st residue waited=0 left present cs
	require_auth

	# Guard 1: it must exist. An absence is a refusal, not a success: "destroyed
	# 9999" when 9999 never existed is the false report this script exists to
	# prevent.
	body=$(vm_config "$vmid") || exit 1
	printf '%s' "$body" | jprint 'd["data"] is not None' | grep -qx True ||
		die "VM $vmid does not exist; there is nothing to destroy"

	# Guard 2: never a template. The farm's templates are shared ground.
	printf '%s' "$body" | jprint 'd["data"].get("template") in (1, "1")' |
		grep -qx True &&
		die "VM $vmid is a template; this script purges only what it created"

	# Guard 3: it must carry this harness's tag. A VM without the tag was not
	# created by this script, and purging it would be a guess about ownership.
	# TAG is this script's own constant, so it interpolates into the fixed
	# expression; an env var would not survive the pipeline to the python.
	if ! printf '%s' "$body" |
		jprint "\"$TAG\" in (d[\"data\"].get(\"tags\") or \"\").split(\";\")" |
		grep -qx True; then
		die "VM $vmid does not carry the $TAG tag; this script purges only what it created -- purging an untagged VM would be a guess about ownership"
	fi

	st=$(vm_status "$vmid") || exit 1
	if [ "$st" != stopped ]; then
		say "VM $vmid is $st; asking for a graceful shutdown (budget $DESTROY_WAIT s -- measured: a fresh clone's agent may not answer inside it, and the force stop is the fallback the probes measured)"
		api_raw POST "/nodes/$NODE/qemu/$vmid/status/shutdown" >/dev/null 2>&1 || true
		waited=0
		while [ "$waited" -lt "$DESTROY_WAIT" ]; do
			body=$(api_raw GET "/nodes/$NODE/qemu/$vmid/status/current" 2>/dev/null) || body=
			if [ "$(code)" = 200 ]; then
				st=$(printf '%s' "$body" | jprint 'str(d["data"].get("status", ""))' 2>/dev/null) || st=
			fi
			[ "$st" = stopped ] && break
			sleep "$POLL"
			waited=$((waited + POLL))
		done
		if [ "$st" != stopped ]; then
			say "graceful shutdown did not complete within $DESTROY_WAIT s (state: ${st:-unknown}); force stopping -- the measured fallback"
			api_raw POST "/nodes/$NODE/qemu/$vmid/status/stop" >/dev/null 2>&1 || true
			sleep "$POLL"
		fi
	fi

	say "purging VM $vmid (DELETE ?purge=1&destroy-unreferenced-disks=1)"
	api_raw DELETE "/nodes/$NODE/qemu/$vmid?purge=1&destroy-unreferenced-disks=1" >/dev/null ||
		die "cannot purge VM $vmid (the curl call failed; see the terminal). The VM may still exist -- re-run destroy, it is idempotent up to this point"
	[ "$(code)" = 200 ] || refuse "purging VM $vmid"

	# The verification is the deliverable: a destroy that cannot prove zero
	# residue has not succeeded, and says so with the objects that remain.
	say "verifying zero residue (budget $RESIDUE_WAIT s): config gone, vmid absent from resources, no vm-$vmid* volumes on $STORAGE"
	# Each predicate must tell "gone" from "unreadable": a read that did not
	# parse is not evidence of absence, and a purge that cannot be verified has
	# not succeeded. Measured 2026-12-12: a purged vmid's config answers HTTP
	# 500 with data:null -- the status code is not the signal, the parsed field
	# is. And an empty volume list prints as "[]", which is a value, not an
	# absence: the first live run judged a perfectly clean farm NOT CLEAN on it.
	residue=
	waited=0
	while :; do
		residue=
		body=$(api_raw GET "/nodes/$NODE/qemu/$vmid/config" 2>/dev/null) || body=
		cs=$(printf '%s' "$body" | jprint 'str(d["data"] is None)' 2>/dev/null) || cs=
		case $cs in
		True) ;;
		False) residue="config still present" ;;
		*) residue="config unreadable (the answer did not parse)" ;;
		esac
		body=$(api_raw GET /cluster/resources 2>/dev/null) || body=
		if [ "$(code)" = 200 ]; then
			present=$(printf '%s' "$body" | jprint "any(r.get(\"vmid\") == $vmid for r in d[\"data\"])" 2>/dev/null) || present=
			case $present in
			True) residue="${residue:+$residue,} vmid still in cluster resources" ;;
			False) ;;
			*) residue="${residue:+$residue,} resources unreadable (the answer did not parse)" ;;
			esac
		else
			residue="${residue:+$residue,} resources unreadable (HTTP $(code))"
		fi
		body=$(api_raw GET "/nodes/$NODE/storage/$STORAGE/content?content=images" 2>/dev/null) || body=
		if [ "$(code)" = 200 ]; then
			left=$(printf '%s' "$body" | jprint "[v['volid'] for v in d['data'] if v['volid'].startswith('vm-$vmid-')]" 2>/dev/null) || left=UNPARSEABLE
			case $left in
			"" | "[]") ;;
			UNPARSEABLE) residue="${residue:+$residue,} volumes unreadable (the answer did not parse)" ;;
			*) residue="${residue:+$residue,} volumes: $left" ;;
			esac
		else
			residue="${residue:+$residue,} volumes unreadable (HTTP $(code))"
		fi
		[ -z "$residue" ] && break
		[ "$waited" -lt "$RESIDUE_WAIT" ] || break
		sleep "$POLL"
		waited=$((waited + POLL))
	done
	if [ -n "$residue" ]; then
		die "RESIDUE NOT CLEAN after ~${waited}s: $residue -- the purge did not finish or left objects behind; nothing else was touched, and the objects named above are what a person owes"
	fi
	say "RESIDUE: CLEAN after ~${waited}s -- config gone, vmid absent from resources, no vm-$vmid* volumes on $STORAGE"
	say "transcript: $TRANSCRIPT"
}

usage() {
	printf '%s\n' \
		"usage: testing/farm/farm-provision.sh create [NAME]" \
		"       testing/farm/farm-provision.sh status VMID" \
		"       testing/farm/farm-provision.sh console VMID" \
		"       testing/farm/farm-provision.sh deliver VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN] [--ciuser NAME] [--sshkey \"TYPE BLOB\"] [--cipassword] [--replace-user-data]" \
		"       testing/farm/farm-provision.sh destroy VMID" \
		"" \
		"Tokens: PM_API_TOKEN_ID and PM_API_TOKEN_SECRET, exported. Never stored, never printed." \
		"The header of this script is the --help: budgets, guards, and the measured farm facts."
}

main() {
	case ${1:-} in
	create)
		shift
		cmd_create "${1:-}"
		;;
	status)
		shift
		require_vmid "${1:-}"
		cmd_status "${1}"
		;;
	console)
		shift
		require_vmid "${1:-}"
		cmd_console "${1}"
		;;
	deliver)
		shift
		if [ "$#" -lt 3 ]; then
			printf 'farm-provision: deliver needs VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN] [--ciuser NAME] [--sshkey "TYPE BLOB"] [--cipassword] [--replace-user-data]\n\n' >&2
			usage >&2
			exit 2
		fi
		cmd_deliver "$@"
		;;
	destroy)
		shift
		require_vmid "${1:-}"
		cmd_destroy "${1}"
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		printf 'farm-provision: unknown subcommand or no subcommand given\n\n' >&2
		usage >&2
		exit 2
		;;
	esac
}

main "$@"