#!/usr/bin/env bash
# test-test-report.sh: project-bin/test-report.js, the page Stage 6 asks for.
# Input: tests/wave2/fixtures/test-report (captured; CAPTURE.md). The expected counts are not ours: the run that wrote
# the results ended on its own line, planned 39, ran 38, not run T-19.
#
# Usage: bash tests/wave2/test-test-report.sh
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FX="$ROOT/tests/wave2/fixtures/test-report"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/test-report.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok() { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
is() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (wanted '$3', got '$2')"; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no '$3')" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1 (found '$3')" ;; *) ok "$1" ;; esac; }
mk() { # mk <name> <results dir under the project> <mpr path>
  P="$WORK/$1"; mkdir -p "$P/bin" "$P/$2" "$P/docs/progress" "$P/$(dirname "$3")"; : > "$P/$3"
  cp "$ROOT"/project-bin/test-report.js "$ROOT"/project-bin/journeys-run.js "$P/bin/"
  cp "$FX/TEST-PLAN.md" "$P/docs/progress/"; cp "$FX/results.jsonl" "$P/$2/"
}
run() { OUT="$(cd / && node "$P/bin/test-report.js" "$@" 2>&1)"; RC=$?; }

echo "== the counts are the run's own =="
mk two-tree tests app/Shop.mpr; run
is "exit 0" "$RC" 0
has "39 planned, 1 did not run, 3 failed, 35 passed" "$OUT" "reports/test-report.html: 39 planned: 1 did not run, 3 failed, 35 passed"
H="$(cat "$P/reports/test-report.html")"
has "the lead line says what did not run first" "$H" '<p class="lead hole">1 of 39 planned tests did not run. 3 failed, 35 passed.</p>'
has "the app's name, from app/*.mpr" "$H" "<h1>Test report: Shop</h1>"
B="${H%%<h2>By kind*}"
has "T-19 is under Did not run, with what it waited for" "${B%%<h2>Failed*}" "<h3>T-19 "
for id in T-18 T-24 T-32; do has "$id is under Failed" "${B#*<h2>Failed}" "<h3>$id "; done
printf '%s' "$H" | grep -Eqi '[0-9]+ ?% *(of|pass)|pass rate' && bad "no pass rate" || ok "no pass rate"
cp "$P/docs/progress/TEST-PLAN.md" "$WORK/plan"; printf '\n| Id | Module | Kind |\n|---|---|---|\n| T-99 | FoodSafety | restart |\n' >> "$P/docs/progress/TEST-PLAN.md"; run
has "a planned test nobody ran moves the first number" "$OUT" "40 planned: 2 did not run"
cp "$WORK/plan" "$P/docs/progress/TEST-PLAN.md"
mk one-tree app/tests Shop.mpr; run; has "results under app/tests, .mpr in the root" "$OUT" "39 planned: 1 did not run, 3 failed, 35 passed"

echo "== the newest run of a test counts =="
printf '%s\n' '{"t":"2026-12-27T09:00:00.000Z","run":"2026-12-27T08:59:00.000Z","id":"T-18","status":"PASS","scenario":"chain","step":"again"}' >> "$P/app/tests/results.jsonl"; run
has "T-18 repaired and run again" "$OUT" "1 did not run, 2 failed, 36 passed"
printf '%s\n' '{"t":"2026-12-27T09:10:00.000Z","run":"2026-12-27T09:09:00.000Z","id":"T-01","status":"FAIL","scenario":"harness","step":"crash"}' >> "$P/app/tests/results.jsonl"; run
has "a test that only crashed did not run" "$OUT" "2 did not run, 2 failed, 35 passed"
has "separate runs are said" "$(cat "$P/reports/test-report.html")" "separate runs"

echo "== the tests the gate counts =="
mk gate tests app/Shop.mpr; T="$P/docs/progress/TEST-PLAN.md"
printf '\n| Id | Test |\n|---|---|\n| T-91 | restore a backup |\n| R-2 | a requirement, no test |\n' >> "$T"; run
has "a T- id in a table without a Module column is owed" "$OUT" "40 planned: 2 did not run"
has "and is on the page" "$(cat "$P/reports/test-report.html")" "<h3>T-91 "; hasnt "another id there is not a test" "$(cat "$P/reports/test-report.html")" "<h3>R-2 "
printf '%s\n' '{"t":"2026-12-27T00:20:00.000Z","run":"r9","id":"T-91","status":"FAIL","scenario":"backup","step":"restore"}' >> "$P/tests/results.jsonl"; run
has "its FAIL counts" "$OUT" "40 planned: 1 did not run, 4 failed, 35 passed"; hasnt "and is not called unplanned" "$(cat "$P/reports/test-report.html")" "without a row in the plan"
has "two runs: the first line says so" "$(cat "$P/reports/test-report.html")" "4 failed, 35 passed, put together from 2 separate runs.</p>"
sed -i.bak 's/^| T-19 |/| T-19 | N\/A no second warehouse in this release |/' "$T"; printf '\n| Id | Module | Kind | Status |\n|---|---|---|---|\n| T-92 | FoodSafety | race | N/A one user only |\n' >> "$T"; run
has "rows marked N/A are left out and counted apart" "$OUT" "39 planned: 0 did not run, 4 failed, 35 passed, from 2 separate runs; 2 more marked N/A"
has "the page says which" "$(cat "$P/reports/test-report.html")" "2 planned tests marked N/A in the plan, with a reason, and not counted here: T-19, T-92."
mkdir -p "$P/architecture"; mv "$T" "$P/architecture/test-plan.md"; run; has "a plan at an older path" "$OUT" "39 planned"
printf '%s\n' '{"t":"<script>9","run":"z","id":"T-01","status":"PASS","scenario":"s","step":"x"}' >> "$P/tests/results.jsonl"; run
hasnt "a time from a result becomes no markup" "$(cat "$P/reports/test-report.html")" "<script>"

echo "== the older pair of report files keeps its Stage 6 verdict =="
G="$WORK/old"; mkdir -p "$G/docs/verification" "$G/design/ui-reviews"
printf '# R\n\nEntry mode: requirements-driven\n' > "$G/PROJECT.md"; echo x > "$G/design/ui-reviews/ui-review-2026-11-20.html"
gate() { OUT="$(MXTK_NO_FETCH=1 bash "$ROOT/bin/gate-check.sh" --no-html "$G" 2>&1)"; RC=$?; OUT="$(printf '%s\n' "$OUT" | grep "^Stage 6 (Test)")"; }
gate; has "no report at all: pending, with the new command" "$OUT" "PENDING"; has "named" "$OUT" "node bin/test-report.js"
echo '{}' > "$G/docs/report.json"; echo x > "$G/docs/verification/report.html"; gate
is "the pair: exit 0" "$RC" 0; has "PASS, in the words of before" "$OUT" "Stage 6 (Test): PASS · Surface present — test surface (test-report.html) + module-review report both present"; has "with a note" "$OUT" "older test report format, still accepted"
rm "$G/docs/report.json"; gate; has "half a pair is none" "$OUT" "no test surface yet"
echo '{}' > "$G/docs/report.json"; echo x > "$G/test-report.html"; gate; hasnt "with the new page there is no note" "$OUT" "older test report"

echo "== a failed step: reason and picture =="
mk shots tests app/Shop.mpr
printf '%s\n' '{"t":"2026-12-27T09:00:00.000Z","run":"r9","id":"T-18","status":"FAIL","scenario":"chain","step":"a <b> step"}' >> "$P/tests/results.jsonl"
printf '%s\n' '{"t":"2026-12-27T09:00:00.000Z","row":"T-18","scenario":"chain","step":"a <b> step","result":"FAIL","defect":"<script>x</script> no row","evidence":"docs/a b#1.png"}' > "$P/tests/results-steps.jsonl"
: > "$P/docs/a b#1.png"; run; H="$(cat "$P/reports/test-report.html")"
has "the reason, escaped" "$H" "&lt;script&gt;x&lt;/script&gt; no row"
hasnt "nothing from a result becomes markup" "$H" "<script>"
has "the picture, by a path that works from reports/" "$H" 'src="../docs/a%20b%231.png"'
printf '%s\n' '{"t":"2026-12-27T09:00:00.000Z","row":"T-18","scenario":"chain","step":"a <b> step","result":"FAIL","defect":"d","evidence":"../../secret.png"}' > "$P/tests/results-steps.jsonl"; run
hasnt "a path outside the project is left out" "$(cat "$P/reports/test-report.html")" "secret.png"

echo "== what it refuses =="
echo "<h1>mine</h1>" > "$P/reports/test-report.html"; run
is "a page it did not write: exit 2" "$RC" 2; is "and left alone" "$(cat "$P/reports/test-report.html")" "<h1>mine</h1>"
run --force; is "--force replaces it" "$RC" 0
rm -rf "$P/reports"; : > "$P/tests/results.jsonl"; run
is "no result: exit 2" "$RC" 2; has "it says what to run" "$OUT" "journeys-run.js --module all"
[ -e "$P/reports/test-report.html" ] && bad "no page without a result" || ok "no page without a result"
rm "$P/docs/progress/TEST-PLAN.md"; run; is "no plan: exit 2" "$RC" 2

echo "== the module-close run writes it and keeps its own exit code =="
mk hook tests app/Shop.mpr; cp "$ROOT/project-bin/journeys-lib.js" "$P/tests/lib.js"; rm "$P/tests/results.jsonl"
printf '| Id | Module | Kind | Run |\n|---|---|---|---|\n| T-01 | A | health | true |\n| T-02 | A | restart | exit 3 |\n' > "$P/docs/progress/TEST-PLAN.md"
OUT="$(cd "$P" && node bin/journeys-run.js --module A 2>&1)"; is "exit 1: one proof did not run" "$?" 1
has "the page, from the hook" "$OUT" "test-report: reports/test-report.html: 2 planned: 1 did not run, 0 failed, 1 passed"
rm "$P/bin/test-report.js"
OUT="$(cd "$P" && node bin/journeys-run.js --module A 2>&1)"; is "without test-report.js: the same exit code" "$?" 1
has "and it says so" "$OUT" "no test report written"

echo "== the gate names the command =="
grep -q "no test surface yet.*node bin/test-report.js" "$ROOT/bin/gate-check.sh" && ok "gate message" || bad "gate message"
. "$ROOT/bin/lib/install-manifest.sh"; case " $MXTK_PROJECT_BIN " in *" test-report.js "*) ok "installed into projects" ;; *) bad "installed into projects" ;; esac

echo "test-report: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]
