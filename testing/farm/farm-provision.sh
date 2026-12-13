#!/usr/bin/env bash
# farm-provision.sh -- create, inspect, console, and destroy throwaway test
# instances on the bottestfarm Proxmox node, over its API and nothing else.
# deliver gives a clone its own network config: the template pins one static
# address (10.77.0.91) that every clone would otherwise inherit and collide on.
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
#   testing/farm/farm-provision.sh deliver VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN]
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
#   * the API token reaches curl through a stdin config, so `ps` reads no token
#     in argv, and it never reaches the transcript; the scratch files live in
#     the run directory and die with an EXIT trap.
#   * a VMID argument must be digits; a NAME must be letters, digits and dashes;
#     deliver's CIDR and gateway must parse as IPv4 and its search domain must
#     be letters, digits, dots and dashes. Nothing else reaches a URL here.
#
# What deliver does NOT do: deliver software or user-data into the guest. The
# network half of cloud-init is settable inline and applies on a reboot
# (measured 2026-12-13 on a throwaway clone), but the user-data half is not: the
# template's cicustom snippet overrides inline ciuser (measured -- the guest
# never creates the user), and snippet upload is unavailable to this token, so
# no API path exists for arbitrary user-data. Software delivery stays owed on
# #554; deliver delivers addressing only. See README.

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

# cmd_deliver -- give one harness-created guest its own network identity. The
# template pins a static ipconfig0 (10.77.0.91 on the farm node's vmbr1) and
# every clone inherits it, so clones collide on one address. This sets a clone's
# own ipconfig0/nameserver/searchdomain inline -- the one half of cloud-init the
# PVE API can set without a snippet upload and the template's cicustom does not
# override. Measured 2026-12-13 on a throwaway clone: the network half applies
# (a config PUT plus a guest reboot moves eth0 to the delivered address), while
# the user-data half does not -- inline ciuser is stored but the template's
# cicustom snippet overrides it, so the guest never creates the user. Software
# delivery therefore stays owed (#554); this delivers addressing only. A running
# guest is rebooted to apply and the delivered address is verified through the
# agent; a stopped guest gets the config for its next start. It never touches a
# template or a VM this script did not tag.
cmd_deliver() {
	local vmid=$1 cidr=$2 gw=$3 nameserver=${4:-} searchdomain=${5:-}
	local body st cidr_ip ipconfig0 waited=0 has matched=
	require_auth
	require_vmid "$vmid"
	require_ipv4cidr "$cidr"
	require_ipv4 "$gw"
	[ -z "$nameserver" ] || require_ipv4 "$nameserver"
	[ -z "$searchdomain" ] || require_domain "$searchdomain"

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

	ipconfig0="ip=$cidr,gw=$gw"
	cidr_ip=${cidr%%/*}

	# Set the network config. Each value reached --data-urlencode only after the
	# guards above limited its charset. The template's cicustom (user-data) is
	# left untouched -- deliver changes the network half only.
	local put_args=(--data-urlencode "ipconfig0=$ipconfig0")
	[ -z "$nameserver" ] || put_args+=(--data-urlencode "nameserver=$nameserver")
	[ -z "$searchdomain" ] || put_args+=(--data-urlencode "searchdomain=$searchdomain")
	body=$(api_raw PUT "/nodes/$NODE/qemu/$vmid/config" "${put_args[@]}") ||
		die "cannot set the network config of $vmid (the curl call failed; see the terminal)"
	[ "$(code)" = 200 ] || refuse "setting the network config of $vmid"
	say "network config set on $vmid: ipconfig0=$ipconfig0${nameserver:+ nameserver=$nameserver}${searchdomain:+ searchdomain=$searchdomain}"

	# Read it back: a config write that cannot be read back has not been confirmed.
	body=$(vm_config "$vmid") || exit 1
	say "read-back: ipconfig0=$(printf '%s' "$body" | jprint '(d["data"].get("ipconfig0") or "")') nameserver=$(printf '%s' "$body" | jprint '(d["data"].get("nameserver") or "")') searchdomain=$(printf '%s' "$body" | jprint '(d["data"].get("searchdomain") or "")')"

	st=$(vm_status "$vmid") || exit 1
	if [ "$st" != running ]; then
		say "VM $vmid is ${st:-unknown}; the config is set and applies when it is next started"
		say "transcript: $TRANSCRIPT"
		return
	fi

	# A running guest keeps its current network until it restarts. Measured
	# 2026-12-13: a guest reboot applies the new ipconfig0 (eth0 moved to the
	# delivered address), so reboot and verify rather than leave the config inert.
	say "VM $vmid is running; rebooting it so cloud-init applies the new config"
	body=$(api_raw POST "/nodes/$NODE/qemu/$vmid/status/reboot") ||
		die "the config is set on $vmid but the reboot to apply it failed (the curl call failed; see the terminal); check with 'status $vmid'"
	[ "$(code)" = 200 ] || refuse "rebooting $vmid to apply the network config"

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
		"       testing/farm/farm-provision.sh deliver VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN]" \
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
			printf 'farm-provision: deliver needs VMID CIDR GW [NAMESERVER] [SEARCHDOMAIN]\n\n' >&2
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