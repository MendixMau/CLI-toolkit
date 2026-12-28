#!/usr/bin/env bash
# test-report-disposition.sh: project-bin/report-disposition-check.sh warns for a review report no register row names (#923),
# and the warning never changes the verdict. Input: fixtures/report-disposition (CAPTURE.md).
#
# Usage: bash tests/wave2/test-report-disposition.sh
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FX="$ROOT/tests/wave2/fixtures/report-disposition"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/disposition.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok() { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
P="$WORK/p"; R="$P/docs/improvement-register.md"
mkdir -p "$P/docs" "$P/design/ui-reviews"; cp "$FX/reviews/"*.html "$P/design/ui-reviews/"; cp "$FX/improvement-register.md" "$R"
run() { OUT="$(bash "$ROOT/project-bin/report-disposition-check.sh" "$P" 2>&1)"; RC=$?; }
says() { case "$OUT" in *"$2"*) ok "$1" ;; *) bad "$1 (no '$2')" ;; esac; }
quiet() { case "$OUT" in *WARN*) bad "$1" ;; *) ok "$1" ;; esac; }
exits() { [ "$RC" -eq "$2" ] && ok "$1" || bad "$1 (exit $RC)"; }

run; says "the report nobody named is named" "WARN — 1 of 3 review report(s)"
says "by its file" "un-filed: ui-review-FoodSafety-fast-2026-12-27.html"
exits "a pass of the same day still reads CLEAN: a warning, not a verdict" 0

row() { printf '| %s | %s | %s | layout | P3 | Contact_Home: Sign out ends 8px from the edge | open |\n' "${2:-2026-12-27}" "${3:-FoodSafety}" "$1" >> "$R"; }
warns() { cp "$FX/improvement-register.md" "$R"; row "$2" "${3:-}" "${4:-}"; run; case "$OUT" in *"$5"*) [ "$6" = yes ] && ok "$1" || bad "$1 (warned)" ;; *) [ "$6" = no ] && ok "$1" || bad "$1 (no warning)" ;; esac; }
row 'ui-review-FoodSafety-fast-2026-12-27'; run; quiet "named by its file name: no warning"; exits "and CLEAN" 0

cp "$FX/improvement-register.md" "$R"; row 'ui-review-FoodSafety-fast-2026-12-27-b'; run
says "another report's name is not this one" "WARN — 1 of 3"

echo "== vague and later names =="
UR="ui-review-FoodSafety-fast-2026-12-27.html"
warns "its words on its own day name it" "UI review FoodSafety fast" "" "" "$UR" no
warns "the same words a day later do not" "ui review FoodSafety fast" 2026-12-28 "" "$UR" yes
cp "$P/design/ui-reviews/$UR" "$P/design/ui-reviews/ui-review-2026-12-27.html"
warns "'ui review of FoodSafety' names no file" "ui review of FoodSafety" "" "" "ui-review-2026-12-27.html" yes
warns "the hint text of before is accepted" "module-review stage 4" "" "" "un-filed" no
warns "for that module only" "module-review stage 4" "" Rooms "$UR" yes
rm "$P/design/ui-reviews/ui-review-2026-12-27.html"
grep -v 'final look 2' "$FX/improvement-register.md" > "$WORK/reg"; cp "$WORK/reg" "$R"; row 'final look 2' 2026-12-30; run
says "'final look 2' three days later is another look" "final-look-2026-12-27.html"

echo "== the older docs/report.json is still read =="
cp "$FX/improvement-register.md" "$R"; printf '{"run":{"finishedAt":"2027-01-05T10:00:00Z"},"nextSteps":[{"what":"x"}]}\n' > "$P/docs/report.json"; touch "$P/docs/report.json"; run
says "as the source" "ground truth            docs/report.json (structured)"; exits "a remediation nobody filed is a FINDING" 1; says "and the warning is there too" "WARN — 1 of 3"
rm "$P/docs/report.json"

grep -v '2026-12-27' "$FX/improvement-register.md" > "$R"; run
says "no row of that day: all reports of the day are named" "WARN — 2 of 3"; exits "and the verdict is the FINDING it was" 1

rm "$R"; run; exits "no register: a FINDING, never clean" 1
echo "$PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]
