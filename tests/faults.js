// Fault journeys T-26 to T-32: bad input, wrong role or owner, stale tab, Back, direct address, delete scope, two approvals.
module.exports = (H, X) => {
const { U, login, logout, step, menu, pickCombo, day, show } = H; const T = {}; const BASE = process.env.BASE || 'http://localhost:8080';
const est = async (p, no) => { await menu(p, 'Establishments'); await H.fill(p, 'gridEstablishmentsFilter1', no); await H.settle(p, 900); await H.open(p, 'gridEstablishments', no); };
const popup = async p => X.flat((await p.locator('.modal-dialog:visible, .mx-dialog:visible').allInnerTexts()).join(' '));
const pathOf = p => new URL(p.url()).pathname;
T['T-26'] = async () => {
  const s = await login(U.lead), p = s.page;
  await step('T-26', 'input', 'only spaces and a text of 300 characters are refused at the field, what was typed stays', p, async () => { await menu(p, 'Establishments'); await H.click(p, 'btnAddEstablishment'); await H.fill(p, 'fldName', '   '); await H.fill(p, 'fldAddress', 'x'.repeat(300)); await pickCombo(p, 'fldEstablishmentType', 'Shop'); await pickCombo(p, 'fldRiskClass', 'Low'); await pickCombo(p, 'fldSizeClass', 'Small'); await H.click(p, 'btnSave'); const f = await H.field(p); const v = await H.w(p, 'fldAddress').locator('input').inputValue(); return (/name/i.test(f) && await H.has(p, 'btnSave') && (v.length < 300 || /address/i.test(f))) || f + v.length; });
  await step('T-26', 'input', 'markup is shown as text, and Save pressed twice adds one establishment', p, async () => { await H.fill(p, 'fldName', '<b>Twice</b> Bistro'); await H.fill(p, 'fldAddress', '2 Double Street'); await H.w(p, 'btnSave').dblclick(); await H.settle(p, 1500); await menu(p, 'Establishments'); await H.fill(p, 'gridEstablishmentsFilter1', 'Twice'); await H.settle(p, 900); const t = await H.rows(p, 'gridEstablishments').allInnerTexts(); return (t.length === 1 && t[0].includes('<b>Twice</b> Bistro')) || t.length + t.join(); });
  await step('T-26', 'input', 'a date that is no date is not saved', p, async () => { await menu(p, 'Inspections'); await H.click(p, 'btnPlanInspection'); await pickCombo(p, 'fldEstablishment', 'Corner Deli'); await H.fill(p, 'fldPlannedDate', '31 Feb 2027'); await H.click(p, 'btnSavePlan'); const f = await H.field(p); const open = await H.has(p, 'btnSavePlan'); await X.cancelForm(p); return (open && f.length > 3) || f; });
  await logout(s);
  await X.lab('requests', undefined, 'DELETE'); const t = await login(U.inspectorSouth), q = t.page;
  await step('T-26', 'twice', 'hand in pressed twice gives one call and one request id', q, async () => { await X.inspection(q, 'I-0008'); const no = await X.addSample(q, 'Rice', 'LISTERIA'); await H.w(q, 'btnHandIn').dblclick(); await H.settle(q, 2000); const c = (await X.calls()).filter(x => x.body && x.body.sampleNumber === no); return c.length === 1 || c.length + ' calls'; });
  await logout(t);
};
// ---- the same call from somebody else ----
const token = new WeakMap();
const watch = p => p.on('request', r => { const h = r.headers()['x-csrf-token']; if (h) token.set(p, h); });
async function capture(p, act) { let got; await p.route('**/xas/**', async r => { const b = r.request().postData() || ''; if (/"action":"runtimeOperation"/.test(b) && !got) { got = b; return r.abort(); } return got ? r.abort() : r.continue(); }); await act(); await p.waitForTimeout(700); await p.unroute('**/xas/**'); await p.goto(BASE + '/', { waitUntil: 'networkidle' }); return got; }
async function replay(user, bodyText) { const s = await login(user), p = s.page; watch(p); await p.reload({ waitUntil: 'networkidle' }); await H.settle(p, 500); const r = await p.evaluate(async ([b, t]) => { const x = await fetch('/xas/', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Csrf-Token': t }, body: b }); return { status: x.status, text: (await x.text()).slice(0, 600) }; }, [bodyText, token.get(p)]); await logout(s); return r; }
T['T-27'] = async () => {
  const db = require('./db.js'); const NO = { Inspection: 'InspectionNumber', CorrectiveAction: 'ActionNumber', Penalty: 'PenaltyNumber' }; const state = (e, no) => db.q(`SELECT State FROM FoodSafety.${e} WHERE ${NO[e]} = '${no}'`)[0].State; const count = () => +Object.values(db.q('SELECT COUNT(*) AS N FROM FoodSafety.AuditLine')[0])[0];
  const cases = [
    ['approve', U.leadSouth, async p => { await X.inspection(p, 'I-0007'); await H.click(p, 'btnApprove'); return () => p.locator('.mx-dialog button, .modal-dialog button').filter({ hasText: /^\s*Approve\s*$/ }).last().click(); }, [U.inspectorSouth, U.lead, U.contactOliver, U.auditor, U.admin], 'Inspection', 'I-0007'],
    ['verify', U.inspector, async p => { await X.actionPage(p, 'A-0004'); await H.click(p, 'btnVerify'); return () => p.locator('.mx-dialog button, .modal-dialog button').filter({ hasText: /^\s*Verify\s*$/ }).last().click(); }, [U.inspectorConflict, U.inspectorSouth, U.contactPetra, U.legal], 'CorrectiveAction', 'A-0004'],
    ['report', U.contactPetra, async p => { await X.myAction(p, 'A-0005'); await H.click(p, 'btnReportAsDone'); await H.fill(p, 'fldCompletionNote', 'Labels printed'); return () => H.w(p, 'btnSave').click(); }, [U.contactOliver, U.contactNone, U.lead], 'CorrectiveAction', 'A-0005'],
    ['approve penalty', U.legalConflict, async p => { await X.penalty(p, 'P-0002'); await H.click(p, 'btnApprove'); return () => p.locator('.mx-dialog button, .modal-dialog button').filter({ hasText: /^\s*Approve\s*$/ }).last().click(); }, [U.legal, U.leadSouth, U.auditor], 'Penalty', 'P-0002'],
  ];
  for (const [name, owner, prep, others, ent, no] of cases) {
    const s = await login(owner), p = s.page; let b;
    await step('T-27', name, 'the call is caught before it is sent', p, async () => { const go = await prep(p); b = await capture(p, go); return !!b || 'nothing caught'; }); await logout(s); if (!b) continue;
    const s0 = state(ent, no), n0 = count();
    for (const o of others) await step('T-27', name, `sent by ${o}: refused, nothing changes`, null, async () => { const r = await replay(o, b); const s1 = state(ent, no), n1 = count(); return (s1 === s0 && n1 === n0) || `${r.status} ${s0} to ${s1}, ${n1 - n0} lines`; });
    await step('T-27', name, `the same call by ${owner} works`, null, async () => { const r = await replay(owner, b); const s1 = state(ent, no); return (s1 !== s0) || `${r.status} still ${s1} ${r.text}`; });
  }
  const s = await login(U.leadSouth), p = s.page; let read; p.on('response', async r => { const b = r.request().postData() || ''; if (/"action":"runtimeOperation"/.test(b) && !read) { const t = await r.text().catch(() => ''); if (t.includes('I-0010') && t.includes('Grand Regent')) read = b; } });
  await step('T-27', 'read', 'an inspection read by id gives nothing to other districts and contacts', p, async () => { await X.inspection(p, 'I-0010'); await H.settle(p, 900); if (!read) return 'no read caught'; const ok = await replay(U.leadSouth, read), bad = []; for (const o of [U.lead, U.contactOliver, U.legalConflict, U.admin]) { const r = await replay(o, read); if (r.text.includes('I-0010')) bad.push(o); } return (ok.text.includes('I-0010') && !bad.length) || `control ${ok.text.includes('I-0010')}, seen by ${bad}`; }); await logout(s);
};
T['T-28'] = async () => {
  const two = async (row, name, ua, ub, open, first, second, check) => { const a = await login(ua), b = await login(ub); await step('T-28', row, name, b.page, async () => { await open(a.page); await open(b.page); await first(a.page); await H.click(a.page, 'btnSave'); if (await H.has(a.page, 'btnSave')) return 'the first one could not save: ' + await H.field(a.page); await second(b.page); await H.click(b.page, 'btnSave'); const m = await H.field(b.page) + await popup(b.page); return (/changed/i.test(m) && await check(a.page)) || m; }); await logout(a); await logout(b); };
  await two('establishment', 'the second save is refused and overwrites nothing', U.lead, U.lead, async p => { await est(p, 'E-002'); await H.click(p, 'btnChange'); }, p => H.fill(p, 'fldAddress', '1 First Quay'), p => H.fill(p, 'fldAddress', '2 Second Quay'), async p => { await est(p, 'E-002'); const t = await H.text(p, 'establishmentView'); return t.includes('1 First Quay') && !t.includes('2 Second Quay'); });
  await two('settings', 'two administrators change the settings', U.admin, U.admin2, async p => { await menu(p, 'Administration'); await H.click(p, 'btnOpenSettings'); }, p => H.fill(p, 'fldRateMinor', '46'), p => H.fill(p, 'fldRateMinor', '47'), async p => { await menu(p, 'Administration'); await H.click(p, 'btnOpenSettings'); return await H.w(p, 'fldRateMinor').locator('input').inputValue() === '46'; });
  await two('question', 'two administrators change the same question', U.admin, U.admin2, async p => { await menu(p, 'Checklist'); await H.open(p, 'gridVersions', 'Draft'); await H.row(p, 'gridDraftQuestions', 'allergen').locator('.mx-name-btnChangeQuestion').first().click(); await H.settle(p, 700); }, p => H.fill(p, 'fldPoints', '11'), p => H.fill(p, 'fldPoints', '12'), async p => /\b11\b/.test(await H.row(p, 'gridDraftQuestions', 'allergen').first().innerText()));
  const a = await login(U.leadSouth), b = await login(U.leadSouth2);
  await step('T-28', 'state', 'approving an inspection that a colleague returned is refused', b.page, async () => { for (const p of [a.page, b.page]) await X.inspection(p, 'I-0007'); await H.click(a.page, 'btnReturn'); await H.reason(a.page, 'ReturnInspection', 'Look at Q5'); await H.click(b.page, 'btnApprove'); await H.yes(b.page, 'Approve'); const m = await X.refusal(b.page); await X.inspection(b.page, 'I-0007'); return (/changed/i.test(m) && X.has(await H.text(b.page, 'inspectionView'), 'In progress')) || m; }); await logout(a); await logout(b);
};
T['T-29'] = async () => {
  const s = await login(U.inspectorSouth), p = s.page;
  await step('T-29', 'back', 'Back after submitting shows no form that submits again', p, async () => { await X.inspection(p, 'I-0008'); for (let i = 0; i < 8; i++) await X.answer(p, i, 'Compliant'); await H.click(p, 'btnSubmitInspection'); await H.yes(p, 'Submit'); if (!/Submitted/.test(await H.text(p, 'inspectionView'))) return 'not submitted'; await p.goBack(); await H.settle(p, 1200); await p.goForward().catch(() => {}); await H.settle(p, 1200); const again = await H.has(p, 'btnSubmitInspection'); if (again) { await H.click(p, 'btnSubmitInspection'); await H.yes(p, 'Submit'); } return !again || await popup(p); });
  await logout(s); const a = await login(U.auditor); await step('T-29', 'audit', 'one line Submitted', a.page, async () => { const l = (await X.audit(a.page, 'I-0008')).filter(x => /Submitted/.test(x)); return l.length === 1 || l.length + ' lines'; }); await logout(a);
};
T['T-30'] = async () => {
  const addr = {}; const take = async (u, list) => { const s = await login(u); for (const [k, f] of list) { await f(s.page); await H.settle(s.page, 500); addr[k] = [pathOf(s.page), u]; } await logout(s); };
  await step('T-30', 'collect', 'the right role opens the pages', null, async () => {
    await take(U.leadSouth, [['I-0010', p => X.inspection(p, 'I-0010')], ['A-0008', p => X.actionPage(p, 'A-0008')], ['P-0003', p => X.penalty(p, 'P-0003')], ['E-006', p => est(p, 'E-006')], ['Dashboard', p => menu(p, 'Dashboard')], ['Conflicts', p => menu(p, 'Conflicts')]]);
    await take(U.admin, [['Administration', p => menu(p, 'Administration')], ['Checklist', p => menu(p, 'Checklist')], ['Contact links', async p => { await menu(p, 'Administration'); await H.click(p, 'btnOpenContactLinks'); }], ['Laboratory log', p => menu(p, 'Laboratory log')], ['Audit trail', p => menu(p, 'Audit trail')]]);
    const bad = Object.entries(addr).filter(([, v]) => !v[0].startsWith('/p/')); return (!bad.length && new Set(Object.values(addr).map(v => v[0])).size === Object.keys(addr).length) || JSON.stringify(addr); });
  const check = async (u, keys, want) => { const s = await login(u), p = s.page; await step('T-30', 'open', `${u}: ${want ? 'sees' : 'does not see'} ${keys.join(', ')}`, p, async () => { const wrong = []; for (const k of keys) { await p.goto(BASE + addr[k][0], { waitUntil: 'networkidle' }); await H.settle(p, 700); const t = X.flat(await p.locator('body').innerText()), at = pathOf(p) === addr[k][0]; const see = /^[IAPE]-/.test(k) ? t.includes(k) : at && await p.locator('.sp-page:visible').count() > 0; if (see !== want) wrong.push(k + ': ' + t.slice(0, 120)); } return !wrong.length || wrong.join(' # '); }); await logout(s); };
  const admin = ['Administration', 'Checklist', 'Contact links', 'Laboratory log', 'Audit trail'];
  await check(U.leadSouth, ['I-0010', 'A-0008', 'P-0003', 'E-006', 'Dashboard'], true);
  await check(U.lead, ['I-0010', 'A-0008', 'P-0003', 'E-006', ...admin], false); await check(U.legalConflict, ['I-0010', 'A-0008', 'P-0003', 'Dashboard'], false);
  await check(U.inspector, ['I-0010', 'A-0008', 'Dashboard', ...admin], false); await check(U.contactOliver, ['I-0010', 'A-0008', 'P-0003', 'E-006', 'Dashboard', 'Conflicts', ...admin], false); await check(U.admin, ['I-0010', 'A-0008', 'P-0003', 'Dashboard'], false); await check(U.auditor, ['I-0010', 'A-0008', 'P-0003', 'E-006', 'Dashboard', 'Conflicts', ...admin], true);
};
T['T-31'] = async () => {
  const s = await login(U.admin), p = s.page;
  await step('T-31', 'remove', 'removing a question takes that row only, and no other version changes', p, async () => { await menu(p, 'Checklist'); await H.open(p, 'gridVersions', 'Draft'); const n0 = await H.rows(p, 'gridDraftQuestions').count(); await H.row(p, 'gridDraftQuestions', 'allergen').locator('.mx-name-btnRemoveQuestion').first().click(); await H.yes(p, 'Remove'); const t = (await H.rows(p, 'gridDraftQuestions').allInnerTexts()).map(X.flat); await menu(p, 'Checklist'); const v = X.flat(await H.text(p, 'gridVersions')); return (n0 === 9 && t.length === 8 && !t.join().includes('allergen') && /2 Active 8/.test(v) && /1 Retired 6/.test(v)) || [n0, t.length, v].join('|'); });
  await logout(s);
};
T['T-32'] = async () => {
  const db = require('./db.js'); const st = no => db.q(`SELECT State FROM FoodSafety.Penalty WHERE PenaltyNumber = '${no}'`)[0].State; let no, first, second;
  const approve = p => () => p.locator('.mx-dialog button, .modal-dialog button').filter({ hasText: /^\s*Approve\s*$/ }).last().click();
  db.app(`(execute-app-oql! "UPDATE FoodSafety.Settings SET SecondApprovalThreshold = 100")`);
  const f = await login(U.legal), p = f.page; await step('T-32', 'propose', 'the proposer gets no approve button', p, async () => { await X.inspection(p, 'I-0004'); await H.click(p, 'btnCreatePenalty'); no = await X.numberOf(p, 'pageTitle', 'P'); await H.click(p, 'btnChange'); await H.fill(p, 'fldMotivation', 'Not repaired in time'); await H.click(p, 'btnSave'); await H.click(p, 'btnPropose'); await H.yes(p, 'Propose'); return !await H.has(p, 'btnApprove') && await H.has(p, 'btnWithdraw'); }); await logout(f);
  const h = await login(U.legalConflict), q = h.page; await step('T-32', 'first', 'the call of another legal officer is caught', q, async () => { await X.penalty(q, no); await H.click(q, 'btnApprove'); first = await capture(q, approve(q)); return !!first; }); await logout(h);
  await step('T-32', 'first', 'the proposer sends it: refused', null, async () => { await replay(U.legal, first); return st(no) === 'Proposed' || st(no); });
  await step('T-32', 'first', 'the other legal officer sends it: waits for the second approval', null, async () => { await replay(U.legalConflict, first); return st(no) === 'AwaitingSecond' || st(no); });
  const b = await login(U.leadConflict), r = b.page; await step('T-32', 'second', 'the call of the second lead is caught', r, async () => { await X.penalty(r, no); await H.click(r, 'btnApprove'); second = await capture(r, approve(r)); return !!second; }); await logout(b);
  for (const u of [U.legalConflict, U.legal, U.lead]) await step('T-32', 'second', `${u} sends it: refused`, null, async () => { await replay(u, second); return st(no) === 'AwaitingSecond' || st(no); });
  await step('T-32', 'second', 'another team lead sends it: Approved', null, async () => { const x = await replay(U.leadConflict, second); return st(no) === 'Approved' || st(no) + x.text; });
};
return T; };
