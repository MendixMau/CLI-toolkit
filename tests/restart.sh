#!/usr/bin/env bash
# T-131: the run contract, proved on a copy that holds only app/, bin/, run/ and RUN.md.
# Needs port 8080 free. Exit 0 PASS, 1 FAIL. Usage: tests/restart.sh [keep]   (keep: leave the copy and the app running)
root=$(cd "$(dirname "$0")/.." && pwd); copy=$(mktemp -d "${TMPDIR:-/tmp}/fernwater-copy-XXXXXX"); bad=0
DEMO_BEFORE=${DEMO_PW:-}; own=0; if [ -f "$root/run/work/pids" ]; then own=1; "$root/run/stop.sh" > /dev/null; fi   # the app of this folder makes room and comes back at the end
(exec 3<>/dev/tcp/127.0.0.1/8080) 2>/dev/null && { echo "NOT RUN: port 8080 is used by a program this test did not start"; exit 2; }
back() { cd "$root" || return; [ $own = 0 ] || "$root/run/start.sh" --keep-data > /dev/null; }
say() { echo "$(date -u +%T) $*"; }; no() { say "FAIL $*"; bad=1; }
(cd "$root" && git ls-files -z app bin run RUN.md | tar --null -T - -cf -) | tar -xf - -C "$copy" || exit 1
cd "$copy" || exit 1
( unset DEMO_PW; run/start.sh > none.out 2>&1 ) && no "start without DEMO_PW ended with 0"; grep -q READY none.out && no "READY without DEMO_PW"; grep -q DEMO_PW none.out || no "the reason does not name DEMO_PW"
run/stop.sh > /dev/null || no "stop with nothing running did not end with 0"
export DEMO_PW='Zz9 $HOME"`#!&\x-7q'"'"
say "first start"; run/start.sh > start.out 2>&1 || { cat start.out; no "start.sh ended with $?"; exit 1; }
grep -qx READY start.out || no "no line READY"; say "started"
node "$root/tests/restart.js" fresh || bad=1
say "stop and start on the same data"; run/stop.sh > /dev/null || no "stop.sh"; (exec 3<>/dev/tcp/127.0.0.1/8080) 2>/dev/null && no "still answers after stop"
run/start.sh --keep-data > keep.out 2>&1 || { cat keep.out; no "start.sh --keep-data"; }; grep -qx READY keep.out || no "no READY with --keep-data"
node "$root/tests/restart.js" kept || bad=1
say "a second start.sh empties the data and stops the running app itself"; run/start.sh > again.out 2>&1 || { cat again.out; no "second start.sh"; }; grep -qx READY again.out || no "no READY the second time"
node "$root/tests/restart.js" fresh-again || bad=1
grep -rlF --include='*.log' --include='*.conf' -e "$DEMO_PW" run/work && no "the demo password is in a file"
if [ "${1:-}" = keep ]; then say "left running in $copy"; else run/stop.sh > /dev/null; run/stop.sh > /dev/null || no "second stop"; rm -rf "$copy"; fi
[ "$DEMO_BEFORE" ] && export DEMO_PW="$DEMO_BEFORE"; [ "${1:-}" = keep ] || back
[ $bad = 0 ] && { say "PASS restart"; exit 0; }; say "FAIL restart"; exit 1
