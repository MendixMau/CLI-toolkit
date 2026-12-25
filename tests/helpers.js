// Helpers of the SafePlate journeys. Everything goes through the screen, as the role that would do it.
const L = require('./lib.js');
const PW = process.env.DEMO_PW, MOCK = process.env.MOCK || 'http://localhost:9090';
const DAY = 86400000;
const iso = d => new Date(d).toISOString().slice(0, 10);
const today = () => Date.parse(iso(Date.now()));
const holiday = d => iso(d).endsWith('-07-15');
const working = d => { const w = new Date(d).getUTCDay(); return w > 0 && w < 6 && !holiday(d); };
const wd = (d, n) => { const s = n < 0 ? -1 : 1; for (let k = Math.abs(n); k > 0;) { d += s * DAY; if (working(d)) k--; } return d; };
const move = d => { while (!working(d)) d += DAY; return d; };
const W0 = () => { let d = today(); while (!working(d)) d -= DAY; return d; };
const months = (d, n) => { const x = new Date(d), day = x.getUTCDate(); x.setUTCDate(1); x.setUTCMonth(x.getUTCMonth() + n); const last = new Date(Date.UTC(x.getUTCFullYear(), x.getUTCMonth() + 1, 0)).getUTCDate(); x.setUTCDate(Math.min(day, last)); return +x; };
const top = p => p.locator('.modal-dialog:visible').last();
const W = (p, n) => p.locator(`.mx-name-${n}:visible`);
// one user, one tab, always closed again
async function as(user, fn, size) {
  const s = await L.login(user, PW); const p = s.page; watch(p);
  try { await p.setViewportSize(size || { width: 1280, height: 900 }); return await fn(p); } catch (e) { await p.screenshot({ path: `${process.env.SHOT_DIR || require('os').tmpdir()}/fail-${user}-${Date.now()}.png` }).catch(() => {}); throw e; } finally { await L.logout(s); }
}
// calls to the server that are still open, per page: a click is over when none has been open for 300 ms
const busy = new WeakMap();
function watch(p) {
  const open = new Set(), st = { open, last: Date.now() }; busy.set(p, st);
  const end = r => { if (open.delete(r)) st.last = Date.now(); };
  p.on('request', r => { if (/\/xas\/|\/dist\//.test(r.url())) { open.add(r); st.last = Date.now(); } }); p.on('requestfinished', end); p.on('requestfailed', end);
}
const quiet = async (p, max = 15000) => { const st = busy.get(p), t = Date.now(); await p.waitForTimeout(120); while (Date.now() - t < max && (st.open.size || Date.now() - st.last < 300)) await p.waitForTimeout(60); };
async function click(p, name) { const d = W(top(p), name); const t = await d.count() ? d.last() : W(p, name).first(); await t.click({ timeout: 8000 }); await quiet(p); }
async function has(p, name) { return await W(p, name).count() > 0; }
async function fill(p, name, v) { const d = W(top(p), name); const b = (await d.count() ? d.last() : W(p, name).first()).locator('input, textarea').first(); await b.click(); await b.fill(String(v)); await b.press('Tab'); await p.waitForTimeout(200); }
async function radio(p, name, label) { await top(p).locator(`.mx-name-${name} label`, { hasText: label }).first().click(); await p.waitForTimeout(100); }
async function combo(p, name, text) { await L.pickCombo(p, name, text); }
const err = async p => { const e = W(p, 'errorText'); return await e.count() ? (await e.last().innerText()).trim() : ''; };
const text = async (p, name) => (await W(p, name).first().innerText()).trim();
const popup = async p => { const m = p.locator('.mx-dialog-body:visible, .modal-dialog:visible .modal-body').last(); return await m.count() ? (await m.innerText()).trim() : ''; };
const ok = async p => { await p.locator('.modal-dialog button:has-text("OK"):visible').last().click().catch(() => {}); await quiet(p); };
const cancel = async p => { await click(p, 'cancelButton'); };
async function list(p, menu, filter, value) { await L.menu(p, menu); await quiet(p); if (value) { await W(p, filter).locator('input').first().fill(value); await p.waitForTimeout(900); await quiet(p); } }
const rows = p => p.locator('.widget-datagrid-grid-body .tr:visible');
const rowText = async p => { const r = (await rows(p).allInnerTexts()).map(t => t.replace(/\s+/g, ' ').trim()).filter(Boolean); return r.length ? r : (await p.locator('.widget-datagrid .empty-placeholder:visible, .widget-datagrid-empty:visible, .widget-datagrid [class*="GridEmpty"]:visible').allInnerTexts()).map(t => t.trim()); };
async function open(p, menu, filter, value) { await list(p, menu, filter, value); await p.locator('.widget-datagrid-grid-body .tr:visible', { hasText: value }).first().locator('.td').first().click(); await quiet(p); await W(p, 'pageTitle').first().waitFor({ timeout: 8000 }); }
const reload = async p => { await p.reload({ waitUntil: 'networkidle' }); await quiet(p); };
const eq = (a, b, what) => { if (String(a) !== String(b)) throw new Error(`${what}: expected "${b}", got "${a}"`); };
const like = (a, re, what) => { if (!re.test(a)) throw new Error(`${what}: "${String(a).slice(0, 160)}" does not match ${re}`); };
const must = (c, what) => { if (!c) throw new Error(what); };
async function audit(p, number, kind) { await list(p, 'Audit trail', 'numberFilter', number); return (await rowText(p)).filter(t => !kind || t.includes(kind)); }
const mock = async (m, path, body) => { const r = await fetch(MOCK + path, { method: m, body: body ? JSON.stringify(body) : undefined }); return r.json(); };
// building blocks of the chain
async function addEstablishment(lead, name, risk = 'High', size = 'Medium', kind = 'Shop') {
  return as(lead, async p => { await L.menu(p, 'Establishments'); await click(p, 'addButton'); await fill(p, 'nameInput', name); await fill(p, 'addressInput', '1 Test Lane'); await radio(p, 'kindInput', kind); await radio(p, 'riskInput', risk); await radio(p, 'sizeInput', size); await click(p, 'saveButton'); eq(await err(p), '', 'add establishment'); await list(p, 'Establishments', 'searchFilter', name); return (await rowText(p))[0].split(' ')[0]; });
}
async function plan(p, est, date, inspector) { await L.menu(p, 'Inspections'); await click(p, 'planButton'); await combo(p, 'establishmentInput', est); await fill(p, 'dateInput', iso(date)); if (inspector) await combo(p, 'inspectorInput', inspector); await click(p, 'saveButton'); let e = await err(p); // an inspector takes three a day: wait for another lane to hand one in
  for (let i = 0; i < 10 && date === today() && /already has three/.test(e); i++) { await p.waitForTimeout(6000); await click(p, 'saveButton'); e = await err(p); } if (e) { await cancel(p); return e; } await list(p, 'Inspections', 'searchFilter', est); return (await rowText(p))[0].split(' ')[0]; }
async function answer(p, code, value, remark) { const q = p.locator('.mx-name-answersEdit .sp-question', { has: p.locator('.sp-qcode', { hasText: new RegExp('^' + code + '$') }) }); await q.locator('button', { hasText: new RegExp('^\\s*' + value + '\\s*$') }).click(); await quiet(p); if (remark !== undefined) { await q.locator('textarea').fill(remark); await q.locator('textarea').press('Tab'); await quiet(p); } }
// full inspection up to Submitted; nc = {Q1: 'remark'}
async function inspect(user, number, nc = {}, before) { return as(user, async p => { await open(p, 'Inspections', 'searchFilter', number); if (await has(p, 'startButton')) await click(p, 'startButton'); for (const c of (await p.locator('.mx-name-answersEdit .sp-qcode').allInnerTexts()).map(t => t.trim())) { if (c in nc) await answer(p, c, 'Non-compliant', nc[c]); else await answer(p, c, 'Compliant'); } if (before) await before(p); await click(p, 'submitButton'); const m = await popup(p); if (m) { await ok(p); return m; } return await text(p, 'stateBadge'); }, { width: 1024, height: 768 }); }
module.exports = { ...L, L, PW, MOCK, DAY, iso, today, working, wd, move, W0, months, top, W, as, quiet, click, has, fill, radio, combo, err, text, popup, ok, cancel, list, rows, rowText, open, reload, eq, like, must, audit, mock, addEstablishment, plan, answer, inspect };
