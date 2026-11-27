#!/usr/bin/env bash
# Usage: bash tests/wave2/test-sync-upgrade-notes.sh [path-to-bin/sync-project.sh]
#
# The two Mendix CLI upgrade notes bin/sync-project.sh prints (independent review of r7, 2026-11-27):
#   L1 count-less LINT-ACCEPTED.tsv lines, project gate reads counts, newest LINT-LOG row PASS, baseline older: silent
#      (the note repeated on every sync, also for keys with exactly one finding: it changes no verdict there)
#   L2 the same with the newest LINT-LOG row FAIL: the note
#   L3 the same with a project gate that predates counts (field build2's copy): the note
#   L4 the same with LINT-ACCEPTED.tsv changed after the last run: the note
#   K1 a hand-written look report dated before the WHAT-I-SAW cells (build1's shape): the look upgrade note, naming it
#   K2 a report dated 2026-11-27 or carrying a data-saw cell: no look note
# The LINT-ACCEPTED.tsv lines are field build3's count-less shape (code, location, reason). Every run is --dry-run.
set -uo pipefail
SUT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/sync-project.sh}"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0"; exit 0; }
TK="$(cd "$(dirname "$SUT")/.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/sync-notes.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT

P="$WORK/p"; mkdir -p "$P/bin" "$P/docs/progress" "$P/design/ui-reviews"
cp "$TK/project-bin/mendix-gate.sh" "$P/bin/mendix-gate.sh"
printf 'code\tlocation\treason\nCW7654\tProject\ttool version notice\nCW7665\tProjectSettings//Settings$WorkflowsProjectSettingsPart\tblank template part\n' > "$P/docs/progress/LINT-ACCEPTED.tsv"
touch -t 202611271900 "$P/docs/progress/LINT-ACCEPTED.tsv"
llog() { printf 'time\trow\tresult\tin_scope\taccepted\tnew\tnotes\tnot_reviewed\town_modules\n2026-11-27 19:02:08\tfinal\tFAIL\t6\t3\t3\t19\t25\tOrders\n2026-11-27 19:02:22\tfinal\t%s\t6\t6\t0\t19\t25\tOrders\n' "$1" > "$P/docs/progress/LINT-LOG.tsv"
        touch -t 202611271902 "$P/docs/progress/LINT-LOG.tsv"; }
notes() { bash "$SUT" "$P" --dry-run 2>&1 | grep 'Upgrade note'; }

llog PASS; o="$(notes)"
! grep -q 'LINT-ACCEPTED.tsv has line(s) with no count' <<<"$o" && ok "L1 counts read, last lint PASS, baseline older: no lint note" || bad "L1" "$o"
llog FAIL; o="$(notes)"
grep -q 'LINT-ACCEPTED.tsv has line(s) with no count' <<<"$o" && ok "L2 last lint FAIL: the lint note" || bad "L2" "$o"
llog PASS; sed -i.bak 's/f\[3\] ~ \/\^\[0-9\]+\$\//f[3] ~ \/^OLD$\//' "$P/bin/mendix-gate.sh"; o="$(notes)"
grep -q 'LINT-ACCEPTED.tsv has line(s) with no count' <<<"$o" && ok "L3 a project gate that predates counts: the lint note" || bad "L3" "$o"
mv "$P/bin/mendix-gate.sh.bak" "$P/bin/mendix-gate.sh"; touch -t 202611272000 "$P/docs/progress/LINT-ACCEPTED.tsv"; o="$(notes)"
grep -q 'LINT-ACCEPTED.tsv has line(s) with no count' <<<"$o" && ok "L4 baseline changed after the last lint run: the lint note" || bad "L4" "$o"

R="$P/design/ui-reviews/ui-review-Requisitions-2026-11-26.html"
printf '<html><p>VALID AT: 4b80000</p><p>4 of 4 pages</p><p>PROOF-OF-LOOK: Requisitions.Home = shots/h.png</p></html>\n' > "$R"
o="$(notes)"
grep -q 'look report(s) with no WHAT-I-SAW cells.*: ui-review-Requisitions-2026-11-26.html\..*look-shots.js' <<<"$o" && ok "K1 a pre-cell hand-written look report: the look note names it" || bad "K1" "$o"
mv "$R" "$P/design/ui-reviews/ui-review-Requisitions-2026-11-27.html"; o="$(notes)"
! grep -q 'no WHAT-I-SAW cells' <<<"$o" && ok "K2a dated 2026-11-27: no look note (the gate owes its cells instead)" || bad "K2a" "$o"
sed 's#</html>#<div class="saw" data-saw="Requisitions.Home">x</div></html>#' "$P/design/ui-reviews/ui-review-Requisitions-2026-11-27.html" > "$R"; rm -f "$P/design/ui-reviews/ui-review-Requisitions-2026-11-27.html"
o="$(notes)"
! grep -q 'no WHAT-I-SAW cells' <<<"$o" && ok "K2b dated 2026-11-26 but carrying a cell: no look note" || bad "K2b" "$o"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
