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

echo "== O12: a page that was not opened or not measured =="
printf 'INTEGRITY: 3 of 3 write actions covered; 2 of 2 invariants asserted; 0 FAIL — RESULT: INCOMPLETE\npages: 1 of 2 opened\nowed page: M.A_View — needs A\n' > "$R"
l="$(bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation integrity ')"; case "$l" in *INCOMPLETE*"1 page(s) not opened"*M.A_View*) ok "O12 an owed page: INCOMPLETE, the page named" ;; *) bad "O12 expected INCOMPLETE naming the page: $l" ;; esac
printf 'INTEGRITY: 3 of 3 write actions covered; 2 of 2 invariants asserted; 0 FAIL — RESULT: INCOMPLETE\npages: 1 of 2 opened\nnot opened: M.A_View — not in this release\n' > "$R"
l="$(line)"; case "$l" in *PASS*"1 page(s) not opened, exempted by name, first: M.A_View"*) ok "O12 a page exempted by name is not owed; the gate prints the number and the first" ;; *) bad "O12 expected PASS: $l" ;; esac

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

echo "== G1-G8: opening a page changes no data (captured: fixtures/integrity-pages) =="
GX="$(dirname "$FX")/integrity-pages"; G="$WORK/g"; mkdir -p "$G/analysis/src/knowledge-base/brd" "$G/docs/progress"
printf '{"modules":["Desk","Carrier"],"microflows":[],"businessInvariants":[]}' > "$G/analysis/src/knowledge-base/brd/F001.brd.json"
bash "$TK/bin/integrity-plan.sh" "$G" --package "$GX/package" > "$WORK/g.txt" 2>&1
grep -q '^integrity-plan: 6 page(s) to open per role, 1 of them need an object, 3 run a microflow as a data source' "$WORK/g.txt" && ok "G1 6 pages planned, the marketplace page is not one" || bad "G1 $(cat "$WORK/g.txt")"
# the same app with its deployment under app/ (two-tree layout), package found by default
mkdir -p "$G/app"; cp -r "$GX/package" "$G/app/deployment"; bash "$TK/bin/integrity-plan.sh" "$G" --out "$WORK/plan2.json" > "$WORK/g2.txt" 2>&1
grep -q '6 page(s) to open per role' "$WORK/g2.txt" && ok "G1 the same from app/deployment" || bad "G1 app/ layout: $(cat "$WORK/g2.txt")"
INTEGRITY_ROOT="$G" GX="$GX" node -e "
const fs = require('fs'); const I = require('$TK/project-bin/integrity-lib.js');
const A = I.readRows(fs.readFileSync(process.env.GX + '/rows-before.txt', 'utf8')), B = I.readRows(fs.readFileSync(process.env.GX + '/rows-after.txt', 'utf8'));
const say = (n, c, x) => console.log((c ? 'ok ' : 'bad ') + n + (c ? '' : ' ' + JSON.stringify(x)));
const d = I.dbDiff(A, B);
say('G2 captured rows: the changed status, the new booking and the visit log no page shows', d.length === 3 && /Status \"Sent\"->\"Seen\"/.test(d.join()) && d.includes('Desk.Visit: 1 row(s) created'), d);
say('G2 the same rows twice: no change', I.dbDiff(A, A).length === 0, I.dbDiff(A, A));
let threw = false; try { I.readRows(fs.readFileSync(process.env.GX + '/rows-after.txt', 'utf8').slice(0, 200)); } catch { threw = true; }
say('G3 an answer that was cut off is refused, not read as fewer rows', threw, 0);
say('G3 an error answer gives no rows', I.readRows('(read (dry-run) (errors (error MML5019 app-query \"x\")))') === null, 0);
say('G4 no server: says why, never an empty snapshot', !!I.dbSnapshot().why, I.dbSnapshot());
const user = (who, denied) => ({ who, roles: [who], call: async () => ({ status: 200, json: {} }), page: { h: null, on(e, f) { this.h = f; }, off() { this.h = null; },
  waitForLoadState: async () => {}, waitForFunction: async () => {}, waitForTimeout: async () => {}, evaluate: async (f, ws) => Array.isArray(ws) ? !denied : '',
  xas(j) { this.h({ url: () => 'http://x/xas/', json: async () => j }); } } });
(async () => {
  const clerk = user('clerk'), viewer = user('viewer'), out = user('planner'); let rows = A;
  const db = () => ({ rows });
  await I.pageSweep([clerk, viewer, out], clerk, { db, navigate: async (s, p) => {
    if (s === out) return s.page.xas({ type: 'exception', result: 560 });
    if (p.page === 'Desk.Customer_Overview' && s === clerk) rows = B;                       // a row no page shows
    if (p.page === 'Desk.Booking_Open' && s === viewer) s.page.xas({ commits: ['18'], objects: [{ guid: '18', objectType: 'Desk.Booking' }] });
  } });
  I.allowRepeat('Desk.Booking_Open', 'a read mark, decided'); I.finish();
  const t = fs.readFileSync('$G/docs/progress/integrity.txt', 'utf8'); const l = t.split('\n');
  say('G5 the pages line counts pages, opens and refusals', l.some(x => /^pages: 5 of 6 opened without pressing anything, 10 page-role opens \(5 refused/.test(x)), l.filter(x => /^pages/.test(x)));
  say('G6 a data source that writes elsewhere fails the page for that role', l.some(x => /^fail: Desk.Customer_Overview page — clerk only opened/.test(x) && /Desk.Visit: 1 row/.test(x)), l.filter(x => /^fail/.test(x)));
  say('G6 a commit in the answer of the page own request fails it too', l.some(x => /^fail: Desk.Booking_Open page — viewer only opened the page and data changed: committed Desk.Booking/.test(x)), l.filter(x => /^fail/.test(x)));
  say('G7 a page that needs an object is owed by name, never passed', l.some(x => /^owed page: Desk.Booking_View — needs Booking/.test(x)) && !l.some(x => /^pass: Desk.Booking_View/.test(x)), 0);
  say('G8 a role the server refuses is no pass', !l.some(x => /^pass:.*planner/.test(x)), 0);
  say('G8 line 1 keeps the form the obligation reads', /^INTEGRITY: \d+ of \d+ write actions covered; \d+ of \d+ invariants asserted; 2 FAIL — RESULT: FAIL\$/.test(l[0]), l[0]);
})();
" > "$WORK/lib2.txt" 2>&1
while IFS= read -r l; do case "$l" in ok*) ok "${l#ok }" ;; bad*) bad "${l#bad }" ;; '{'*|INTEGRITY:*) ;; *) [ -n "$l" ] && bad "page case: $l" ;; esac; done < "$WORK/lib2.txt"

echo "== N1-N8: pages not opened, rows not read, another app, hidden values =="
N="$WORK/n"; mkdir -p "$N/bin"
# stands in for bin/mcp-call.py: prints captured answers. status.txt = `(app-status)` as recorded in ham/SMOKE-LINUX-11.16.1.md
grep -m1 '^(read (dry-run) (revisions 5 5) (value (app running (url' "$TK/ham/SMOKE-LINUX-11.16.1.md" > "$N/status.txt"; cp "$GX/rows-before.txt" "$N/rows.txt"
cat > "$N/bin/mcp-call.py" <<'EOF'
import os, sys
r = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); f = 'status.txt' if 'app-status' in sys.argv[2] else 'rows.txt'
sys.stdout.write(open(os.path.join(r, f), encoding='utf-8').read())
EOF
cat > "$WORK/n.js" <<'EOF'
const fs = require('fs'), path = require('path'); const [lib, root, mode] = process.argv.slice(2);
process.env.INTEGRITY_ROOT = root; if (mode === 'other') process.env.BASE = 'http://localhost:8099';
if (mode === 'same') process.env.BASE = 'http://127.0.0.1:8080/';
const I = require(lib); const p = I.plan(); I.invariant('INV-1', true, 'x');
const say = (n, c, x) => console.log((c ? 'ok ' : 'bad ') + n + (c ? '' : ' ' + JSON.stringify(x)));
const rep = () => { I.finish(); return fs.readFileSync(path.join(root, 'docs/progress/integrity.txt'), 'utf8').split('\n'); };
const user = who => ({ who, roles: [who], call: async () => ({ status: 200, json: {} }), page: { on() {}, off() {}, waitForLoadState: async () => {}, waitForFunction: async () => {}, waitForTimeout: async () => {}, evaluate: async (f, ws) => (Array.isArray(ws) ? true : '') } });
const rows = I.readRows(fs.readFileSync(path.join(root, 'rows.txt'), 'utf8')); const u = user('clerk');
(async () => {
  if (mode === 'none') { const l = rep();
    say('N1 0 of 2 planned pages opened: INCOMPLETE, not PASS', /1 of 1 invariants asserted; 0 FAIL — RESULT: INCOMPLETE$/.test(l[0]) && l.some(x => /^pages: 0 of 2 opened/.test(x)), l.slice(0, 4));
    say('N1 both pages owed by name', l.filter(x => /^owed page: M\.[AB] — not opened in this run/.test(x)).length === 2, l);
    I.exemptAction('M.B', 'not in this release'); const e = rep();
    say('N1 a name the plan does not know is refused, so it excuses nothing', (() => { try { I.exemptAction('M.Bee', 'typing error'); return false; } catch (x) { return /no page and no write action of that name/.test(x.message); } })() && !/Bee/.test(rep().join()), 0);
    I.exemptAction('M.A', 'not in this release'); const z = rep(); say('N1 all pages exempted: line 1 stays INCOMPLETE', /RESULT: INCOMPLETE$/.test(z[0]) && z.filter(x => /^not opened/.test(x)).length === 2, z);
    say('N1 an exempted page is `not opened:`, never `NOT DONE:` (that excuses a write action)', e.some(x => /^not opened: M\.B/.test(x)) && !e.some(x => /^NOT DONE/.test(x)) && e.filter(x => /^owed page/.test(x)).length === 1, e); }
  if (mode === 'all') { await I.pageSweep([u], u, { db: () => ({ rows, modules: ['Desk'] }), navigate: async () => {} }); const l = rep();
    say('N2 2 of 2 pages opened and measured: PASS', /RESULT: PASS$/.test(l[0]) && l.some(x => /^pages: 2 of 2 opened.*database rows of 4 entities \(modules Desk\)/.test(x)), l.slice(0, 5)); }
  if (mode === 'old') { delete p.pages; const l = rep(); say('N3 a plan without pages keeps its PASS', /RESULT: PASS$/.test(l[0]) && !l.some(x => /^owed page/.test(x)), l); }
  if (mode === 'lost') { let n = 0; await I.pageSweep([u], u, { db: () => (++n === 1 || n > 3 ? { rows } : { why: 'app-query did not answer: HTTP 409' }), navigate: async () => {} }); const l = rep();
    say('N4 the opening whose rows could not be read is owed with the reason', l.some(x => /^owed page: M\.A — opened by clerk, but the database rows could not be read: app-query did not answer: HTTP 409/.test(x)) && !l.some(x => /^pass: M\.A /.test(x)), l);
    say('N4 the pages line says it, and line 1 is INCOMPLETE', l.some(x => /^pages: 1 of 2 .*database rows NOT read after 1 opening/.test(x)) && /RESULT: INCOMPLETE$/.test(l[0]), l.slice(0, 5));
    say('N4 the next page is measured again', l.some(x => /^pass: M\.B page/.test(x)), l); }
  if (mode === 'late') { let n = 0; const B = I.readRows(fs.readFileSync(path.join(root, 'after.txt'), 'utf8'));
    await I.pageSweep([u], u, { db: () => (++n === 1 ? { rows } : n < 4 ? { why: 'x' } : { rows: B }), navigate: async () => {} }); const l = rep();
    say('N5 what changed during the unread opening is not blamed on the next page', !l.some(x => /^fail/.test(x)) && l.some(x => /^owed page: M\.A/.test(x)), l); }
  if (mode === 'first') { let n = 0; const F = { why: 'app-query did not answer: HTTP 409' };
    await I.pageSweep([u], u, { db: () => { n++; return F; }, navigate: async () => {} }); const l = rep();
    say('N9 the first read is tried twice, then the result is INCOMPLETE with the reason', n === 2 && /RESULT: INCOMPLETE$/.test(l[0]) && l.some(x => /^owed measurement: .*HTTP 409/.test(x)), [n, l]); }
  if (mode === 'retry') { let n = 0; await I.pageSweep([u], u, { db: () => (++n === 1 ? { why: 'HTTP 409' } : { rows }), navigate: async () => {} }); const l = rep();
    say('N9 a first read that works the second time: PASS, measured by rows', /RESULT: PASS$/.test(l[0]) && l.some(x => /^pages: .*measured by database rows/.test(x)), l); }
  if (mode === 'off') { process.env.INTEGRITY_DB = 'off'; await I.pageSweep([u], u, { navigate: async () => {} }); const l = rep();
    say('N9 INTEGRITY_DB=off is a choice: PASS, the pages line names it', /RESULT: PASS$/.test(l[0]) && l.some(x => /^pages: 2 of 2 .*commits and lists only \(INTEGRITY_DB=off\)/.test(x)), l); }
  if (mode === 'noaddr') { fs.writeFileSync(path.join(root, 'status.txt'), fs.readFileSync(path.join(root, 'status.txt'), 'utf8').replace(/ \(url "[^"]*"\)/, '')); const r = I.dbSnapshot();
    say('N9 an app that runs without an address: said so, no rows', !r.rows && /app gave no address/.test(r.why), r); }
  if (mode === 'same') { const r = I.dbSnapshot(); say('N6 the server runs the app at BASE (127.0.0.1 = localhost): rows, modules named', !!r.rows && r.modules.join() === 'M', r.why || r.modules); }
  if (mode === 'other') { const r = I.dbSnapshot(); say('N6 the server runs another app: no rows, both addresses named', !r.rows && /http:\/\/localhost:8080\/.*http:\/\/localhost:8099/.test(r.why), r);
    await I.pageSweep([u], u, { navigate: async () => {} }); const l = rep(); say('N6 the report says the rows were not used, and is INCOMPLETE', /RESULT: INCOMPLETE$/.test(l[0]) && l.some(x => /^pages: .*commits and lists only \(the MCP server's app is/.test(x)), l.slice(0, 5)); }
  if (mode === 'secret') { const A = { 'M.Api': new Map([['1', { Name: 'x', Password: 'Hunter-2x', 'ApiToken': 't0k-old', Status: 'a' }]]) }, B = { 'M.Api': new Map([['1', { Name: 'x', Password: 'Hunter-3y', 'ApiToken': 't0k-new', Status: 'b' }]]) };
    const d = I.dbDiff(A, B).join('; '); say('N7 dbDiff names the column and hides the value', /Password changed \(value hidden\)/.test(d) && /ApiToken changed \(value hidden\)/.test(d) && /Status "a"->"b"/.test(d) && !/Hunter|t0k/.test(d), d);
    const col = 'ApiToken', s = (t, v) => ({ counts: {}, entities: {}, tallies: { [`M.Api.${col}=${v}`]: 1 }, sums: {}, values: { ['M.Api#1.' + col]: v, 'M.Api#1.Status': t } }); const e = I.diff(s('a', 't0k-old'), s('b', 't0k-new')).join('; ');
    say('N7 diff (the admin lists) hides it too', /ApiToken changed \(value hidden\)/.test(e) && /Status a->b/.test(e) && !/t0k/.test(e), e);
    let n = 0; await I.pageSweep([u], u, { db: () => ({ rows: ++n === 1 ? A : B }), navigate: async () => {} }); rep();
    const all = fs.readFileSync(path.join(root, 'docs/integrity/results.jsonl'), 'utf8') + fs.readFileSync(path.join(root, 'docs/progress/integrity.txt'), 'utf8');
    say('N7 neither results.jsonl nor integrity.txt holds a value', /Password changed/.test(all) && !/Hunter|t0k/.test(all), all.slice(0, 400)); }
})();
EOF
: > "$WORK/n.txt"
for m in none all old lost late first retry off noaddr same other secret; do
  mkdir -p "$WORK/n-$m/docs/integrity"; cp -r "$N/bin" "$N/status.txt" "$N/rows.txt" "$WORK/n-$m/"; cp "$GX/rows-after.txt" "$WORK/n-$m/after.txt"
  printf '{"writeActions": [], "invariants": [{"id": "INV-1", "kind": "custom", "rule": "x"}], "operations": {}, "modules": [], "pages": [{"page": "M.A", "params": [], "widgets": [], "sources": []}, {"page": "M.B", "params": [], "widgets": [], "sources": []}]}' > "$WORK/n-$m/docs/integrity/plan.json"
  node "$WORK/n.js" "$TK/project-bin/integrity-lib.js" "$WORK/n-$m" "$m" > "$WORK/n-$m/out.txt" 2> "$WORK/n-$m/err.txt" || printf 'bad N %s exited non-zero\n' "$m" >> "$WORK/n.txt"
  grep -v '^owed measurement: ' "$WORK/n-$m/out.txt" >> "$WORK/n.txt"
  sed "s/^/bad N $m stderr: /" "$WORK/n-$m/err.txt" >> "$WORK/n.txt"
  # the gate on the same report (given one covered write action: 0 of 0 is its own case)
  case "$m" in same|noaddr) ;; *)
    cp "$WORK/n-$m/docs/progress/integrity.txt" "$R"; printf 'INTEGRITY: 1 of 1 write actions covered;%s\n' "$(head -1 "$R" | sed 's/^[^;]*;//')" > "$R.1"; sed 1d "$R" >> "$R.1"; mv "$R.1" "$R"; l="$(bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation integrity ' | tr '\n' ' ')"
    case "$m:$l" in
      off:*PASS*"commits and lists only"*INTEGRITY_DB=off*) ok "N10 off: the gate passes and names the weaker measurement" ;;
      all:*PASS*|old:*PASS*|retry:*PASS*|secret:*FAIL*"value hidden"*) ok "N10 $m: the gate passes (secret: the failed page, no value)" ;;
      none:*INCOMPLETE*"0 of 2 pages opened, 2 not opened"*) ok "N10 none: every page exempted, none opened: the gate does not pass" ;;
      lost:*INCOMPLETE*|late:*INCOMPLETE*) ok "N10 $m: the gate does not pass" ;;
      first:*INCOMPLETE*"HTTP 409"*|other:*INCOMPLETE*"app is http"*) ok "N10 $m: the gate does not pass and says why" ;;
      *) bad "N10 $m: $l" ;; esac ;; esac
  [ "$m" = secret ] && { grep -qE 'Hunter|t0k' "$WORK/n.txt" && bad "N8 a value reached the console" || ok "N8 no value on the console"; }
done
while IFS= read -r l; do case "$l" in ok*) ok "${l#ok }" ;; bad*) bad "${l#bad }" ;; '{'*|INTEGRITY:*) ;; *) [ -n "$l" ] && bad "N: $l" ;; esac; done < "$WORK/n.txt"

echo "== S1-S4: a run that breaks off, and the gate's words =="
cat > "$WORK/fake-pw.js" <<'EOF'
// stands in for Playwright: every page method answers, nothing is rendered
const page = new Proxy({}, { get: (t, k) => (k === 'then' ? undefined : k === 'on' ? () => {} : k === 'waitForURL' ? async () => { if (process.env.NOLOGIN) throw new Error('x'); } : async () => '') });
module.exports = { chromium: { launch: async () => ({ newContext: async () => ({ newPage: async () => page, close: async () => {} }), close: async () => {} }) } };
EOF
sgate() { sed '1s/ 0 of 0 write/ 1 of 1 write/' "$1" > "$R"; bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation integrity ' | tr '\n' ' '; }   # 0 of 0 is its own case
srun() { S1="$WORK/s-$1"; mkdir -p "$S1/bin" "$S1/tests" "$S1/docs/integrity"; cp "$WORK/n-all/docs/integrity/plan.json" "$S1/docs/integrity/"; echo '{"admin":"boss"}' > "$S1/tests/users.json"
  [ -z "$2" ] || printf '%s\n' "$2" > "$S1/tests/integrity.js"
  out="$(INTEGRITY_ROOT="$S1" PLAYWRIGHT_PATH="$WORK/fake-pw.js" DEMO_PW=Zomer-12x NOLOGIN="${3:-}" node "$TK/project-bin/integrity-lib.js" run 2>&1)"; src=$?; T1="$S1/docs/progress/integrity.txt"; }
srun own 'module.exports = async I => {
  I.invariant("INV-1", true, "x");
  throw new Error("no Post button for Zomer-12x\n  - fill(\"Zomer-12x\")");
};'
[ $src = 2 ] && head -1 "$T1" | grep -q 'RESULT: INCOMPLETE$' && grep -qxF 'stopped: tests/integrity.js line 3: no Post button for <password>' "$T1" && ! grep -rq 'Zomer-12x' "$S1/docs" && ! grep -q 'Zomer-12x' <<<"$out" \
  && ok "S1 an error in tests/integrity.js: the file, the line and the reason are in integrity.txt, no password" || bad "S1 rc $src: $out $(cat "$T1")"
l="$(sgate "$T1")"; case "$l" in *INCOMPLETE*"stopped before its end: tests/integrity.js line 3"*) ok "S2 the gate gives the reason" ;; *) bad "S2 $l" ;; esac
srun nologin "" 1; grep -q '^stopped: no session could sign in' "$T1" && ok "S3 nobody could sign in: said in integrity.txt" || bad "S3 $out $(cat "$T1")"
printf 'INTEGRITY: 1 of 1 write actions covered; 1 of 1 invariants asserted; 0 FAIL — RESULT: PASS\nstopped: x\n' > "$WORK/s.txt"; l="$(sgate "$WORK/s.txt")"; case "$l" in *INCOMPLETE*"stopped before its end: x"*) ok "S3 a stopped run is no pass, whatever line 1 says" ;; *) bad "S3 gate: $l" ;; esac
l="$(sgate "$WORK/n-first/docs/progress/integrity.txt")"
case "$l" in *"BRD invariant owes"*|*"Stage 2 gap"*) bad "S4 an unread database is called a missing invariant: $l" ;; *INCOMPLETE*"INTEGRITY_DB=off"*"HTTP 409"*"see docs/progress/integrity.txt"*) ok "S4 rows not read: the gate names INTEGRITY_DB=off first and says nothing about invariants" ;; *) bad "S4 $l" ;; esac
grep -q '^owed measurement: INTEGRITY_DB=off' "$WORK/n-first/out.txt" && ok "S4 the owed measurement is on the console" || bad "S4 console: $(cat "$WORK/n-first/out.txt")"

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
