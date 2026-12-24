// Small helpers for the SafePlate journey. One browser context per user, always signed out before it closes (6-session cap).
const { chromium } = require('playwright');
const BASE = process.env.BASE || 'http://localhost:8080', LAB = process.env.LAB || 'http://localhost:9090';
let browser; const open = new Map();
async function start() { browser = await chromium.launch(); }
async function idle(p, ms = 250) { await p.waitForTimeout(Math.min(ms, 120)); const until = Date.now() + 40000; let quiet = 0; while (quiet < 3 && Date.now() < until) { quiet = p.busy() ? 0 : quiet + 1; await p.waitForTimeout(60); } await p.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 30000 }).catch(() => {});
  let last = ''; for (let i = 0; i < 25; i++) { const t = await p.evaluate(() => document.body.innerText.length + '|' + document.querySelectorAll('.widget-datagrid-loader, .spinner, .placeholder-loading').length).catch(() => ''); if (t === last) break; last = t; await p.waitForTimeout(150); } }
async function login(user, width = 1280, height = 900) {
  if (open.has(user)) { const s = open.get(user); open.delete(user); open.set(user, s); return s.page; }   // last used goes last
  while (open.size >= 5) await logout([...open.keys()][0]);
  const context = await browser.newContext({ viewport: { width, height }, timezoneId: 'America/New_York', acceptDownloads: true });
  const page = await context.newPage(); page.setDefaultTimeout(9000); page.errors = []; const calls = new Map(); page.busy = () => [...calls.values()].some(t => Date.now() - t < 15000);   // a call cut off by a page change never reports its end
  page.on('request', r => { if (r.url().includes('/xas/')) calls.set(r, Date.now()); }); for (const e of ['requestfinished', 'requestfailed']) page.on(e, r => calls.delete(r)); page.on('framenavigated', f => { if (f === page.mainFrame()) calls.clear(); }); page.on('pageerror', e => page.errors.push(String(e)));
  await page.goto(BASE + '/login.html'); await page.fill('#usernameInput', user); await page.fill('#passwordInput', process.env.DEMO_PW); await page.click('#loginButton');
  await page.waitForSelector('.region-content h1, #loginMessage:not(:empty)', { timeout: 30000 });
  if (page.url().includes('login.html')) { const m = await page.textContent('#loginMessage'); await context.close(); throw new Error('sign-in of ' + user + ' failed: ' + m); }
  await idle(page); open.set(user, { context, page }); return page;
}
async function logout(user) { const s = open.get(user); if (!s) return; open.delete(user);
  for (const c of await s.page.$$('.modal-dialog .close')) await c.click().catch(() => {});
  await s.page.click('.mx-name-signOutButton', { timeout: 5000 }).catch(() => {}); await s.page.waitForURL(/login/, { timeout: 8000 }).catch(() => {}); await s.context.close(); }
async function stop() { for (const u of [...open.keys()]) await logout(u); await browser.close(); }
async function menu(p, caption) { const link = p.locator('.mx-navigationtree a', { hasText: new RegExp('^\\s*' + caption + '\\s*$') });
  const shut = () => p.evaluate(() => { const b = document.querySelector('.region-sidebar'); return !b || b.getBoundingClientRect().width < 100; });
  if (p.viewportSize().width < 768) await p.waitForTimeout(500);   // the menu slides shut after each choice
  if (await shut()) { await p.locator('.toggle-btn').first().click(); await p.waitForTimeout(400); }
  await link.first().click(); await idle(p); }
const w = (p, name) => p.locator('.mx-name-' + name);
async function press(p, name, n = 0) { await w(p, name).nth(n).click({ timeout: 8000 }); await idle(p); }
async function row(p, grid, text) { await p.locator(`.mx-name-${grid} .tr:has-text("${text}") .td`).first().click({ timeout: 8000 }); await idle(p); }
async function type(p, name, value) { const i = p.locator(`.mx-name-${name} input, .mx-name-${name} textarea`).first(); await i.fill(String(value)); await i.press('Tab'); await idle(p, 120); }
async function radio(p, name, label) { await p.locator(`.mx-name-${name} label:text-is("${label}")`).last().click(); await idle(p, 120); }
async function openCombo(p, name) { const c = w(p, name); await c.locator('.widget-combobox-input-container, input').first().click(); await p.waitForTimeout(400); if (!(await p.locator('.widget-combobox-item:visible').count())) { await c.locator('.widget-combobox-down-arrow').first().click().catch(() => {}); await p.waitForTimeout(400); } }
async function combo(p, name, text) { await openCombo(p, name); await p.locator('.widget-combobox-item:visible', { hasText: text }).first().click({ timeout: 8000 }); await idle(p, 200); }
async function comboOptions(p, name) { await openCombo(p, name); const t = await p.locator('.widget-combobox-item:visible').allTextContents(); await ((await p.locator('.modal-dialog h1').count()) ? p.locator('.modal-dialog h1').last() : p.locator('.region-content h1').first()).click(); await p.waitForTimeout(200); return t.map(x => x.trim()); }
async function dialog(p) { const d = p.locator('.mx-dialog .modal-body, .mx-dialog .mx-dialog-body'); if (!(await d.count())) return ''; const t = (await d.first().innerText()).trim(); await p.locator('.mx-dialog button').last().click().catch(() => {}); await idle(p, 150); return t; }
async function refusal(p) { const r = w(p, 'refusal'); return (await r.count()) && await r.last().isVisible() ? (await r.last().innerText()).trim() : ''; }
const body = async p => (await p.locator('.region-content').innerText());
async function lab(path, data, method = 'POST') { const r = await fetch(LAB + path, { method, body: data ? JSON.stringify(data) : undefined }); return r.json(); }
const day = n => { const d = new Date(); d.setUTCHours(0, 0, 0, 0); d.setUTCDate(d.getUTCDate() + n); return d; };
module.exports = { BASE, start, stop, login, logout, idle, menu, w, press, row, type, radio, combo, comboOptions, dialog, refusal, body, lab, day, browser: () => browser };
