// Shared helpers for Playwright acceptance journeys on the Mendix CLI route. Installed as tests/lib.js.
// Password comes from $DEMO_PW only (or the pw argument for a user created at runtime); never written anywhere.
//
// RULES THE STAGE 6 GATE RELIES ON (bin/gate-check.sh stage6_proof_check):
//  1. A step PASSES only when fn returns exactly `true`, or returns nothing after at least one check(cond, msg)
//     call (fn receives `check` as its argument; a false check throws). Returning a string is a FAIL with that
//     string as the defect; false, undefined with no check, an object, a number or a throw are FAIL. An empty
//     `async () => {}` is a FAIL ("no assertion"), never a PASS.
//  2. Before its first step, every test id declares how many steps it runs: plan('T-01', 3). That writes a plan
//     line {t, run, id, event:"plan", steps} to tests/results.jsonl. The gate accepts the newest run of a test id
//     only when it has a plan line and exactly that many step lines, all PASS. A single step rerun alone, or a
//     script that died between steps, is therefore an incomplete run and FAILs the gate.
//  3. A step with a page takes a screenshot; a screenshot that fails makes the step FAIL (defect names it).
//
// Settings, all from the environment, all optional:
//   BASE             app URL (default http://localhost:8080, the Default configuration's runtime port)
//   DEMO_PW          password for login() when no pw argument is given
//   JOURNEY_USERS    persona map: a JSON object {"role":"user name"} or the path of a JSON file holding one.
//                    login(name) signs in as map[name] || name. Default: no map, names pass through.
//   HOME_PATH        path opened by logout() to get back into the app from login.html (default "/")
//   JOURNEY_TAG      optional suffix for the log, state file and screenshot names (e.g. a checkpoint label)
//   CONTROL          1 (or a label) = a CONTROL run (a mutant, a break-it run, a deliberately failing check):
//                    step and plan lines go to tests/results-control.jsonl, NEVER tests/results.jsonl, so a red
//                    control cannot land in the Stage 6 proof (skills/journey-proof.md "Control output goes in its
//                    own file"; field run build1 F-13: JOURNEY_TAG alone renamed only the log and screenshots).
//                    Without JOURNEY_TAG the tag becomes "control" (or "control-<label>").
//   SHOTS_DIR        screenshot folder (default <project>/docs/progress/snapshots/scenarios; created on use)
//   STEP_TIMEOUT_MS  per-step timeout (default 120000)
//   PLAYWRIGHT_PATH  where to require Playwright from (default: 'playwright' resolved from the project)
const path = require('path');
const fs = require('fs');
// Playwright from the project (npm i -D playwright) or PLAYWRIGHT_PATH; loaded on first start(), so the helpers
// below (step, record, plan) also run without a browser.
const pw = () => require(process.env.PLAYWRIGHT_PATH || 'playwright');
const BASE = process.env.BASE || 'http://localhost:8080';
const HOME_PATH = process.env.HOME_PATH || '/';
const ROOT = path.resolve(__dirname, '..');
const CONTROL = !!process.env.CONTROL && process.env.CONTROL !== '0';
const CONTROL_LABEL = CONTROL && !/^(1|true|yes)$/i.test(process.env.CONTROL) ? process.env.CONTROL : '';
const TAG_RAW = process.env.JOURNEY_TAG || (CONTROL ? 'control' + (CONTROL_LABEL ? '-' + CONTROL_LABEL : '') : '');
const TAG = TAG_RAW ? '-' + TAG_RAW.replace(/[^A-Za-z0-9._-]/g, '_') : '';
const SHOTS = process.env.SHOTS_DIR ? path.resolve(process.env.SHOTS_DIR) : path.join(ROOT, 'docs/progress/snapshots/scenarios');
const STATE = path.join(__dirname, 'journey-state' + TAG + '.json');
const RESULTS = path.join(__dirname, 'journey-log' + TAG + '.jsonl');   // every record() call, full detail
// Stage 6 proof: bin/gate-check.sh <root> 6 reads tests/results.jsonl. Lines: one plan line per test id per run
// {t, run, id, event:"plan", steps} and one line per step {t, run, id, status, scenario, step}. id = the TEST-PLAN
// id (T-<n>), which is the `row` of step(); status = PASS or FAIL; run = one value per process start, so the gate
// reads only the newest run of each test.
const RESULTS_JSONL = path.join(ROOT, 'tests', CONTROL ? 'results-control.jsonl' : 'results.jsonl');
const RUN_ID = new Date().toISOString();
if (CONTROL) console.error(`CONTROL run: results go to ${path.relative(ROOT, RESULTS_JSONL)}, not tests/results.jsonl (tag "${TAG_RAW}")`);
function loadUsers() {
  const v = process.env.JOURNEY_USERS;
  if (!v) return {};
  const raw = /^\s*\{/.test(v) ? v : fs.readFileSync(path.resolve(v), 'utf8');
  const m = JSON.parse(raw);   // a broken map throws at load: a typo must not sign in as the wrong user
  if (!m || typeof m !== 'object' || Array.isArray(m)) throw new Error('JOURNEY_USERS must be a JSON object {"role":"user name"}');
  return m;
}
const U = loadUsers();
let browser;
const sessions = { open: 0 };
async function start() { browser = await pw().chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic'] }); return browser; }
async function stop() { if (browser) await browser.close(); }
async function settle(page, ms = 800) {
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(ms);
}
async function openSession(user, pw) {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  const page = await context.newPage();
  page.setDefaultTimeout(12000);
  page.on('dialog', d => d.accept().catch(() => {}));
  for (let attempt = 0; attempt < 2; attempt++) {
    await page.goto(BASE + '/login.html', { waitUntil: 'networkidle' });
    await page.fill('#usernameInput', Object.prototype.hasOwnProperty.call(U, user) ? U[user] : user);
    await page.fill('#passwordInput', pw || process.env.DEMO_PW || '');
    await page.click('#loginButton');
    try {
      await page.waitForURL(u => !String(u).includes('login.html'), { timeout: 20000 });
      sessions.open++;
      await settle(page, 1500);
      return { context, page };
    } catch (e) {
      const body = await page.textContent('body').catch(() => '');
      if (/maximum number of sessions|sign in failed/i.test(body) && attempt === 0) {
        record({ note: 'Login refused ("Sign in failed" on page; runtime log shows LicenseUtil.onNewSession = session limit); waited 60 s, retry once', user });
        await page.waitForTimeout(60000); continue;
      }
      await context.close().catch(() => {});
      throw new Error('login failed for ' + user + ': ' + (body || '').replace(/\s+/g, ' ').slice(0, 200));
    }
  }
}
async function login(user, pw) {   // pw: only for a user created at runtime; never written anywhere
  if (sessions.open > 0) throw new Error('harness rule: one session at a time; sign out first (two sessions on one record: loginSecond)');
  return openSession(user, pw);
}
// A second, independent session (its own browser context, so its own cookies) while exactly one is open: the
// two-session tests (a second role reads the first role's change; two users on one record). Sign both out.
async function loginSecond(user, pw) {
  if (sessions.open !== 1) throw new Error('harness rule: loginSecond needs exactly one open session from login(); ' + sessions.open + ' open');
  return openSession(user, pw);
}
// mx.logout() POSTs {"action":"logout"} and then the client loads index.html, which opens a NEW anonymous session
// that also takes a licence seat. So: confirm the logout POST answered 200, then block every further request
// (the context stays open, so a screenshot still works), so no anonymous session is created.
async function confirmLogout(page, context) {
  const done = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"action":"logout"'), { timeout: 10000 });
  await page.evaluate(() => { window.mx.logout(); });
  const res = await done;
  await context.route('**/*', route => route.abort()).catch(() => {});
  if (res.status() !== 200) throw new Error('logout POST answered ' + res.status());
}
// A NEGATIVE sign-in test (a disabled account, demo mode off, a wrong password): fill the form once and report
// whether the app refused it. Never waits 60 s, never retries (login() does both, for the session-limit refusal,
// so a negative test through login() waited 60 s per user and then threw: field run build1 F-15).
// page: optional; give the step's page (from browser.newContext().newPage()) to screenshot the refusal, else
// a context of its own is opened (close it: r.context.close()). Returns { refused, signedIn, message, url,
// page, context }. When the sign-in unexpectedly SUCCEEDS it is logged out at once (confirmed, no seat left
// behind) and refused is false: check(r.refused, ...) in the step turns that into the FAIL it is.
// refused = still on login.html AND #loginMessage shows text within `timeout` (a click nobody answered is no proof).
async function loginRefused(user, pw, page, { timeout = 10000 } = {}) {
  let context;
  if (page) context = page.context();
  else {
    if (!browser) throw new Error('loginRefused: start() first, or pass a page');
    context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
    page = await context.newPage();
  }
  await page.goto(BASE + '/login.html', { waitUntil: 'networkidle' });
  await page.fill('#usernameInput', Object.prototype.hasOwnProperty.call(U, user) ? U[user] : user);
  await page.fill('#passwordInput', pw || process.env.DEMO_PW || '');
  await page.click('#loginButton');
  const left = page.waitForURL(u => !String(u).includes('login.html'), { timeout }).then(() => 'left', () => '');
  const msg = page.locator('#loginMessage').waitFor({ state: 'visible', timeout }).then(() => 'message', () => '');
  await Promise.race([left, msg]);
  const url = page.url();
  const signedIn = !/login\.html/.test(url);
  const message = norm(await page.locator('#loginMessage').innerText({ timeout: 1000 }).catch(() => ''));
  if (signedIn) {
    sessions.open++;
    try { await settle(page, 500); await confirmLogout(page, context); sessions.open--; }
    catch (e) { record({ note: 'loginRefused: ' + user + ' SIGNED IN and the logout was not confirmed (session may be stranded): ' + String(e.message).split('\n')[0] }); }
  }
  return { refused: !signedIn && message !== '', signedIn, message, url, page, context };
}
// Sign out and PROVE the server accepted the logout before the context closes; a context closed without that
// strands a server session (a licence seat). Throws if the logout cannot be confirmed.
async function logout(s) {
  if (!s) return;
  const { page, context } = s;
  try {
    if (/login\.html/.test(page.url())) {             // a 403 or similar dropped us on login.html: go back in first
      await page.goto(BASE + HOME_PATH, { waitUntil: 'networkidle' }).catch(() => {});
      await settle(page, 1000);
    }
    await confirmLogout(page, context);
    sessions.open--;
  } catch (e) {
    record({ note: 'LOGOUT NOT CONFIRMED (session may be stranded): ' + String(e.message).split('\n')[0] });
    throw e;
  } finally {
    await context.close().catch(() => {});
  }
}
// Full-page PNG; creates the folder; throws when the screenshot fails (step() turns that into a FAIL).
async function shot(page, name) {
  fs.mkdirSync(SHOTS, { recursive: true });
  const file = path.join(SHOTS, String(name).replace(/[\\/:*?"<>|]/g, '_') + TAG + '.png');
  await page.screenshot({ path: file, fullPage: true });
  if (!fs.existsSync(file)) throw new Error('screenshot not written: ' + file);
  return path.relative(ROOT, file);
}
function record(r) {
  const t = new Date().toISOString();
  fs.mkdirSync(path.dirname(RESULTS), { recursive: true });
  fs.appendFileSync(RESULTS, JSON.stringify({ t, run: RUN_ID, ...r }) + '\n');
  if (r.row !== undefined && r.result !== undefined) {   // a step result: feeds the Stage 6 gate
    fs.mkdirSync(path.dirname(RESULTS_JSONL), { recursive: true });
    fs.appendFileSync(RESULTS_JSONL, JSON.stringify({ t, run: RUN_ID, id: String(r.row), status: r.result, scenario: r.scenario, step: r.step }) + '\n');
  } else if (r.event === 'plan') {                       // a test's declared step count for this run
    fs.mkdirSync(path.dirname(RESULTS_JSONL), { recursive: true });
    fs.appendFileSync(RESULTS_JSONL, JSON.stringify({ t, run: RUN_ID, id: String(r.id), event: 'plan', steps: r.steps }) + '\n');
  }
  console.log(JSON.stringify(r));
}
// Declare the number of steps a test id runs in this process, before its first step (rule 2 in the header).
const planned = {}, ran = {};   // per test id in this run: declared step count, steps run so far
function plan(id, steps) {
  id = String(id);
  if (!Number.isInteger(steps) || steps < 1) throw new Error(`plan("${id}", ${steps}): steps must be a whole number >= 1`);
  if (planned[id]) throw new Error(`plan("${id}") called twice in one run`);
  if (ran[id]) throw new Error(`plan("${id}") after its first step: declare the count before step() runs`);
  planned[id] = steps;
  record({ event: 'plan', id, steps });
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
const norm = s => String(s == null ? '' : s).replace(/\s+/g, ' ').trim();
// The rows of a React list view whose text contains `text`: `<li class="mx-name-index-N">` under
// `.mx-name-<listName>` (there is no .mx-listview-item class in the React client; field run build1 F-16, 11.16.1).
// Returns a Playwright Locator: .first(), .count(), .filter({ hasText: 'Submitted' }) as usual.
function rowByText(page, listName, text) {
  return page.locator('.mx-name-' + listName + ' li[class*="mx-name-index-"]', { hasText: text });
}
// The message dialog (a show-message, a validation popup): the LAST visible .modal-dialog that has an OK button.
// A popup page is itself a .modal-dialog, so ".modal-dialog" alone finds the form, not the message (F-16).
// Returns { text, ok } (ok() clicks its OK button), or null when none shows within timeoutMs.
async function messageDialog(page, timeoutMs = 6000) {
  const d = page.locator('.modal-dialog:visible', { has: page.locator('button:has-text("OK")') }).last();
  try { await d.waitFor({ state: 'visible', timeout: timeoutMs }); } catch { return null; }
  const text = norm(await d.innerText().catch(() => ''));
  return { text, ok: async () => { await d.locator('button:has-text("OK")').first().click(); await page.waitForTimeout(400); } };
}
// Pick an option in a Mendix Combo box widget by visible text. An option whose text equals `text` wins; else the
// one option that contains it; none or several containing it throws. Reads the widget back and throws unless it
// shows the picked option. Returns the picked option's text.
async function pickCombo(page, widgetName, text) {
  const w = page.locator('.mx-name-' + widgetName).first();
  await w.locator('input, .widget-combobox-input-container, [role="combobox"]').first().click();
  await page.waitForTimeout(600);
  const opts = page.locator('.widget-combobox-menu-list li, [role="option"]');
  const texts = (await opts.allInnerTexts()).map(norm);
  const want = norm(text);
  const exact = texts.map((x, i) => (x === want ? i : -1)).filter(i => i >= 0);
  const hits = exact.length ? exact : texts.map((x, i) => (x.includes(want) ? i : -1)).filter(i => i >= 0);
  if (hits.length === 0) throw new Error(`pickCombo ${widgetName}: no option contains "${want}" (options: ${texts.slice(0, 10).join(' / ')})`);
  if (hits.length > 1) throw new Error(`pickCombo ${widgetName}: "${want}" is ambiguous, ${hits.length} options ${exact.length ? 'read exactly' : 'contain'} it: ${hits.slice(0, 10).map(i => texts[i]).join(' / ')}`);
  const idx = hits[0];
  const picked = texts[idx];
  await opts.nth(idx).click({ timeout: 8000 });
  await page.waitForTimeout(500);
  const input = w.locator('input').first();
  const shown = [];
  if (await input.count()) shown.push(norm(await input.inputValue().catch(() => '')));
  shown.push(...String(await w.innerText().catch(() => '')).split('\n').map(norm));
  if (!shown.includes(picked)) throw new Error(`pickCombo ${widgetName}: picked "${picked}" but the widget shows "${shown.filter(Boolean).join(' / ')}"`);
  return picked;
}
// A step wrapper: runs fn, screenshots pass/fail, records the result. PASS rule: header, rule 1.
// A step that hangs is a named FAIL, not a stuck run (journey-proof.md): STEP_TIMEOUT_MS, default 120 s;
// raise it in the environment for a step that waits out a timed window (unhappy-path-testing.md).
const STEP_TIMEOUT_MS = Number(process.env.STEP_TIMEOUT_MS || 120000);
function withTimeout(p, ms, name) {
  let t;
  return Promise.race([p, new Promise((_, rej) => { t = setTimeout(() => rej(new Error(`timeout: step "${name}" ran over ${ms} ms`)), ms); })])
    .finally(() => clearTimeout(t));
}
async function step(row, scenario, name, page, fn) {
  const id = String(row);
  if (!planned[id] && !ran[id]) console.error(`WARNING: step for ${id} without plan("${id}", <steps>) in this run: the Stage 6 gate will not accept this run`);
  ran[id] = (ran[id] || 0) + 1;
  let ok = false, defect = '', ev = '', checks = 0;
  const check = (cond, msg) => { if (!cond) throw new Error(msg || 'check failed'); checks++; return true; };
  try {
    const r = await withTimeout(Promise.resolve().then(() => fn(check)), STEP_TIMEOUT_MS, name);
    if (r === true) ok = true;
    else if (typeof r === 'string') defect = r;                        // a returned string is a defect: FAIL
    else if (r === undefined && checks > 0) ok = true;
    else if (r === undefined) defect = 'no assertion: fn returned nothing and called no check(); return true, a defect string, or call check(cond, msg)';
    else if (r !== false) defect = 'fn returned ' + (r === null ? 'null' : typeof r) + ', not true: return true, a defect string, or call check(cond, msg)';
  } catch (e) { defect = String(e && e.message || e).split('\n')[0].slice(0, 300); }
  if (!ok && page) { const er = await errors(page); if (er) defect = (defect ? defect + ' | UI: ' : 'UI: ') + er.slice(0, 300); }
  if (page) {
    try { ev = await shot(page, `${row}-${scenario}-${name}-${ok ? 'pass' : 'fail'}`); }
    catch (e) { ok = false; defect = (defect ? defect + ' | ' : '') + 'screenshot failed: ' + String(e && e.message || e).split('\n')[0].slice(0, 200); }
  }
  record({ row, scenario, step: name, result: ok ? 'PASS' : 'FAIL', evidence: ev, defect });
  return ok;
}
// Open a navigation menu item by its caption (the caption (navigation-view) prints for the menu-item). The layout
// renders the menu twice (top bar and sidebar), one copy hidden at a given width, so getByText(...).first() hits the
// hidden copy (field run build2 F2-11): take the first VISIBLE menuitem whose text or title is the caption.
// An item in a collapsed (off-canvas) sidebar counts as visible but is outside the viewport: only an item whose box is
// on screen is clicked; when none is, the sidebar toggle is pressed once and the items are tried again (390 px).
// Throws when no on-screen item has it. Used by journeys and by bin/look-shots.js / bin/wiring-sweep.js.
async function nav(page, caption) {
  const want = norm(caption);
  for (let round = 0; round < 2; round++) {
    const items = page.locator('[role="menuitem"], .mx-navbar-item a, .mx-navigationtree a');
    const n = await items.count(), vw = (page.viewportSize() || { width: 1440 }).width;
    for (let i = 0; i < n; i++) {
      const it = items.nth(i);
      const t = norm(await it.innerText().catch(() => '')), ti = norm(await it.getAttribute('title').catch(() => ''));
      if (t !== want && ti !== want) continue;
      const b = await it.boundingBox().catch(() => null);
      if (!b || b.width === 0 || b.x < 0 || b.x >= vw) continue;
      if (await it.click({ timeout: 3000 }).then(() => true, () => false)) { await settle(page); return true; }
    }
    const toggle = page.locator('.toggle-btn:visible, [class*="mx-name-sidebarToggle"]:visible').first();
    if (round || !(await toggle.count())) break;
    await toggle.click({ timeout: 3000 }).catch(() => {}); await page.waitForTimeout(600);
  }
  throw new Error(`nav: no on-screen menu item "${want}"`);
}
module.exports = { BASE, U, start, stop, login, loginSecond, loginRefused, logout, shot, record, plan, loadState, saveState, goto, settle, errors, pickCombo, rowByText, messageDialog, step, closeDialogs, nav, SHOTS, RESULTS_JSONL, RUN_ID, CONTROL };
