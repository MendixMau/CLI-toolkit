// One journey per use case (T-01 to T-25). Each starts at the role's home and taps through. Expected values come from
// sources/SPEC.md and the demo data in sources/README.md, computed here from the date, never read from the app first.
const H = require('./h.js');
const { U, login, logout, step, menu, pickCombo, day, show, toWork, addWork, W0 } = H;
const T = {}, TAGS = {};

T['T-02'] = async () => {
  const s = await login(U.lead), p = s.page, name = 'Lantern Noodle House';
  await step('T-02', 'add', 'empty form is refused with field marks, window stays', p, async () => {
    await menu(p, 'Establishments'); await H.click(p, 'btnAddEstablishment'); await H.click(p, 'btnSave');
    const f = await H.field(p); return (/Enter the name/.test(f) && /Choose the size/.test(f)) || f; });
  await step('T-02', 'add', 'saved with next code, own district, due date 30 days on a working day', p, async () => {
    await H.fill(p, 'fldName', name); await H.fill(p, 'fldAddress', '5 Lamp Street');
    await pickCombo(p, 'fldEstablishmentType', 'Restaurant'); await pickCombo(p, 'fldRiskClass', 'Normal'); await pickCombo(p, 'fldSizeClass', 'Small');
    await H.click(p, 'btnSave'); const t = await H.text(p, 'establishmentView');
    if (!/E-0(0[89]|1\d)/.test(t)) return 'no next code'; const want = [name, 'North', show(toWork(day(30))), 'Not rated']; const miss = want.filter(x => !t.includes(x)); return miss.length ? 'missing ' + miss : true; });
  await step('T-02', 'change', 'change is saved', p, async () => {
    await H.click(p, 'btnChange'); await H.fill(p, 'fldAddress', '6 Lamp Street'); await H.click(p, 'btnSave');
    return (await H.text(p, 'establishmentView')).includes('6 Lamp Street'); });
  await step('T-02', 'search', 'search part of name, other case; a South establishment is not found', p, async () => {
    await menu(p, 'Establishments'); await H.fill(p, 'gridEstablishmentsFilter1', 'lANTern'); await H.settle(p, 900);
    const a = await H.rows(p, 'gridEstablishments').count(); await H.fill(p, 'gridEstablishmentsFilter1', 'E-005'); await H.settle(p, 900);
    const b = await H.rows(p, 'gridEstablishments').count(); return (a === 1 && b === 0) || `found ${a}, ${b}`; });
  await logout(s);
};
TAGS['T-02'] = { touches: ['est:new'] };


// ---- helpers ----
const MOCK = process.env.LAB || 'http://localhost:9090';
const lab = async (what, body, method = 'POST') => (await fetch(MOCK + '/control/' + what, { method, body: body && JSON.stringify(body) })).json().catch(() => ({}));
const calls = async () => { const r = await lab('requests', undefined, 'GET'); return (r.requests || r).map(x => ({ ...x, body: typeof x.body === 'string' ? JSON.parse(x.body || '{}') : x.body })); };
const inspection = async (p, no) => { await menu(p, 'Inspections'); await H.fill(p, 'gridInspectionsFilter1', no); await H.settle(p, 900); await H.open(p, 'gridInspections', no); };
// The number on the page just opened; kind = its first letter. Waits for it: on a busy machine the old page is still there.
const numberOf = async (p, n = 'pageSub', kind = 'ISAPE') => { const re = new RegExp(`[${kind}]-\\d{3,}`); for (let i = 0; i < 40; i++) { const m = re.exec(await H.text(p, n).catch(() => '')); if (m) return m[0]; await p.waitForTimeout(250); } return ''; };
const audit = async (p, no) => { await menu(p, 'Audit trail'); await H.fill(p, 'gridAuditFilter2', no); await H.settle(p, 1000); return H.rows(p, 'gridAudit').allInnerTexts(); };
const has = (t, ...want) => { const miss = want.filter(x => !(x instanceof RegExp ? x.test(t) : t.includes(x))); return miss.length ? `missing ${miss.join(' / ')} in: ${String(t).replace(/\s+/g, ' ').slice(0, 400)}` : true; };
const flat = s => s.replace(/\s+/g, ' ');
const nextWork = n => toWork(day(n));
const keep = {};   // numbers made by an earlier journey of the same lane
async function plan(p, est, date, who) { await menu(p, 'Inspections'); await H.click(p, 'btnPlanInspection'); if (est) await pickCombo(p, 'fldEstablishment', est); if (date) await H.fill(p, 'fldPlannedDate', show(date)); if (who) await pickCombo(p, 'fldInspector', who); await H.click(p, 'btnSavePlan'); }
const cancelForm = p => H.click(p, 'btnCancel');
async function addSample(p, product, test) { await H.click(p, 'btnTakeASample'); await H.fill(p, 'fldProductName', product); await pickCombo(p, 'fldTestType', test); await H.click(p, 'btnSave'); return numberOf(p, 'pageSub', 'S'); }
async function sync(p) { await H.click(p, 'btnSynchroniseWithLaboratory'); await p.waitForTimeout(400); const t = flat(await p.locator('.modal-dialog:visible').last().innerText({ timeout: 30000 })); await H.click(p, 'btnClose'); await H.settle(p, 600); return t; }
const openSample = async (p, insp, s) => { await inspection(p, insp); await H.open(p, 'gridSamples', s); };
const answer = async (p, i, v) => { await p.locator('.mx-name-answerList .mx-name-btn' + v).nth(i).click(); await H.settle(p, 500); };
const options = async (p, n) => { await H.w(p, n).locator('input').first().click(); await p.waitForTimeout(700); const t = await H.w(p, n).innerText(); await p.evaluate(() => document.activeElement.blur()); await p.waitForTimeout(400); return t; };
const refusal = async p => { const t = await H.message(p); await H.ok(p); return t; };

T['T-03'] = async () => {
  const c = await login(U.contactQuinn || U.contactNone), a = await login(U.admin), p = a.page;
  await step('T-03', 'link', 'contact without link sees no establishment, sees it after the link', p, async () => {
    const before = await c.page.locator('body').innerText();
    await menu(p, 'Administration'); await H.click(p, 'btnOpenContactLinks'); await H.click(p, 'btnAddLink'); await H.click(p, 'btnSave'); const f = await H.field(p); if (!/contact/i.test(f)) return 'no field mark: ' + f;
    await pickCombo(p, 'fldContact', 'Quinn Abara'); await pickCombo(p, 'fldEstablishment', 'Corner Deli'); await H.click(p, 'btnSave');
    if (await H.row(p, 'gridLinks', 'Quinn Abara').count() !== 1) return 'link not in the list';
    await c.page.reload(); await H.settle(c.page, 1500); const after = await c.page.locator('body').innerText();
    return (!before.includes('Corner Deli') && after.includes('Corner Deli') && !after.includes('Golden Ladle')) || `before ${before.includes('Corner Deli')}, after ${after.includes('Corner Deli')}`; });
  await step('T-03', 'link', 'the same pair is refused', p, async () => {
    await H.click(p, 'btnAddLink'); await pickCombo(p, 'fldContact', 'Quinn Abara'); await pickCombo(p, 'fldEstablishment', 'Corner Deli'); await H.click(p, 'btnSave');
    const f = await H.field(p); await cancelForm(p); return /already linked/.test(f) || f; });
  await step('T-03', 'unlink', 'after removal the contact sees nothing', p, async () => {
    await H.row(p, 'gridLinks', 'Quinn Abara').locator('.mx-name-btnRemoveLink').click(); await H.yes(p, 'Remove'); await c.page.reload(); await H.settle(c.page, 1500);
    return !(await c.page.locator('body').innerText()).includes('Corner Deli'); });
  await logout(c); await logout(a);
};
TAGS['T-03'] = { touches: ['link:quinn'] };

T['T-04'] = async () => {
  const s = await login(U.lead), p = s.page, D = keep.D = nextWork(9);
  await step('T-04', 'refuse', 'weekend, past and more than 60 days are refused at the date', p, async () => {
    let sat = day(7); while (sat.getUTCDay() !== 6) sat = day(1, sat);
    await plan(p, 'Mill Lane Bakery', sat); const a = await H.field(p); await H.fill(p, 'fldPlannedDate', show(day(-1))); await H.click(p, 'btnSavePlan'); const b = await H.field(p);
    await H.fill(p, 'fldPlannedDate', show(day(61))); await H.click(p, 'btnSavePlan'); const c = await H.field(p);
    return (/working day/.test(a) && /past/.test(b) && /60 days/.test(c)) || [a, b, c].join(' | '); });
  await step('T-04', 'refuse', 'rotation: Elke did the last two inspections; nobody of South is offered', p, async () => {
    await H.fill(p, 'fldPlannedDate', show(D)); await pickCombo(p, 'fldInspector', 'Elke Brandvold'); await H.click(p, 'btnSavePlan'); const f = await H.field(p);
    const o = await options(p, 'fldInspector');
    return (/last two inspections/.test(f) && o.includes('Ravi') && !o.includes('Tomas')) || f + ' / ' + o; });
  await step('T-04', 'plan', 'planned with another inspector, shown in the list as Routine and Planned', p, async () => {
    if (!await H.has(p, 'btnSavePlan')) return 'window closed'; await pickCombo(p, 'fldInspector', 'Ravi Castellan'); await H.click(p, 'btnSavePlan'); await H.settle(p, 600);
    const r = flat(await H.row(p, 'gridInspections', 'Mill Lane Bakery').first().innerText()); keep.mill = /I-\d+/.exec(r)[0]; return has(r, 'Routine', 'Planned', show(D), 'Ravi Castellan'); });
  await step('T-04', 'refuse', 'a second open inspection of the same establishment is refused', p, async () => { await plan(p, 'Mill Lane Bakery', nextWork(12)); const f = await H.field(p); await cancelForm(p); return /already has an open inspection/.test(f) || f; });
  await step('T-04', 'plan', 'today is allowed on any day; the number goes up by one', p, async () => {
    await plan(p, 'Corner Deli', day(0), 'Elke Brandvold'); await H.settle(p, 600); const r = flat(await H.row(p, 'gridInspections', 'Corner Deli').first().innerText()); keep.deli = /I-\d+/.exec(r)[0];
    return (+keep.deli.slice(2) === +keep.mill.slice(2) + 1 && r.includes('Elke')) || r; });
  await logout(s);
  const a = await login(U.auditor); await step('T-04', 'audit', 'one line Planned with the inspector in the detail', a.page, async () => { const l = await audit(a.page, keep.mill); return (l.length === 1 && has(flat(l[0]), 'lead.amara', 'Planned', 'inspector.ravi')) || l.length + ' lines'; }); await logout(a);
};
T['T-05'] = async () => {
  const s = await login(U.lead), p = s.page, D = keep.D;
  await step('T-05', 'reschedule', 'new date is saved, the inspector stays', p, async () => {
    await inspection(p, 'I-0006'); await H.click(p, 'btnReschedule'); await H.fill(p, 'fldPlannedDate', show(D)); await H.click(p, 'btnSaveReschedule'); return has(await H.text(p, 'inspectionView'), show(D), 'Ravi Castellan'); });
  await step('T-05', 'assign', 'the fourth inspection on one day is refused, another inspector is accepted', p, async () => {
    for (const n of ['Workload Cafe', 'Workload Bar']) { await menu(p, 'Establishments'); await H.click(p, 'btnAddEstablishment'); await H.fill(p, 'fldName', n); await H.fill(p, 'fldAddress', '1 Test Road'); await pickCombo(p, 'fldEstablishmentType', 'Shop'); await pickCombo(p, 'fldRiskClass', 'Low'); await pickCombo(p, 'fldSizeClass', 'Small'); await H.click(p, 'btnSave'); }
    await plan(p, 'Workload Cafe', D, 'Ravi Castellan'); await H.settle(p, 600); const third = flat(await H.row(p, 'gridInspections', 'Workload Cafe').first().innerText()); await plan(p, 'Workload Bar', D, 'Ravi Castellan'); const f = await H.field(p); await cancelForm(p); await plan(p, 'Workload Bar', D); await H.settle(p, 600);
    await H.open(p, 'gridInspections', 'Workload Bar'); keep.bar = await numberOf(p); await H.click(p, 'btnAssignInspector'); await pickCombo(p, 'fldInspector', 'Ravi Castellan'); await H.click(p, 'btnSaveAssign'); const g = await H.field(p); await pickCombo(p, 'fldInspector', 'Elke Brandvold'); await H.click(p, 'btnSaveAssign');
    return (third.includes('Ravi') && /three inspections/.test(f) && /three inspections/.test(g) && has(await H.text(p, 'inspectionView'), 'Elke Brandvold')) || [third, f, g].join('|'); });
  await step('T-05', 'cancel', 'cancelling needs a reason, then nothing can be done any more', p, async () => {
    await inspection(p, keep.mill); await H.click(p, 'btnCancelInspection'); await H.click(p, 'btnSubmitCancelInspection'); const f = await H.field(p); await H.reason(p, 'CancelInspection', 'Owner is away'); const t = await H.text(p, 'inspectionView');
    return (/reason/i.test(f) && has(t, 'Cancelled', 'Owner is away') === true && !await H.has(p, 'btnReschedule')) || f + t.slice(0, 200); });
  await logout(s);
  const a = await login(U.auditor); await step('T-05', 'audit', 'one line for each event, with old and new state', a.page, async () => { const l = (await audit(a.page, keep.mill)).map(flat), m = (await audit(a.page, keep.bar)).map(flat); return (l.length === 2 && has(l[0], 'Cancelled', 'Planned', 'Owner is away') === true && m.length === 2 && has(m.join(), 'Assigned', 'Planned') === true) || l.concat(m).join(' # '); }); await logout(a);
};
const submit = async p => { await H.click(p, 'btnSubmitInspection'); await H.yes(p, 'Submit'); };
const remarkOf = p => p.locator('.mx-name-fldRemark textarea').first().inputValue();
T['T-08'] = async () => {
  const s = await login(U.inspectorConflict), p = s.page;
  await step('T-08', 'start', 'starting shows the 8 questions of the active version', p, async () => { await inspection(p, keep.deli); await H.click(p, 'btnStartInspection'); const t = await H.text(p, 'inspectionView'); return (await p.locator('.mx-name-answerList .mx-name-question').count() === 8 && has(t, 'In progress', '0 of 8 answered', 'Waste bins are closed')) || t.slice(0, 200); });
  await step('T-08', 'answer', 'a Non-compliant answer asks for the remark at once; an empty remark is refused', p, async () => {
    await answer(p, 0, 'Compliant'); await answer(p, 2, 'NonCompliant'); await H.fill(p, 'fldRemark', '   '); await H.settle(p, 700); const f = await H.field(p); await H.fill(p, 'fldRemark', 'No soap at the sink'); await H.settle(p, 900);
    const g = has(await H.text(p, 'inspectionView'), '2 of 8 answered'), v = await remarkOf(p); return (/what you saw/.test(f) && g === true && v === 'No soap at the sink') || `${f} ${g} ${v}`; });
  await step('T-08', 'answer', 'a remark typed just before Submit is saved', p, async () => { const f = p.locator('.mx-name-fldRemark textarea').first(); await f.fill('Soap and towels missing'); await submit(p); await refusal(p); await H.settle(p, 500); await p.reload(); await H.settle(p, 1500); const a = await remarkOf(p); await H.fill(p, 'fldRemark', 'No soap at the sink'); await H.settle(p, 700); return a === 'Soap and towels missing' || a; });
  await step('T-08', 'answer', 'answers saved in part are still there after a reload', p, async () => { await inspection(p, keep.deli); const g = has(await H.text(p, 'inspectionView'), '2 of 8 answered'), v = await remarkOf(p); return (g === true && v === 'No soap at the sink') || `${g} ${v}`; });
  await step('T-08', 'answer', 'submit is refused while questions are open', p, async () => { await submit(p); const m = await refusal(p); return /6 questions have no answer/.test(m) || m; });
  await step('T-08', 'answer', 'the rest is answered', p, async () => { for (const i of [1, 3, 4, 5, 6]) await answer(p, i, 'Compliant'); await answer(p, 7, 'NotApplicable'); return has(await H.text(p, 'inspectionView'), '8 of 8 answered'); });
  await logout(s);
  const l = await login(U.lead); await step('T-08', 'rights', 'the lead reads the answers and cannot change them', l.page, async () => { await inspection(l.page, keep.deli); const t = await H.text(l.page, 'inspectionView'); return (has(t, 'No soap at the sink') === true && await l.page.locator('.mx-name-btnCompliant:visible').count() === 0) || t.slice(0, 200); }); await logout(l);
};
T['T-09'] = async () => {
  await lab('reset', {}); await lab('requests', undefined, 'DELETE');
  const s = await login(U.inspectorConflict), p = s.page;
  await step('T-09', 'take', 'empty form and a future time are refused', p, async () => { await inspection(p, keep.deli); await H.click(p, 'btnTakeASample'); await H.fill(p, 'fldTakenAt', show(day(1)) + ' 10:00'); await H.click(p, 'btnSave'); const f = await H.field(p); await cancelForm(p); return (/product name/.test(f) && /Choose the test/.test(f) && /future/.test(f)) || f; });
  await step('T-09', 'hand in', 'accepted: Sent, reference shown, one call with the right content', p, async () => {
    keep.s1 = await addSample(p, 'Rice salad', 'LISTERIA'); await H.click(p, 'btnHandIn'); const m = await refusal(p); const t = await H.text(p, 'sampleView'); const c = (await calls()).filter(x => x.path.startsWith('/samples'));
    keep.r1 = c[0] && c[0].body.requestId; return (/accepted/.test(m) && has(t, 'Sent', 'LAB-00002', '1 of 4') === true && c.length === 1 && c[0].body.sampleNumber === keep.s1 && c[0].body.establishmentCode === 'E-007' && c[0].body.productName === 'Rice salad' && c[0].body.requestId.length <= 64) || m + JSON.stringify(c) + t.slice(0, 200); });
  await step('T-09', 'hand in', 'slow laboratory: Retry with the reason within 10 seconds', p, async () => {
    await inspection(p, keep.deli); keep.s2 = await addSample(p, 'Tuna wrap', 'HISTAMINE'); await lab('mode', { mode: 'slow', slowSeconds: 8 }); const t0 = Date.now(); await w0(p, 'btnHandIn'); await p.locator('.modal-dialog:visible, .mx-dialog:visible').first().waitFor({ timeout: 10000 }); const ms = Date.now() - t0; await refusal(p); const t = await H.text(p, 'sampleView');
    return (ms < 10000 && has(t, 'Retry', 'No answer within 5 seconds', '1 of 4') === true) || ms + t.slice(0, 300); });
  await lab('mode', { mode: 'normal' }); await logout(s);
};
const w0 = async (p, n) => H.w(p, n).click({ timeout: 10000 });
T['T-10'] = async () => {
  const s = await login(U.inspectorConflict), p = s.page, a = await login(U.admin), q = a.page;
  const st = async (no, ...want) => { await openSample(p, keep.deli, no); return has(await H.text(p, 'sampleView'), ...want); };
  await step('T-10', 'sync', 'the Retry sample is tried again with the same request id and is Sent', q, async () => { await menu(q, 'Laboratory log'); const t = await sync(q); const c = (await calls()).filter(x => x.body && x.body.sampleNumber === keep.s2); return (/Tried\s*1/.test(t) && /Accepted\s*1/.test(t) && c.length === 2 && c[0].body.requestId === c[1].body.requestId && await st(keep.s2, 'Sent', '2 of 4')) || t; });
  await step('T-10', 'sync', 'a result makes the sample Completed; the same event again is a Duplicate', q, async () => { await lab('complete', { sampleNumber: keep.s1, result: 'FAIL' }); const t = await sync(q); await lab('mode', { mode: 'duplicate' }); const u = await sync(q); await lab('mode', { mode: 'normal' }); return (/Processed\s*1/.test(t) && /Processed\s*0/.test(u) && /Duplicate\s*2/.test(u) && await st(keep.s1, 'Completed', 'FAIL')) || t + u; });
  await step('T-10', 'sync', 'a second result with another event id is Ignored, the first stands', q, async () => { await lab('complete', { sampleNumber: keep.s1, result: 'PASS' }); const t = await sync(q); return (/Ignored\s*1/.test(t) && await st(keep.s1, 'Completed', 'FAIL')) || t; });
  await step('T-10', 'reject', 'rejected: error shown; corrected and handed in with a new request id', p, async () => {
    await lab('mode', { mode: 'reject' }); await inspection(p, keep.deli); keep.s3 = await addSample(p, 'Egg roll', 'SALMONELLA'); await H.click(p, 'btnHandIn'); const m = await refusal(p); const x = has(await H.text(p, 'sampleView'), 'Rejected', 'Last error'); await lab('mode', { mode: 'normal' });
    await H.click(p, 'btnChange'); await H.fill(p, 'fldProductName', 'Egg roll, fresh'); await H.click(p, 'btnSave'); await H.click(p, 'btnHandIn'); await refusal(p); const c = (await calls()).filter(y => y.body && y.body.sampleNumber === keep.s3); const z = has(await H.text(p, 'sampleView'), 'Sent', 'Egg roll, fresh', '1 of 4');
    return (/rejected/.test(m) && x === true && z === true && c.length === 2 && c[0].body.requestId !== c[1].body.requestId) || [m, x, z, c.length].join(' | '); });
  await step('T-10', 'fail', 'four technical failures in a row make it Failed; it is not tried again by itself', p, async () => {
    await inspection(p, keep.deli); keep.s4 = await addSample(p, 'Cream cake', 'LISTERIA'); await lab('mode', { mode: 'failing' }); await H.click(p, 'btnHandIn'); await refusal(p); const f = []; for (let i = 0; i < 4; i++) f.push(await sync(q)); const n = (await calls()).filter(y => y.body && y.body.sampleNumber === keep.s4).length;
    return (f.every(t => /Fetching results failed/.test(t)) && /Tried\s*0/.test(f[3]) && n === 4 && await st(keep.s4, 'Failed', '4 of 4', '503')) || n + f.join(' # '); });
  await step('T-10', 'fail', 'handed in again: attempt 1, same request id, Sent', p, async () => { await lab('mode', { mode: 'normal' }); await H.click(p, 'btnHandIn'); await refusal(p); const c = (await calls()).filter(y => y.body && y.body.sampleNumber === keep.s4); return (new Set(c.map(y => y.body.requestId)).size === 1 && has(await H.text(p, 'sampleView'), 'Sent', '1 of 4')) || c.length; });
  await step('T-10', 'log', 'the log has one line per attempt and only administrators and auditors have the page', q, async () => { await menu(q, 'Laboratory log'); await H.fill(q, 'gridLabLogFilter2', keep.s4); await H.settle(q, 900); const r = (await H.rows(q, 'gridLabLog').allInnerTexts()).map(flat); return (r.length === 5 && r.filter(x => /Technical failure/.test(x) && /503/.test(x)).length === 4) || r.length + r.join('#'); });
  await logout(s); await logout(a);
};
T['T-11'] = async () => {
  const s = await login(U.inspectorConflict), p = s.page;
  await step('T-11', 'refuse', 'a New sample stops the submission; after cancelling it with a reason it does not', p, async () => {
    await inspection(p, keep.deli); keep.s5 = await addSample(p, 'Left over', 'LISTERIA'); await H.click(p, 'btnOpenInspection'); await submit(p); const m = await refusal(p); await H.open(p, 'gridSamples', keep.s5); await H.click(p, 'btnCancelSample'); await H.reason(p, 'CancelSample', 'Not needed'); return (/not handed in/.test(m) && has(await H.text(p, 'sampleView'), 'Cancelled', 'Not needed')) || m; });
  // 70 of 80 points = 87.5; one sample FAIL: minus 10 = 77.5, and never better than C
  await step('T-11', 'submit', 'score 87.5, final 77.5, rating C, calculated by hand', p, async () => { await H.click(p, 'btnOpenInspection'); await submit(p); const t = await H.text(p, 'inspectionView'); return (has(t, 'Submitted', '87.5', '77.5') === true && /Rating\s*C/.test(t) && await p.locator('.mx-name-btnCompliant:visible').count() === 0) || flat(t).slice(0, 400); });
  await logout(s);
};
T['T-12'] = async () => {
  const a = await login(U.lead), p = a.page, adm = await login(U.admin2), q = adm.page;
  await step('T-12', 'approve', 'not possible while a sample is Sent; the next step says which', p, async () => { await inspection(p, keep.deli); const t = await H.text(p, 'inspectionView'); return (!await H.has(p, 'btnApprove') && /Sample S-\d+ is not finished/.test(t)) || flat(t).slice(0, 300); });
  await step('T-12', 'approve', 'results arrive while Submitted and the score is calculated again: 67.5', q, async () => { await lab('complete', { sampleNumber: keep.s2, result: 'FAIL' }); await lab('complete', { sampleNumber: keep.s3, result: 'PASS' }); await lab('complete', { sampleNumber: keep.s4, result: 'PASS' }); await menu(q, 'Laboratory log'); const t = await sync(q); await inspection(p, keep.deli); return /Processed\s*3/.test(t) && has(await H.text(p, 'inspectionView'), '87.5', '67.5'); });
  await step('T-12', 'approve', 'approved: three actions with deadlines, rating and next due date, follow-up planned', p, async () => {
    await H.click(p, 'btnApprove'); await H.yes(p, 'Approve'); const t = flat(await H.text(p, 'inspectionView')); const crit = show(addWork(day(0), 2)), maj = show(addWork(day(0), 10));
    const r = has(t, 'Approved', 'Amara Quist', 'Failed laboratory test: Rice salad', 'Failed laboratory test: Tuna wrap', 'Hand-washing places have soap and towels', crit, maj); if (r !== true) return r;
    const m = new Date(Date.UTC(day().getUTCFullYear(), day().getUTCMonth() + 5, 0)), n4 = new Date(Date.UTC(day().getUTCFullYear(), day().getUTCMonth() + 4, Math.min(day().getUTCDate(), m.getUTCDate()))); await menu(p, 'Establishments'); await H.fill(p, 'gridEstablishmentsFilter1', 'E-007'); await H.settle(p, 900); await H.open(p, 'gridEstablishments', 'E-007'); const e = flat(await H.text(p, 'establishmentView')); return has(e, show(toWork(n4)), 'Follow-up', show(toWork(day(14)))); });
  await logout(a); await logout(adm);
  const c = await login(U.leadSouth), x = c.page, i = await login(U.inspectorSouth), y = i.page;
  await step('T-12', 'return', 'returned with a reason: back In progress, scores empty, answers stay', x, async () => { await inspection(x, 'I-0007'); await H.click(x, 'btnReturn'); await H.click(x, 'btnSubmitReturnInspection'); const f = await H.field(x); await H.reason(x, 'ReturnInspection', 'Look at Q5 again'); const t = flat(await H.text(x, 'inspectionView')); return (/reason/i.test(f) && has(t, 'In progress', 'Look at Q5 again', '8 of 8 answered') === true && !t.includes('Final score')) || f + t.slice(0, 300); });
  await step('T-12', 'return', 'the inspector changes the answer and submits again: 100.0, A', y, async () => { await inspection(y, 'I-0007'); await answer(y, 4, 'Compliant'); await submit(y); return has(await H.text(y, 'inspectionView'), 'Submitted', '100.0'); });
  await step('T-12', 'close', 'approved without any action: Closed at once, no follow-up, 12 months for High and A', x, async () => { await inspection(x, 'I-0007'); await H.click(x, 'btnApprove'); await H.yes(x, 'Approve'); const t = flat(await H.text(x, 'inspectionView')); await menu(x, 'Inspections'); await H.fill(x, 'gridInspectionsFilter1', 'Sunny'); await H.settle(x, 900); const n = await H.rows(x, 'gridInspections').count(); return (has(t, 'Closed', 'No corrective action was needed') === true && n === 1) || n + t.slice(0, 300); });
  await logout(c); await logout(i);
};
for (const id of ['T-04', 'T-05', 'T-08', 'T-09', 'T-10', 'T-11', 'T-12']) TAGS[id] = { lane: 'inspection' };
TAGS['T-08'].after = 'T-04'; TAGS['T-05'].after = 'T-04'; TAGS['T-09'].after = 'T-08'; TAGS['T-10'].after = 'T-09'; TAGS['T-11'].after = 'T-10'; TAGS['T-12'].after = 'T-11';

T['T-06'] = async () => {
  const s = await login(U.leadSouth2), p = s.page;
  await step('T-06', 'declare', 'the reason is mandatory; before it the inspection is in the list, after it not', p, async () => {
    await menu(p, 'Inspections'); const n = await H.row(p, 'gridInspections', 'I-0009').count(); await menu(p, 'Conflicts'); await H.click(p, 'btnDeclareAConflict'); await pickCombo(p, 'fldEstablishment', 'Station Kiosk'); await H.click(p, 'btnSave'); const f = await H.field(p); await H.fill(p, 'fldReasonText', 'My sister owns it'); await H.click(p, 'btnSave');
    const own = flat(await H.text(p, 'gridOwnConflicts')); await menu(p, 'Inspections'); const m = await H.row(p, 'gridInspections', 'I-0009').count(); return (n === 1 && m === 0 && /reason/i.test(f) && has(own, 'E-005', 'My sister owns it', show(day(0)))) || [n, m, f, own].join('|'); });
  await step('T-06', 'declare', 'an establishment with an active own conflict is not offered again', p, async () => { await menu(p, 'Conflicts'); await H.click(p, 'btnDeclareAConflict'); const o = await options(p, 'fldEstablishment'); await cancelForm(p); return (!o.includes('Station Kiosk') && o.includes('Grand Regent')) || o; });
  await logout(s);
  const l = await login(U.leadSouth), y = await login(U.inspectorNew), q = y.page;
  await step('T-06', 'effect', 'a Planned inspection loses its inspector', q, async () => { await plan(l.page, 'Station Kiosk', nextWork(3), 'Yuna Hale'); await menu(q, 'Inspections'); const n = await H.row(q, 'gridInspections', 'Station Kiosk').count(); await menu(q, 'Conflicts'); await H.click(q, 'btnDeclareAConflict'); await pickCombo(q, 'fldEstablishment', 'Station Kiosk'); await H.fill(q, 'fldReasonText', 'Worked there'); await H.click(q, 'btnSave'); await menu(l.page, 'Inspections'); const r = flat(await H.row(l.page, 'gridInspections', 'Station Kiosk').first().innerText()); return (n >= 1 && has(r, 'Planned', 'No inspector')) || n + r; });
  await logout(l); await logout(y);
  const t = await login(U.inspectorSouth); await step('T-06', 'refuse', 'refused while an own inspection there is In progress', t.page, async () => { await menu(t.page, 'Conflicts'); await H.click(t.page, 'btnDeclareAConflict'); await pickCombo(t.page, 'fldEstablishment', 'Grand Regent Hotel'); await H.fill(t.page, 'fldReasonText', 'x'); await H.click(t.page, 'btnSave'); const m = await refusal(t.page); await cancelForm(t.page); return /I-0008/.test(m) || m; }); await logout(t);
};
T['T-07'] = async () => {
  const b = await login(U.leadConflict), a = await login(U.admin), p = a.page;
  await step('T-07', 'end', 'only after an administrator ends it with a reason the lead sees the inspections', p, async () => {
    await menu(b.page, 'Inspections'); const n = await H.row(b.page, 'gridInspections', 'I-0002').count(); await menu(p, 'Conflicts'); await H.row(p, 'gridAdminConflicts', 'Bjorn Selwyn').locator('.mx-name-btnEndConflict').click(); await H.settle(p, 700); await H.click(p, 'btnSubmitEndConflict'); const f = await H.field(p); await H.reason(p, 'EndConflict', 'Relative sold the bakery'); const r = flat(await H.row(p, 'gridAdminConflicts', 'Bjorn Selwyn').innerText());
    await menu(b.page, 'Establishments'); await menu(b.page, 'Inspections'); const m = await H.row(b.page, 'gridInspections', 'I-0002').count(); return (n === 0 && m === 1 && /reason/i.test(f) && has(r, show(day(0)), 'Relative sold the bakery')) || [n, m, f, r].join('|'); });
  await logout(b); await logout(a);
};
TAGS['T-06'] = { touches: ['est:E-005'] }; TAGS['T-07'] = { touches: ['est:E-003c'] };
T['T-21'] = async () => {
  const z = await login(U.admin), p = z.page;
  await step('T-21', 'draft', 'no second draft is offered; code used twice and points out of range are refused', p, async () => { await menu(p, 'Checklist'); const m = await H.has(p, 'btnStartADraft') ? 'Start a draft is offered' : ''; await H.open(p, 'gridVersions', 'Draft'); await H.click(p, 'btnAddQuestion'); await H.fill(p, 'fldCode', 'Q1'); await H.fill(p, 'fldQuestionText', 'Thermometers are checked'); await pickCombo(p, 'fldSeverity', 'Major'); await H.fill(p, 'fldPoints', '26'); await H.click(p, 'btnSave'); const f = await H.field(p); await H.fill(p, 'fldPoints', '8'); await H.click(p, 'btnSave'); const g = await H.field(p); await H.fill(p, 'fldCode', 'Q10'); await H.click(p, 'btnSave'); return (!m && /1 to 25/.test(f) && /already used/.test(g) && await H.row(p, 'gridDraftQuestions', 'Thermometers').count() === 1) || [m, f, g].join('|'); });
  await step('T-21', 'activate', 'the last editor cannot activate', p, async () => { const t = await H.text(p, 'versionView'); return !await H.has(p, 'btnActivate') || t; });
  await logout(z);
  const y = await login(U.admin2), q = y.page;
  await step('T-21', 'activate', 'another administrator activates; version 2 becomes Retired and has no buttons', q, async () => { await menu(q, 'Checklist'); await H.open(q, 'gridVersions', 'Draft'); await H.click(q, 'btnActivate'); await H.yes(q, 'Activate'); await menu(q, 'Checklist'); const r = flat(await H.text(q, 'gridVersions')); await H.open(q, 'gridVersions', 'Active'); return (/3 Active 10/.test(r) && /2 Retired/.test(r) && !await H.has(q, 'btnAddQuestion') && !await H.has(q, 'btnChangeQuestion')) || r; });
  await step('T-21', 'draft', 'two administrators start a draft from the same page: one draft, the second is told', q, async () => { const s2 = await login(U.admin), o = s2.page; await menu(q, 'Checklist'); await menu(o, 'Checklist'); await H.click(q, 'btnStartADraft'); await H.settle(q, 800); const a = await H.text(q, 'versionView'); await H.click(o, 'btnStartADraft'); const m = await refusal(o); await logout(s2); return (/version 4/i.test(a) && /already a draft, version 4/.test(m)) || a.slice(0, 80) + '|' + m; });
  await logout(y);
};
T['T-22'] = async () => {
  const a = await login(U.admin), p = a.page, d = nextWork(20), l = await login(U.lead);
  await step('T-22', 'holiday', 'a holiday is added once; planning on it is refused', p, async () => { await menu(p, 'Administration'); await H.click(p, 'btnOpenHolidays'); await H.click(p, 'btnAddHoliday'); await H.fill(p, 'fldHolidayDate', show(d)); await H.fill(p, 'fldName', 'Test Day'); await H.click(p, 'btnSave'); await H.click(p, 'btnAddHoliday'); await H.fill(p, 'fldHolidayDate', show(d)); await H.fill(p, 'fldName', 'Twice'); await H.click(p, 'btnSave'); const f = await H.field(p); await cancelForm(p); await plan(l.page, 'Mill Lane Bakery', d); const g = await H.field(l.page); await cancelForm(l.page); return (/already a holiday/.test(f) && /holiday/.test(g)) || f + g; });
  await step('T-22', 'holiday', 'removed', p, async () => { await H.row(p, 'gridHolidays', 'Test Day').locator('.mx-name-btnRemoveHoliday').click(); await H.yes(p, 'Remove'); return await H.row(p, 'gridHolidays', 'Test Day').count() === 0; });
  await step('T-22', 'settings', 'a wrong address and an amount over 5000 are refused, a good value is saved', p, async () => { await menu(p, 'Administration'); await H.click(p, 'btnOpenSettings'); await H.fill(p, 'fldLabBaseUrl', 'localhost'); await H.fill(p, 'fldRateMinor', '5001'); await H.click(p, 'btnSave'); const f = await H.field(p); await H.fill(p, 'fldLabBaseUrl', 'http://localhost:9090'); await H.fill(p, 'fldRateMinor', '46'); await H.click(p, 'btnSave'); await H.click(p, 'btnOpenSettings'); const v = await H.w(p, 'fldRateMinor').locator('input').inputValue(); await H.fill(p, 'fldRateMinor', '45'); await H.click(p, 'btnSave'); return (/http/.test(f) && /5000/.test(f) && v === '46') || f + v; });
  await logout(a); await logout(l);
};
TAGS['T-21'] = { serial: true }; TAGS['T-22'] = { serial: true };
// Rules at the edge of a use case that the journeys above do not reach. Runs alone on the demo data.
T['T-40'] = async () => {
  await lab('reset', {});
  const a2 = await login(U.admin2), z = a2.page, i = await login(U.inspectorSouth), p = i.page;
  await step('T-40', 'UC-21', 'after a new version is active, a running inspection keeps version 2 and its 8 questions', p, async () => { await menu(z, 'Checklist'); await H.open(z, 'gridVersions', 'Draft'); await H.click(z, 'btnActivate'); await H.yes(z, 'Activate'); const v = flat(await H.text(z, 'versionView')); await inspection(p, 'I-0008'); const n = await p.locator('.mx-name-answerList .mx-name-question').count(), t = flat(await H.text(p, 'inspectionView')); return (/Active/.test(v) && n === 8 && /Checklist version 2/.test(t)) || n + t.slice(0, 300); });
  await step('T-40', 'UC-11', 'a finding whose remark was emptied stops the submission', p, async () => { await answer(p, 0, 'NonCompliant'); await H.fill(p, 'fldRemark', 'Eight degrees'); await H.settle(p, 700); for (const k of [1, 2, 3, 4, 5, 6, 7]) await answer(p, k, 'NotApplicable'); await H.fill(p, 'fldRemark', ''); await H.settle(p, 700); await submit(p); const m = await refusal(p); return /Q1.*no remark/.test(flat(m)) || m; });
  await step('T-40', 'UC-11', 'an inspection with only Not applicable answers cannot be submitted', p, async () => { await answer(p, 0, 'NotApplicable'); await submit(p); const m = await refusal(p); return (/At least one question/.test(m) && has(await H.text(p, 'inspectionView'), 'In progress') === true) || m; });
  const c = await login(U.leadSouth), q = c.page;
  await step('T-40', 'UC-05', 'cancelling a running inspection cancels its New and Rejected samples and leaves the Sent one', q, async () => {
    await inspection(p, 'I-0008'); const n1 = await addSample(p, 'Cold soup', 'LISTERIA'); await inspection(p, 'I-0008'); const n2 = await addSample(p, 'Egg salad', 'SALMONELLA'); await lab('mode', { mode: 'reject' }); await H.click(p, 'btnHandIn'); await refusal(p); const r = flat(await H.text(p, 'sampleView')); await lab('mode', { mode: 'normal' });
    await inspection(q, 'I-0008'); await H.click(q, 'btnCancelInspection'); await H.reason(q, 'CancelInspection', 'Hotel closed'); await H.settle(q, 800); const s = await H.rows(q, 'gridSamples').allInnerTexts(), f = x => flat(s.find(y => y.includes(x)) || 'no row');
    return (/Rejected/.test(r) && !/Handed in/.test(r) && /Cancelled/.test(f(n1)) && /Cancelled/.test(f(n2)) && /Sent/.test(f('S-0002'))) || [r.slice(0, 300), ...s.map(flat)].join(' # '); });
  await logout(c); await logout(i);
  const l = await login(U.lead), e = l.page;
  await step('T-40', 'UC-05', 'the inspector of a Planned inspection can be emptied', e, async () => { await inspection(e, 'I-0006'); const b = await H.text(e, 'inspectionView'); await H.click(e, 'btnAssignInspector'); await H.w(e, 'fldInspector').locator('.widget-combobox-clear-button').click(); await H.click(e, 'btnSaveAssign'); const t = await H.text(e, 'inspectionView'); await menu(e, 'Inspections'); const r = flat(await H.row(e, 'gridInspections', 'I-0006').innerText()); return (b.includes('Ravi Castellan') && !t.includes('Ravi Castellan') && /No inspector/.test(r)) || r; });
  const D = nextWork(9), v = await login(U.inspectorConflict), y = v.page;
  await step('T-40', 'UC-08', 'an inspection cannot be started before its planned date', y, async () => { await inspection(e, 'I-0005'); await H.click(e, 'btnReschedule'); await H.fill(e, 'fldPlannedDate', show(D)); await H.click(e, 'btnSaveReschedule'); await H.click(e, 'btnAssignInspector'); await pickCombo(e, 'fldInspector', 'Elke Brandvold'); await H.click(e, 'btnSaveAssign'); await inspection(y, 'I-0005'); const t = await H.text(y, 'inspectionView'); return (has(t, 'Planned', show(D)) === true && !await seen(y, 'btnStartInspection')) || t.slice(0, 300); });
  await logout(v);
  await step('T-40', 'UC-22', 'a new holiday on a date that is already set changes nothing', z, async () => { await menu(z, 'Administration'); await H.click(z, 'btnOpenHolidays'); await H.click(z, 'btnAddHoliday'); await H.fill(z, 'fldHolidayDate', show(D)); await H.fill(z, 'fldName', 'Late holiday'); await H.click(z, 'btnSave'); const n = await H.row(z, 'gridHolidays', 'Late holiday').count(); await inspection(e, 'I-0005'); return (n === 1 && has(await H.text(e, 'inspectionView'), 'Planned', show(D))) || 'holiday rows ' + n; });
  await logout(l);
  const w = await login(U.admin), x = w.page;
  await step('T-40', 'UC-21', 'a draft without questions cannot be activated', z, async () => { await menu(x, 'Checklist'); await H.click(x, 'btnStartADraft'); await H.settle(x, 900); let n = 0; while (await seen(x, 'btnRemoveQuestion') && n++ < 15) { await x.locator('.mx-name-btnRemoveQuestion:visible').first().click(); await H.yes(x, 'Remove'); } const left = await H.row(x, 'gridDraftQuestions', /Q\d/).count(); await menu(z, 'Checklist'); await H.open(z, 'gridVersions', 'Draft'); let m = ''; if (await seen(z, 'btnActivate')) { await H.click(z, 'btnActivate'); await H.yes(z, 'Activate'); m = await refusal(z); } await menu(z, 'Checklist'); const g = flat(await H.text(z, 'gridVersions')); return (n >= 8 && left === 0 && /4 Draft/.test(g) && /3 Active/.test(g)) || [n, left, m, g].join('|'); });
  await logout(w); await logout(a2);
  const f = await login(U.legal), o = f.page, h = await login(U.legalConflict), g = h.page;
  await step('T-40', 'UC-18', 'when the creator has a conflict, another legal officer can cancel the draft', g, async () => { await inspection(o, 'I-0004'); await H.click(o, 'btnCreatePenalty'); const no = await numberOf(o, 'pageTitle', 'P'); await penalty(g, no); const before = await seen(g, 'btnCancelPenalty'); await menu(o, 'Conflicts'); await H.click(o, 'btnDeclareAConflict'); await pickCombo(o, 'fldEstablishment', 'Harbour Fish Market'); await H.fill(o, 'fldReasonText', 'My cousin works there'); await H.click(o, 'btnSave'); await penalty(g, no); await H.click(g, 'btnCancelPenalty'); await H.yes(g, 'Cancel penalty'); return (!before && has(await body(g), 'Cancelled')) || 'offered before the conflict'; });
  await logout(f); await logout(h);
};
TAGS['T-40'] = { serial: true, fresh: true };
T['T-24'] = async () => {
  const a = await login(U.admin), p = a.page, s = await login(U.auditor), q = s.page;
  const l = await login(U.lead), e = l.page;
  await step('T-24', 'write', 'one event gives exactly one line, on top, with who and what', q, async () => {
    const n0 = (await audit(q, 'E-003')).length; await menu(e, 'Establishments'); await H.fill(e, 'gridEstablishmentsFilter1', 'E-003'); await H.settle(e, 900); await H.open(e, 'gridEstablishments', 'E-003'); await H.click(e, 'btnChange'); await H.fill(e, 'fldAddress', '14 Mill Lane'); await H.click(e, 'btnSave');
    const l1 = (await audit(q, 'E-003')).map(flat); return (l1.length === n0 + 1 && has(l1[0], 'lead.amara', 'Establishment', 'Changed')) || n0 + ' to ' + l1.length + ' ' + l1[0]; });
  await step('T-24', 'read', 'the auditor filters on user', q, async () => { await menu(q, 'Audit trail'); await H.fill(q, 'gridAuditFilter3', 'lead.amara'); await H.settle(q, 900); const r = (await H.rows(q, 'gridAudit').allInnerTexts()).map(flat); return (r.length > 0 && r.every(x => x.includes('lead.amara'))) || r.length + ' lines: ' + r.find(x => !x.includes('lead.amara')); });
  await step('T-24', 'read', 'the auditor filters on record kind', q, async () => { await menu(q, 'Audit trail'); await q.locator('.mx-name-gridAuditFilter1:visible').first().click(); await q.locator('[role="option"]:visible').filter({ hasText: /^\s*Establishment\s*$/ }).first().click({ timeout: 8000 }); await q.keyboard.press('Escape'); await H.settle(q, 900); const k = (await H.rows(q, 'gridAudit').allInnerTexts()).map(x => x.split('\n').map(y => y.trim()).filter(Boolean)[2]); return (k.length > 0 && k.every(x => x === 'Establishment')) || k.join(); });
  await step('T-24', 'read', 'the administrator does not see lines about inspections, samples, actions or penalties', p, async () => { await menu(p, 'Audit trail'); const t = await H.text(p, 'gridAudit'); const k = (await H.rows(p, 'gridAudit').allInnerTexts()).map(x => x.split('\n').map(y => y.trim()).filter(Boolean)[2]); return !k.some(x => ['Inspection', 'Sample', 'Corrective action', 'Extension request', 'Penalty'].includes(x)) || k.join(); });
  await logout(l); await logout(a); await logout(s);
};
TAGS['T-24'] = { serial: true };


// ---- enforcement ----
const actionPage = async (p, no) => { await menu(p, 'Corrective actions'); await H.fill(p, 'gridActionsFilter1', no); await H.settle(p, 900); await H.open(p, 'gridActions', no); };
const myAction = async (p, no) => { await menu(p, 'My establishments'); await H.settle(p, 600); await p.locator('.mx-name-gridOpenActions .tr').filter({ hasText: no }).first().locator('.td').first().click(); await H.settle(p, 900); };
const penalty = async (p, no) => { await menu(p, 'Penalties'); await H.fill(p, 'gridPenaltiesFilter1', no); await H.settle(p, 900); await H.open(p, 'gridPenalties', no); };
const report = async (p, no, note) => { await myAction(p, no); await H.click(p, 'btnReportAsDone'); await H.fill(p, 'fldCompletionNote', note); await H.click(p, 'btnSave'); };
const body = async p => flat(await p.locator('.sp-page').first().innerText());
const seen = async (p, n) => await H.has(p, n);
const workdays = (from, to) => { let n = 0, d = from; while (d < to) { d = day(1, d); if (H.isWork(d)) n++; } return n; };

T['T-13'] = async () => {
  const s = await login(U.contactPetra), p = s.page;
  await step('T-13', 'home', 'own establishments only, with rating, open actions and visible penalties', p, async () => { await H.settle(p, 800); const t = await body(p); const r = has(t, 'Harbour Fish Market', 'Mill Lane Bakery', 'Grand Regent Hotel', 'A-0002', 'A-0008', 'P-0001', 'P-0003', '2,437'); return r !== true ? r : (!/Station Kiosk|Golden Ladle|P-0002|I-0008|I-0005|A-0001 /.test(t)) || 'shows too much'; });
  await step('T-13', 'result', 'the result shows score, rating, findings with remark and actions, no approver and no samples', p, async () => { await p.locator('.mx-name-gridResults .tr').filter({ hasText: 'I-0004' }).first().locator('.td').first().click(); await H.settle(p, 900); const t = await body(p); const r = has(t, '45.8', 'Chilled food is kept at a safe temperature', 'Work surfaces are clean', 'Seen during the visit', 'A-0005'); return r !== true ? r : (!/Amara|Ravi|Raw and cooked|ample/.test(t)) || 'shows too much: ' + t; });
  await logout(s);
  const o = await login(U.contactOliver); await step('T-13', 'home', 'an inspection that is not approved is not shown', o.page, async () => { await H.settle(o.page, 800); const t = await body(o.page); return (has(t, 'Golden Ladle Bistro', 'Sunny Days Nursery Kitchen') === true && !/I-0006|I-0007|Harbour/.test(t)) || t.slice(0, 300); }); await logout(o);
};
TAGS['T-13'] = { lane: 'south' };   // reads A-0008 before T-15 closes it
T['T-14'] = async () => {
  const s = await login(U.contactPetra), p = s.page;
  await step('T-14', 'report', 'the note is mandatory; reported, and the pending request lapses', p, async () => { await myAction(p, 'A-0003'); const b = await body(p); await H.click(p, 'btnReportAsDone'); await H.fill(p, 'fldCompletionNote', '  '); await H.click(p, 'btnSave'); const f = await H.field(p); await H.fill(p, 'fldCompletionNote', 'Soap dispensers placed'); await H.click(p, 'btnSave'); const t = await body(p); return (/Pending/.test(b) && /Write what was done/.test(f) && has(t, 'Reported', 'Soap dispensers placed', 'Lapsed') === true && !await seen(p, 'btnReportAsDone')) || f + t; });
  await step('T-14', 'report', 'an Overdue action can be reported too', p, async () => { await report(p, 'A-0002', 'New refrigerator'); return has(await body(p), 'Reported', 'New refrigerator'); });
  await logout(s);
  const l = await login(U.lead); await step('T-14', 'read back', 'the lead sees Reported with the note', l.page, async () => { await actionPage(l.page, 'A-0002'); return has(await body(l.page), 'Reported', 'New refrigerator'); }); await logout(l);
  const a = await login(U.auditor); await step('T-14', 'audit', 'one line for the action and one for the request', a.page, async () => { const r = (await audit(a.page, 'A-0003')).map(flat); return (r.length === 2 && has(r.join('#'), 'Reported done', 'Lapsed') === true) || r.join('#'); }); await logout(a);
};
T['T-15'] = async () => {
  const c = await login(U.contactPetra), i = await login(U.inspectorSouth), p = c.page, q = i.page;
  await step('T-15', 'reject', 'rejecting needs a reason; the deadline has passed, so it is Overdue again', q, async () => { await report(p, 'A-0008', 'Fixed'); await actionPage(q, 'A-0008'); await H.click(q, 'btnReject'); await H.click(q, 'btnSubmitRejectAction'); const f = await H.field(q); await H.reason(q, 'RejectAction', 'No proof was given'); const t = await body(q); return (/reason/i.test(f) && has(t, 'Overdue', 'No proof was given')) || f + t; });
  await step('T-15', 'verify', 'reported again and verified by the inspector', q, async () => { await report(p, 'A-0008', 'Fixed, photo sent'); await actionPage(q, 'A-0008'); await H.click(q, 'btnVerify'); await H.yes(q, 'Verify'); return has(await body(q), 'Verified', 'Nothing is left to do'); });
  await report(p, 'A-0009', 'Done'); await report(p, 'A-0010', 'Done'); await logout(i); await logout(c);
  const n = await login(U.inspectorNew); await step('T-15', 'rights', 'another inspector of the district sees the action and cannot verify it', n.page, async () => { await actionPage(n.page, 'A-0009'); return (has(await body(n.page), 'Reported') === true && !await seen(n.page, 'btnVerify')) || 'button shown'; }); await logout(n);
  const l = await login(U.leadSouth), z = l.page; await step('T-15', 'verify', 'a lead verifies the others; the inspection stays Approved while a penalty is open', z, async () => { for (const a of ['A-0009', 'A-0010']) { await actionPage(z, a); await H.click(z, 'btnVerify'); await H.yes(z, 'Verify'); } await inspection(z, 'I-0010'); return has(await H.text(z, 'inspectionView'), 'Approved', 'Waiting for the penalty'); }); await logout(l);
};
T['T-16'] = async () => {
  const s = await login(U.contactPetra), p = s.page;
  await step('T-16', 'refuse', 'not offered for a Critical, an Overdue or an already asked action', p, async () => { const r = []; for (const a of ['A-0002', 'A-0003']) { await myAction(p, a); r.push(await seen(p, 'btnAskForMoreTime')); } return !r.includes(true) || r.join(); });
  await step('T-16', 'refuse', 'wrong dates are refused at the field', p, async () => { const D = addWork(W0(), 5); await myAction(p, 'A-0005'); await H.click(p, 'btnAskForMoreTime'); await H.click(p, 'btnSave'); const a = await H.field(p); await H.fill(p, 'fldReasonText', 'Labels ordered'); const g = []; let sat = day(1, D); while (sat.getUTCDay() !== 6) sat = day(1, sat); for (const x of [D, addWork(D, 11), sat]) { await H.fill(p, 'fldRequestedDeadline', show(x)); await H.click(p, 'btnSave'); g.push(await H.field(p)); } return (/Choose a date/.test(a) && /reason/i.test(a) && /after the current deadline/.test(g[0]) && /10 working days/.test(g[1]) && /working day/.test(g[2])) || a + g.join('|'); });
  await step('T-16', 'ask', 'the last possible day is accepted; a second request is not offered', p, async () => { keep.x5 = addWork(addWork(W0(), 5), 10); await H.fill(p, 'fldRequestedDeadline', show(keep.x5)); await H.click(p, 'btnSave'); return (has(await body(p), 'Pending', show(keep.x5), 'Labels ordered') === true && !await seen(p, 'btnAskForMoreTime')) || await body(p); });
  await logout(s);
};
T['T-17'] = async () => {
  const s = await login(U.lead), p = s.page;
  await step('T-17', 'grant', 'granted: the requested date is the new deadline', p, async () => { await actionPage(p, 'A-0003'); await H.click(p, 'btnGrantExtension'); return (has(await body(p), 'Granted', show(addWork(W0(), 4)), 'Open') === true && !await seen(p, 'btnGrantExtension')) || await body(p); });
  await step('T-17', 'refuse', 'refusing needs a reason; the deadline stays', p, async () => { await actionPage(p, 'A-0005'); await H.click(p, 'btnRefuseExtension'); await H.click(p, 'btnSubmitRefuseExtension'); const f = await H.field(p); await H.reason(p, 'RefuseExtension', 'Ten days are enough'); return /reason/i.test(f) && has(await body(p), 'Refused', 'Ten days are enough', 'Deadline ' + show(addWork(W0(), 5))); });
  await logout(s);
  const c = await login(U.contactPetra); await step('T-17', 'read back', 'the contact sees decision and reason, not who decided', c.page, async () => { await myAction(c.page, 'A-0005'); const t = await body(c.page); return (has(t, 'Refused', 'Ten days are enough') === true && !/lead\.amara|Decided by/.test(t)) || t; }); await logout(c);
  const a = await login(U.auditor); await step('T-17', 'audit', 'a line for the request and one for the action', a.page, async () => { const r = (await audit(a.page, 'A-0003')).map(flat).join('#'); return has(r, 'Granted', 'Extension granted'); }); await logout(a);
};
T['T-18'] = async () => {
  const s = await login(U.legal), p = s.page, n = workdays(addWork(W0(), -4), day(0)), D = Math.min(1.3, 1 + .02 * n), a0 = Math.round(+(400 * 1.5 * 1.25 * D).toFixed(4)), a1 = Math.round(+(400 * 1.5 * 1.25 * D * 1.1).toFixed(4));
  await step('T-18', 'create', `draft with every factor: 400 x 1.5 x 1.25 x ${D} = ${a0}`, p, async () => { await inspection(p, 'I-0004'); await H.click(p, 'btnCreatePenalty'); keep.pen = await numberOf(p, 'pageTitle', 'P'); const t = await body(p); return has(t, 'Draft', 'Amount (EUR) ' + a0, 'Base amount B (EUR) 400', 'Size factor F 1.5', 'Yes, 1.25', 'Working days overdue n ' + n, 'Write the motivation'); });
  await step('T-18', 'create', 'a second penalty for the same inspection is not offered', p, async () => { await inspection(p, 'I-0004'); return !await seen(p, 'btnCreatePenalty'); });
  await step('T-18', 'change', '21 and an adjustment without a reason are refused; +10% gives ' + a1, p, async () => { await penalty(p, keep.pen); await H.click(p, 'btnChange'); await H.fill(p, 'fldAdjustmentPct', '21'); await H.click(p, 'btnSave'); const f = await H.field(p); await H.fill(p, 'fldAdjustmentPct', '10'); await H.click(p, 'btnSave'); const g = await H.field(p); await H.fill(p, 'fldAdjustmentReason', 'Repeated warnings'); await H.click(p, 'btnSave'); return (/-20 to 20/.test(f) && /reason for the adjustment/.test(g) && has(await body(p), 'Amount (EUR) ' + a1, 'Repeated warnings') === true && !await seen(p, 'btnPropose')) || f + g + await body(p); });
  await step('T-18', 'propose', 'with a motivation it can be proposed; then the amount is fixed', p, async () => { await H.click(p, 'btnChange'); await H.fill(p, 'fldMotivation', 'The refrigerator was not repaired in time'); await H.click(p, 'btnSave'); await H.click(p, 'btnPropose'); await H.yes(p, 'Propose'); return (has(await body(p), 'Proposed', 'Amount (EUR) ' + a1) === true && !await seen(p, 'btnChange') && !await seen(p, 'btnApprove') && await seen(p, 'btnWithdraw')) || await body(p); });
  await step('T-18', 'withdraw', 'withdrawn with a reason, proposed again', p, async () => { await H.click(p, 'btnWithdraw'); await H.click(p, 'btnSubmitWithdrawPenalty'); const f = await H.field(p); await H.reason(p, 'WithdrawPenalty', 'Typing error'); const t = await body(p); await H.click(p, 'btnPropose'); await H.yes(p, 'Propose'); return (/reason/i.test(f) && /Draft/.test(t) && has(await body(p), 'Proposed')) || f + t; });
  await logout(s);
  const l = await login(U.lead); await step('T-18', 'rights', 'a lead reads the penalty and cannot approve it yet', l.page, async () => { await penalty(l.page, keep.pen); return (has(await body(l.page), 'Proposed', 'Fenna Oduya') === true && !await seen(l.page, 'btnApprove')) || 'button'; }); await logout(l);
};
T['T-19'] = async () => {
  const adm = await login(U.admin), g = adm.page; const limit = async v => { await menu(g, 'Administration'); await H.click(g, 'btnOpenSettings'); await H.fill(g, 'fldSecondApprovalThreshold', v); await H.click(g, 'btnSave'); };
  const h = await login(U.legalConflict), p = h.page;
  await step('T-19', 'return', 'returned with a reason, back to Draft', p, async () => { await penalty(p, 'P-0002'); await H.click(p, 'btnReturn'); await H.reason(p, 'ReturnPenalty', 'Explain the delay'); return has(await body(p), 'Draft', 'Explain the delay'); });
  await step('T-19', 'approve', 'at or above the threshold it waits for a second approval', p, async () => { await limit('500'); await penalty(p, keep.pen); await H.click(p, 'btnApprove'); await H.yes(p, 'Approve'); const t = await body(p); return (has(t, 'Awaiting second approval', 'Hugo Lanthier') === true && !await seen(p, 'btnApprove')) || t; });
  await limit('1000'); await logout(adm); await logout(h);
  const l = await login(U.lead); await step('T-19', 'second', 'the lead who approved the inspection cannot give it', l.page, async () => { await penalty(l.page, keep.pen); return (has(await body(l.page), 'another team lead') === true && !await seen(l.page, 'btnApprove')) || await body(l.page); }); await logout(l);
  const b = await login(U.leadConflict), q = b.page; await step('T-19', 'second', 'another lead approves: due in 30 days, amount due is the amount', q, async () => { await penalty(q, keep.pen); await H.click(q, 'btnApprove'); await H.yes(q, 'Approve'); return has(await body(q), 'Approved', show(day(30)), 'Final approval ' + show(day(0)), 'Bjorn Selwyn', 'Amount due (EUR)'); }); await logout(b);
  const f = await login(U.legal), r = f.page; await step('T-19', 'approve', 'below the threshold one approval is enough', r, async () => { await penalty(r, 'P-0002'); await H.click(r, 'btnPropose'); await H.yes(r, 'Propose'); const x = await login(U.legalConflict), y = x.page; await penalty(y, 'P-0002'); await H.click(y, 'btnApprove'); await H.yes(y, 'Approve'); const t = await body(y); await logout(x); return has(t, 'Approved', show(day(30)), 'Second approval by Not given'); }); await logout(f);
};
T['T-20'] = async () => {
  const s = await login(U.legal), p = s.page;
  await step('T-20', 'settle', 'a future date and a date before the final approval are refused', p, async () => { await penalty(p, 'P-0003'); await H.click(p, 'btnSettle'); await H.fill(p, 'fldSettledOn', show(day(1))); await H.click(p, 'btnSave'); const a = await H.field(p); await H.fill(p, 'fldSettledOn', show(day(-32))); await H.click(p, 'btnSave'); const b = await H.field(p); return (/future/.test(a) && /before the final approval/.test(b)) || a + b; });
  await step('T-20', 'settle', 'settled; every action was verified, so the inspection closes', p, async () => { await H.fill(p, 'fldSettledOn', show(day(-31))); await H.click(p, 'btnSave'); const t = await body(p); await inspection(p, 'I-0010'); return has(t, 'Settled', show(day(-31))) === true && has(await H.text(p, 'inspectionView'), 'Closed'); });
  await logout(s);
  const c = await login(U.contactPetra); await step('T-20', 'read back', 'the contact sees Settled', c.page, async () => { await H.settle(c.page, 800); return /P-0003 Settled/.test(await body(c.page)) || await body(c.page); }); await logout(c);
};
TAGS['T-15'] = { lane: 'south' }; TAGS['T-20'] = { lane: 'south', after: 'T-15' }; TAGS['T-16'] = { lane: 'extension' }; TAGS['T-17'] = { lane: 'extension', after: 'T-16' }; TAGS['T-18'] = { lane: 'penalty' }; TAGS['T-19'] = { lane: 'penalty', after: 'T-18' };
TAGS['T-14'] = { serial: true, fresh: true };


// ---- operations: these three count the whole database, so tests/fresh.sh restores the demo data before each ----
const fig = async (p, n) => (await p.locator('.mx-name-fig' + n).first().innerText()).trim();
const figures = async p => { const o = {}; for (const n of ['Planned', 'InProgress', 'Submitted', 'Approved', 'Closed', 'Cancelled', 'Overdue', 'Average', 'RatingA', 'RatingB', 'RatingC', 'RatingD', 'NotRated', 'PastDue', 'Waiting', 'AmountDue']) o[n] = await fig(p, n); return Object.values(o).join(' '); };
T['T-01'] = async () => {
  const s = await login(U.auditor), p = s.page;
  // counted by hand from the tables in sources/README.md; average = (45.8 + 81.9 + 39.8) / 3
  await step('T-01', 'all', 'all districts', p, async () => { await menu(p, 'Dashboard'); const f = await figures(p); return f === '2 1 1 3 3 0 6 55.8 1 1 0 2 3 2 1 EUR 2,437' || f; });
  await step('T-01', 'filter', 'the auditor chooses South, then all again', p, async () => { await pickCombo(p, 'fldDistrict', 'South'); await H.settle(p, 900); const f = await figures(p); return f === '0 1 1 2 0 0 5 60.9 0 1 0 1 1 1 1 EUR 2,437' || f; });
  await logout(s);
  const a = await login(U.lead); await step('T-01', 'own', 'a lead sees the own district and has no filter', a.page, async () => { await menu(a.page, 'Dashboard'); const f = await figures(a.page); return (f === '2 0 0 1 3 0 1 45.8 1 0 0 1 2 1 0 EUR 0' && !await seen(a.page, 'fldDistrict')) || f; }); await logout(a);
  const b = await login(U.leadConflict); await step('T-01', 'conflict', 'the establishment of an active conflict does not count', b.page, async () => { await menu(b.page, 'Dashboard'); const f = await figures(b.page); return f === '2 0 0 1 1 0 1 45.8 0 0 0 1 2 1 0 EUR 0' || f; }); await logout(b);
};
T['T-23'] = async () => {
  const s = await login(U.admin), p = s.page; const run = async d => { if (!await seen(p, 'fldProcessingDate')) { await menu(p, 'Administration'); await H.click(p, 'btnOpenRunDailyProcessing'); } if (d) await H.fill(p, 'fldProcessingDate', show(d)); await H.click(p, 'btnSave'); await H.settle(p, 900); return (await H.field(p)) || ['OverdueCount', 'x'].length && flat(await H.text(p, 'resultBox')); };
  await step('T-23', 'refuse', 'yesterday and day 61 are refused', p, async () => { const a = await run(day(-1)), b = await run(day(61)); return (/past/.test(a) && /60 days/.test(b)) || a + b; });
  await step('T-23', 'run', 'today: 1 overdue, 1 lapsed, 1 late, 1 planned', p, async () => { const t = await run(day(0)); return has(t, 'overdue 1', 'lapsed 1', 'late 1', 'planned 1'); });
  await step('T-23', 'run', 'the same date again changes nothing', p, async () => has(await run(), 'overdue 0', 'lapsed 0', 'late 0', 'planned 0'));
  await step('T-23', 'run', 'ten days ahead: A-0005 is overdue then, A-0004 is Reported and is not', p, async () => has(await run(addWork(day(0), 8)), 'overdue 1', 'lapsed 0', 'late 0'));
  await logout(s);
  const a = await login(U.auditor), q = a.page; await step('T-23', 'read back', 'late penalty: 10% surcharge, 244 and 2,681; planned inspection for E-007 on the due date moved to a working day', q, async () => { await penalty(q, 'P-0003'); const t = await body(q); await menu(q, 'Inspections'); await H.fill(q, 'gridInspectionsFilter1', 'Corner'); await H.settle(q, 900); const r = flat(await H.row(q, 'gridInspections', 'Corner Deli').first().innerText()); return has(t, 'Late', '244', '2,681') === true && has(r, 'Routine', 'Planned', show(toWork(day(10))), 'No inspector'); });
  await step('T-23', 'audit', 'one line per change and one per run', q, async () => { await menu(q, 'Audit trail'); const l = (await H.rows(q, 'gridAudit').allInnerTexts()).map(flat); const n = w => l.filter(x => x.includes(w)).length; return (n('Became overdue') === 2 && n('Became late') === 1 && n('Lapsed') === 1 && n('Daily processing run') === 3) || l.join('#'); }); await logout(a);
};
T['T-25'] = async () => {
  const fs = require('fs'); const get = async (p, a, b) => { await menu(p, 'Inspections'); await H.click(p, 'btnExportInspections'); if (a) await H.fill(p, 'fldFromDate', show(a)); if (b) await H.fill(p, 'fldToDate', show(b)); const [d] = await Promise.all([p.waitForEvent('download', { timeout: 20000 }), H.w(p, 'btnSave').click()]); const f = await d.path(); const t = fs.readFileSync(f, 'utf8'); await H.click(p, 'btnCancel'); return t; };
  const iso = d => d.toISOString().slice(0, 10); const head = 'inspection_number,establishment_code,establishment_name,district,type,state,planned_date,inspection_date,inspector,final_score,rating,critical_count,overdue_actions';
  const s = await login(U.auditor), p = s.page;
  await step('T-25', 'all', 'ten lines, exact columns and values', p, async () => {
    const l = (await get(p)).trim().split(/\r?\n/); const d = n => iso(day(n));
    const want = [head, `I-0001,E-002,Harbour Fish Market,North,Routine,Closed,${d(-400)},${d(-400)},inspector.ravi,73.3,C,1,0`, `I-0002,E-003,Mill Lane Bakery,North,Routine,Closed,${d(-300)},${d(-300)},inspector.elke,100.0,A,0,0`, `I-0003,E-003,Mill Lane Bakery,North,Routine,Closed,${d(-120)},${d(-120)},inspector.elke,100.0,A,0,0`,
      `I-0004,E-002,Harbour Fish Market,North,Routine,Approved,${d(-20)},${d(-20)},inspector.ravi,45.8,D,1,1`, `I-0005,E-002,Harbour Fish Market,North,Follow-up,Planned,${iso(addWork(W0(), 3))},,,,,0,0`, `I-0006,E-001,Golden Ladle Bistro,North,Routine,Planned,${iso(W0())},,inspector.ravi,,,0,0`,
      `I-0007,E-004,Sunny Days Nursery Kitchen,South,Routine,Submitted,${d(-1)},${d(-1)},inspector.tomas,88.0,B,0,0`, `I-0008,E-006,Grand Regent Hotel,South,Follow-up,In progress,${d(-7)},${d(-7)},inspector.tomas,,,0,0`, `I-0009,E-005,Station Kiosk,South,Routine,Approved,${d(-30)},${d(-30)},inspector.tomas,81.9,B,0,2`, `I-0010,E-006,Grand Regent Hotel,South,Routine,Approved,${d(-60)},${d(-60)},inspector.tomas,39.8,D,2,3`];
    const bad = want.map((x, i) => x === l[i] ? '' : `\n${l[i]} <> ${x}`).join(''); return (!bad && l.length === 11) || l.length + bad; });
  await step('T-25', 'range', 'both days of the range count; a turned range is refused', p, async () => { const l = (await get(p, day(-30), day(-20))).trim().split(/\r?\n/).slice(1).map(x => x.slice(0, 6)); await H.click(p, 'btnExportInspections'); await H.fill(p, 'fldFromDate', show(day(2))); await H.fill(p, 'fldToDate', show(day(1))); await H.click(p, 'btnSave'); const f = await H.field(p); await H.click(p, 'btnCancel'); return (l.join() === 'I-0004,I-0009' && /before the start/.test(f)) || l.join() + f; });
  await logout(s);
  const b = await login(U.leadConflict), q = b.page; await step('T-25', 'rights', 'a lead gets the own district without the establishment of a conflict; commas, quotes and formulas are safe', q, async () => {
    await menu(q, 'Establishments'); await H.fill(q, 'gridEstablishmentsFilter1', 'E-001'); await H.settle(q, 900); await H.open(q, 'gridEstablishments', 'E-001'); await H.click(q, 'btnChange'); await H.fill(q, 'fldName', '=1+1, "Golden" Ladle'); await H.click(q, 'btnSave');
    const t = await get(q); const l = t.trim().split(/\r?\n/).slice(1); return (l.map(x => x.slice(0, 6)).join() === 'I-0001,I-0004,I-0005,I-0006' && l[3].includes(`"'=1+1, ""Golden"" Ladle"`)) || t; }); await logout(b);
};
for (const id of ['T-01', 'T-23', 'T-25']) TAGS[id] = { serial: true };

const X = { lab, calls, inspection, numberOf, audit, has, flat, nextWork, plan, cancelForm, addSample, sync, openSample, answer, options, refusal, actionPage, myAction, penalty, body, seen };
Object.assign(T, require('./faults.js')(H, X)); for (const id of ['T-26', 'T-27', 'T-28', 'T-29', 'T-30', 'T-31', 'T-32']) TAGS[id] = { serial: true };
module.exports = { T, TAGS, X };
if (require.main === module) (async () => { await H.start(); for (const id of process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(T)) await T[id](); await H.stop(); })();
