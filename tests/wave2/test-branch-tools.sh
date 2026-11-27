#!/usr/bin/env bash
# Usage: bash test-branch-tools.sh [path-to-project-bin]
#
# Fixture for project-bin/branch-diff.py (what each helper branch changed, outside its module or not) and
# project-bin/empty-compare.py (decisions comparing a number that can be empty, F4-3). Both are fed CAPTURED
# answers of a real Mendix CLI 11.16.1 server (fixtures/field-build3/): scratch r7a (two branches, h-b wrote
# Catalog outside its module Customers; a guarded and an unguarded Price decision) and the third field build's model
# at commit c548042, before its fix (the two CreditLimit decisions that crashed Submit and the raise flow).
set -uo pipefail
PB="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/project-bin}"
[ -f "$PB/branch-diff.py" ] || { echo "SKIP: no branch-diff.py at $PB"; echo "SCORE: 0/0"; exit 0; }
. "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/lib/portable.sh"
PY="$(resolve_py)" || { echo "SKIP: Python 3 not installed"; exit 0; }
CAP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build3"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
run() { OUT="$("$PY" "$@" 2>&1)"; RC=$?; }

run "$PB/branch-diff.py" --parse "$CAP/branch-diff-r7a.txt" h-a=Catalog h-b=Customers
if [ "$RC" -eq 1 ] && printf '%s\n' "$OUT" | grep -qx 'h-b changed DomainModel in Catalog  OUTSIDE Customers' \
   && printf '%s\n' "$OUT" | grep -qx 'h-a: 1 document(s) changed or new, 0 removed, 0 outside Catalog' \
   && printf '%s\n' "$OUT" | grep -qx 'h-b: 2 document(s) changed or new, 0 removed, 1 outside Customers'; then
  ok "branch-diff: h-b's write in Catalog is OUTSIDE, exit 1; h-a has 0 outside"
else bad "branch-diff outside write" "rc=$RC $OUT"; fi
run "$PB/branch-diff.py" --parse "$CAP/branch-diff-r7a.txt" h-a=Catalog h-b=Customers,Catalog
[ "$RC" -eq 0 ] && ok "branch-diff: owning both modules, nothing outside, exit 0" || bad "branch-diff two modules" "rc=$RC $OUT"
run "$PB/branch-diff.py" --parse "$CAP/branch-diff-r7a.txt" h-a=Catalog h-b=Customers h-c=Orders
[ "$RC" -eq 2 ] && printf '%s' "$OUT" | grep -q 'answered 2 of 3 branches' && ok "branch-diff: a branch missing from the answer is exit 2, not a pass" || bad "branch-diff missing branch" "rc=$RC $OUT"
printf '(read (dry-run) (revisions 3 3) (errors (error MML5009 view-branch "No branch is named h-zz." (line 7) (column 25))))\n' > "${TMPDIR:-/tmp}/bd-err.$$"
run "$PB/branch-diff.py" --parse "${TMPDIR:-/tmp}/bd-err.$$" h-zz=Catalog; rm -f "${TMPDIR:-/tmp}/bd-err.$$"
[ "$RC" -eq 2 ] && ok "branch-diff: a refused read (no such branch, verbatim r7a answer) is exit 2" || bad "branch-diff error" "rc=$RC $OUT"

run "$PB/empty-compare.py" --parse "$CAP/empty-compare-r7a.txt"
if [ "$RC" -eq 1 ] && printf '%s' "$OUT" | grep -q '^Catalog.ACT_Product_Expensive: "\$Product/Price > 10"' \
   && ! printf '%s' "$OUT" | grep -q 'ACT_Product_Guarded' && printf '%s' "$OUT" | grep -q '1 of 2 decision(s)'; then
  ok "empty-compare r7a: the unguarded Price decision flagged, the guarded one not, 1 of 2"
else bad "empty-compare r7a" "rc=$RC $OUT"; fi
run "$PB/empty-compare.py" --parse "$CAP/empty-compare-build3-c548042.txt"
if [ "$RC" -eq 1 ] && printf '%s' "$OUT" | grep -q '^Orders.SUB_Order_Submit: "\$Total <= \$Customer/CreditLimit"' \
   && printf '%s' "$OUT" | grep -q '^Customers.ACT_Customer_RaiseCreditLimit: ' && printf '%s' "$OUT" | grep -q '2 of 16 decision(s)' \
   && ! printf '%s' "$OUT" | grep -q 'DemoPassword'; then
  ok "empty-compare build3 before the fix: the Submit crash and the raise flow, 2 of 16; @constant compare ignored"
else bad "empty-compare build3" "rc=$RC $OUT"; fi
T="${TMPDIR:-/tmp}/ec-fixed.$$"; sed 's/"Customers.Customer.CreditLimit" "DecimalAttributeType" ""/"Customers.Customer.CreditLimit" "DecimalAttributeType" "0"/' "$CAP/empty-compare-build3-c548042.txt" > "$T"
run "$PB/empty-compare.py" --parse "$T"; rm -f "$T"
[ "$RC" -eq 0 ] && printf '%s' "$OUT" | grep -q '0 of 16' && ok "empty-compare: the same model with CreditLimit default \"0\" (the build's fix) is clean" || bad "empty-compare default" "rc=$RC $OUT"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
