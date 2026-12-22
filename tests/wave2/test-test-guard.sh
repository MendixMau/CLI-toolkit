#!/usr/bin/env bash
# Usage: bash tests/wave2/test-test-guard.sh [toolkit-root]
#
# The test guard (project-bin/test-guard.js) through the two commands that run tests: journeys-run.js on the parallel
# journeys fixture and its browser stub, and mendix-gate.sh test on a CLI stand-in replaying fixtures/cli-0.9/.
# No app, no browser. Needs node; ~30 s.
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

log0() { mkdir -p "$P/docs/progress"; printf 'started\trow\ttest\tresult\tseconds\tfingerprint\twhy\n' > "$P/docs/progress/TEST-TIME.tsv"; }

echo "== O: fails open =="
mkp off; J T-03; a=$rc; J T-03
[ "$a$rc" = 00 ] && ran && ! says test-guard && [ ! -e "$P/docs/progress/TEST-TIME.tsv" ] && ok "O1 no 'Test guard: on' line: a repeat runs, no word, no log" || bad "O1 exit $a/$rc" "$out"
mkp nofile; on; rm "$P/bin/test-guard.js"; J T-03; a=$rc; J T-03
[ "$a$rc" = 00 ] && ran && ok "O2 no bin/test-guard.js: tests run" || bad "O2 exit $a/$rc" "$out"
mkp nolog; on; J T-03
[ "$rc" = 0 ] && ran && says 'WARN (no log yet, so not refused): the run names neither' && L | grep -q "journey:T-03$(printf '\t')PASS" && ok "O3 no TEST-TIME.tsv: the run is not refused, and starts the log" || bad "O3 exit $rc" "$out"
mkp broken; on; echo 'throw new Error("x")' > "$P/bin/test-guard.js"; J T-03
[ "$rc" = 0 ] && ran && ok "O4 a guard that breaks stops nothing" || bad "O4 exit $rc" "$out"

echo "== R: with 'Test guard: on' =="
mkp on; on; log0; J T-03
[ "$rc" = 2 ] && says 'REFUSED: the run names neither' && [ ! -e "$P/stub.log" ] && ok "R1 a run that names no row or module is refused before any sign-in" || bad "R1 exit $rc" "$out"
J --row 1 T-03
[ "$rc" = 0 ] && ran && L | awk -F'\t' '$2=="1" && $3=="journey:T-03" && $4=="PASS"' | grep -q . && ok "R2 a first test runs and is logged PASS" || bad "R2 exit $rc" "$out$(L)"
J --row 2 T-03
[ "$rc" = 2 ] && says 'already passed on this app and test code: T-03' && ok "R3 the same test on the same app is refused" || bad "R3 exit $rc" "$out"
echo v2 > "$P/mprcontents/unit"; J --row 2 T-03
[ "$rc" = 0 ] && ran && ok "R4 after a model change it runs again" || bad "R4 exit $rc" "$out"
echo '// x' >> "$P/tests/journeys.js"; J --row 2 T-03
[ "$rc" = 0 ] && ran && ok "R5 after a test code change it runs again" || bad "R5 exit $rc" "$out"
J --row 2 --why "seed data changed" T-03
[ "$rc" = 0 ] && ran && says 'overruled (--why)' && L | grep -q 'seed data changed$' && ok "R6 --why overrules and is written down" || bad "R6 exit $rc" "$out$(L)"
J --row 2 --why; [ "$rc" = 2 ] && says 'why needs a value' && ok "R7 --why without a reason: exit 2" || bad "R7 exit $rc" "$out"
printf '2026-01-01T00:00:00.000Z\t9\tjourney:T-90\tPASS\t600\tx\t\n' >> "$P/docs/progress/TEST-TIME.tsv"; J --row 9 T-04
[ "$rc" = 2 ] && says 'row 9 has used 10 minutes of testing' && ok "R8 a row past its 10 minutes is refused" || bad "R8 exit $rc" "$out"
printf 'Test minutes per row: 30\n' >> "$P/PROJECT.md"; J --row 9 T-04
[ "$rc" = 0 ] && ran && ok "R9 'Test minutes per row: 30' raises the limit" || bad "R9 exit $rc" "$out"

echo "== M: the module close (journeys-run.js --module) =="
mkp close; on; log0
printf '| Id | Module | Kind | Run |\n|---|---|---|---|\n| T-03 | Shop | journey | |\n| P-01 | Shop | restart | `test -e fixed` |\n| P-02 | Shop | nested | `node bin/journeys-run.js --no-restore T-04` |\n' > "$P/docs/progress/TEST-PLAN.md"
J --row 1 T-03; J --module Shop
[ "$rc" = 1 ] && says '^module-close Shop: 3 of 3 planned proofs ran.*2 PASS, 1 FAIL' && ! says REFUSED && ok "M1 the full run repeats a row's pass; a Run command that runs tests is not refused under it" || bad "M1 exit $rc" "$out"
[ "$(L | awk -F'\t' '$2=="close:shop"{print $3 $4}' | tr '\n' ' ')" = 'journey:T-03PASS journey:P-01FAIL journey:P-02PASS ' ] && ok "M2 one log line per planned proof, with its own verdict" || bad "M2" "$(L)"
J --module shop
[ "$rc" = 2 ] && says 'module shop had its full run on this app and test code' && ok "M3 a second full run on the same app and test code is refused" || bad "M3 exit $rc" "$out"
: > "$P/fixed"; J P-01; a=$rc; J P-01
[ "$a" = 0 ] && [ "$rc" = 2 ] && says 'already passed on this app and test code: P-01' && ok "M4 the red proof re-runs by its id with no --row, once" || bad "M4 exit $a/$rc" "$out"
echo v2 > "$P/mprcontents/unit"; J --module Shop
[ "$rc" = 0 ] && says '3 PASS, 0 FAIL' && ok "M5 after a model change the full run is allowed again" || bad "M5 exit $rc" "$out"
n="$(L | grep -c .)"; J --module Shop --plan; [ "$rc" = 0 ] && [ "$(L | grep -c .)" = "$n" ] && ok "M6 --plan asks nothing and logs nothing" || bad "M6 exit $rc" "$out"

echo v3 > "$P/mprcontents/unit"; J --module Shop --budget 0; a=$rc; o1="$out"; J --module Shop
[ "$a" = 2 ] && printf '%s\n' "$o1" | grep -q '^journeys-run: P-01 (restart)' && [ "$rc" = 0 ] && ! says REFUSED && says '3 PASS, 0 FAIL' && ok "M7 journeys that cannot start, with a Run proof that passes: the same --module is allowed again" || bad "M7 exit $a/$rc" "$o1
$out"
printf '{ "admin": "other" }\n' > "$P/tests/users.json"; J --module Shop
[ "$rc" != 2 ] && ! says REFUSED && ok "M8 a changed tests/users.json counts as a change" || bad "M8 exit $rc" "$out"

echo "== F: red tests, locks, no model =="
mkp red; on; log0; sed 's/return true; });/return !require("fs").existsSync("red"); });/' "$P/tests/journeys.js" > "$P/j" && mv "$P/j" "$P/tests/journeys.js"
: > "$P/red"; J --row 1 T-03; a=$rc; J --row 1 T-03
[ "$a" = 1 ] && [ "$rc" = 1 ] && ! says REFUSED && L | grep -q "journey:T-03$(printf '\t')FAIL" && ok "F1 a red test runs again, and is logged FAIL" || bad "F1 exit $a/$rc" "$out$(L)"
rm "$P/red"; sleep 60 & SPID=$!; echo "$SPID" > "$MXTK_TEST_LOCK"; J --row 1 T-04
[ "$rc" = 2 ] && says 'another test run is going' && [ "$(cat "$MXTK_TEST_LOCK")" = "$SPID" ] && ok "F2 one run at a time: refused while another holds the lock" || bad "F2 exit $rc" "$out"
kill "$SPID"; wait "$SPID" 2>/dev/null; J --row 1 T-04
[ "$rc" = 0 ] && ran && [ ! -e "$MXTK_TEST_LOCK" ] && ok "F3 a dead holder's lock does not block, and the lock is freed after the run" || bad "F3 exit $rc" "$out"
rm -rf "$P/mprcontents" "$P/App.mpr"; J T-05; a=$rc; J T-05
[ "$a" = 0 ] && [ "$rc" = 0 ] && ran && ok "F4 no model found: the run is not guarded" || bad "F4 exit $a/$rc" "$out"

mkp two; on; mkdir -p "$P/app"; mv "$P/App.mpr" "$P/mprcontents" "$P/app/"; J --row 1 T-03; J --row 1 T-03; a=$rc; echo v2 > "$P/app/mprcontents/unit"; J --row 1 T-03
[ "$a" = 2 ] && [ "$rc" = 0 ] && ran && ok "F5 the same with the model under app/" || bad "F5 exit $a/$rc" "$out"

echo "== G: mendix-gate.sh test =="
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
mkp gate; on; log0
for f in mendix-gate.sh mendix-bin.sh mendix-java.sh; do cp "$TK/project-bin/$f" "$P/bin/"; done
G() { out="$(env -u MENDIX_ENGINE -u MENDIX_METAMODEL MENDIX_BIN="$WORK/stub/mendix-linux" CL_FX="$FX/cli-0.9" CL_WORK="$WORK" sh "$P/bin/mendix-gate.sh" "$@" 2>&1)"; rc=$?; }
calls() { grep -c . "$WORK/test-calls" 2>/dev/null || echo 0; }
G test Shop.TEST_F09_Pass --row 1; a=$rc; n=$(calls); g=$(grep -c . "$P/docs/progress/GATE-LOG.tsv"); G test Shop.TEST_F09_Pass --row 1
[ "$a" = 0 ] && [ "$rc" = 2 ] && says 'already passed' && [ "$(calls)" = "$n" ] && [ "$(grep -c . "$P/docs/progress/GATE-LOG.tsv")" = "$g" ] \
  && ok "G1 a passed testflow is refused (exit 2): no CLI call, no GATE-LOG row" || bad "G1 exit $a/$rc" "$out"
G test Shop --row 1; a=$rc; G test Shop --row 1 --why "asked by the reviewer"; [ "$a" = 1 ] && [ "$rc" = 1 ] && ok "G2 a failed testflow run is run again" || bad "G2 exit $a/$rc" "$out"
! grep -qE -- '--row|--why|asked' "$WORK/test-calls" && L | grep -q 'asked by the reviewer$' && ok "G3 --row/--why stay out of the CLI call; the reason is logged" || bad "G3" "$(cat "$WORK/test-calls")$(L)"
G test Shop --module Shop; a=$rc; n=$(calls); G test Shop.TEST_F09_Pass
[ "$a" = 1 ] && [ "$rc" = 2 ] && [ "$(calls)" = "$n" ] && says 'REFUSED' && ok "G4 --module names a run too; a run that names nothing is refused" || bad "G4 exit $a/$rc" "$out"
printf '# project\n' > "$P/PROJECT.md"; n="$(L | grep -c .)"; G test Shop.TEST_F09_Pass
[ "$rc" = 0 ] && ! says test-guard && says 'GATE test PASS' && [ "$(L | grep -c .)" = "$n" ] && ok "G5 without the setting the same repeat runs as before" || bad "G5 exit $rc" "$out"
on; mkdir -p "$WORK/nonode"; for d in /usr/bin /bin; do for t in "$d"/*; do case "${t##*/}" in node|nodejs) ;; *) ln -s "$t" "$WORK/nonode/" 2>/dev/null ;; esac; done; done
p0="$PATH"; PATH="$WORK/nonode"; G test Shop.TEST_F09_Pass; command -v node >/dev/null 2>&1 && nn=1 || nn=0; PATH="$p0"
[ "$nn" = 0 ] && [ "$rc" = 0 ] && says 'test-guard: NOT RUN' && says 'GATE test PASS' && ok "G6 no node: the testflows run, and it says so" || bad "G6 exit $rc, node found $nn" "$out"

n=$(calls); G test Shop.TEST_F09_Pass --row; [ "$rc" = 2 ] && says '--row needs a value' && [ "$(calls)" = "$n" ] && ok "G7 --row without a value: exit 2, nothing runs" || bad "G7 exit $rc" "$out"

echo "== D: install list =="
( . "$TK/bin/lib/install-manifest.sh"; case " $MXTK_PROJECT_BIN " in *" test-guard.js "*) exit 0 ;; *) exit 1 ;; esac ) && ok "D1 test-guard.js is installed into projects" || bad "D1 not in MXTK_PROJECT_BIN"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" = 0 ]
