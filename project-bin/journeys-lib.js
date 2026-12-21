// Shared journey helpers, installed as tests/lib.js. Password comes from $DEMO_PW only.
// Project settings, never another project's: BASE (default: the (start-app!) URL, http://localhost:8080), the user
// map from tests/users.json ({"role": "login name"}; a name not in it is used as given), JOURNEY_TAG for file names.
const path = require('path');
const fs = require('fs');
// Playwright from the project (npm i -D playwright) or PLAYWRIGHT_PATH; loaded on first start(), so the helpers
// below (step, record) also run without a browser.
const pw = () => require(process.env.PLAYWRIGHT_PATH || 'playwright');
const BASE = process.env.BASE || 'http://localhost:8080';
const ROOT = path.resolve(__dirname, '..');
const SHOTS = path.join(ROOT, 'docs/progress/snapshots/scenarios');
const TAG = process.env.JOURNEY_TAG ? '-' + process.env.JOURNEY_TAG : '';
const STATE = path.join(__dirname, 'state' + TAG + '.json');
const RESULTS = path.join(__dirname, 'results-steps' + TAG + '.jsonl');
// Stage 6 proof (kit round 2): bin/gate-check.sh <root> 6 reads tests/results.jsonl. One line per step:
// {t, run, id, status, ...}. id = the TEST-PLAN id (T-<n>), which is the `row` of step(); status = PASS or FAIL;
// run = one value per process start, so the gate reads only the newest run of each test.
const RESULTS_JSONL = path.join(ROOT, 'tests', 'results.jsonl');
const RUN_ID = new Date().toISOString();
const U = (() => { try { return JSON.parse(fs.readFileSync(path.join(__dirname, 'users.json'), 'utf8')); } catch { return {}; } })();
let browser;
const sessions = { open: 0 };
async function start() { browser = await pw().chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic'] }); return browser; }
// Hard bounds on teardown: a finished run hung 25 min in its final logout until killed (exit 143) with every
// step already recorded PASS (field round 4, sampleappa). Closing must never outlive the results.
const CLOSE_TIMEOUT_MS = Number(process.env.CLOSE_TIMEOUT_MS || 20000);
function bounded(p, ms, what) {
  let t;
  return Promise.race([p, new Promise((_, rej) => { t = setTimeout(() => rej(new Error(`timeout: ${what} ran over ${ms} ms`)), ms); })])
    .finally(() => clearTimeout(t));
}
async function stop() { if (browser) await bounded(browser.close(), CLOSE_TIMEOUT_MS, 'browser close').catch(e => record({ note: String(e.message) })); }
async function settle(page, ms = 800) {
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(ms);
}
async function login(user, pw) {   // pw: only for a user created at runtime; never written anywhere
  if (sessions.open > 0) throw new Error('harness rule: one session at a time; sign out first');
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await context.newPage();
  page.setDefaultTimeout(12000);
  page.on('dialog', d => d.accept().catch(() => {}));
  // INTEGRITY_CAPTURE=1: record every request this page sends for the data-integrity pack (skills/data-integrity-pack.md).
  if (process.env.INTEGRITY_CAPTURE) { try { require(path.join(ROOT, 'bin', 'integrity-lib.js')).attach(page, user); } catch (e) { record({ note: 'INTEGRITY_CAPTURE: ' + e.message }); } }
  for (let attempt = 0; attempt < 2; attempt++) {
    await page.goto(BASE + '/login.html', { waitUntil: 'networkidle' });
    await page.fill('#usernameInput', U[user] || user);
    await page.fill('#passwordInput', pw || process.env.DEMO_PW || '');
    await page.click('#loginButton');
    try {
      await page.waitForURL(u => !String(u).includes('login.html'), { timeout: 20000 });
      sessions.open++;
      await settle(page, 1500);
      return { context, page };
    } catch (e) {
      const body = await page.textContent('body').catch(() => '');
      const said = await page.textContent('#loginMessage', { timeout: 2000 }).catch(() => '');   // the refusal itself, which a branded page can push past 200 chars
      if (/maximum number of sessions|sign in failed|does not allow more users/i.test(said + ' ' + body) && attempt === 0) {
        record({ note: 'Login refused ("Sign in failed" on page; runtime log shows LicenseUtil.onNewSession = session limit); waited 60 s, retry once', user });
        await page.waitForTimeout(60000); continue;
      }
      throw new Error('login failed for ' + user + ': ' + ((said ? said + ' | ' : '') + (body || '')).replace(/\s+/g, ' ').slice(0, 200));
    }
  }
}
// Sign out and PROVE the server accepted the logout before the context closes; a context closed without that
// strands a server session (trial licence: 6 seats). Throws if the logout cannot be confirmed.
async function logout(s) {
  if (!s) return;
  const { page, context } = s;
  try { await bounded((async () => {
    if (/login\.html/.test(page.url())) {             // a 403 or similar dropped us on login.html: go back in first
      await page.goto(BASE + '/', { waitUntil: 'networkidle' }).catch(() => {});
      await settle(page, 1000);
    }
    // mx.logout() POSTs {"action":"logout"} and then the client loads index.html, which opens a NEW anonymous session
    // (anonymous home = User_Register) that also takes a licence seat. So: confirm the logout POST answered 200,
    // then block every further request and close, so no anonymous session is created.
    const done = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"action":"logout"'), { timeout: 10000 });
    await page.evaluate(() => { window.mx.logout(); });
    const res = await done;
    await context.route('**/*', route => route.abort()).catch(() => {});
    if (res.status() !== 200) throw new Error('logout POST answered ' + res.status());
    sessions.open--;
  })(), 2 * CLOSE_TIMEOUT_MS, 'logout'); } catch (e) {
    record({ note: 'LOGOUT NOT CONFIRMED (session may be stranded): ' + String(e.message).split('\n')[0] });
    throw e;
  } finally {
    await bounded(context.close(), CLOSE_TIMEOUT_MS, 'context close').catch(() => {});
  }
}
async function shot(page, name) {
  const file = path.join(SHOTS, name + TAG + '.png');
  await page.screenshot({ path: file, fullPage: true });
  return path.relative(ROOT, file);
}
function record(r) {
  const t = new Date().toISOString();
  fs.appendFileSync(RESULTS, JSON.stringify({ t, ...r }) + '\n');
  if (r.row !== undefined && r.result !== undefined) {   // a step result: feeds the Stage 6 gate
    fs.mkdirSync(path.dirname(RESULTS_JSONL), { recursive: true });
    fs.appendFileSync(RESULTS_JSONL, JSON.stringify({ t, run: RUN_ID, id: String(r.row), status: r.result, scenario: r.scenario, step: r.step }) + '\n');
  }
  console.log(JSON.stringify(r));
}
function loadState() { try { return JSON.parse(fs.readFileSync(STATE, 'utf8')); } catch { return {}; } }
function saveState(s) { fs.writeFileSync(STATE, JSON.stringify(s, null, 2)); }
async function goto(page, route) { await page.goto(BASE + '/p/' + route, { waitUntil: 'networkidle' }); await settle(page, 1200); }
// Visible Mendix error/validation text on the page, if any.
async function errors(page) {
  return page.evaluate(() => [...document.querySelectorAll('.alert-danger, .mx-validation-message, .modal-dialog .mx-dialog-body, .mx-dialog-body, .alert')]
    .filter(e => e.offsetParent !== null).map(e => e.innerText.trim()).filter(Boolean).join(' | ')).catch(() => '');
}
async function closeDialogs(page) {
  const btn = page.locator('.modal-dialog button:has-text("OK"), .mx-dialog button:has-text("OK")');
  if (await btn.count()) { await btn.first().click().catch(() => {}); await page.waitForTimeout(400); }
}
// Pick an option in a Mendix Combo box widget by visible text.
async function pickCombo(page, widgetName, text) {
  const w = page.locator('.mx-name-' + widgetName).first();
  await w.locator('input, .widget-combobox-input-container, [role="combobox"]').first().click();
  await page.waitForTimeout(600);
  const opt = page.locator('.widget-combobox-menu-list li, [role="option"]').filter({ hasText: text }).first();
  await opt.click({ timeout: 8000 });
  await page.waitForTimeout(500);
}
// Open a menu item by its caption. Atlas layouts render menu entries more than once (sidebar tree, collapsed rail, top
// bar copy), so `locator(text).first()` can hit a hidden or covered copy and time out: pr-lean2 T-01, and three judge
// videos in a row on purchase-requests-lean. This clicks the copy that is visible and on top at its centre; at phone
// width it opens the sidebar first (the UI kit starts it closed). Returns the caption clicked; throws when none is.
async function menu(page, caption) {
  const esc = caption.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const items = page.locator('.region-sidebar a, .region-topbar a, .mx-navigationtree a, .mx-menubar a, .mx-navbar a, [role="menuitem"]')
    .filter({ hasText: new RegExp('^\\s*' + esc + '\\s*$') });
  const onTop = async () => {
    for (let i = 0; i < await items.count(); i++) {
      const it = items.nth(i);
      if (!(await it.isVisible().catch(() => false))) continue;
      const hit = await it.evaluate(el => { const r = el.getBoundingClientRect(); if (!r.width || !r.height) return false;
        const at = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2); return !!at && (el.contains(at) || at.contains(el)); });
      if (hit) return it;
    }
    return null;
  };
  let it = await onTop();
  if (!it) {   // phone width: the sidebar is closed; open it with the layout's own toggle
    const toggle = page.locator('.mx-name-sidebarToggle3, .toggle-btn').first();
    if (await toggle.isVisible().catch(() => false)) { await toggle.click(); await page.waitForTimeout(500); it = await onTop(); }
  }
  if (!it) throw new Error(`menu: no visible, uncovered menu item "${caption}"`);
  await it.click();
  await settle(page, 1000);
  return caption;
}
// Load the CURRENT page at a width. Resizing a loaded page measures the desktop render (the phone nav runs at load only):
// pr-lean2 LOOK round 1 and its first phone fix were both judged on desktop-loaded pages. Use it before every 390 shot.
async function atWidth(page, width, height) {
  await page.setViewportSize({ width, height: height || (width < 768 ? 844 : 900) });
  await page.reload({ waitUntil: 'networkidle' });
  await settle(page, 1000);
}
// A step wrapper: runs fn, screenshots pass/fail, records the result.
// A step that hangs is a named FAIL, not a stuck run (journey-proof.md): STEP_TIMEOUT_MS, default 120 s;
// raise it in the environment for a step that waits out a timed window (unhappy-path-testing.md).
const STEP_TIMEOUT_MS = Number(process.env.STEP_TIMEOUT_MS || 120000);
function withTimeout(p, ms, name) {
  let t;
  return Promise.race([p, new Promise((_, rej) => { t = setTimeout(() => rej(new Error(`timeout: step "${name}" ran over ${ms} ms`)), ms); })])
    .finally(() => clearTimeout(t));
}
async function step(row, scenario, name, page, fn) {
  let ok = false, defect = '', ev = '';
  try { const r = await withTimeout(fn(), STEP_TIMEOUT_MS, name); ok = r !== false && typeof r !== 'string'; if (typeof r === 'string') defect = r; }   // a returned string is a defect: FAIL. Return booleans: `(ok && obj.kind) || 'msg'` returns obj.kind when all is right, a false FAIL (dispute T-01, defect "Fraud")
  catch (e) { defect = String(e.message).split('\n')[0].slice(0, 300); }
  if (!ok || !defect) { const er = page ? await errors(page) : ''; if (!ok && er) defect = (defect ? defect + ' | UI: ' : 'UI: ') + er.slice(0, 300); }
  if (page) ev = await shot(page, `${row}-${scenario}-${name}-${ok ? 'pass' : 'fail'}`).catch(() => '');
  record({ row, scenario, step: name, result: ok ? 'PASS' : 'FAIL', evidence: ev, defect });
  return ok;
}
module.exports = { BASE, U, start, stop, login, logout, shot, record, loadState, saveState, goto, settle, errors, pickCombo, menu, atWidth, step, closeDialogs, SHOTS };
