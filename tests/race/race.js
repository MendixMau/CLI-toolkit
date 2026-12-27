// T-33, BR-51: two sessions press at the same moment; each action is carried out once. node tests/race/race.js [rounds]
// Both submits are held at the browser until both are there, then let go together. The count comes from the database.
const H = require('../h.js'), { X } = require('../journeys.js'), db = require('../db.js');
const { U, login, logout, step, menu, pickCombo, day, show } = H;
const lines = (no, ...ev) => db.q(`SELECT * FROM FoodSafety.AuditLine WHERE RecordNumber = '${no}'`).filter(r => ev.includes(r.Event)).length;
const n = (e, w) => +Object.values(db.q(`SELECT COUNT(*) AS N FROM FoodSafety.${e} WHERE ${w}`)[0])[0];
function gate(count) { let open, here = 0; const all = new Promise(r => { open = r; }); setTimeout(() => open(), 9000);
  return async p => p.route('**/xas/**', async r => { const b = r.request().postData() || ''; if (!/"action":"(runtimeOperation|executeaction)"/.test(b)) return r.continue(); if (++here >= count) open(); await all; await r.continue().catch(() => {}); }); }
async function together(a, b, fa, fb = fa) { const g = gate(2); await g(a); await g(b); const r = await Promise.allSettled([fa(a), fb(b)]); await a.unroute('**/xas/**'); await b.unroute('**/xas/**'); await a.waitForTimeout(1200); return r.map(x => x.status).join(); }
const yes = c => async p => H.yes(p, c), press = b => async p => { await H.w(p, b).click({ timeout: 9000 }); await H.settle(p, 1200); };
const msg = async p => X.flat(await p.locator('.modal-dialog:visible, .mx-dialog:visible').allInnerTexts().then(t => t.join(' ')).catch(() => ''));
async function duel(name, ua, ub, prep, act, count, act2, prep2) {
  const a = await login(ua), b = await login(ub);
  await step('T-33', name, `round ${round}`, a.page, async () => { await prep(a.page); await (prep2 || prep)(b.page); await together(a.page, b.page, act, act2); const c = await count(), m = [await msg(a.page), await msg(b.page)], refused = m.filter(x => /changed|already|being handed in|not possible|no longer|open inspection|busy|under way/i.test(x)).length;
    console.log(`   ${name}: ${JSON.stringify(c)} | ${m.map(x => x.slice(-140)).join(' || ')}`); return (c === true && refused >= 1) || JSON.stringify(c) + ' refusals ' + m.join(' || '); });
  await logout(a); await logout(b);
}
let round = 0;
const is = (got, want) => got === want || `${got}, expected ${want}`;
async function one() {
  const act = no => p => X.actionPage(p, no);
  const north = async () => {
  await duel('UC-04 plan', U.lead, U.leadConflict, async p => { await menu(p, 'Inspections'); await H.click(p, 'btnPlanInspection'); await pickCombo(p, 'fldEstablishment', 'Corner Deli'); await H.fill(p, 'fldPlannedDate', show(X.nextWork(4))); }, press('btnSavePlan'), () => is(n('Inspection', "FoodSafety.Inspection_Establishment/FoodSafety.Establishment/Code = 'E-007'"), 1));
  await duel('UC-17 extension', U.lead, U.leadConflict, act('A-0003'), press('btnGrantExtension'), () => is(lines('A-0003', 'Granted', 'Refused'), 1), press('btnSubmitRefuseExtension'), async p => { await act('A-0003')(p); await H.click(p, 'btnRefuseExtension'); await H.fill(p, 'fldReasonText', 'Not needed'); });
  await duel('UC-15 verify', U.lead, U.inspector, async p => { await act('A-0004')(p); await H.click(p, 'btnVerify'); }, yes('Verify'), () => is(lines('A-0004', 'Verified', 'Rejected'), 1));
  await duel('UC-14 report', U.contactPetra, U.contactPetra, async p => { await X.myAction(p, 'A-0005'); await H.click(p, 'btnReportAsDone'); await H.fill(p, 'fldCompletionNote', 'Labels printed'); }, press('btnSave'), () => is(lines('A-0005', 'Reported done'), 1));
  };
  const south = async () => {
  await duel('UC-12 approve', U.leadSouth, U.leadSouth2, async p => { await X.inspection(p, 'I-0007'); await H.click(p, 'btnApprove'); }, yes('Approve'), () => { const a = lines('I-0007', 'Approved'), b = n('CorrectiveAction', "FoodSafety.CorrectiveAction_Inspection/FoodSafety.Inspection/InspectionNumber = 'I-0007'"); return is(a + ' and ' + b, '1 and 1'); });
  const t = await login(U.inspectorSouth), v = await login(U.inspectorSouth); let no;
  await step('T-33', 'UC-09 hand in', `round ${round}`, t.page, async () => { await X.lab('requests', undefined, 'DELETE'); await X.inspection(t.page, 'I-0008'); no = await X.addSample(t.page, 'Cold soup', 'LISTERIA'); await X.openSample(v.page, 'I-0008', no); await together(t.page, v.page, press('btnHandIn')); const c = (await X.calls()).filter(x => x.body && x.body.sampleNumber === no); const l = lines(no, 'Handed in'); console.log('   UC-09: calls ' + c.length + ', lines ' + l + ' | ' + await msg(t.page) + ' || ' + await msg(v.page)); return (c.length === 1 && l === 1) || c.length + ' calls, ' + l + ' lines'; });
  await logout(t); await logout(v);
  await duel('UC-18 create', U.legal, U.legalConflict, p => X.inspection(p, 'I-0004'), press('btnCreatePenalty'), () => is(n('Penalty', "FoodSafety.Penalty_Inspection/FoodSafety.Inspection/InspectionNumber = 'I-0004'"), 1));
  await duel('UC-19 approve', U.legalConflict, U.legal, async p => { await X.penalty(p, 'P-0002'); await H.click(p, 'btnApprove'); }, yes('Approve'), () => is(lines('P-0002', 'First approval', 'Withdrawn'), 1), press('btnSubmitWithdrawPenalty'), async p => { await X.penalty(p, 'P-0002'); await H.click(p, 'btnWithdraw'); await H.fill(p, 'fldReasonText', 'Typing error'); });
  };
  await Promise.all([north(), south()]);   // two lanes: 5 of the 6 seats of the trial licence
}
let red = 0; const log = console.log; console.log = (...a) => { if (/"result":"(FAIL|SKIPPED)"/.test(String(a[0]))) red++; log(...a); };
(async () => { const rounds = +(process.argv[2] || 3);
  for (round = 1; round <= rounds; round++) { db.seed(); await X.lab('reset', {}); await H.start(); await one(); await H.stop(); } log(`race: ${red ? red + ' red' : 'PASS'}`); process.exit(red ? 1 : 0); })().catch(e => { log('race: ' + e.message); process.exit(1); });
