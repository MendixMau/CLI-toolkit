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
proj() { local d="$WORK/$1"; mkdir -p "$d/tests" "$d/docs/progress" "$d/architecture/modules/Desk"; cp "$2" "$d/docs/progress/TEST-PLAN.md"; cp "$3" "$d/tests/results.jsonl"; printf '%s' "$d"; }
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

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
