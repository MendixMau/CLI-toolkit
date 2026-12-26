#!/usr/bin/env bash
# Usage: bash tests/wave2/test-module-close.sh [path-to-gate-check.sh]
#
# The module-close run and its denominator: project-bin/journeys-run.js --module, and the journeys obligation on a plan
# with a Kind column (bin/lib/obligation-check.sh). A "full" run that leaves a planned proof out must say so.
# Golden input is CAPTURED (fixtures/module-close/CAPTURE.md) from the canary app. No app, no browser: the journeys run
# on fixtures/parallel-journeys/playwright-stub.js; the Run commands of the runner cases are true/false one-liners.
set -uo pipefail
TK="$(cd "$(dirname "$0")/../.." && pwd)"
case "${1:-}" in */bin/gate-check.sh|bin/gate-check.sh) TK="$(cd "$(dirname "$1")/.." && pwd)" ;; esac
HERE="$(cd "$(dirname "$0")" && pwd)"; FX="$HERE/fixtures/module-close"; PJ="$HERE/fixtures/parallel-journeys"
OB="$TK/bin/lib/obligation-check.sh"; RUN="$TK/project-bin/journeys-run.js"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/modclose.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -12; }

echo "== O: the journeys obligation holds a Kind plan to its own denominator =="
proj() { local d="$WORK/$1"; mkdir -p "$d/tests" "$d/docs/progress" "$d/architecture/modules/${4:-Desk}"; cp "$2" "$d/docs/progress/TEST-PLAN.md"; cp "$3" "$d/tests/results.jsonl"; printf '%s' "$d"; }
ob() { bash "$OB" "$1" 2>/dev/null | grep '^Obligation journeys'; }
want() { local o; o="$(ob "$2")"; if grep -qE -- "$3" <<<"$o"; then ok "$1"; else bad "$1: wanted /$3/" "$o"; fi; }
d="$(proj before "$FX/TEST-PLAN.md" "$FX/before-close.results.jsonl")"
want "O1 10 journeys ran, testflow and restart did not: PENDING" "$d" 'PENDING — 0 of 1 discharged; NOT DONE: Desk'
want "O2 ... and both are named with their kind" "$d" 'MODULE CLOSE SHORT: Desk\(10 of 12 planned proofs ran; NOT RUN: T-11/testflow T-12/restart\)'
d="$(proj short "$FX/TEST-PLAN.md" "$FX/close-short.results.jsonl")"
want "O3 a --module run that could not run the restart proof: 11 of 12" "$d" 'Desk\(11 of 12 planned proofs ran; NOT RUN: T-12/restart\)'
d="$(proj full "$FX/TEST-PLAN.md" "$FX/close-full.results.jsonl")"
want "O4 12 of 12 in a --module run: PASS" "$d" 'PASS — 1 of 1 discharged'
grep -v module_run "$FX/close-full.results.jsonl" > "$WORK/no-close.jsonl"
d="$(proj piecemeal "$FX/TEST-PLAN.md" "$WORK/no-close.jsonl")"
want "O5 every proof ran, no --module run: PENDING, says so" "$d" '12 of 12 planned proofs ran, but one by one: no module-close run'
sed 's/"module_run":"Desk"/"module_run":"all"/' "$FX/close-full.results.jsonl" > "$WORK/all.jsonl"
d="$(proj all "$FX/TEST-PLAN.md" "$WORK/all.jsonl")"
want "O6 a --module all run closes the module too" "$d" 'PASS — 1 of 1 discharged'
# After a short close the missing proof runs alone (no second full run): its lines are the captured T-12 lines.
{ cat "$FX/close-short.results.jsonl"; grep '"id":"T-12"' "$FX/close-full.results.jsonl"; } > "$WORK/rerun.jsonl"
d="$(proj rerun "$FX/TEST-PLAN.md" "$WORK/rerun.jsonl")"
want "O9 a short close plus a re-run of the missing proof: PASS" "$d" 'PASS — 1 of 1 discharged'
# The newest close counts: a full close, then a short one, is short.
cat "$FX/close-full.results.jsonl" "$FX/close-short.results.jsonl" > "$WORK/later-short.jsonl"
d="$(proj latershort "$FX/TEST-PLAN.md" "$WORK/later-short.jsonl")"
want "O10 a full close followed by a short one: PENDING on what the newest left out" "$d" 'Desk\(11 of 12 planned proofs ran; NOT RUN: T-12/restart\)'
# The same plan without its Kind column (an existing project's): read as before, one planned test that ran discharges.
awk -F'|' 'BEGIN{OFS="|"} /^\|/ { $4 = "\001"; $0 = $0; gsub(/\|\001/, "") } { print }' "$FX/TEST-PLAN.md" > "$WORK/nokind.md"
grep -q 'Kind' "$WORK/nokind.md" && bad "O7 could not derive the plan without Kind"
d="$(proj nokind "$WORK/nokind.md" "$FX/before-close.results.jsonl")"
want "O7 no Kind column: unchanged, PASS" "$d" 'PASS — 1 of 1 discharged'
sed 's#`bash tests/restart.sh`#`bash tests/restart.sh \\| tee x.log`#' "$FX/TEST-PLAN.md" > "$WORK/pipe.md"
d="$(proj pipe "$WORK/pipe.md" "$FX/close-short.results.jsonl")"
want "O8 an escaped pipe in a Run cell shifts no column" "$d" 'NOT RUN: T-12/restart\)'

echo "== C: a journey that only crashed in the harness is no run (lines an older runner recorded as 19 of 19 ran) =="
AL="$FX/crash-all.results.jsonl"; RE="$FX/crash-rerun.results.jsonl"; LA="$FX/crash-late.results.jsonl"
cproj() { proj "$1" "$FX/TEST-PLAN.crash.md" "$2" Inspections; }
grep -q '"planned":19,"ran":19,"not_run":\[\]' "$AL" || bad "C0 the captured close no longer says 19 of 19"
d="$(cproj c1 "$AL")"
want "C1 every proof crashed: owed, whatever the module_run line says" "$d" 'PENDING — 0 of 1 discharged; NOT DONE: Inspections'
want "C2 ... and says why" "$d" 'Inspections\(planned T-401 .* T-814, none ran: 19 crashed in the harness before the first step\)'
cat "$RE" "$AL" > "$WORK/c3.jsonl"; d="$(cproj c3 "$WORK/c3.jsonl")"
want "C3 a good run EARLIER than that close does not discharge it: the newest close counts, as in O10" "$d" 'none ran: 19 crashed'
cat "$AL" "$RE" > "$WORK/c4.jsonl"; d="$(cproj c4 "$WORK/c4.jsonl")"
want "C4 the re-run AFTER it pays every id, no second --module run: PASS" "$d" 'PASS — 1 of 1 discharged'
{ cat "$AL" "$RE"; grep -v module_run "$AL"; } > "$WORK/c5.jsonl"; d="$(cproj c5 "$WORK/c5.jsonl")"
want "C5 a later crash outside a module close takes a closed module nothing back" "$d" 'PASS — 1 of 1 discharged'
# A close whose T-811 crashed behind 20 recorded steps: the captured T-811 lines, with the captured close line on their run.
RUN811="$(sed -n '1s/.*"run":"\([^"]*\)".*/\1/p' "$LA")"; grep module_run "$AL" | sed "s/\"run\":\"[^\"]*\"/\"run\":\"$RUN811\"/" > "$WORK/close811"
{ grep -v '"id":"T-811"' "$RE"; cat "$LA" "$WORK/close811"; } > "$WORK/c6.jsonl"; d="$(cproj c6 "$WORK/c6.jsonl")"
want "C6 a crash behind recorded steps ran: PASS (green or red is Stage 6's question)" "$d" 'PASS — 1 of 1 discharged'
{ cat "$RE"; grep '"step":"crash"' "$LA"; cat "$WORK/close811"; } > "$WORK/c7.jsonl"; d="$(cproj c7 "$WORK/c7.jsonl")"
want "C7 the same close with the crash line alone: 18 of 19, that id named" "$d" 'Inspections\(18 of 19 planned proofs ran; NOT RUN: T-811/race\(crashed before its first step\)\)'
{ sed 's/"status":"PASS"/"status":"FAIL"/' "$RE"; cat "$WORK/close811"; } > "$WORK/c8.jsonl"; d="$(cproj c8 "$WORK/c8.jsonl")"
want "C8 ordinary reds still count as ran" "$d" 'PASS — 1 of 1 discharged'

command -v node >/dev/null 2>&1 || { echo "SKIP R: no node"; echo "passed $PASS, failed $FAIL"; [ "$FAIL" -eq 0 ]; exit; }
echo "== R: journeys-run.js --module =="
export PLAYWRIGHT_PATH="$PJ/playwright-stub.js" MENDIX_MCP_URL="http://127.0.0.1:9/mcp" DEMO_PW=fixture-only LOGIN_RETRY_MS=1 SEAT_WAIT_MS=300 STUB_LOG="$WORK/stub.log"
rp() {  # rp <name> <restart command> [<lock command>] → a project on the stub: journeys T-01/T-02, a testflow and two commands
  local p="$WORK/$1"; mkdir -p "$p/tests" "$p/docs/progress" "$p/architecture/modules/Desk"
  cp "$TK/project-bin/journeys-lib.js" "$p/tests/lib.js"; cp "$PJ/journeys.js" "$p/tests/journeys.js"
  printf '{ "admin": "demo_admin", "staff": "demo_staff", "partner": "demo_partner" }\n' > "$p/tests/users.json"
  { echo '| Id | Module | Kind | Run | Requirement |'; echo '|---|---|---|---|---|'
    echo '| T-01 | Desk | journey | | a |'; echo '| T-02 | Desk, Other | journey | - | b |'
    echo "| P-01 | \`Desk\` | restart | \`$2\` | c |"; echo '| T-03 | Other | journey | | not this module |'
    [ -z "${3:-}" ] || echo "| P-02 | Desk | lock | $3 | d |"; } > "$p/docs/progress/TEST-PLAN.md"
  printf '%s' "$p"
}
go() { local p="$1"; shift; out="$(cd "$p" && JOURNEYS_ROOT="$p" node "$RUN" --no-restore --lanes 2 "$@" 2>&1)"; rc=$?; }
p="$(rp green true 'echo a \| grep -q a')"; go "$p" --module desk
[ $rc = 0 ] && grep -q '^module-close desk: 4 of 4 planned proofs ran (journey 2 of 2, restart 1 of 1, lock 1 of 1); 4 PASS, 0 FAIL' <<<"$out" \
  && ok "R1 the module's journeys and commands, no other module's: 4 of 4, exit 0" || bad "R1 rc $rc" "$(tail -5 <<<"$out")"
[ "$(ob "$p" | grep -c 'PASS — 1 of 1')" = 1 ] && ok "R2 the obligation reads that run: PASS (module name in another case)" || bad "R2" "$(ob "$p")"
p="$(rp red 'echo broken; exit 1')"; go "$p" --module Desk
[ $rc = 1 ] && grep -q '3 of 3 planned proofs ran.*2 PASS, 1 FAIL' <<<"$out" && grep -q 'red: P-01' <<<"$out" && ok "R3 a command's exit 1 is a FAIL, exit 1" || bad "R3 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp notrun 'echo no app; exit 3')"; go "$p" --module Desk
[ $rc = 1 ] && grep -q '2 of 3 planned proofs ran (journey 2 of 2, restart 0 of 1)' <<<"$out" && grep -q 'NOT RUN: P-01 (restart): exit 3: no app' <<<"$out" \
  && ok "R4 any other exit is NOT RUN with its last line, exit 1, never green" || bad "R4 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp missing true)"; sed -i.bak 's/| T-02 |/| T-99 |/' "$p/docs/progress/TEST-PLAN.md"; go "$p" --module Desk
[ $rc = 1 ] && grep -q 'NOT RUN: T-99 (journey): no journey of that id in tests/journeys.js' <<<"$out" && ok "R5 a planned id nobody wrote is NOT RUN by name" || bad "R5 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp nofile true)"; rm "$p/tests/journeys.js"; go "$p" --module Desk
[ $rc = 1 ] && grep -q '1 of 3 planned proofs ran' <<<"$out" && ok "R6 no journeys file: the commands still run, the journeys are NOT RUN" || bad "R6 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp usage true)"; go "$p" --module Nope; a=$rc; go "$p" --module Desk T-01; b=$rc; go "$p" --module; c=$rc
[ "$a$b$c" = 222 ] && ok "R7 an unplanned module, --module with ids, and --module with no name: exit 2" || bad "R7 $a $b $c" "$out"
go "$p" --module Desk --plan
[ $rc = 0 ] && grep -q '^then P-01 (restart): true' <<<"$out" && [ ! -e "$p/tests/results.jsonl" ] && ok "R8 --plan lists the commands and runs nothing" || bad "R8 rc $rc" "$out"
p="$(rp again 'test -e fixed \|\| { echo not yet; exit 2; }')"; go "$p" --module Desk; a=$rc; touch "$p/fixed"; go "$p" P-01
[ "$a$rc" = 10 ] && grep -q '^re-run: 1 of 1 planned proofs ran (restart 1 of 1); 1 PASS, 0 FAIL' <<<"$out" && [ "$(grep -c module_run "$p/tests/results.jsonl")" = 1 ] \
  && grep -q 'PASS — 1 of 1' <<<"$(ob "$p")" && ok "R9 the missing command re-run by its id closes the module, with no second --module run" || bad "R9 $a $rc" "$(tail -4 <<<"$out"; ob "$p")"
go "$p" T-77; [ $rc = 2 ] && ok "R10 an id neither a journey nor a planned command: exit 2, as before" || bad "R10 rc $rc" "$out"
p="$(rp stub true)"; sed -i.bak 's/| T-03 | Other |/| UC-9 | - |/' "$p/docs/progress/TEST-PLAN.md"; go "$p" --module all
[ $rc = 1 ] && grep -q '3 of 4 planned proofs ran' <<<"$out" && grep -q 'NOT RUN: UC-9' <<<"$out" && ok "R11 --module all counts a row whose Module cell is '-' (plan-render.sh's stub)" || bad "R11 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp glob 'ls tests/lock-*')"; : > "$p/tests/lock-a"; go "$p" --module Desk
[ $rc = 0 ] && ok "R12 a Run cell that ends on * keeps it" || bad "R12 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp slow 'trap "exit 0" TERM; sleep 30 & wait')"; out="$(cd "$p" && JOURNEY_TIMEOUT_MS=3000 JOURNEYS_ROOT="$p" node "$RUN" --no-restore P-01 2>&1)"; rc=$?
[ $rc = 1 ] && grep -q 'NOT RUN: P-01 (restart)' <<<"$out" && ok "R13 a command that ran out of time is NOT RUN, whatever it exits" || bad "R13 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp oldlib true)"; sed -i.bak 's/BASE, U, RUN_ID,/BASE, U,/' "$p/tests/lib.js"; go "$p" --module Desk
[ $rc = 0 ] && grep -q '3 of 3 planned proofs ran' <<<"$out" && ok "R14 an older tests/lib.js without RUN_ID still counts its run" || bad "R14 rc $rc" "$(tail -4 <<<"$out")"
p="$(rp nokind 'touch ran-it')"; sed -i.bak 's/| Kind |/| Sort |/' "$p/docs/progress/TEST-PLAN.md"; go "$p" --module Desk
[ ! -e "$p/ran-it" ] && grep -q 'NOT RUN: P-01' <<<"$out" && ok "R15 without a Kind column no Run cell is executed" || bad "R15 rc $rc" "$(tail -4 <<<"$out")"
# crashy <project>: its stub journeys crash before their first step (all with CRASH_ID set) or behind it (CRASH_LATE=<id>)
crashy() { sed -i.bak -e 's/CRASH_ID === id/CRASH_ID/' -e "s/  await L.logout(s);/  await L.logout(s); if (process.env.CRASH_LATE === id) throw new Error('late crash');/" "$1/tests/journeys.js"; }
p="$(rp allcrash 'exit 3')"; crashy "$p"; CRASH_ID=1 go "$p" --module Desk
[ $rc = 1 ] && grep -q '^module-close Desk: 0 of 3 planned proofs ran (journey 0 of 2, restart 0 of 1); 0 PASS, 0 FAIL' <<<"$out" \
  && grep -q 'NOT RUN: T-01 (journey): crashed before its first step: stub crash' <<<"$out" && grep -q '"planned":3,"ran":0,"not_run":\["T-01","T-02","P-01"\]' "$p/tests/results.jsonl" \
  && grep -q 'PENDING' <<<"$(ob "$p")" && ok "R16 every journey crashed: 0 ran, each NOT RUN with the crash, exit 1, owed" || bad "R16 rc $rc" "$(tail -5 <<<"$out"; tail -1 "$p/tests/results.jsonl"; ob "$p")"
p="$(rp latecrash true)"; crashy "$p"; CRASH_LATE=T-01 go "$p" --module Desk
[ $rc = 1 ] && grep -q '3 of 3 planned proofs ran.*2 PASS, 1 FAIL' <<<"$out" && grep -q 'red: T-01' <<<"$out" && grep -q 'PASS — 1 of 1' <<<"$(ob "$p")" \
  && ok "R17 a crash behind a recorded step ran and is red" || bad "R17 rc $rc" "$(tail -4 <<<"$out"; ob "$p")"
# With the test guard on (it needs a model file and its log): what crashed may run again on the same code, what passed may not.
export MXTK_TEST_LOCK="$WORK/guard.lock"
p="$(rp guard 'test -e fixed \|\| exit 3')"; crashy "$p"; echo 'Test guard: on' > "$p/PROJECT.md"; echo m > "$p/App.mpr"
CRASH_ID=1 go "$p" --module Desk; a=$rc; touch "$p/fixed"; go "$p" --module Desk; b=$rc
[ "$a$b" = 10 ] && ! grep -q REFUSED <<<"$out" && ok "R18 after a close where nothing ran the guard allows the whole --module run again" || bad "R18 $a $b" "$(tail -5 <<<"$out")"
go "$p" --module Desk; c=$rc
[ $c = 2 ] && grep -q 'test-guard: REFUSED: module Desk had its full run' <<<"$out" && ok "R19 control: after a close that ran, the guard refuses it" || bad "R19 $c" "$(tail -4 <<<"$out")"
CRASH_ID=1 go "$p" --why again --module Desk; a=$rc; go "$p" T-01; b=$rc
[ "$a$b" = 10 ] && ok "R20 an id that passed before and then only crashed is owed, and its re-run by id is allowed" || bad "R20 $a $b" "$(tail -4 <<<"$out")"

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
