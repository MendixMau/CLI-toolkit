#!/bin/bash
# tests/restart.sh : the run contract, from a copy that holds only app/, bin/, run/, RUN.md and sources/ (T-37). Needs port 8080 free.
# The development app of this checkout is stopped for the time of the test and started again with its data.
# Exit 0 PASS, 1 FAIL. Takes about five minutes: it builds the app two times.
cd "$(dirname "$0")/.."; ROOT=$PWD; C=$(mktemp -d); bad=0; dev=0
if curl -s -o /dev/null --max-time 3 http://localhost:8080/ && [ -x bin/mcp-call.py -o -f bin/mcp-call.py ]; then dev=1; python3 bin/mcp-call.py apply "(stop-app!)" --app SafePlate >/dev/null 2>&1; fi
say() { echo "T-37 | $1 | $2 ${3:-}"; [ "$2" = PASS ] || bad=1; }
git ls-files -z app bin run RUN.md sources | xargs -0 cp --parents -t "$C"
export DEMO_PW='Dem0 "pw$x`'"'"'&!Zz9'           # characters that are special in a shell, as the contract allows
out=$(env -u DEMO_PW "$C/run/start.sh" 2>&1); rc=$?; { [ $rc != 0 ] && grep -q DEMO_PW <<<"$out" && ! grep -qx READY <<<"$out"; } && say "no DEMO_PW is refused" PASS || say "no DEMO_PW is refused" FAIL "$rc $out"
"$C/run/stop.sh" >/dev/null; [ $? = 0 ] && say "stop with nothing running" PASS || say "stop with nothing running" FAIL
s=$(date +%s); out=$("$C/run/start.sh" 2>"$C/err"); rc=$?; { [ $rc = 0 ] && grep -qx READY <<<"$out"; } && say "start, empty database" PASS "$(( $(date +%s)-s )) s" || say "start, empty database" FAIL "$rc $(tail -3 "$C/err")"
r=$(node tests/restart.js make "Kept Cafe" 2>&1); [ $? = 0 ] && say "change made" PASS "$r" || say "change made" FAIL "$r"
"$C/run/stop.sh" >/dev/null; rc=$?; curl -s -o /dev/null --max-time 3 http://localhost:8080/ && rc=9; [ $rc = 0 ] && say "stop" PASS || say "stop" FAIL $rc
out=$("$C/run/start.sh" --keep-data 2>"$C/err"); rc=$?; { [ $rc = 0 ] && grep -qx READY <<<"$out"; } && say "start --keep-data" PASS || say "start --keep-data" FAIL "$rc $(tail -3 "$C/err")"
r=$(node tests/restart.js check "Kept Cafe" 2>&1); [ $? = 0 ] && say "change is still there" PASS "$r" || say "change is still there" FAIL "$r"
{ [ ! -d "$C/run/.work/app/etc" ] || grep -rqF -e "$DEMO_PW" "$C/run/.work/app/etc" "$C/run/.work/log"; } && say "password written nowhere" FAIL || say "password written nowhere" PASS
[ -z "$(cd "$C" && diff -rq app "$ROOT/app" 2>/dev/null | grep '^Only in app')" ] && say "app/ untouched" PASS || say "app/ untouched" FAIL
if [ -z "${LEAVE:-}" ]; then "$C/run/stop.sh" >/dev/null; rm -rf "$C"; else echo "left running in $C"; fi
if [ $dev = 1 ] && [ -z "${LEAVE:-}" ]; then sleep 2; python3 bin/mcp-call.py apply "(start-app!)" --app SafePlate >/dev/null 2>&1; bin/warm-app.sh mark >/dev/null 2>&1; fi
[ $bad = 0 ]; r=$?
printf '{"t":"%s","run":"restart","id":"T-37","row":"T-37","step":"run contract","status":"%s"}\n' "$(date -u +%FT%T.000Z)" "$([ $r = 0 ] && echo PASS || echo FAIL)" >> tests/results.jsonl
exit $r
