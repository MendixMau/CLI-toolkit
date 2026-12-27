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
grep -q 'Contact: 8: FoodSafety.Answer, FoodSafety.ChecklistQuestion' "$WORK/out" && ok "A2 the contact reads 8 stored entities, the question among them" || bad "A2" "$(grep Contact: "$WORK/out")"
grep -q 'ChecklistQuestion rule 3 (Contact) lacks: FoodSafety.Inspection.State = Approved or FoodSafety.Inspection.State = Closed' "$WORK/out" \
  && ok "A3 the leak the judge found is listed" || bad "A3" "$(cat "$WORK/out")"
grep -q 'condition of an entity they lead to: 3\.' "$WORK/out" && ok "A4 3 rules in all, 2 of them meant" || bad "A4" "$(grep 'lead to' "$WORK/out")"
grep -q 'NOT READ' "$WORK/out" && bad "A5 a rule could not be read" "$(grep 'NOT READ' "$WORK/out")" || ok "A5 every rule of the model is read"
"$PY" "$PB/model-impact.py" access "$WORK/app" --all | grep -q 'lead to: 15\.' && ok "A6 --all lists all 15" || bad "A6 --all"

cat > "$WORK/v.py" <<'P'
import contextlib, importlib.util, io, sys, time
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
OK, SPLIT = "[State = 'Approved' or State = 'Closed']", 'ChecklistQuestion rule 3 (Contact): conditions in separate brackets over a list'
nest = lambda x: x.replace('Answer_Inspection/FoodSafety.Inspection', 'Answer_Inspection/FoodSafety.Inspection' + OK)
t = run('ChecklistQuestion', 'Contact', lambda x: x + "[%s/State = 'Closed' or %s[State = 'Approved']]" % (STATE, STATE)); case('V1a the condition in its own bracket, over the list of answers, is listed', SPLIT in t, t)
t = run('ChecklistQuestion', 'Contact', nest); case('V1b the condition inside the same path is not listed', 'ChecklistQuestion rule 3' not in t, t)
t = run('ChecklistQuestion', 'Contact', lambda x: "[%s and %s]" % (x[1:-1], STATE + OK)); case('V1c the same split written with "and" is listed', SPLIT in t, t)
t = run('ChecklistQuestion', 'Contact', lambda x: "[%s or %s]" % (nest(x)[1:-1], nest(x)[1:-1])); case('V1d "or" of two whole paths is not listed', 'ChecklistQuestion rule 3' not in t, t)
t = run('Penalty', 'Contact', lambda x: x + "[FoodSafety.Penalty_Inspection/FoodSafety.Inspection/State = 'Approved']"); case('V1e separate brackets over a single reference are one record: not listed', 'Penalty rule 4 (Contact)' not in t, t)
for n in (4, 7):                                                       # n whole paths, each with its own state: 3^n clauses, the leak among them
    many = lambda x: '[%s]' % ' or '.join(x[1:-1].replace('Answer_Inspection/FoodSafety.Inspection', "Answer_Inspection/FoodSafety.Inspection[State = 'S%d']" % i) for i in range(n))
    t0 = time.time(); t = run('ChecklistQuestion', 'Contact', many); s = time.time() - t0
    case('V1f %d whole paths: ends within 10 s, the rule named, not passed' % n, s < 10 and 'ChecklistQuestion rule 3' in t, '%.1f s\n%s' % (s, t)); sys.stderr.write('%d paths %.2f s\n' % (n, s))
t = run('ChecklistQuestion', 'Contact', lambda x: x + "[%s/State = 'Closed' or %s/State = 'Submitted']" % (STATE, STATE)); case('V2 a wider condition is listed', Q in t, t)
t = run('ChecklistQuestion', 'Contact', lambda x: x + "[not(%s/State = 'Approved')]" % STATE); case('V3 the opposite condition is listed', Q in t, t)
t = run('Answer', 'Contact', ''); case('V4 a child with no condition under a limited parent is listed', 'Answer rule 6 (Contact) lacks: FoodSafety.Inspection.State' in t, t)
t = run('Answer', 'Contact', "[AnswerValue = = 'x']"); case('V5 a rule it cannot read is named, never skipped', 'NOT READ, compare by hand: FoodSafety.Answer rule 6' in t, t)
base = mi.tree
def shop(app):
    U = base(app)
    for u in U.values(): u['appstore'] = True
    return U
mi.tree = shop; reads, found, _ = mi.access(sys.argv[2]); case('V6 Marketplace entities count in M, marked, and their rules are not compared', len(reads['Contact']) == 8 and 'FoodSafety.Answer (Marketplace)' in reads['Contact'] and not found, str(reads['Contact']))
P
grep -q 'Not compared, the role cannot read the entity a rule leads to: FoodSafety.ContactLink (Contact)' "$WORK/out" && ok "A7 a skipped comparison is named" || bad "A7"
"$PY" "$WORK/v.py" "$PB/model-impact.py" "$WORK/app" > "$WORK/v" 2>&1 || bad "V cases ran" "$(tail -3 "$WORK/v")"
PASS=$((PASS + $(grep -c '^ok ' "$WORK/v"))); FAIL=$((FAIL + $(grep -c '^FAIL ' "$WORK/v"))); sed 's/^/  /' "$WORK/v"

echo "read-scope: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
