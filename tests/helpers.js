// Shared by the journey files in tests/j/. Every journey starts with `await fresh()`: the demo data as on day one.
const cp = require('child_process'); const path = require('path');
const L = require('./lib.js');
const ROOT = path.resolve(process.env.JOURNEYS_ROOT || path.join(__dirname, '..'));
// The Mendix CLI server of the app under test: the project's own, or the one of a test copy (APP_ROOT).
const APP_ROOT = process.env.APP_ROOT || ROOT;
function mcp(op, forms) {
  const r = cp.spawnSync('python3', ['bin/mcp-call.py', op, forms, '--app', 'SafePlate'], { cwd: APP_ROOT, encoding: 'utf8', timeout: 120000 });
  return (r.stdout || '') + (r.stderr || '');
}
// Put the snapshot "seed" (demo data on an empty database) back. All sessions end with it.
async function fresh() {
  await L.stop();
  const out = mcp('apply', '(restore-app-data! "seed")');
  if (!/app-data-restored/.test(out)) throw new Error('restore of the seed data failed: ' + out.slice(0, 300));
  if (!/\(app running/.test(mcp('read', '(app-status)'))) throw new Error('the Mendix CLI server does not run this app, so the restore had no effect: restart the server and the app');
  await L.start();
}
// XPath query against the running app, as the system or as one user: rows as raw text. For positive controls only.
const query = (xpath, user) => mcp('read', `(app-query ${JSON.stringify(xpath)} 'xpath '(limit 500)${user ? ` '(user ${JSON.stringify(user)})` : ''})`);
// ---- dates, all in UTC. T = today; W(n) = the n-th working day after today (weekends and the demo holidays skipped)
const Y = new Date().getUTCFullYear();
const HOLIDAYS = new Set([`${Y}-07-15`, `${Y + 1}-07-15`]);   // the two demo holidays
const iso = d => d.toISOString().slice(0, 10);
const T = () => { const n = new Date(); return new Date(Date.UTC(n.getUTCFullYear(), n.getUTCMonth(), n.getUTCDate())); };
const add = (d, n) => new Date(d.getTime() + n * 86400000);
const isWork = d => d.getUTCDay() % 6 !== 0 && !HOLIDAYS.has(iso(d));
const W = (n, from = T()) => { let d = from; for (let i = 0; i < n;) { d = add(d, 1); if (isWork(d)) i++; } return d; };
const moveTo = d => { while (!isWork(d)) d = add(d, 1); return d; };
const MON = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const show = d => `${String(d.getUTCDate()).padStart(2, '0')} ${MON[d.getUTCMonth()]} ${d.getUTCFullYear()}`;   // as the app shows it
module.exports = { L, mcp, fresh, query, HOLIDAYS, iso, T, add, isWork, W, moveTo, show, APP_ROOT, ROOT };

// ---- UI helpers of the Core / Establishments / Checklists journeys
const flat = s => s.replace(/\s*\n\s*/g, ' | ');
const text = async (page, sel = '.region-content') => flat(await page.locator(sel).first().innerText());
const dlg = page => page.locator('.modal-dialog:visible').last();
const clickBtn = async (page, name, scope) => { await (scope || page).getByRole('button', { name, exact: true }).first().click(); await L.settle(page, 1200); };
const field = (page, name) => dlg(page).locator(`.mx-name-in${name} input, .mx-name-in${name} textarea`).first();
const fillField = async (page, name, value) => { const f = field(page, name); await f.fill(String(value)); await f.press('Tab'); await page.waitForTimeout(300); };
const save = async (page, cap = 'Save') => { await page.waitForTimeout(400); await clickBtn(page, cap, dlg(page)); };
const msg = page => L.errors(page);
const isOpen = async page => (await page.locator('.modal-dialog:visible').count()) > 0;
async function closeAll(page) {   // whichever dialog is on top answers the click (a message box can sit before its form in the DOM)
  for (let i = 0; i < 6 && await isOpen(page); i++) {
    const b = page.locator('.modal-dialog:visible').locator('button').filter({ hasText: /^\s*(OK|Cancel|Back)\s*$/ });
    for (let k = (await b.count()) - 1; k >= 0; k--) if (await b.nth(k).click({ timeout: 1500 }).then(() => true, () => false)) break;
    await page.waitForTimeout(700);
  }
}
const gridRows = (page, grid) => page.locator(`.mx-name-${grid} [role=row]`).evaluateAll(rs => rs.map(r => [...r.querySelectorAll('[role=gridcell]')].map(c => c.innerText.trim())).filter(r => r.length));
const openRow = async (page, grid, value) => { await page.locator(`.mx-name-${grid} [role=row]`).filter({ has: page.locator('[role=gridcell]').filter({ hasText: new RegExp('^\\s*' + value + '\\s*$') }) }).first().getByRole('button').first().click(); await L.settle(page, 1500); };
async function signIn(user, route) { const s = await L.login(user); if (route) await L.goto(s.page, route); return s; }
// audit lines, newest first: [time, user, kind, number, event, old, new, detail]
async function auditLines(user = 'auditor.selma') {
  const s = await signIn(user, 'audit-trail'); const r = await gridRows(s.page, 'auditGrid'); await L.logout(s); return r;
}
Object.assign(module.exports, { flat, text, dlg, clickBtn, field, fillField, save, msg, isOpen, closeAll, gridRows, openRow, signIn, auditLines });
