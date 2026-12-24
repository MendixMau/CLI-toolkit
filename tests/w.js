// w.js: short widget helpers for the journeys (names are Mendix widget names)
const L = require('./lib.js');
const PW = process.env.DEMO_PW;
const n = x => '.mx-name-' + x;
const vis = (p, x) => p.locator(n(x)).locator('visible=true');
const wait = (p, ms = 500) => p.waitForTimeout(ms);
// quiet: no request to the runtime in flight for 120 ms and no progress bar
const flight = new WeakMap();
function watch(p) { if (flight.has(p)) return flight.get(p); const f = { n: 0, last: Date.now() }; flight.set(p, f); const on = r => /\/xas\/|\/file/.test(r.url()); p.on('request', r => { if (on(r)) { f.n++; f.last = Date.now(); } }); const off = r => { if (on(r)) { f.n = Math.max(0, f.n - 1); f.last = Date.now(); } }; p.on('requestfinished', off); p.on('requestfailed', off); return f; }
async function idle(p) { const f = watch(p); await wait(p, 120); for (let i = 0; i < 300; i++) { if (f.n === 0 && Date.now() - f.last > 120 && !await p.locator('.mx-progress').count()) break; await wait(p, 40); } await wait(p, 60); }
async function go(p, route) { watch(p); await p.goto(L.BASE + '/p/' + route); await p.waitForSelector('.fw-main,.fw-page,.fw-reader,.mx-page,#loginButton', { timeout: 15000 }).catch(() => {}); await idle(p); }
async function fill(p, x, v) { const f = p.locator(`${n(x)} input, ${n(x)} textarea`).locator('visible=true').last(); await f.fill(String(v)); await f.press('Tab'); await wait(p, 60); }
async function val(p, x) { return p.locator(`${n(x)} input, ${n(x)} textarea`).locator('visible=true').last().inputValue(); }
async function tick(p, x, on = true, scope = p) { const f = scope.locator(`${n(x)} input[type=checkbox]`).first(); if (await f.isChecked() !== on) await f.click(); await wait(p, 80); }
async function ticked(p, x) { return p.locator(`${n(x)} input[type=checkbox]`).first().isChecked(); }
async function radio(p, x, label, scope = p) { await scope.locator(n(x)).getByText(label, { exact: true }).last().click(); await wait(p, 100); }
const CLICKS = require('path').join(__dirname, 'results-clicks.jsonl');
async function click(p, x, scope = p) { try { require('fs').appendFileSync(CLICKS, JSON.stringify({ u: new URL(p.url()).pathname, x }) + '\n'); } catch (e) { /* a log only */ } await scope.locator(n(x)).locator('visible=true').last().click({ delay: 60 }); await idle(p); }
async function has(p, x, scope = p) { return await scope.locator(n(x)).locator('visible=true').count() > 0; }
async function text(p, x) { const l = vis(p, x); return await l.count() ? (await l.last().innerText()).trim() : ''; }
async function body(p) { return (await p.innerText('body')).replace(/\s+/g, ' '); }
const err = p => text(p, 'errorText');
const row = (p, list, t) => p.locator(`${n(list)} li`).filter({ hasText: t }).first();
const rows = (p, list) => p.locator(`${n(list)} li`).locator('visible=true').allInnerTexts().then(a => a.map(s => s.replace(/\s+/g, ' ').trim()).filter(s => s && s !== 'No items found'));
async function combo(p, x, t) { const c = p.locator(n(x)).locator('visible=true').last(); await c.locator('.widget-combobox-down-arrow, input').last().click(); await wait(p, 250); await p.locator('.widget-combobox-menu li, [role=option]').filter({ hasText: t }).locator('visible=true').first().click(); await wait(p, 250); }
async function options(p, x) { const c = p.locator(n(x)).locator('visible=true').last(); await c.locator('.widget-combobox-down-arrow, input').last().click(); await wait(p, 300); const o = await p.locator('[role=option]').locator('visible=true').allInnerTexts(); await c.locator('.widget-combobox-down-arrow, input').last().click(); await wait(p, 150); return o.map(s => s.trim()); }
// text of the open message box (information, warning, confirmation); closes it with OK or the named button
async function box(p, button) { const d = p.locator('.mx-dialog, .modal-dialog, [role=dialog], [role=alertdialog]').filter({ hasNot: p.locator('.fw-dialog') }).locator('visible=true').last(); await d.waitFor({ timeout: 6000 }).catch(() => {}); if (!await d.count()) return ''; const t = (await d.innerText()).replace(/\s+/g, ' '); const b = button ? d.getByRole('button', { name: button, exact: true }) : d.locator('.btn-primary, button').last(); await b.last().click().catch(() => {}); await idle(p); return t; }
async function sure(p, x, button, scope) { await click(p, x, scope || p); return box(p, button); }
// answers with the first condition that does not hold, so a red step names what was wrong
function all(o) { const bad = Object.entries(o).filter(([, v]) => !v).map(([k]) => k); return bad.length ? 'not true: ' + bad.join('; ') : true; }
async function mails(p) { await go(p, 'admin/would-be-sent'); return rows(p, 'sentList'); }
async function makeUser(p, name, o = {}) { await go(p, 'admin/users'); await click(p, 'createUserButton'); await fill(p, 'userNameInput', name); await fill(p, 'screenNameInput', o.name || name); await fill(p, 'fullNameInput', o.name || name); await fill(p, 'emailInput', name.replace(/\W/g, '') + '@example.org'); await fill(p, 'passwordInput', PW); if (o.admin) await tick(p, 'administratorBox'); await click(p, 'saveButton'); return (await err(p)) || box(p); }
async function makeWeblog(p, handle, name) { await go(p, 'create-weblog'); await fill(p, 'nameInput', name || handle); await fill(p, 'handleInput', handle); await fill(p, 'emailInput', handle.replace(/\W/g, '') + '@example.org'); await click(p, 'createButton'); return (await err(p)) || box(p); }
async function openUser(p, name) { await go(p, 'admin/users'); await fill(p, 'searchInput', name); await click(p, 'filterButton'); await row(p, 'userList', name).locator('button, a').first().click(); await idle(p); await wait(p, 400); }
async function guest() { const c = await L.browser().newContext({ viewport: { width: 1280, height: 900 } }); const page = await c.newPage(); return { page, context: c, close: async () => { await page.evaluate(() => window.mx && mx.session && mx.session.destroy && mx.session.destroy()).catch(() => {}); await c.close(); } }; }
module.exports = { ...L, PW, n, vis, wait, idle, go, fill, val, tick, ticked, radio, click, has, text, body, err, row, rows, combo, options, box, sure, all, mails, makeUser, makeWeblog, openUser, guest };
