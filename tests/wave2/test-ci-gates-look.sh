#!/usr/bin/env bash
# Usage: bash tests/wave2/test-ci-gates-look.sh bin/ci-gates.sh
#
# bin/ci-gates.sh check (c), a READY in docs/progress/ready.log: with no committed look-summary.tsv it is held to the ui-review
# reports, by gate-check's own Stage 5 look check, for the module it claims; a committed look-summary.tsv still decides alone.
# Input: page scripts are fixtures/scm-pages (captured forms); the summary is written by the real project-bin/look-ledger.sh;
# the ready.log row has the columns the cut bin/ready.sh wrote (time, verdict, scope, evidence, count).
set -uo pipefail
SUT="${1:?usage: test-ci-gates-look.sh /path/to/bin/ci-gates.sh}"; BIN="$(cd "$(dirname "$SUT")" && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/scm-pages"; LL="$BIN/../project-bin/look-ledger.sh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/ci look.XXXXXX")" || exit 2; trap 'rm -rf "${WORK:?}"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1; unset GITHUB_ACTIONS MXTK_LOOK_MODULE MXTK_CI_STRICT_LOOK 2>/dev/null
PASS=0; FAIL=0
has() { case "$L" in *"$2"*) PASS=$((PASS+1)); echo "  ok   $1" ;; *) FAIL=$((FAIL+1)); echo "  FAIL $1: wanted \"$2\""; echo "       got: $L" ;; esac; }
mk() {  # mk <name> <dir of the .mpr>: Orders (2 pages) and Shop (2 pages) built, READY claimed for <scope>...
  P="$WORK/$1"; mkdir -p "$P/$2" "$P/scripts" "$P/docs/progress" "$P/design/ui-reviews"; : > "$P/$2/App.mpr"
  printf '# R\n\nEntry mode: requirements-driven\nWaived stage P: fixture\n' > "$P/PROJECT.md"
  cp "$FX/08-folder-variable.scm" "$FX/20-page-sexpr.scm" "$P/scripts/"; head -c 20000 /dev/zero | tr '\0' 'x' > "$P/design/ui-reviews/s.png"
}
ready() { printf '2026-11-20T10:00:00Z\tREADY\t%s\tdocs/progress/ready-2026-11-20-x.md\t9 of 9\n' "$1" >> "$P/docs/progress/ready.log"; }
rep() { local m="$1" f="$P/design/ui-reviews/ui-review-2026-12-20-$1.html" p; shift
  { printf '<p>%s: %s of %s pages</p>\n<pre>\n' "$m" $# $#; for p in "$@"; do printf 'PROOF-OF-LOOK: %s = s.png\n' "$p"; done; echo '</pre>'; } > "$f"; }
run() { L="$(bash "$BIN/ci-gates.sh" "$P" 2>&1 </dev/null | grep -E '^(PASS|FAIL|WARN) +look ')"; }

for A in . app; do
  echo "== no summary, .mpr in $A =="
  mk "r $A" "$A"; run; has "nothing claimed: PASS as before" "PASS  look"
  ready "module Orders"; run; has "READY, no report: FAIL" "FAIL  look"; has "with the pages" "2 of 2 built page(s)"
  rep Orders Orders.Line_Edit Orders.Order_Edit; run; has "READY for Orders, its report covers it, Shop does not matter: PASS" "PASS  look   READY (module Orders: 2 built page(s)) covered by ui-review reports"
  ready "app"; run; has "READY for the app: Shop has no report, FAIL" "FAIL  look"; has "naming it" "Shop.TicketOverview"
  rep Shop Shop.TicketOverview Shop.TicketQueue; run; has "both reviewed: PASS" "PASS  look"
done
rm "$P/design/ui-reviews/s.png"; run; has "the cited screenshot is not committed: FAIL" "FAIL  look"
mk nopages .; rm "$P"/scripts/*.scm; ready "app"; run; has "no built page can be read: FAIL, never a pass by absence" "no built page could be read"

echo "== a committed look-summary.tsv (older project) decides, whatever the reports say =="
mk old .; ready "module Orders"; D="$P/.claude/loop/look"; mkdir -p "$D"
printf '1700000000\t2023-11-14T22:13:20Z\tOrders.Order_Edit\t08.mdl\n' > "$D/owed.tsv"
PROJECT_ROOT="$P" bash "$LL" summary --write >/dev/null 2>&1; mv "$D/owed.tsv" "$WORK/owed.tsv"
rep Orders Orders.Line_Edit Orders.Order_Edit; run; has "it shows an unseen page: FAIL" "FAIL  look   look: 0 of 1 pages seen"
cp "$WORK/owed.tsv" "$D/owed.tsv"; cp "$P/design/ui-reviews/s.png" "$P/order-edit.png"
printf '{"tool_input":{"file_path":"%s/order-edit.png"}}' "$P" | PROJECT_ROOT="$P" bash "$LL" seen; PROJECT_ROOT="$P" bash "$LL" summary --write >/dev/null 2>&1
rm "$D/owed.tsv" "$P"/design/ui-reviews/*.html; run; has "all seen, no report: PASS" "PASS  look   look: 1 of 1 pages seen"

echo "ci-gates-look: $PASS passed, $FAIL failed"; [ "$FAIL" = 0 ]
