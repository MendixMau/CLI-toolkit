#!/usr/bin/env bash
# Usage: bash tests/wave2/test-test-guard.sh [toolkit-root]
#
# The test guard (project-bin/test-guard.js) through the two commands that run tests (journeys-run.js on the parallel
# journeys fixture and its browser stub; mendix-gate.sh test on a CLI stand-in replaying fixtures/cli-0.9/), the "row
# owes" line of mendix-gate.sh check, gate-check 5 on a register without "## Test strategy", and mendix-postgres-run.sh
# on a start that has died. No app, no browser. Needs node; ~30 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -d "$TK/project-bin" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
TK="$(cd "$TK" && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; echo "SCORE: 0/0 nothing to test"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/testguard.XXXXXX")"
trap 'kill "${SPID:-}" 2>/dev/null; [ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | tail -6 | sed 's/^/         /'; }
export MXTK_TEST_LOCK="$WORK/run.lock" PLAYWRIGHT_PATH="$FX/parallel-journeys/playwright-stub.js" MENDIX_MCP_URL="http://127.0.0.1:9/mcp"
export DEMO_PW=fixture-only LOGIN_RETRY_MS=1 SEAT_WAIT_MS=300 MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"

mkp() {  # a project with the toolkit's lib, the captured journeys, a model
  P="$WORK/$1"; mkdir -p "$P/tests" "$P/bin" "$P/mprcontents"
  cp "$TK/project-bin/journeys-lib.js" "$P/tests/lib.js"; cp "$FX/parallel-journeys/journeys.js" "$P/tests/journeys.js"
  for f in journeys-run.js test-guard.js; do [ -f "$TK/project-bin/$f" ] && cp "$TK/project-bin/$f" "$P/bin/"; done
  printf '{ "admin": "demo_admin", "staff": "demo_staff", "partner": "demo_partner" }\n' > "$P/tests/users.json"
  : > "$P/App.mpr"; echo v1 > "$P/mprcontents/unit"; printf '# project\n' > "$P/PROJECT.md"
}
on() { printf '# project\nTest guard: on\n' > "$P/PROJECT.md"; }
J() { out="$(cd "$P" && STUB_LOG="$P/stub.log" node bin/journeys-run.js --no-restore --lanes 1 "$@" 2>&1)"; rc=$?; }
ran() { printf '%s\n' "$out" | grep -q '^journeys-run: [1-9][0-9]* PASS'; }
says() { printf '%s\n' "$out" | grep -q -- "$1"; }
L() { cat "$P/docs/progress/TEST-TIME.tsv" 2>/dev/null; }

echo "== W: a project without the setting is warned, never blocked =="
mkp warn; J T-03; a=$rc; J T-03
[ "$a" = 0 ] && [ "$rc" = 0 ] && ran && says 'test-guard: WARN: already passed on this app and test code: T-03' && says 'WARN: the run names neither' \
  && ok "W1 no 'Test guard' line: a repeat without a row runs, with two warnings" || bad "W1 exit $a/$rc" "$out"

echo "== R: with 'Test guard: on' =="
mkp on; on; J T-03
[ "$rc" = 2 ] && says 'REFUSED: the run names neither' && [ ! -e "$P/stub.log" ] && ok "R1 a run that names no row or module is refused before any sign-in" || bad "R1 exit $rc" "$out"
J --row 1 T-03
[ "$rc" = 0 ] && ran && L | awk -F'\t' '$2=="1" && $3=="journey:T-03" && $4=="PASS"' | grep -q . && ok "R2 a first test with no log runs and is logged PASS" || bad "R2 exit $rc" "$out$(L)"
J --row 2 T-03
[ "$rc" = 2 ] && says 'already passed on this app and test code: T-03' && ok "R3 the same test on the same app is refused" || bad "R3 exit $rc" "$out"
echo v2 > "$P/mprcontents/unit"; J --row 2 T-03
[ "$rc" = 0 ] && ran && ok "R4 after a model change it runs again" || bad "R4 exit $rc" "$out"
J --row 2 --why "seed data changed" T-03
[ "$rc" = 0 ] && ran && says 'overruled (--why)' && L | grep -q 'seed data changed$' && ok "R5 --why overrules and is written down" || bad "R5 exit $rc" "$out$(L)"
J --row 3
[ "$rc" = 2 ] && says 'row 3 asks for the whole set' && ok "R6 a row cannot run the whole set" || bad "R6 exit $rc" "$out"
J --close Shop
[ "$rc" = 0 ] && ran && ok "R7 the module close runs the whole set once, rows' passes included" || bad "R7 exit $rc" "$out"
echo v3 > "$P/mprcontents/unit"; J --close Shop; a=$rc; o1="$out"; J --close Shop T-03
[ "$a" = 2 ] && printf '%s\n' "$o1" | grep -q 'module Shop had its whole run' && [ "$rc" = 0 ] && ran \
  && ok "R8 a second whole run of the module is refused; a named test still runs" || bad "R8 exit $a/$rc" "$o1$out"
printf '2026-01-01T00:00:00.000Z\t9\tjourney:T-90\tPASS\t600\tx\t\n' >> "$P/docs/progress/TEST-TIME.tsv"; J --row 9 T-04
[ "$rc" = 2 ] && says 'row 9 has used 10 minutes of testing' && ok "R9 a row past its 10 minutes is refused" || bad "R9 exit $rc" "$out"
printf 'Test minutes per row: 30\n' >> "$P/PROJECT.md"; J --row 9 T-04
[ "$rc" = 0 ] && ran && ok "R10 'Test minutes per row: 30' raises the limit" || bad "R10 exit $rc" "$out"

echo "== F: red tests, locks, no model =="
mkp red; on; sed 's/return true; });/return !require("fs").existsSync("red"); });/' "$P/tests/journeys.js" > "$P/j" && mv "$P/j" "$P/tests/journeys.js"
: > "$P/red"; J --row 1 T-03; a=$rc; J --row 1 T-03
[ "$a" = 1 ] && [ "$rc" = 1 ] && ! says REFUSED && L | grep -q "journey:T-03$(printf '\t')FAIL" && ok "F1 a red test runs again, and is logged FAIL" || bad "F1 exit $a/$rc" "$out$(L)"
rm "$P/red"; sleep 60 & SPID=$!; echo "$SPID" > "$MXTK_TEST_LOCK"; J --row 1 T-04
[ "$rc" = 2 ] && says 'another test run is going' && [ "$(cat "$MXTK_TEST_LOCK")" = "$SPID" ] && ok "F2 one run at a time: refused while another holds the lock" || bad "F2 exit $rc" "$out"
kill "$SPID"; wait "$SPID" 2>/dev/null; J --row 1 T-04
[ "$rc" = 0 ] && ran && [ ! -e "$MXTK_TEST_LOCK" ] && ok "F3 a dead holder's lock does not block, and the lock is freed after the run" || bad "F3 exit $rc" "$out"
rm -rf "$P/mprcontents" "$P/App.mpr"; J --row 1 T-05; a=$rc; J --row 1 T-05
[ "$a" = 0 ] && [ "$rc" = 0 ] && ran && ok "F4 no model found: nothing counts as already passed" || bad "F4 exit $a/$rc" "$out"

mkp two; on; mkdir -p "$P/app"; mv "$P/App.mpr" "$P/mprcontents" "$P/app/"; J --row 1 T-03; J --row 1 T-03; a=$rc; echo v2 > "$P/app/mprcontents/unit"; J --row 1 T-03
[ "$a" = 2 ] && [ "$rc" = 0 ] && ran && ok "F5 the same with the model under app/" || bad "F5 exit $a/$rc" "$out"

echo "== G: mendix-gate.sh test and check =="
mkdir -p "$WORK/stub"
cat > "$WORK/stub/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX/help.txt" ;;
  "--version "*) cat "$CL_FX/version.txt" ;;
  "app check") cat "$CL_FX/check-pass.txt" ;;
  "app test") shift 2; echo "$*" >> "$CL_WORK/test-calls"; j=""; names=""; while [ $# -gt 0 ]; do case "$1" in --json) j=$2; shift ;; *.mpr) ;; *) names="$names $1" ;; esac; shift; done
    case "$names" in *TEST_F09_Pass*) cp "$CL_FX/test-pass.json" "$j"; exit 0 ;; *) cp "$CL_FX/test-module-fail.json" "$j"; exit 1 ;; esac ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$WORK/stub/mendix-linux"
mkp gate; on
for f in mendix-gate.sh mendix-bin.sh mendix-java.sh model-impact.py; do cp "$TK/project-bin/$f" "$P/bin/"; done
G() { out="$(env -u MENDIX_ENGINE -u MENDIX_METAMODEL MENDIX_BIN="$WORK/stub/mendix-linux" CL_FX="$FX/cli-0.9" CL_WORK="$WORK" sh "$P/bin/mendix-gate.sh" "$@" 2>&1)"; rc=$?; }
calls() { grep -c . "$WORK/test-calls" 2>/dev/null || echo 0; }
G test Shop.TEST_F09_Pass --row 1; a=$rc; n=$(calls); g=$(grep -c . "$P/docs/progress/GATE-LOG.tsv"); G test Shop.TEST_F09_Pass --row 1
[ "$a" = 0 ] && [ "$rc" = 2 ] && says 'already passed' && [ "$(calls)" = "$n" ] && [ "$(grep -c . "$P/docs/progress/GATE-LOG.tsv")" = "$g" ] \
  && ok "G1 a passed testflow is refused (exit 2): no CLI call, no GATE-LOG row" || bad "G1 exit $a/$rc" "$out"
G test Shop --row 1; a=$rc; G test Shop --row 1 --why "asked by the reviewer"; [ "$a" = 1 ] && [ "$rc" = 1 ] && ok "G2 a failed testflow run is run again" || bad "G2 exit $a/$rc" "$out"
! grep -qE -- '--row|--why|asked' "$WORK/test-calls" && L | grep -q 'asked by the reviewer$' && ok "G3 --row/--why stay out of the CLI call; the reason is logged" || bad "G3" "$(cat "$WORK/test-calls")$(L)"
printf '# project\n' > "$P/PROJECT.md"; G test Shop.TEST_F09_Pass
[ "$rc" = 0 ] && says 'test-guard: WARN' && says 'GATE test PASS' && ok "G4 without the setting the same repeat only warns" || bad "G4 exit $rc" "$out"
G check 12
[ "$rc" = 0 ] && says '^row 12 owes: this check gate; a changed page also one LOOK' && says 'journeys-run.js --row 12' && ok "G5 check <row> says what the row owes" || bad "G5 exit $rc" "$out"
printf 'Pipeline mode: high-speed\n' >> "$P/PROJECT.md"; G check 12; a="$out"; G check
printf '%s\n' "$a" | grep -q '^row 12 owes: this check gate only' && ! says ' owes:' && ok "G6 high-speed: the gate only; a check without a row says nothing" || bad "G6" "$a$out"

echo "== S: gate-check 5 and a missing '## Test strategy' =="
mkdir -p "$WORK/s"; printf '# p\n\n**Entry mode:** requirements-driven\n' > "$WORK/s/PROJECT.md"
out="$(bash "$TK/bin/gate-check.sh" "$WORK/s" 5 2>&1)"; a=$?
says 'WARN: no "## Test strategy" in PROJECT.md' && ok "S1 gate-check 5 warns when the section is missing" || bad "S1" "$out"
printf '\n## Test strategy\n| Moment | Unit tests | Journeys |\n' >> "$WORK/s/PROJECT.md"; out="$(bash "$TK/bin/gate-check.sh" "$WORK/s" 5 2>&1)"; rc=$?
! says 'no "## Test strategy"' && [ "$rc" = "$a" ] && ok "S2 silent when it is there; the warning changes no exit code" || bad "S2 exit $a/$rc" "$out"

echo "== P: mendix-postgres-run.sh and a start that has died =="
mkdir -p "$WORK/pg/bin" "$WORK/pg/pkg/bin" "$WORK/pg/pkg/etc/configurations"
cp "$TK/project-bin/mendix-postgres-run.sh" "$WORK/pg/bin/"; echo 'resolve_java25() { :; }' > "$WORK/pg/bin/mendix-java.sh"
printf '#!/bin/sh\necho "boom: no database"\nexit 1\n' > "$WORK/pg/pkg/bin/start"; chmod +x "$WORK/pg/pkg/bin/start"
SECONDS=0; out="$(MX_DB_NAME=x MX_DB_USER=x MX_ADMIN_PASSWORD=Fixture-only-1234 MX_APP_PORT=9 sh "$WORK/pg/bin/mendix-postgres-run.sh" "$WORK/pg/pkg" 2>&1)"; rc=$?
[ "$rc" = 1 ] && [ "$SECONDS" -lt 60 ] && says 'bin/start ended after' && says 'boom: no database' && ok "P1 exit 1 after ${SECONDS} s with the log, not after 180 s" || bad "P1 exit $rc after ${SECONDS} s" "$out"

echo "== D: docs and install list =="
! grep -rq 'affected-tests' "$TK/skills/checkpoints/checkpoint-build.md" "$TK/skills/review-checklists.md" && ok "D1 no reference to the removed affected-tests.sh" || bad "D1 affected-tests still named"
( . "$TK/bin/lib/install-manifest.sh"; case " $MXTK_PROJECT_BIN " in *" test-guard.js "*) exit 0 ;; *) exit 1 ;; esac ) && ok "D2 test-guard.js is installed into projects" || bad "D2 not in MXTK_PROJECT_BIN"
grep -q '^Tests this row owes:' "$TK/templates/helper-brief.md" && ok "D3 the helper brief template carries the test scope" || bad "D3 no test scope line"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" = 0 ]
