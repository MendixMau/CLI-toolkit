// helpers of the SafePlate journeys, on top of tests/lib.js
const L = require('./lib.js');
const MOCK = process.env.MOCK || 'http://localhost:9090';
const day = (n, from = new Date()) => { const d = new Date(Date.UTC(from.getUTCFullYear(), from.getUTCMonth(), from.getUTCDate() + n)); return d; };
const iso = d => d.toISOString().slice(0, 10);
const M = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const show = d => `${String(d.getUTCDate()).padStart(2, '0')} ${M[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
const isWork = d => d.getUTCDay() % 6 !== 0 && !(d.getUTCMonth() === 6 && d.getUTCDate() === 15);
const toWork = d => { while (!isWork(d)) d = day(1, d); return d; };
const addWork = (d, n) => { while (n > 0) { d = day(1, d); if (isWork(d)) n--; } while (n < 0) { d = day(-1, d); if (isWork(d)) n++; } return d; };
const T = day(0), W0 = isWork(T) ? T : addWork(T, -1);
const ok = (c, m) => { if (!c) throw new Error(m); return true; };
const eq = (a, b, m) => ok(a === b, `${m}: expected "${b}", got "${a}"`);
const has = (t, x, m = '') => ok(String(t).includes(x), `${m} expected to read "${x}" in "${String(t).replace(/\s+/g, ' ').slice(0, 260)}"`);
const hasNot = (t, x, m = '') => ok(!String(t).includes(x), `${m} must not read "${x}"`);
const idle = async (p, ms = 350) => { await p.waitForLoadState('networkidle').catch(() => {}); await p.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 20000 }).catch(() => {}); await p.waitForTimeout(ms); };
const top = p => p.locator('.modal-dialog:visible').last();
const scope = async p => (await p.locator('.modal-dialog:visible').count()) ? top(p) : p.locator('body');
const btn = async (p, name) => (await scope(p)).getByRole('button', { name, exact: true }).filter({ visible: true }).first();
const click = async (p, name) => { await (await btn(p, name)).click(); await idle(p); };
const canSee = async (p, name) => (await (await scope(p)).getByRole('button', { name, exact: true }).filter({ visible: true }).count()) > 0;
const fill = async (p, w, v) => { const i = (await scope(p)).locator(`.mx-name-${w} input:visible, .mx-name-${w} textarea:visible`).first(); await i.fill(v); await i.press('Tab'); await p.waitForTimeout(150); };
const val = async (p, w) => (await scope(p)).locator(`.mx-name-${w} input:visible, .mx-name-${w} textarea:visible`).first().inputValue();
const radio = async (p, w, t) => { await (await scope(p)).locator(`.mx-name-${w}`).getByText(t, { exact: true }).first().click(); await p.waitForTimeout(150); };
const pick = async (p, w, t) => { await L.pickCombo(p, w, t); await idle(p, 150); };
const options = async (p, w) => { const x = (await scope(p)).locator(`.mx-name-${w}`).first(); await x.locator('input:visible, .widget-combobox-input-container:visible').first().click(); await p.waitForTimeout(700); const t = await x.locator('li:visible, [role=option]:visible').allInnerTexts(); await (await scope(p)).locator('h2:visible, h1:visible').first().click(); await p.waitForTimeout(300); return t; };
const text = async p => (await scope(p)).innerText();
const body = p => p.locator('.sp-page').first().innerText();
const menu = async (p, c) => { await L.closeDialogs(p).catch(() => {}); await L.menu(p, c); await idle(p); };
// rows that match re, read again for up to 6 seconds until every one satisfies the filter (a grid shows its old rows while it filters)
const filtered = async (p, re, ok_) => { let t = []; for (let i = 0; i < 20; i++) { t = await rows(p, re).allInnerTexts(); if (t.length && t.every(ok_)) break; await p.waitForTimeout(300); } return t; };
const rows = (p, t) => p.locator('.widget-datagrid [role=row]:visible, .sp-row:visible').filter({ hasText: t });
const row = async (p, t) => { const r = rows(p, t).first(); await r.waitFor(); if (await r.locator('[role=gridcell]').count()) await r.locator('[role=gridcell]').first().click(); else await r.click(); await idle(p); };
const search = async (p, w, v) => { const i = p.locator(`.mx-name-${w} input`).first(); await i.fill(v); await p.waitForTimeout(900); await idle(p); };
// a message box: returns its text and closes it
const msg = async p => { const d = p.locator('.modal-dialog:visible, .mx-dialog:visible').filter({ hasText: /Information|Warning|Error|Confirmation/ }).last(); await d.waitFor({ timeout: 15000 }); const t = await d.innerText(); await d.getByRole('button').filter({ hasText: /OK|Close/ }).first().click(); await idle(p); return t; };
const refused = async (p, x) => has(await msg(p), x, 'message');
const field = async (p, x) => { await p.waitForTimeout(300); has(await (await scope(p)).locator('.mx-validation-message:visible').allInnerTexts().then(a => a.join(' | ')), x, 'field message'); };
const badge = async p => (await p.locator('.sp-head .ham-badge:visible').first().innerText()).trim();
const kv = async (p, label) => { const i = p.locator('.sp-item:visible').filter({ has: p.locator('.sp-lab', { hasText: new RegExp('^' + label.replace(/[()]/g, '\\$&') + '$') }) }).first(); return (await i.innerText()).split('\n').slice(1).join('\n').trim(); };
const tile = async (p, label) => (await p.locator('.sp-tile:visible').filter({ has: p.locator('.sp-lab', { hasText: new RegExp('^' + label.replace(/[()]/g, '\\$&') + '$') }) }).first().innerText()).split('\n').pop().trim();
const next = p => p.locator('.sp-next:visible').first().innerText();
const mock = async (path, bodyJson, method) => { const r = await fetch(MOCK + path, { method: method || (bodyJson ? 'POST' : 'GET'), body: bodyJson ? JSON.stringify(bodyJson) : undefined }); return r.json(); };
// sign-ins per lane: journeys in other lanes may use the same user at the same time
const store = {}; const mine = () => (store[L.lane().name || '-'] ||= {});
const as = async u => { const sess = mine(); if (sess[u]) return sess[u].page; const s = await L.login(u); sess[u] = s; await idle(s.page); return s.page; };
const bye = async (...us) => { const sess = mine(); for (const u of us) if (sess[u]) { const s = sess[u]; delete sess[u]; await L.logout(s).catch(() => {}); } };
const byeAll = () => bye(...Object.keys(mine()));
// ---- what users do
async function newEstablishment(p, name, { type = 'Shop', risk = 'High', size = 'Medium' } = {}) {
  await menu(p, 'Establishments'); await click(p, 'New establishment'); await fill(p, 'nameBox', name); await fill(p, 'addressBox', '1 Test Lane');
  await pick(p, 'typeBox', type); await radio(p, 'riskBox', risk); await radio(p, 'sizeBox', size); await click(p, 'Save');
  await p.locator('.sp-page h1', { hasText: name }).waitFor(); return (await p.locator('.sp-page h1:visible').first().innerText()).split(' ')[0];
}
async function openEst(p, code) { await menu(p, 'Establishments'); await search(p, 'establishmentGridSearch', code); await row(p, code); await p.locator('.sp-page h1', { hasText: code }).first().waitFor(); }
async function plan(p, code, date, inspector) {   // on the inspections list; leaves the pop-up open when refused
  await menu(p, 'Inspections'); await click(p, 'Plan inspection'); await pick(p, 'establishmentBox', code); await fill(p, 'plannedBox', iso(date));
  if (inspector) await pick(p, 'inspectorBox', inspector); await click(p, 'Save');
}
const numberOf = async p => { const h = p.locator('.sp-page h1:visible', { hasText: /[IASP]-\d{4}/ }).first(); await h.waitFor(); return (await h.innerText()).match(/[IASP]-\d{4}/)[0]; };
async function openInsp(p, no) { await menu(p, 'Inspections'); await search(p, 'inspectionGridSearch', no); await row(p, no); await p.locator('.sp-page h1', { hasText: no }).first().waitFor(); await idle(p); }
async function openAction(p, no) { await menu(p, 'Corrective actions'); await search(p, 'actionGridSearch', no); await row(p, no); await p.locator('.sp-page h1', { hasText: no }).first().waitFor(); await idle(p); }
async function openPenalty(p, no) { await menu(p, 'Penalties'); await search(p, 'penaltyGridSearch', no); await row(p, no); await p.locator('.sp-page h1', { hasText: no }).first().waitFor(); await idle(p); }
// answers: {Q1:'Non-compliant', ...}, every other question gets dflt
async function answer(p, map = {}, dflt = 'Compliant', remark = 'Seen in the test') {
  const items = p.locator('.mx-name-answerList .sp-q'); await items.first().waitFor(); const n = await items.count();
  for (let i = 0; i < n; i++) { const it = items.nth(i); const code = (await it.locator('.sp-qmeta').innerText()).match(/Q\w+/)[0]; const a = code in map ? map[code] : dflt; if (!a) continue;
    await it.getByRole('button', { name: a, exact: true }).click(); await idle(p, 120);
    if (a === 'Non-compliant' && remark) { const r = it.locator('textarea'); await r.waitFor(); await r.fill(remark); await r.press('Tab'); await idle(p, 200); } }
}
async function addSample(p, product, test = 'LISTERIA') { await click(p, 'Add sample'); await fill(p, 'productBox', product); await radio(p, 'testBox', test); await click(p, 'Save'); const t = await rows(p, product).first().innerText(); return t.match(/S-\d{4}/)[0]; }
// a planned, started, answered, submitted and approved inspection; returns its number
// The default inspector is Yuna: Ravi has I-0006 today, and BR-12d refuses a fourth inspection of one inspector on one day.
// A journey that needs another district or a second inspector passes NORTH or TOMAS.
const NORTH = { lead: 'amara', insp: ['ravi', 'Ravi Castellan'] }, TOMAS = { insp: ['tomas', 'Tomas Iriarte'] };
async function made(name, { nc = {}, upto = 'Approved', lead = 'celia', insp = ['yuna', 'Yuna Hale'], risk, size } = {}) {
  let p = await as(lead); const code = await newEstablishment(p, name, { risk, size }); await plan(p, code, T, insp[1]); const no = await numberOf(p);
  if (upto === 'Planned') { await bye(lead); return { code, no }; }
  let q = await as(insp[0]); await openInsp(q, no); await click(q, 'Start inspection'); if (upto === 'In progress') { await bye(insp[0], lead); return { code, no }; }
  await answer(q, nc); await click(q, 'Submit'); eq(await badge(q), 'Submitted', 'state after submit'); await bye(insp[0]); if (upto === 'Submitted') { await bye(lead); return { code, no }; }
  await openInsp(p, no); await click(p, 'Approve'); has('Approved Closed', await badge(p), 'state after approval'); await bye(lead); return { code, no };
}
async function audit(p, number, who) { await menu(p, 'Audit trail'); await search(p, 'auditGridSearch', number); return rows(p, number).allInnerTexts().then(a => a.map(x => x.replace(/\s*\n\s*/g, ' | '))); }
async function daily(p, date) { await menu(p, 'Daily processing'); await fill(p, 'processingBox', iso(date)); await click(p, 'Run daily processing'); await p.locator('.mx-name-resultPart').waitFor(); return { overdue: +await tile(p, 'Actions became overdue'), lapsed: +await tile(p, 'Extension requests lapsed'), late: +await tile(p, 'Penalties became late'), planned: +await tile(p, 'Inspections planned') }; }
module.exports = { filtered, NORTH, TOMAS, L, MOCK, day, iso, show, isWork, toWork, addWork, T, W0, ok, eq, has, hasNot, idle, btn, click, canSee, fill, val, radio, pick, options, text, body, menu, rows, row, search, msg, refused, field, badge, kv, tile, next, mock, as, bye, byeAll, newEstablishment, openEst, plan, numberOf, openInsp, openAction, openPenalty, answer, addSample, made, audit, daily, scope };
