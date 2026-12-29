#!/usr/bin/env bash
# Usage: bash tests/wave2/test-risk-delete-buttons.sh [toolkit-root]
# The delete-buttons half (UX001) of `mendix-gate.sh risk-checks`, against captured CLI output (fixtures/risk-checks/CAPTURE.md):
# every seeded fault (F_...) is in the list and no right form (OK_...) is, LOOK AT is not a finding, and a run that stops in the
# pages keeps the roles and is BLIND on the buttons. Offline, ~2 s. The .scm itself needs the CLI.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
. "$FX/risk-checks/common.sh"
new_project app; out="$(G ok "$P" risk-checks)"; rc=$?
faults=$(grep -oE "'F_[a-z]+" "$FX/risk-checks/sample.scm" | tr -d "'" | sort -u); rights=$(grep -oE "'OK_[a-z_]+" "$FX/risk-checks/sample.scm" | tr -d "'" | sort -u)
nf=$(grep -c . <<<"$faults"); nr=$(grep -c . <<<"$rights"); miss=""; false=""
for x in $faults; do grep -qE "^  NO QUESTION [^ ]*\.$x: " <<<"$out" || miss="$miss $x"; done
for x in $rights; do ! grep -qE "^  NO QUESTION [^ ]*\.$x: " <<<"$out" || false="$false $x"; done
[ $rc = 0 ] && [ "$nf" = 20 ] && [ -z "$miss" ] && ok "D1 all $nf seeded faults found, exit 0" || bad "D1 of $nf, missing:$miss (rc $rc)" "$out"
[ "$nr" = 14 ] && [ -z "$false" ] && [ "$(grep -c '^  NO QUESTION ' <<<"$out")" = "$nf" ] && ok "D2 none of the $nr right forms in the list, and nothing else" || bad "D2 of $nr, false:$false" "$out"
w() { if grep -qE -- "$2" <<<"$out"; then ok "$1"; else bad "$1" "$out"; fi; }
w "D3 the counts: button, nanoflow, page"               '^delete buttons: COMPUTED 20 of 30 .*: 1 ask on the button, 3 in the nanoflow, 6 by the page itself \(a guess\); flows that delete as part of something else, with no question: 2$'
w "D4 a Save that replaces lines and an import of a file are LOOK AT"            '^  LOOK AT flows that delete as part of something else.*ACT_Import \(MyFirstModule.ImportFile\), .*ACT_Parcel_Save \(MyFirstModule.ParcelLine\)$'
w "D4 a final name without a question is LOOK AT"       '^  LOOK AT flows whose name says final.*ACT_Parcel_Approve$'
w "D5 asked by the page itself is said to be a guess"   '^  asked by the page itself, a guess: .*OK_page: '
w "D6 what is not seen is always printed"               '^not seen: .*a delete in Java, a service, a workflow or an entity event handler; menu items'
out="$(G late "$P" risk-checks)"; rc=$?
[ $rc = 2 ] && grep -q '^outside roles: COMPUTED 2 of 3 ' "$f" && grep -q '^delete buttons: BLIND .*exit 64' "$f" && [ "$(grep -c '^  OUTSIDE WRITE ' "$f")" = 5 ] && ok "D7 stopped in the pages: the roles stay, the buttons are BLIND, exit 2" || bad "D7 (rc $rc)" "$out"
out="$(G early "$P" risk-checks)"; rc=$?; [ $rc = 2 ] && grep -q '^delete buttons: BLIND ' "$f" && ok "D8 stopped at once: BLIND" || bad "D8 (rc $rc)" "$out"
out="$(G ok "$P" lint Orders)"; rc=$?; [ $rc = 0 ] && [ "$(grep -c '^risk-checks:   NO QUESTION ' <<<"$out")" = 20 ] && grep -q '^risk-checks: delete buttons: .*with no question: 2$' <<<"$out" && ! grep -q 'risk-checks:   LOOK AT' <<<"$out" && ok "D9 lint shows the findings and the number of LOOK AT flows" || bad "D9 (rc $rc)" "$out"
w "D10 lint names the pages that ask by themselves, as a guess, five and a count" '^risk-checks:   by the page itself \(a guess, look at these\): (MyFirstModule\.Parcel_[A-Za-z]+(, )?){5} and 1 more$'
w "D10 and its count says so too"                      '^risk-checks: delete buttons: .* 6 by the page itself \(a guess\);'
out="$(G ok "$P" risk-checks)"; w "D11 a wrong guess is listed as a guess" '^  asked by the page itself, a guess: .*GUESS_call: '
# The capture is of one build; two builds of the sample gave the same bytes on 2026-12-29, and other orders before that.
places() { sed -nE "s/^  $1 ([^ ]+): .*/\\1/p" <<<"$out"; }
for k in "NO QUESTION" "asked by the page itself, a guess:"; do l="$(places "$k")"
  [ "$(grep -c . <<<"$l")" -gt 5 ] && [ "$l" = "$(LC_ALL=C sort <<<"$l")" ] && ok "D12 '$k' in order of place, so the five named are the same each run" || bad "D12 '$k' not in order" "$l"; done
echo "SCORE: $PASS/$((PASS+FAIL))"; [ "$FAIL" = 0 ]
