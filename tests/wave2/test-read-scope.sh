#!/usr/bin/env bash
# Usage: bash tests/wave2/test-read-scope.sh [path-to-project-bin]
#
# bin/model-impact.py access: what each role can read, and access rules that lack a condition of the entity they lead to.
# Input: a captured domain model (fixtures/read-scope/CAPTURE.md). The V cases change one rule of that capture in memory.
set -uo pipefail
PB="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/project-bin}"; PB="$(cd "$PB" && pwd)"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/read-scope"
PY=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' 2>/dev/null && { PY="$c"; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "SKIP: no Python 3"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/read scope.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export PYTHONDONTWRITEBYTECODE=1
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
( cd "$WORK" && tar xzf - ) < "$FX/app.tgz"

"$PY" "$PB/model-impact.py" access "$WORK/app" > "$WORK/out" 2>&1; rc=$?
[ "$rc" = 0 ] && ok "A1 a report: exit 0 with open questions" || bad "A1 exit $rc" "$(head -3 "$WORK/out")"
grep -q 'Contact: 8: .*FoodSafety.ChecklistQuestion' "$WORK/out" && ok "A2 the contact reads 8 stored entities, the question among them" || bad "A2" "$(grep Contact: "$WORK/out")"
grep -q 'ChecklistQuestion rule 3 (Contact) lacks: FoodSafety.Inspection.State = Approved or FoodSafety.Inspection.State = Closed' "$WORK/out" \
  && ok "A3 the leak the judge found is listed" || bad "A3" "$(cat "$WORK/out")"
grep -q 'condition of an entity they lead to: 3\.' "$WORK/out" && ok "A4 3 rules in all, 2 of them meant" || bad "A4" "$(grep 'lead to' "$WORK/out")"
grep -q 'NOT READ' "$WORK/out" && bad "A5 a rule could not be read" "$(grep 'NOT READ' "$WORK/out")" || ok "A5 every rule of the model is read"
"$PY" "$PB/model-impact.py" access "$WORK/app" --all | grep -q 'lead to: 15\.' && ok "A6 --all lists all 15" || bad "A6 --all"

cat > "$WORK/v.py" <<'P'
import contextlib, importlib.util, io, sys
s = importlib.util.spec_from_file_location('mi', sys.argv[1]); mi = importlib.util.module_from_spec(s); s.loader.exec_module(mi)
real = mi.tree
def run(entity, role, xpath):
    """The report with the XPath of one captured rule replaced."""
    def tree(app):
        U = real(app)
        for u in U.values():
            for e in mi.items(u['doc'].get('Entities')):
                for r in mi.items(e.get('AccessRules')):
                    if e['Name'] == entity and 'FoodSafety.' + role in r['AllowedModuleRoles']:
                        r['XPathConstraint'] = xpath(r['XPathConstraint']) if callable(xpath) else xpath
        return U
    mi.tree = tree; b = io.StringIO()
    with contextlib.redirect_stdout(b): mi.access_report(sys.argv[2])
    return b.getvalue()
Q, STATE = 'ChecklistQuestion rule 3 (Contact) lacks', 'FoodSafety.Answer_ChecklistQuestion/FoodSafety.Answer/FoodSafety.Answer_Inspection/FoodSafety.Inspection'
def case(n, want, text):
    print(('ok   ' if want else 'FAIL ') + n); want or print(text)
t = run('ChecklistQuestion', 'Contact', lambda x: x + "[%s/State = 'Closed' or %s[State = 'Approved']]" % (STATE, STATE)); case('V1 the rule with the condition, in another form, is not listed', Q not in t, t)
t = run('ChecklistQuestion', 'Contact', lambda x: x + "[%s/State = 'Closed' or %s/State = 'Submitted']" % (STATE, STATE)); case('V2 a wider condition is listed', Q in t, t)
t = run('ChecklistQuestion', 'Contact', lambda x: x + "[not(%s/State = 'Approved')]" % STATE); case('V3 the opposite condition is listed', Q in t, t)
t = run('Answer', 'Contact', ''); case('V4 a child with no condition under a limited parent is listed', 'Answer rule 6 (Contact) lacks: FoodSafety.Inspection.State' in t, t)
t = run('Answer', 'Contact', "[AnswerValue = = 'x']"); case('V5 a rule it cannot read is named, never skipped', 'NOT READ, compare by hand: FoodSafety.Answer rule 6' in t, t)
P
"$PY" "$WORK/v.py" "$PB/model-impact.py" "$WORK/app" > "$WORK/v" 2>&1 || bad "V cases ran" "$(tail -3 "$WORK/v")"
PASS=$((PASS + $(grep -c '^ok ' "$WORK/v"))); FAIL=$((FAIL + $(grep -c '^FAIL ' "$WORK/v"))); sed 's/^/  /' "$WORK/v"

echo "read-scope: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
