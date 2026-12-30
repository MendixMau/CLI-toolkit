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
// {t, run, id, status, ...}. id = the TEST-PLAN id (T-<n>), which is the `row` of step(); status = PASS or FAIL,
// or SKIPPED with cascade (record(), below);
// run = one value per process start, so the gate reads only the newest run of each test.
const RESULTS_JSONL = path.join(ROOT, 'tests', 'results.jsonl');
const RUN_ID = new Date().toISOString();
const U = (() => { try { return JSON.parse(fs.readFileSync(path.join(__dirname, 'users.json'), 'utf8')); } catch { return {}; } })();
let browser;
// ---- Sessions. A trial licence caps a runtime at 6 sessions (anonymous ones included); the 7th sign-in reads
// "Sign in failed." (HTTP 560; runtime log: "Maximum number of sessions exceeded! (You are currently using a trial
// license)") and the oldest session is NOT kicked. A browser that dies without signing out keeps its seat until the
// runtime's SessionTimeout (10 min + a 5-min sweep by default; ~66 s with run-settings.scm's dev values).
// TAB MODE (default; JOURNEY_TABS=0 is the old mode): one browser context = one session per user, reused; login() opens
// a new tab in it and logout() closes the tab. Sessions = distinct users, however many journeys run at once (field:
// 32 tabs over 4 roles held 4 seats). A runtime-made user (not in tests/users.json) is signed out when its last tab
// closes; role users at stop(). So a role user's session CARRIES OVER between journeys: a journey that needs a new
// session (it blocks the user, changes its role, or clicks the app's own Sign out first) signs in with
// login(user, pw, { fresh: true }), which signs the user's session out first. A reused session that has expired
// (login.html) or turned anonymous (no mx.session user: the app's Sign out with anonymous access on) is signed in again.
// SESSION_BUDGET (default 5: the cap minus one spare seat for a human, a LOOK or a judge)
// is never exceeded: an idle user's session is signed out to make room, else the sign-in is refused, named.
// Every exit path signs out before the browser closes: stop(), a thrown error, process.exit(), SIGINT, SIGTERM, SIGHUP
// (skills/parallel-journeys.md). They share one promise: stop() is one run however many paths call it, and a session has
// one sign-out (leaving), which stop() awaits too when a journey started it.
const TABS = process.env.JOURNEY_TABS !== '0';
const SESSION_BUDGET = Math.max(1, Number(process.env.SESSION_BUDGET || 5));
const SEAT_WAIT_MS = Number(process.env.SEAT_WAIT_MS || 60000);
const sessions = { open: 0, pending: 0, peak: 0, budget: SESSION_BUDGET, mode: TABS ? 'tabs' : 'contexts' };
const live = new Set();          // old mode: {page, context} signed in and not yet signed out
const ctxs = new Map();          // tab mode: login name -> {name, context, refs, used, pw, first, ready}
const ROLE_LOGINS = new Set(Object.values(U));
const { AsyncLocalStorage } = require('async_hooks');
const laneStore = new AsyncLocalStorage();
const sleep = ms => new Promise(r => setTimeout(r, ms));
let closing = false;             // stop() is signing out: journeys still in flight may not sign in again or sign out alone
const signingIn = new Set();     // sign-ins whose answer is not in yet: each may hold a seat the moment it answers
const leaving = new Map();       // context -> its one sign-out in flight
const STOPPING = 'run is stopping (sign-out of every session in progress): no new sign-in for ';
async function start() {
  closing = false;
  // handleSIG*: false — Playwright's own handlers close the browser on Ctrl-C before ours can sign out (field: SIGINT
  // exited in 0.17 s with 0 sign-outs and the seats held ~65 s); ours signs out, then closes the browser.
  browser = await pw().chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic'], handleSIGINT: false, handleSIGTERM: false, handleSIGHUP: false });
  if (!start.hooked) {             // forced sign-out on SIGINT / SIGTERM / a crash: a dead run must not strand seats
    start.hooked = true;
    const bail = (why, code) => { if (bail.on) return; bail.on = true;
      try { record({ note: why + ': signing out ' + sessions.open + ' session(s) before exit' }); } catch (e) { /* exiting */ }
      bounded(stop(), 5 * CLOSE_TIMEOUT_MS, 'sign-out on ' + why).catch(() => {}).finally(() => { bail.exiting = true; process.exit(code); }); };
    process.on('SIGINT', () => bail('SIGINT', 130));
    process.on('SIGTERM', () => bail('SIGTERM', 143));
    process.on('SIGHUP', () => bail('SIGHUP', 129));     // the terminal closed
    process.on('uncaughtException', e => { console.error(e); bail('uncaught exception', 1); });
    // A journeys file whose catch ends in process.exit(1) without stop() kept its seats (field: Mendix 11.18, 1 of 1).
    // With a session open, the exit waits for the sign-out; the code after the call still runs, but cannot sign in.
    const exit = process.exit.bind(process);
    process.exit = code => {
      if (bail.exiting || !(sessions.open || signingIn.size || leaving.size)) return exit(code);
      bail('process.exit(' + (code === undefined ? '' : code) + ')', code === undefined ? process.exitCode : code);
    };
  }
  return browser;
}
// Hard bounds on teardown: a finished run hung 25 min in its final logout until killed (exit 143) with every
// step already recorded PASS (field round 4, sampleappa). Closing must never outlive the results.
const CLOSE_TIMEOUT_MS = Number(process.env.CLOSE_TIMEOUT_MS || 20000);
function bounded(p, ms, what) {
  let t;
  return Promise.race([p, new Promise((_, rej) => { t = setTimeout(() => rej(new Error(`timeout: ${what} ran over ${ms} ms`)), ms); })])
    .finally(() => clearTimeout(t));
}
// One stop at a time: a second stop() (the runner's finally, while the SIGINT handler's is still signing out) waits
// for the first instead of closing the browser under it (field: 2 of 3 sign-outs cut off, seats held ~70 s).
let stopping = null;
function stop() {
  if (!stopping) stopping = (async () => {
    closing = true;
    // A sign-in already sent takes its seat when it answers: wait for it, or the sign-out below runs on a session that is
    // not there yet and the seat stays (field: SIGINT 30 ms after the login POST, seat held). One not sent yet gives up.
    if (signingIn.size) { await bounded(Promise.allSettled([...signingIn]), CLOSE_TIMEOUT_MS, 'sign-in in flight').catch(e => record({ note: String(e.message) })); await sleep(0); }
    // All at once: one sign-out that hangs may not use up the time of the others.
    const all = [...live].map(s => logout(s).catch(() => {}));
    for (const c of [...ctxs.values()]) { ctxs.delete(c.name); if (c.context) all.push(signOut(c.context, c.name)); }
    await Promise.all([...all, ...[...leaving.values()].map(p => p.catch(() => {}))]);
    if (browser) { const b = browser; browser = null; await bounded(b.close(), CLOSE_TIMEOUT_MS, 'browser close').catch(e => record({ note: String(e.message) })); }
  })().finally(() => { stopping = null; });
  return stopping;
}
async function settle(page, ms = 800) {
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(ms);
}
async function newTab(context, user) {
  const page = await context.newPage();
  page.setDefaultTimeout(12000);
  page.on('dialog', d => d.accept().catch(() => {}));
  // INTEGRITY_CAPTURE=1: record every request this page sends for the data-integrity pack (skills/data-integrity-pack.md).
  if (process.env.INTEGRITY_CAPTURE) { try { require(path.join(ROOT, 'bin', 'integrity-lib.js')).attach(page, user); } catch (e) { record({ note: 'INTEGRITY_CAPTURE: ' + e.message }); } }
  return page;
}
// A seat under SESSION_BUDGET, or a named refusal. Tab mode first signs out the least recently used idle user.
async function takeSeat(name) {
  const until = Date.now() + SEAT_WAIT_MS;
  for (;;) {
    if (sessions.open + sessions.pending < sessions.budget) { sessions.pending++; return; }
    const idle = [...ctxs.values()].filter(c => c.name !== name && c.refs === 0 && c.context && !c.first).sort((a, b) => a.used - b.used)[0];
    if (idle) { ctxs.delete(idle.name); record({ note: 'session budget ' + sessions.budget + ' reached: signing out idle ' + idle.name + ' to sign in ' + name }); await signOut(idle.context, idle.name); continue; }
    if (Date.now() > until) {
      const who = (TABS ? [...ctxs.keys()] : [...live].map(s => s.user)).filter(k => k !== name).join(', ');
      throw new Error(`session budget: ${sessions.open} of ${sessions.budget} sessions open (${who}) and none idle; refused to sign in ${name}. ` +
        'Fewer lanes, or SESSION_BUDGET up to the licence cap minus one (trial cap 6)');
    }
    await sleep(250);
  }
}
function signIn(...a) { const p = doSignIn(...a); signingIn.add(p); p.finally(() => signingIn.delete(p)).catch(() => {}); return p; }
async function doSignIn(page, name, pw, count = true) {   // count=false: the sign-in replaces a session already counted
  const pass = String(pw || process.env.DEMO_PW || '');
  if (!pass.trim()) throw new Error('no password for ' + name + ': set DEMO_PW; nothing was sent');   // a blank one costs failed sign-ins and can block the user
  for (let attempt = 0; attempt < 2; attempt++) {
    if (closing) throw new Error(STOPPING + name);
    await page.goto(BASE + '/login.html', { waitUntil: 'networkidle' });
    await page.fill('#usernameInput', name);
    await page.fill('#passwordInput', pass);
    if (closing) throw new Error(STOPPING + name);   // nothing sent yet, so no seat
    const answer = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"action":"login"'), { timeout: 20000 }).catch(() => null);
    await page.click('#loginButton');
    try {
      await page.waitForURL(u => !String(u).includes('login.html'), { timeout: 20000 });
      if (count) { sessions.open++; sessions.peak = Math.max(sessions.peak, sessions.open); }
      await settle(page, 1500);   // also when stop() waits for this sign-in: signed out with its first requests still running, the runtime can keep the session
      return;
    } catch (e) {
      const res = await answer; const code = res ? res.status() : 0;
      const body = await page.textContent('body').catch(() => '');
      const said = await page.textContent('#loginMessage', { timeout: 2000 }).catch(() => '');   // the refusal itself, which a branded page can push past 200 chars
      const cap = code === 560 || /maximum number of sessions|does not allow more users/i.test(said + ' ' + body);
      if ((cap || /sign in failed/i.test(said + ' ' + body)) && attempt === 0) {
        record({ note: cap ? `Login refused: licence session cap (HTTP ${code}; runtime log "Maximum number of sessions exceeded!"); ${sessions.open} open here, the rest are other clients or leaks; waited 60 s, retry once`
          : 'Login refused ("Sign in failed" on page); waited 60 s, retry once', user: name });
        for (const until = Date.now() + Number(process.env.LOGIN_RETRY_MS || 60000); !closing && Date.now() < until;) await sleep(250);
        continue;
      }
      throw new Error('login failed for ' + name + (cap ? ' (licence session cap, HTTP ' + code + ')' : '') + ': ' + ((said ? said + ' | ' : '') + (body || '')).replace(/\s+/g, ' ').slice(0, 200));
    }
  }
}
// opts.fresh (tab mode): sign the user's existing session out first, so this journey starts on a new session. Use it
// in a journey that blocks the user, changes its role or rights, or signs out through the app, and in the journey after
// one that did. The old mode signs in afresh every time anyway.
async function login(user, pw, opts = {}) {   // pw: only for a user created at runtime; never written anywhere
  const name = U[user] || user;
  if (closing) throw new Error(STOPPING + name);
  if (TABS) { if (opts.fresh) await dropUser(name); return tabLogin(name, pw, user); }
  if (sessions.open > 0) throw new Error('harness rule: one session at a time; sign out first');
  await takeSeat(name);
  let context;
  try {
    context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
    const page = await newTab(context, user);   // INTEGRITY_CAPTURE's `who` stays what the journey passed (a role key)
    await signIn(page, name, pw);
    const s = { context, page, user: name }; live.add(s); return s;
  } catch (e) { if (context) await bounded(context.close(), CLOSE_TIMEOUT_MS, 'context close').catch(() => {}); throw e; }
  finally { sessions.pending--; }
}
// fresh: sign out the user's session once no journey uses it (waits up to SEAT_WAIT_MS, then refuses by name).
async function dropUser(name) {
  const until = Date.now() + SEAT_WAIT_MS;
  for (;;) {
    const c = ctxs.get(name);
    if (!c) return;
    await (c.ready || Promise.resolve()).catch(() => {});
    if (ctxs.get(name) !== c) continue;
    if (c.refs === 0) {
      ctxs.delete(name); record({ note: 'fresh sign-in: signing out the session of ' + name + ' first', user: name });
      await signOut(c.context, name); return;
    }
    if (Date.now() > until) throw new Error(`fresh sign-in of ${name}: ${c.refs} journey(s) still use its session; refused. ` +
      'Run the journeys of this user that change it serially (TAGS serial, or one touches key)');
    await sleep(250);
  }
}
// Who the tab's session belongs to: the login name, '' for an anonymous session, null when the client cannot tell. The name comes
// from the user object: the 11.18 client has no getUserName(), so asking for that answered null for everyone signed in.
async function sessionUser(page) {
  return page.evaluate(() => { const s = window.mx && window.mx.session; if (!s) return null;
    try { if (typeof s.isGuest === 'function' && s.isGuest()) return ''; return s.getUserObject().get('Name') || null; } catch (e) { return null; } })
    .catch(() => null);
}
async function tabLogin(name, pw, user) {
  let c = ctxs.get(name);
  if (!c) {
    c = { name, refs: 0, used: Date.now(), pw, first: null, context: null };
    ctxs.set(name, c);
    c.ready = (async () => {
      try { await takeSeat(name); } catch (e) { ctxs.delete(name); throw e; }
      try {
        c.context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
        c.first = await newTab(c.context, user);
        await signIn(c.first, name, pw);
      } catch (e) { ctxs.delete(name); if (c.context) await bounded(c.context.close(), CLOSE_TIMEOUT_MS, 'context close').catch(() => {}); throw e; }
      finally { sessions.pending--; }
    })();
  }
  // refs before the await: awaiting c.ready yields, and another lane's takeSeat() must not see this user idle and sign
  // it out under the journey that is about to use it (an LRU race).
  c.refs++; c.used = Date.now();
  let page;
  try {
    await c.ready;
    if (ctxs.get(name) !== c) throw new Error('tab mode: the session of ' + name + ' was signed out while this journey signed in');
    if (c.first) { page = c.first; c.first = null; }       // the sign-in tab serves the first journey
    else {
      page = await newTab(c.context, user);
      await page.goto(BASE + '/', { waitUntil: 'networkidle' }); await settle(page, 1500);
      await revive(c, page, user);
    }
  } catch (e) {
    c.refs--;
    if (page) await bounded(page.close(), CLOSE_TIMEOUT_MS, 'tab close').catch(() => {});
    throw e;
  }
  return { context: c.context, page, user: name };
}
// A reused session that is no longer this user's: expired (login.html; its seat is free, so the new sign-in takes one
// through takeSeat) or anonymous (the app's own Sign out with anonymous access on; the anonymous session holds the seat
// and the sign-in replaces it). One re-sign-in per user at a time; the other tabs wait for it and reload.
async function revive(c, page, user) {
  const expired = /login\.html/.test(page.url());
  const who = expired ? null : await sessionUser(page);
  if (!expired && (who === null || who.toLowerCase() === c.name.toLowerCase())) return;
  if (c.reauth) { await c.reauth; await page.goto(BASE + '/', { waitUntil: 'networkidle' }); await settle(page, 1500); return; }
  c.reauth = (async () => {
    record({ note: 'tab mode: the session of ' + c.name + (expired ? ' had expired' : who === '' ? ' had turned anonymous (signed out through the app)' : ' belongs to ' + who) + '; signing in again', user: c.name });
    if (who) {   // another user's session: a sign-in over it leaves it open on the runtime, a seat until SessionTimeout (11.18), so sign it out first
      const done = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"action":"logout"'), { timeout: 10000 }).catch(() => null);
      await page.evaluate(() => { window.mx.logout(); }); await done; await settle(page, 1500);
    }
    if (!expired) { await signIn(page, c.name, c.pw, false); return; }
    sessions.open--;
    try {
      await takeSeat(c.name);
      try { await signIn(page, c.name, c.pw); } finally { sessions.pending--; }
    } catch (e) {   // no session and no seat counted: drop the context, so stop() does not count its sign-out again
      if (ctxs.get(c.name) === c) ctxs.delete(c.name);
      await bounded(c.context.close(), CLOSE_TIMEOUT_MS, 'context close').catch(() => {});
      throw e;
    }
  })().finally(() => { c.reauth = null; });
  await c.reauth;
}
// The real sign-out: logout POST answered 200, then every further request blocked (mx.logout() reloads index.html,
// which would open a NEW anonymous session: a seat), then the context closes. Never close a context without it.
// Closes the user's other tabs first, so a journey still in flight (stop() on SIGINT) sends nothing more on the session
// being signed out. Known limit, measured: a sign-out sent while one of those tabs had a request running answered 200
// and yet the runtime kept the session (listed by (app-users), counted by the cap) until SessionTimeout.
function signOut(context, name) { return once(context, () => doSignOut(context, name)); }
// One sign-out per session: a second caller gets the promise of the first, and stop() awaits those a journey started.
function once(context, fn) {
  if (!leaving.has(context)) leaving.set(context, fn().finally(() => leaving.delete(context)));
  return leaving.get(context);
}
async function doSignOut(context, name) {
  let page;
  try { await bounded((async () => {
    for (const p of (context.pages ? context.pages() : [])) await p.close().catch(() => {});
    page = await context.newPage();
    await page.goto(BASE + '/', { waitUntil: 'networkidle' }).catch(() => {});
    await settle(page, 800);
    if (/login\.html/.test(page.url())) { sessions.open--; record({ note: 'sign-out: the session of ' + name + ' had already ended' }); return; }
    const done = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"action":"logout"'), { timeout: 10000 });
    done.catch(() => {});   // no client on the page: evaluate throws first, and this one is then nobody's
    await page.evaluate(() => { window.mx.logout(); });
    const res = await done;
    await context.route('**/*', route => route.abort()).catch(() => {});
    if (res.status() !== 200) throw new Error('logout POST answered ' + res.status());
    sessions.open--;
  })(), 2 * CLOSE_TIMEOUT_MS, 'logout'); } catch (e) {
    record({ note: 'LOGOUT NOT CONFIRMED (session may be stranded): ' + name + ': ' + String(e.message).split('\n')[0] });
  } finally {
    await bounded(context.close(), CLOSE_TIMEOUT_MS, 'context close').catch(() => {});
  }
}
// Sign out and PROVE the server accepted the logout before the context closes; a context closed without that
// strands a server session (trial licence: 6 seats). Old mode throws if the logout cannot be confirmed.
// Tab mode: closes the tab; the session stays for the user's next journey (signed out at stop()): a role change or a
// block made in this journey is still on it then. A journey that needs a new session uses login(user, pw, { fresh: true }).
async function logout(s) {
  if (!s) return;
  const { page, context } = s;
  const c = TABS && [...ctxs.values()].find(x => x.context === context);
  if (TABS && (closing || !c)) { await bounded(page.close(), CLOSE_TIMEOUT_MS, 'tab close').catch(() => {}); return; }   // stop() owns every sign-out now; or the session was already signed out (fresh, budget, a failed re-sign-in)
  if (c) {
    await bounded(page.close(), CLOSE_TIMEOUT_MS, 'tab close').catch(() => {});
    c.refs--; c.used = Date.now();
    if (c.refs <= 0 && !ROLE_LOGINS.has(c.name)) { ctxs.delete(c.name); await signOut(c.context, c.name); }   // a runtime-made user: done
    return;
  }
  return once(context, () => doLogout(s));
}
async function doLogout({ page, context }) {   // the old mode's sign-out
  for (const x of live) if (x.context === context) live.delete(x);
  try { await bounded((async () => {
    if (/login\.html/.test(page.url())) {             // a 403 or similar dropped us on login.html: go back in first
      await page.goto(BASE + '/', { waitUntil: 'networkidle' }).catch(() => {});
      await settle(page, 1000);
    }
    // mx.logout() POSTs {"action":"logout"} and then the client loads index.html, which opens a NEW anonymous session
    // (anonymous home = User_Register) that also takes a licence seat. So: confirm the logout POST answered 200,
    // then block every further request and close, so no anonymous session is created.
    const done = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"action":"logout"'), { timeout: 10000 });
    done.catch(() => {});   // no client on the page: evaluate throws first, and this one is then nobody's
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
// ---- Lanes (bin/journeys-run.js --lanes N runs lanes of journeys at once in one browser). Data helpers that keep
// lanes apart: uniq() names carry the lane letter and milliseconds (HHMMSS alone collided across lanes in the same
// second); laneItem(pool) gives each lane its own seeded record to assert deltas on (lane 1 and a plain run get pool[0]).
function inLane(lane, fn) { return laneStore.run(lane, fn); }
function lane() { return laneStore.getStore() || { name: '', idx: 0 }; }
let uniqSeq = 0;
function uniq(prefix = '') {
  const d = new Date(), p = (n, w = 2) => String(n).padStart(w, '0');
  return prefix + p(d.getHours()) + p(d.getMinutes()) + p(d.getSeconds()) + p(d.getMilliseconds(), 3)
    + String.fromCharCode(97 + (lane().idx % 26)) + (++uniqSeq).toString(36);
}
function laneItem(pool) { return pool[lane().idx % pool.length]; }
async function shot(page, name) {
  const file = path.join(SHOTS, name + TAG + '.png');
  await page.screenshot({ path: file, fullPage: true });
  return path.relative(ROOT, file);
}
// The server side of an error dialog. From Mendix 11.18 an unexpected error's dialog says only "An error occurred, please
// contact your system administrator." and, in its footer, "Error ID: 91211df1"; the app log's line of that error starts
// with the same ID and names the microflow and the step. A message the app itself shows has no ID, nor has an older app.
// The log: the one the CLI's start writes, <app>/.mendix-cache/cli/run/runtime.log (what (app-log) reads; emptied at each
// start), or $MXTK_RUNTIME_LOG. Read from disk: no MCP call, so it works while another client holds the server.
const errorIdIn = text => (/\bError ID: ([A-Za-z0-9]{6,16})\b/.exec(text || '') || [])[1] || '';
const rel = f => path.relative(ROOT, f).split(path.sep).join('/');
function appLogs() {
  if (process.env.MXTK_RUNTIME_LOG) return [process.env.MXTK_RUNTIME_LOG];
  let apps = []; try { apps = fs.readdirSync(path.join(ROOT, 'apps')).map(d => path.join(ROOT, 'apps', d)); } catch (e) { /* one app */ }
  const dirs = [path.join(ROOT, 'app'), ROOT, ...apps];
  return dirs.map(d => path.join(d, '.mendix-cache', 'cli', 'run', 'runtime.log')).filter(f => fs.existsSync(f));
}
// {file, text}: the log entry of that ID, up to its stack trace (the message can span lines; the step is on its last one).
function logOfError(id) {
  for (const file of appLogs()) {
    let lines; try {   // the last 4 MB: a log grows for as long as the app runs
      const fd = fs.openSync(file, 'r');
      try { const size = fs.fstatSync(fd).size, n = Math.min(size, 4 << 20), b = Buffer.alloc(n); fs.readSync(fd, b, 0, n, size - n); lines = b.toString('utf8').split(/\r?\n/); }
      finally { fs.closeSync(fd); }
    } catch (e) { continue; }
    const i = lines.findIndex(l => l.includes('[Error ID: ' + id + ']')); if (i < 0) continue;
    let n = i + 1; while (n < lines.length && n < i + 12 && !/^(\d{4}-\d\d-\d\d |Advanced stacktrace)/.test(lines[n])) n++;
    return { file: rel(file), text: lines.slice(i, n).join('\n').trim().slice(0, 1500) };
  }
  return null;
}
// Cascade: after the first FAIL of a journey, a later FAIL of the same journey is recorded SKIPPED with cascade: '<id>/<first
// red step>'. The step did run (a step that stands on its own still reads PASS) and its defect is kept, but one fault gives one
// FAIL, not one per step behind it and a crash on top. SKIPPED is no pass for any gate: fix the first red, run the id again.
const firstRed = new Map();   // test id -> '<id>/<step>'
function record(r) {
  const t = new Date().toISOString();
  const id = r.result === 'FAIL' ? r.errorId || errorIdIn(r.defect) : '', hit = id && logOfError(id);
  if (id) r = { ...r, errorId: id, ...(hit ? { errorLog: hit.text } : {}) };
  if (r.row !== undefined && r.result === 'FAIL') {
    const k = String(r.row);
    if (firstRed.has(k)) r = { ...r, result: 'SKIPPED', cascade: firstRed.get(k) }; else firstRed.set(k, k + '/' + (r.step || r.scenario || 'step'));
  }
  fs.appendFileSync(RESULTS, JSON.stringify({ t, ...r }) + '\n');
  if (r.row !== undefined && r.result !== undefined) {   // a step result: feeds the Stage 6 gate
    fs.mkdirSync(path.dirname(RESULTS_JSONL), { recursive: true });
    fs.appendFileSync(RESULTS_JSONL, JSON.stringify({ t, run: RUN_ID, id: String(r.row), status: r.result, scenario: r.scenario, step: r.step, ...(r.cascade ? { cascade: r.cascade } : {}) }) + '\n');
  }
  console.log(JSON.stringify(r));
  if (hit) console.log(`  Error ID ${id} in ${hit.file}:\n    ` + hit.text.replace(/\n/g, '\n    '));
  else if (id) console.log(`  Error ID ${id}: not in ${appLogs().map(rel).join(', ') || 'an app log on disk (none under app/.mendix-cache/cli/run; set MXTK_RUNTIME_LOG)'}; read (app-log 'error)`);
}
function loadState() { try { return JSON.parse(fs.readFileSync(STATE, 'utf8')); } catch { return {}; } }
function saveState(s) { fs.writeFileSync(STATE, JSON.stringify(s, null, 2)); }
async function goto(page, route) { await page.goto(BASE + '/p/' + route, { waitUntil: 'networkidle' }); await settle(page, 1200); }
// Visible Mendix error/validation text on the page, if any. An error dialog's ID is in its footer, not in its body.
async function errors(page) {
  return page.evaluate(() => [...document.querySelectorAll('.alert-danger, .mx-validation-message, .modal-dialog .mx-dialog-body, .mx-dialog-body, .mx-dialog-footer-note, .alert')]
    .filter(e => e.offsetParent !== null).map(e => e.innerText.trim()).filter(Boolean).join(' | ')).catch(() => '');
}
async function closeDialogs(page) {
  const btn = page.locator('.modal-dialog button:has-text("OK"), .mx-dialog button:has-text("OK")');
  if (await btn.count()) { await btn.first().click().catch(() => {}); await page.waitForTimeout(400); }
}
// Pick an option in a Mendix Combo box widget by visible text. Looks in the open dialog when there is one (the page under
// a popup stays visible but covered), takes the first visible widget of that name, and clicks only inside it: a read-only
// Combo box times out instead of the next row's being picked. The widget renders its menu inside itself.
async function pickCombo(page, widgetName, text) {
  // Re-evaluated while waiting: the page counts only once no dialog is open, so a popup still closing is waited out and
  // one still rendering never falls through to the page behind it.
  const w = page.locator('.modal-dialog:visible').last().locator('.mx-name-' + widgetName)
    .or(page.locator('body:not(:has(.modal-dialog:visible)) .mx-name-' + widgetName))
    .filter({ has: page.locator(':visible') }).first();
  await w.locator('input:visible, .widget-combobox-input-container:visible, [role="combobox"]:visible').first().click();
  await page.waitForTimeout(600);
  const opt = w.locator('.widget-combobox-menu-list li:visible, [role="option"]:visible').filter({ hasText: text }).first();
  await opt.click({ timeout: 8000 });
  await page.waitForTimeout(500);
}
// Open a menu item by its caption. Atlas layouts render menu entries more than once (sidebar tree, collapsed rail, top
// bar copy), so `locator(text).first()` can hit a hidden or covered copy and time out: pr-lean2 T-01, and three judge
// videos in a row on purchase-requests-lean. This clicks the copy that is visible and on top at its centre. None is:
// it opens the item's closed group (navigation tree, menu bar submenu), or the sidebar when the sidebar itself is closed
// (phone width, where the UI kit starts it closed, or a collapsed rail), and looks again. An open sidebar is never
// toggled: until 2026-12-24 an item in a closed group collapsed the desktop sidebar (240 to 48 px) and was then not found.
// Returns the caption clicked; throws when none is.
// menuTarget runs in the page on one copy of the item: the copy itself ('item') or the outermost closed group it sits in
// ('group'), when that is visible and on top; else null. A group in a closed sidebar waits until the sidebar is open.
function menuTarget(el, want) {
  let t = el;
  if (want === 'group') {
    const bar = el.closest('.mx-scrollcontainer-toggleable');
    if (bar && !bar.parentElement.classList.contains('mx-scrollcontainer-open')) return null;
    t = null;
    for (let li = el.parentElement.closest('li'); li; li = li.parentElement.closest('li')) {
      const head = [...li.children].find(c => c !== el && c.matches('a, [role="menuitem"], [role="treeitem"]'));
      if (head && (head.getAttribute('aria-expanded') === 'false' || li.matches('.mx-navigationtree-collapsed, .dropdown:not(.open)'))) t = head;
    }
  }
  if (!t || getComputedStyle(t).visibility === 'hidden') return null;
  let r = t.getBoundingClientRect(); if (!r.width || !r.height) return null;
  if (r.bottom > innerHeight || r.top < 0) { t.scrollIntoView({ block: 'center', inline: 'nearest' }); r = t.getBoundingClientRect(); }
  const at = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2);
  return at && (t.contains(at) || at.contains(t)) ? t : null;
}
async function menu(page, caption) {
  const esc = caption.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const items = page.locator('.region-sidebar a, .region-topbar a, .mx-navigationtree a, .mx-menubar a, .mx-navbar a, [role="menuitem"]')
    .filter({ hasText: new RegExp('^\\s*' + esc + '\\s*$') });
  const find = async want => {
    for (let i = 0; i < await items.count(); i++) {
      const t = (await items.nth(i).evaluateHandle(menuTarget, want)).asElement();
      if (t) return want === 'item' ? items.nth(i) : t;   // a locator finds the item again when the menu re-renders
    }
    return null;
  };
  // The sidebar this toggle controls (aria-controls when it has it, else the page's first one) is closed.
  const toggle = page.locator('.mx-name-sidebarToggle3, .toggle-btn').first();
  const sidebarClosed = () => toggle.evaluate(b => {
    const bar = document.getElementById(b.getAttribute('aria-controls') || '') || document.querySelector('.mx-scrollcontainer-toggleable');
    return bar ? !bar.parentElement.classList.contains('mx-scrollcontainer-open') : !document.querySelector('.mx-scrollcontainer-open');
  });
  let it = await find('item');
  // At most one sidebar and one group per level each round; a UI kit from before the group fix of 2026-12-24 closes a phone sidebar after a tap on a group.
  for (let tries = 0; !it && tries < 6; tries++) {
    const next = await find('group') || (await toggle.isVisible().catch(() => false) && await sidebarClosed() ? toggle : null);
    if (!next) break;
    await next.click(); await page.waitForTimeout(next === toggle ? 500 : 800);
    it = await find('item');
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
  let ok = false, defect = '', ev = '', errorId = '';
  try { const r = await withTimeout(fn(), STEP_TIMEOUT_MS, name); ok = r !== false && typeof r !== 'string'; if (typeof r === 'string') defect = r; }   // a returned string is a defect: FAIL. Return booleans: `(ok && obj.kind) || 'msg'` returns obj.kind when all is right, a false FAIL (sampleappe T-01, defect "Fraud")
  catch (e) { defect = String(e.message).split('\n')[0].slice(0, 300); }
  if (!ok || !defect) { const er = page ? await errors(page) : ''; if (!ok) errorId = errorIdIn(er); if (!ok && er) defect = (defect ? defect + ' | UI: ' : 'UI: ') + er.slice(0, 300); }
  if (page) ev = await shot(page, `${row}-${scenario}-${name}-${ok ? 'pass' : 'fail'}`).catch(() => '');
  record({ row, scenario, step: name, result: ok ? 'PASS' : 'FAIL', evidence: ev, defect, ...(errorId ? { errorId } : {}) });
  return ok;
}
module.exports = { BASE, U, RUN_ID, sessions, browser: () => browser, inLane, lane, uniq, laneItem, start, stop, login, logout, shot, record, loadState, saveState, goto, settle, errors, pickCombo, menu, atWidth, step, closeDialogs, SHOTS };
