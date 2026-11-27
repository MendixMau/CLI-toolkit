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

# After the layer's first merge (independent review of r7): scratch r8's real answers for h-d (Customers) once h-c
# (Catalog) was merged. Against the CURRENT main the merged Catalog reads as h-d's OUTSIDE write (false exit 1);
# against the untouched base-l2 branch made beside them it is 0 outside (branch-diff-r8-probe.txt: the whole run).
run "$PB/branch-diff.py" --parse "$CAP/branch-diff-r8-after-merge-main.txt" h-d=Customers
[ "$RC" -eq 1 ] && printf '%s\n' "$OUT" | grep -qx 'h-d changed DomainModel in Catalog  OUTSIDE Customers' \
  && ok "branch-diff after a merge, against the current main: the merged module reads OUTSIDE (why --base exists)" || bad "after-merge main" "rc=$RC $OUT"
run "$PB/branch-diff.py" --parse "$CAP/branch-diff-r8-after-merge-base.txt" h-d=Customers --base base-l2
[ "$RC" -eq 0 ] && printf '%s\n' "$OUT" | grep -qx 'h-d: 1 document(s) changed or new, 0 removed, 0 outside Customers' \
  && printf '%s\n' "$OUT" | grep -q 'compared with branch base-l2' && ok "branch-diff --base base-l2 after the merge: 0 outside, exit 0" || bad "after-merge base" "rc=$RC $OUT"
sec() { awk -v a="$1" -v b="$2" 'index($0, a) == 1 {on = 1; next} index($0, b) == 1 {on = 0} on' "$CAP/branch-diff-r8-probe.txt"; }
after="$(sec '### branch-diff.py h-b=Customers --base base-l1' '=== an outside write')"
late="$(sec '=== an outside write' '### mcp-call.py apply [--agent lead')"
printf '%s\n' "$after" | grep -qx 'h-b: 1 document(s) changed or new, 0 removed, 0 outside Customers' \
  && printf '%s\n' "$late" | grep -qx 'h-b changed DomainModel in Catalog  OUTSIDE Customers' && printf '%s\n' "$late" | grep -qx 'rc=1' \
  && ok "the r8 probe: an outside write after the merge is still caught against the base, the clean branch is not" || bad "r8 probe capture"
run "$PB/branch-diff.py" --parse "$CAP/branch-diff-r8-after-merge-base.txt" h-d=Customers --base h-d
[ "$RC" -eq 2 ] && ok "branch-diff: --base naming a branch being diffed is exit 2" || bad "base is a diffed branch" "rc=$RC $OUT"
for f in branch-diff.py empty-compare.py; do
  for t in $(grep -oE 'tests/wave2/test-[A-Za-z0-9_-]+\.sh' "$PB/$f" | sort -u); do
    [ -f "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/$t" ] && ok "$f names an existing fixture: $t" || bad "$f names a fixture that does not exist: $t"
  done
done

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
# Guard position and connective (independent review of r7): the captured r7a answer with ACT_Product_Guarded's
# expression swapped. Only a guard LEFT of the compare, joined so evaluation stops before it, protects it.
ec_expr() {  # ec_expr <expression> <expect: flagged|clean> <label>
  local T="${TMPDIR:-/tmp}/ec-guard.$$" e; e="$(printf '%s' "$1" | sed 's/[&|]/\\&/g')"
  sed "s|\"\$Product/Price != empty and \$Product/Price > 10\"|\"$e\"|" "$CAP/empty-compare-r7a.txt" > "$T"
  grep -qF "\"$1\"" "$T" || { bad "$3 (fixture: substitution failed)"; rm -f "$T"; return; }
  run "$PB/empty-compare.py" --parse "$T"; rm -f "$T"
  if [ "$2" = flagged ]; then
    [ "$RC" -eq 1 ] && printf '%s' "$OUT" | grep -q '^Catalog.ACT_Product_Guarded: ' && printf '%s' "$OUT" | grep -q '2 of 2 decision(s)' && ok "$3" || bad "$3" "rc=$RC $OUT"
  else
    [ "$RC" -eq 1 ] && ! printf '%s' "$OUT" | grep -q 'ACT_Product_Guarded' && printf '%s' "$OUT" | grep -q '1 of 2 decision(s)' && ok "$3" || bad "$3" "rc=$RC $OUT"
  fi
}
ec_expr '$Product/Price != empty or $Product/Price > 10' flagged "empty-compare: '!= empty or' does not protect the compare: flagged"
ec_expr '$Product/Price > 10 and $Product/Price != empty' flagged "empty-compare: a guard AFTER the compare does not protect it: flagged"
ec_expr '$Product/Price = empty or $Product/Price > 10' clean "empty-compare: '= empty or' before the compare stops evaluation: not flagged"
ec_expr 'if $Product/Price != empty then $Product/Price > 10 else false' clean "empty-compare: 'if != empty then' compare: not flagged"
ec_expr '$Product/Price != empty and $Product/Price > 10 or $Product/Price < 2' flagged "empty-compare: a second compare after an 'or' is not covered by the guard: flagged"

T="${TMPDIR:-/tmp}/ec-fixed.$$"; sed 's/"Customers.Customer.CreditLimit" "DecimalAttributeType" ""/"Customers.Customer.CreditLimit" "DecimalAttributeType" "0"/' "$CAP/empty-compare-build3-c548042.txt" > "$T"
run "$PB/empty-compare.py" --parse "$T"; rm -f "$T"
[ "$RC" -eq 0 ] && printf '%s' "$OUT" | grep -q '0 of 16' && ok "empty-compare: the same model with CreditLimit default \"0\" (the build's fix) is clean" || bad "empty-compare default" "rc=$RC $OUT"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
