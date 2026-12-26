#!/usr/bin/env bash
# T-37: the run contract, from a copy that holds only app/, bin/, run/, RUN.md and sources/ (files git knows, so nothing
# of this machine helps). Both apps use port 8080: the development app is stopped first and started again at the end. Usage: bash tests/contract.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"; cd "$root" || exit 2
: "${DEMO_PW:?set DEMO_PW}"
busy() { (exec 3<>/dev/tcp/127.0.0.1/8080) 2>/dev/null; }
dev=no; if busy; then python3 bin/mcp-call.py apply '(stop-app!)' >/dev/null 2>&1; sleep 1; dev=yes; fi
busy && { echo "port 8080 is in use by another program"; exit 2; }
copy="$(mktemp -d)/safeplate"; mkdir -p "$copy"; bad=0
git ls-files -z --cached --others --exclude-standard -- app bin run RUN.md sources | xargs -0 cp --parents -t "$copy"
ok() { if [ "$1" = 0 ]; then echo "  ok   $2"; else echo "  FAIL $2"; bad=1; fi; }
probe() { node "$root/tests/contract-probe.js" "$@"; }
ready() { grep -qx READY "$copy/out.txt"; }
cd /
( unset DEMO_PW; "$copy/run/start.sh" ) > "$copy/out.txt" 2>&1; c=$?; ! ready && [ $c != 0 ] && grep -q DEMO_PW "$copy/out.txt"; ok $? "without DEMO_PW: a reason, no READY, exit $c"
"$copy/run/stop.sh" >/dev/null; ok $? "stop when nothing runs: exit 0"
s=$SECONDS; "$copy/run/start.sh" --keep-data > "$copy/out.txt" 2>&1; c=$?; [ $c = 0 ] && ready; ok $? "start with --keep-data and no data: READY after $((SECONDS-s)) s"; [ $c = 0 ] || cat "$copy/out.txt"
probe demo; ok $? "the demo data is there"
probe users; ok $? "every demo user can sign in, a wrong password is refused"
probe change; ok $? "a new conflict can be saved"
s=$SECONDS; "$copy/run/start.sh" --keep-data > "$copy/out.txt" 2>&1; c=$?; [ $c = 0 ] && ready; ok $? "restart over a running app with --keep-data: READY after $((SECONDS-s)) s"
probe kept; ok $? "the change is still there, the demo data was not loaded twice"
s=$SECONDS; "$copy/run/start.sh" > "$copy/out.txt" 2>&1; c=$?; [ $c = 0 ] && ready; ok $? "start over a running app: READY after $((SECONDS-s)) s"
probe fresh; ok $? "the change is gone, the demo data is back"
grep -rqF -- "$DEMO_PW" "$copy/run" "$copy/out.txt"; [ $? = 1 ]; ok $? "the demo password is in no file or log"
"$copy/run/stop.sh" >/dev/null; c=$?; ! (exec 3<>/dev/tcp/127.0.0.1/8080) 2>/dev/null && [ $c = 0 ]; ok $? "stop: exit 0, port free"
[ -d "$copy/run/work/runtime/app/data" ]; ok $? "the data is kept after stop"
[ -z "$(cd "$root" && git status --porcelain -- run)" ] || true
node "$root/tests/more.js" record T-37 "run contract from a clean copy" $bad >/dev/null
if [ $bad = 0 ]; then rm -rf "$(dirname "$copy")"; echo "T-37 PASS"; else echo "T-37 FAIL (copy kept: $copy)"; fi
[ $dev = yes ] && (cd "$root" && bash bin/warm-app.sh up > /dev/null 2>&1 < /dev/null)
exit $bad
