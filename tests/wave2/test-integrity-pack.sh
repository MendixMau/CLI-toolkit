#!/usr/bin/env bash
# Usage: bash tests/wave2/test-integrity-pack.sh [toolkit-root]
#
# The data-integrity pack (skills/data-integrity-pack.md): bin/integrity-plan.sh (BRD invariants + the package's client
# operations -> docs/integrity/plan.json), project-bin/integrity-lib.js (report and diff), and the `integrity` row in
# bin/lib/obligations.tsv (Stage 6, line 1 of docs/progress/integrity.txt).
# Golden input is CAPTURED (fixtures/integrity/CAPTURE.md): EssentialsBank's five BRDs and the release package's
# model/operations.json + one page bundle at commit 565ff12, and the two reports the pack wrote on the field runs at
# 565ff12 (judge r1's P1s present) and 2db486e (the fixed release). No browser: the runs themselves are the field proof.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/bin/integrity-plan.sh" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/integrity"
OBCHECK="$TK/bin/lib/obligation-check.sh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/integrity.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
. "$TK/bin/lib/portable.sh"; require_py

P="$WORK/p"; KB="$P/analysis/src/knowledge-base/brd"; mkdir -p "$KB" "$P/docs/progress"
cp "$FX"/brd/*.brd.json "$KB/"
plan() { bash "$TK/bin/integrity-plan.sh" "$P" "$@" > "$WORK/out.txt" 2>&1; echo $?; }

echo "== P1: the captured BRDs (no invariants): Stage 2 gap and the conflicting-rule prompt =="
rc=$(plan --brd-only)
[ "$rc" = 1 ] && ok "P1 exit 1" || bad "P1 expected exit 1, got $rc"
grep -q '^BRD: no businessInvariants' "$WORK/out.txt" && ok "P1 no invariants is said out loud" || bad "P1 no 'no businessInvariants' line"
grep -q '^CONFLICTING RULE?: F002-storage-locations.brd.json ACT_Audit_Finalize: "Set stock to"' "$WORK/out.txt" \
  && ok "P1 'set stock to counted' beside the stock movers is flagged (the judge r2 P1's sentence)" || bad "P1 no CONFLICTING RULE line: $(head -3 "$WORK/out.txt")"

echo "== P2: invariants with a setter and movers, no decision; plan from the captured package =="
"$PY" - "$KB" <<'EOF'
import json, sys, os
kb = sys.argv[1]; p = os.path.join(kb, 'F002-storage-locations.brd.json'); d = json.load(open(p))
d['businessInvariants'] = [
 {"id": "INV-1", "rule": "Stock on hand never goes below zero", "kind": "bound", "entity": "Inventory.StockLevel", "attribute": "Quantity", "min": 0,
  "writeActions": [{"action": "Fulfilment.ACT_Distribution_Schedule", "effect": "delta"}, {"action": "Inventory.ACT_Audit_Finalize", "effect": "set"}]},
 {"id": "INV-5", "rule": "A partner sees only its own requests", "kind": "ownership", "entity": "Partners.Request", "ownerAttribute": "Partners.Request_Partner",
  "ownerRoles": ["Partner"], "writeActions": ["Partners.ACT_Request_Submit"]}]
json.dump(d, open(p, 'w'))
EOF
rc=$(plan --package "$FX/package")
[ "$rc" = 1 ] && ok "P2 exit 1 (decision open)" || bad "P2 expected exit 1, got $rc: $(cat "$WORK/out.txt")"
grep -q '^DECISION NEEDED: F002-storage-locations.brd.json INV-1: Inventory.ACT_Audit_Finalize SETS Quantity' "$WORK/out.txt" && ok "P2 DECISION NEEDED names the setter" || bad "P2 no DECISION NEEDED line"
grep -q '^integrity-plan: 80 write action(s) found' "$WORK/out.txt" && ok "P2 80 write actions (the field run's count on the same package)" || bad "P2 count: $(head -1 "$WORK/out.txt")"
"$PY" - "$P/docs/integrity/plan.json" > "$WORK/p2.txt" <<'EOF'
import json, sys
p = json.load(open(sys.argv[1])); a = {x['action']: x for x in p['writeActions']}
s = a.get('Fulfilment.ACT_Distribution_Schedule', {})
print('ok schedule widget' if 'Fulfilment.Distribution_NewEdit.scheduleButton' in s.get('widgets', []) else 'bad schedule widget %s' % s.get('widgets'))
print('ok schedule cases' if s.get('cases') == ['replay', 'race'] else 'bad schedule cases %s' % s.get('cases'))
print('ok entry action owes open' if a.get('Catalog.ACT_Item_New', {}).get('cases') == ['open'] else 'bad Item_New %s' % a.get('Catalog.ACT_Item_New'))
print('ok owner case only where a Partner can call it' if 'owner' in a['Partners.ACT_Request_Submit']['cases'] and 'owner' not in a['Fulfilment.ACT_Request_Fulfil']['cases'] else 'bad owner cases')
print('ok no marketplace actions' if not [k for k in a if k.split('.')[0] in ('Administration', 'FeedbackModule', 'System') or k.split(':')[-1].split('.')[0] in ('Administration', 'System')] else 'bad marketplace action listed')
ret = [k for k, v in p['operations'].items() if v['t'] == 'retrieve' and not v['params']]
print('ok snapshot lists indexed' if len(ret) > 20 else 'bad only %d parameterless retrieves' % len(ret))
EOF
while IFS= read -r l; do case "$l" in ok*) ok "P2 ${l#ok }" ;; *) bad "P2 $l" ;; esac; done < "$WORK/p2.txt"

echo "== P3: the decision recorded -> exit 0 =="
"$PY" -c "
import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['businessInvariants'][0]['decision']='PROJECT.md: apply counted minus system-at-count'; json.dump(d,open(p,'w'))" "$KB/F002-storage-locations.brd.json"
rc=$(plan --package "$FX/package")
[ "$rc" = 0 ] && ! grep -q 'DECISION NEEDED' "$WORK/out.txt" && ok "P3 exit 0, no DECISION NEEDED" || bad "P3 expected exit 0: $(cat "$WORK/out.txt")"

"$PY" -c "
import json,sys; p=json.load(open(sys.argv[1])); print('ok' if p['package'] and not p['package'].startswith('/') and ':' not in p['package'] else 'bad %s' % p['package'])" "$P/docs/integrity/plan.json" | grep -q '^ok' \
  && ok "P3 plan.json names the package without an absolute path" || bad "P3 absolute package path in plan.json"

echo "== P4/P5: an invariant action no page calls; no package =="
"$PY" -c "
import json,sys; p=sys.argv[1]; d=json.load(open(p)); d['businessInvariants'][1]['writeActions']=['Partners.ACT_Request_Renamed']; json.dump(d,open(p,'w'))" "$KB/F002-storage-locations.brd.json"
rc=$(plan --package "$FX/package")
[ "$rc" = 1 ] && grep -q 'ACT_Request_Renamed is not a microflow any page calls' "$WORK/out.txt" && ok "P4 unknown write action named" || bad "P4: $rc $(cat "$WORK/out.txt")"
rc=$(plan)
[ "$rc" = 2 ] && grep -q 'no package' "$WORK/out.txt" && ok "P5 no package: exit 2" || bad "P5 expected exit 2: $rc"

echo "== O1-O7: the integrity obligation =="
printf '# PROJECT.md\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"
line() { bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation integrity ' | head -1; }
R="$P/docs/progress/integrity.txt"
l="$(line)"; case "$l" in *"ON DEMAND — not required"*) ok "O0 no report, not asked for: ON DEMAND" ;; *) bad "O0 expected ON DEMAND: $l" ;; esac
cp "$FX/report-565ff12.txt" "$R"; O="$(bash "$OBCHECK" "$P" 2>&1)"; l="$(line)"
case "$l" in *"ON DEMAND"*"partial run"*Distribution_Schedule*) ok "O0b a partial run (28 of 80) is no FAULT; its failed case is named" ;; *) bad "O0b expected ON DEMAND naming the failed case: $l" ;; esac
printf '%s\n' "$l" | grep -qE ' (PENDING|FAULT|FAIL) ' && bad "O0c bin/status.sh would read the line as owed: $l" || ok "O0c no word bin/status.sh reads as owed"
rm "$R"; printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation integrity: fixture\n' > "$P/PROJECT.md"   # required by the register: read as before
l="$(line)"; case "$l" in *PENDING*test-agent*) ok "O1 no report: PENDING, owner test-agent" ;; *) bad "O1 expected PENDING: $l" ;; esac
cp "$FX/report-565ff12.txt" "$R"
l="$(line)"; case "$l" in *SHORT*"28 of 80"*"FAIL, first:"*Distribution_Schedule*) ok "O2 captured 565ff12 report: short AND its first fail named (not hidden behind the shortfall)" ;; *) bad "O2 expected SHORT with the first fail named: $l" ;; esac
printf 'INTEGRITY: 3 of 3 write actions covered; 2 of 2 invariants asserted; 0 FAIL — RESULT: PASS\npass: A replay — no data changed\n' > "$R"
l="$(line)"; case "$l" in *PASS*) ok "O3 M of M, K of K, 0 FAIL: PASS" ;; *) bad "O3 expected PASS: $l" ;; esac
printf 'INTEGRITY: 3 of 3 write actions covered; 2 of 2 invariants asserted; 1 FAIL — RESULT: FAIL\nfail: Inbound.ACT_Donation_Post replay — the same request sent a second time changed data again\n' > "$R"
l="$(line)"; case "$l" in *FAIL*"THE MARK SAYS NO"*Donation_Post*) ok "O4 a fail: line is FAIL" ;; *) bad "O4 expected FAIL: $l" ;; esac
printf 'INTEGRITY: 3 of 3 write actions covered; 1 of 2 invariants asserted; 0 FAIL — RESULT: INCOMPLETE\n' > "$R"
l="$(bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation integrity ')"; case "$l" in *INCOMPLETE*"1 of 2 invariants"*) ok "O5 1 of 2 invariants: INCOMPLETE, not PASS" ;; *) bad "O5 expected INCOMPLETE: $l" ;; esac
printf 'INTEGRITY: 3 of 3 write actions covered; 0 of 0 invariants asserted; 0 FAIL — RESULT: INCOMPLETE\n' > "$R"
l="$(bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation integrity ')"; case "$l" in *INCOMPLETE*"0 of 0"*) ok "O6 0 of 0 invariants: INCOMPLETE (never green because nothing was there)" ;; *) bad "O6 expected INCOMPLETE: $l" ;; esac
rm -f "$R"; D=' (derived by gate-check on 2026-12-21; re-run it rather than editing this line).'
printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation integrity: fixture\n\n## Current stage\n\n**Stage 5 — Build**, in progress%s\n' "$D" > "$P/PROJECT.md"
l="$(line)"; case "$l" in *"NOT YET DUE"*) ok "O7 derived Stage 5: NOT YET DUE" ;; *) bad "O7 expected NOT YET DUE: $l" ;; esac
printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation integrity: fixture\n\n## Current stage\n\n**Stage 6 — Test**, in progress%s\n' "$D" > "$P/PROJECT.md"
l="$(line)"; case "$l" in *PENDING*) ok "O8 derived Stage 6, no report: PENDING" ;; *) bad "O8 expected PENDING: $l" ;; esac
cp "$FX/report-2db486e.txt" "$R"
l="$(line)"; case "$l" in *SHORT*"1 FAIL, first:"*ACT_Kit_New*) ok "O9 captured 2db486e report: short, and the real fail (ACT_Kit_New open) is named" ;; *) bad "O9 expected SHORT naming ACT_Kit_New: $l" ;; esac

echo "== O10-O11: one invariant waived by name =="
printf 'INTEGRITY: 3 of 3 write actions covered; 1 of 2 invariants asserted; 0 FAIL — RESULT: INCOMPLETE\nowed: invariant INV-5 (ownership) — not asserted: a partner sees only its own requests\n' > "$R"
printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation integrity: fixture\n\n## Current stage\n\n**Stage 6 — Test**, in progress%s\n- Waived obligation integrity/INV-9: not an owed invariant\n' "$D" > "$P/PROJECT.md"
l="$(bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation integrity ')"; case "$l" in *INCOMPLETE*) ok "O10 a waiver naming an invariant the report does not owe changes nothing" ;; *) bad "O10 expected INCOMPLETE: $l" ;; esac
printf -- '- Waived obligation integrity/INV-5: the release has no partner sign-ins; asserted by hand in the judge run\n' >> "$P/PROJECT.md"
l="$(line)"; case "$l" in *PASS*) ok "O11 Waived obligation integrity/INV-5 exempts that one invariant: PASS" ;; *) bad "O11 expected PASS: $l" ;; esac

echo "== L1-L3: integrity-lib.js report and diff (no browser) =="
L="$WORK/lib"; mkdir -p "$L/docs/integrity"
cat > "$L/docs/integrity/plan.json" <<'EOF'
{"writeActions": [{"action": "M.ACT_A_Post", "cases": ["replay"], "widgets": ["M.A_Edit.postButton"], "roles": [], "opIds": ["x"]},
 {"action": "M.ACT_B_New", "cases": ["open"], "widgets": [], "roles": [], "opIds": ["y"]}],
 "invariants": [{"id": "INV-1", "kind": "bound", "entity": "M.S", "attribute": "Q", "min": 0, "writeActions": []}], "operations": {}, "skipModules": ["System"]}
EOF
INTEGRITY_ROOT="$L" node -e "
const I = require('$TK/project-bin/integrity-lib.js');
I.record({ action: 'M.ACT_A_Post', case: 'replay', pass: false, detail: 'the same request sent a second time changed data again' });
I.finish();
const fs = require('fs'); const t = fs.readFileSync('$L/docs/progress/integrity.txt', 'utf8');
console.log(/^INTEGRITY: 1 of 2 write actions covered; 0 of 1 invariants asserted; 1 FAIL — RESULT: FAIL/.test(t) ? 'ok L1 first line states both denominators' : 'bad L1 ' + t.split('\n')[0]);
console.log(/^owed: M.ACT_B_New — open/m.test(t) && !/NOT DONE:/.test(t) ? 'ok L1 an unexercised action is owed:, never NOT DONE:' : 'bad L1 owed line');
console.log(/^owed: invariant INV-1/m.test(t) ? 'ok L1 an unasserted invariant is owed' : 'bad L1 invariant');
I.exemptAction('M.ACT_B_New', 'no page opens it in this release'); I.finish();
console.log(/^NOT DONE: M.ACT_B_New — no page opens it/m.test(fs.readFileSync('$L/docs/progress/integrity.txt', 'utf8')) ? 'ok L2 exemptAction writes NOT DONE with its reason' : 'bad L2');
const a = { counts: { g: 2 }, entities: { 'M.S': 2 }, tallies: {}, sums: { 'M.S.Q': 100 }, values: { 'M.S#1.Q': 60, 'M.S#2.Q': 40 } };
const b = { counts: { g: 2 }, entities: { 'M.S': 2 }, tallies: {}, sums: { 'M.S.Q': 100 }, values: { 'M.S#1.Q': 50, 'M.S#2.Q': 50 } };
const d = I.diff(a, b);
console.log(d.length === 2 && d[0] === 'M.S#1.Q 60->50' ? 'ok L3 a movement that keeps every total is still a change' : 'bad L3 ' + JSON.stringify(d));
console.log(I.diff(a, a).length === 0 ? 'ok L3 same snapshot: no change' : 'bad L3 self-diff');
const body = { action: 'runtimeOperation', params: { Account: { guid: '1' } }, changes: { '1': { members: { Password: { value: 'Hunter-2x', hash: 'h' }, 'Administration.Account.ConfirmPassword': { value: 'Hunter-2x' }, ApiToken: { value: 't0k' }, FullName: { value: 'Ada' } } } } };
const n = I.redact(body); const js = JSON.stringify(body);
console.log(n === 3 && !/Hunter-2x|t0k/.test(js) && /Ada/.test(js) ? 'ok R1 password, confirm-password and token members redacted, other members kept' : 'bad R1 ' + n + ' ' + js);
(async () => {
  const fake = { page: { route: async () => {}, unroute: async () => {} } };
  await I.race({ action: 'M.ACT_A_Post', name: 'x', a: fake, b: fake, offsets: [0], prepare: async () => {}, submit: async () => 'ok', measure: async () => 1, expect: () => true });
  I.finish();
  const t2 = fs.readFileSync('$L/docs/progress/integrity.txt', 'utf8');
  console.log(/^owed: M.ACT_A_Post race — barrier did not fire/m.test(t2) && !/^pass: M.ACT_A_Post race/m.test(t2) ? 'ok L4 a race whose barrier never fired is owed, not a pass' : 'bad L4 ' + t2.split('\n').filter(l => /race/.test(l)).join(' | '));
})();
" > "$WORK/lib.txt" 2>&1
while IFS= read -r l; do case "$l" in ok*) ok "${l#ok }" ;; bad*) bad "${l#bad }" ;; '{'*|INTEGRITY:*) ;; *) [ -n "$l" ] && bad "lib: $l" ;; esac; done < "$WORK/lib.txt"

echo "== W1-W2: wiring =="
grep -q 'INTEGRITY_CAPTURE' "$TK/project-bin/journeys-lib.js" && ok "W1 journeys-lib attaches the capture under INTEGRITY_CAPTURE" || bad "W1 no capture hook in journeys-lib.js"
( . "$TK/bin/lib/install-manifest.sh" 2>/dev/null; case " $MXTK_PROJECT_BIN " in *" integrity-lib.js "*) exit 0 ;; esac; exit 1 ) \
  && ok "W2 init/sync install bin/integrity-lib.js" || bad "W2 integrity-lib.js not in MXTK_PROJECT_BIN"
( . "$TK/bin/lib/mendix-project-files.sh" 2>/dev/null; case " $MXTK_MENDIX_GITIGNORE " in *" docs/integrity/capture.jsonl "*) exit 0 ;; esac; exit 1 ) \
  && ok "W3 the capture (raw client requests) is in the installed .gitignore list" || bad "W3 docs/integrity/capture.jsonl not gitignored"
S="$WORK/sync"; mkdir -p "$S/bin" "$S/tests"; cp "$TK/project-bin/mendix-serve.sh" "$S/bin/"; printf '# PROJECT.md\n' > "$S/PROJECT.md"
printf '// a tests/lib.js installed before the hook\n' > "$S/tests/lib.js"
bash "$TK/bin/sync-project.sh" "$S" --dry-run > "$WORK/sync.txt" 2>&1
grep -q 'tests/lib.js has no INTEGRITY_CAPTURE hook' "$WORK/sync.txt" && ok "W4 sync warns when tests/lib.js predates the capture hook" || bad "W4 no sync warning"
cp "$TK/project-bin/journeys-lib.js" "$S/tests/lib.js"; bash "$TK/bin/sync-project.sh" "$S" --dry-run > "$WORK/sync.txt" 2>&1
grep -q 'INTEGRITY_CAPTURE hook' "$WORK/sync.txt" && bad "W4 warned on a current tests/lib.js" || ok "W4 a current tests/lib.js: no warning"

echo "integrity-pack: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
