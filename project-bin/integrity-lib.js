// integrity-lib.js — the Stage 6 data-integrity pack (skills/data-integrity-pack.md). Installed as <project>/bin/integrity-lib.js.
//
//   node bin/integrity-lib.js run        the pack: open sweep, replay, ownership, invariants (+ tests/integrity.js races)
//   require('./integrity-lib')            the helpers, for tests/integrity.js and for a driver script
//
// WHY. Two builds' journeys, unhappy passes and visual reviews were all green while the independent judge found the
// same P1 class five times: two concurrent schedules over-shipped stock and lost an update; Back after posting let a
// second press post again; reopening a completed court report replaced it with a blank one; a supervisor re-assigned
// another volunteer's contact; an audit finalize "set stock to counted" and erased shipments made while it was open;
// opening a page created a draft. Every one is a SECOND request the journeys never sent: the same request again
// (Back, stale tab, after the final state), the same request from someone else (ownership), a request at the same
// moment (race), or a page opened and left. So the pack works at the protocol layer, where those requests live:
//   - capture: every runtimeOperation a signed-in page sends (journeys-lib.js attaches it when INTEGRITY_CAPTURE=1;
//     a driver calls session() directly). Each is named by the plan's operation index (bin/integrity-plan.sh).
//   - snapshot: every parameterless list of the app (the plan's retrieve operations), called as the snapshot user,
//     reduced to row counts, enumeration tallies and numeric sums. A before/after diff is "did this change data".
//   - cases (plan column `cases`): replay = the captured request sent again after the scenario ended (Back + submit,
//     stale tab, reopen after the final state); open = a parameterless entry action (New, Open, Start) called and left
//     unsaved; page = every page of the app opened per role and left, nothing pressed (pageSweep); owner = the owner's requests replayed by another user of the same role, and the owner field tampered;
//     race = two sessions at once (tests/integrity.js: race() / interleave()); then every invariant asserted.
// Verdicts are data, not judgement: a case passes when the second request changed nothing it was not allowed to.
// A repeat that is allowed by design (AddLine on a draft) is a decision, recorded with its reason (allowRepeat).
//
// Inputs (producers): docs/integrity/plan.json — bin/integrity-plan.sh (mandatory Stage 6 step, before this);
//   docs/integrity/capture.jsonl — the Stage 6 journeys run with INTEGRITY_CAPTURE=1 (or a driver script);
//   tests/users.json {"role": "login"}; passwords from $DEMO_PW, or $INTEGRITY_CREDS (a 0600 JSON {login: password}
//   for accounts made at runtime). BASE as journeys-lib.js. INTEGRITY_SNAPSHOT_ROLE (default admin) reads the lists.
// Output: docs/integrity/results.jsonl (one line per case) and docs/progress/integrity.txt, whose FIRST line is the
//   denominator the `integrity` obligation (bin/lib/obligations.tsv, Stage 6) reads:
//   "INTEGRITY: N of M write actions covered; K of L invariants asserted; F FAIL".
// Field run 2026-12-21 (EssentialsBank and CasaField at the judged commits): see CHANGELOG-HAM.md.
const fs = require('fs');
const path = require('path');
const pw = () => require(process.env.PLAYWRIGHT_PATH || 'playwright');
const ROOT = path.resolve(process.env.INTEGRITY_ROOT || path.join(__dirname, '..'));
const BASE = process.env.BASE || 'http://localhost:8080';
const DIR = path.join(ROOT, 'docs/integrity');
const PLAN_FILE = process.env.INTEGRITY_PLAN || path.join(DIR, 'plan.json');
const CAPTURE = path.join(DIR, 'capture.jsonl');
const RESULTS = path.join(DIR, 'results.jsonl');
const REPORT = path.join(ROOT, 'docs/progress/integrity.txt');
const WRITE_T = new Set(['callMicroflow', 'commit', 'delete']);
const U = (() => { try { return JSON.parse(fs.readFileSync(path.join(ROOT, 'tests/users.json'), 'utf8')); } catch { return {}; } })();
const CREDS = (() => { try { return process.env.INTEGRITY_CREDS ? JSON.parse(fs.readFileSync(process.env.INTEGRITY_CREDS, 'utf8')) : {}; } catch { return {}; } })();
let PLAN = null;
function plan() {
  if (!PLAN) {
    try { PLAN = JSON.parse(fs.readFileSync(PLAN_FILE, 'utf8')); }
    catch (e) { throw new Error(`no ${path.relative(ROOT, PLAN_FILE)}: run bin/integrity-plan.sh <project> --package <app.zip> first (${e.message})`); }
  }
  return PLAN;
}
const OPS = () => plan().operations || {};
const SKIP = () => new Set(plan().skipModules || ['System', 'Administration']);
const own = type => !!type && !SKIP().has(String(type).split('.')[0]);
const results = [];
const allowed = {};   // action -> reason a repeat is allowed by design
const exempt = {};    // action -> reason no case can run (stated, counted as NOT DONE)
let browser;
const T0 = Date.now();

function ensureDir(f) { fs.mkdirSync(path.dirname(f), { recursive: true }); }
function record(r) {
  const line = { t: new Date().toISOString(), ...r };
  results.push(line);
  ensureDir(RESULTS); fs.appendFileSync(RESULTS, JSON.stringify(line) + '\n');
  console.log(JSON.stringify(line).slice(0, 400));
  return line;
}
function allowRepeat(action, reason) { allowed[action] = reason; }
// Only a planned page or write action can be exempted. A misspelled name would become a `NOT DONE:` line, and the
// obligation counts those against the write actions: one typing error excused an action nobody tested.
function exemptAction(name, reason) {
  const p = plan();
  if (!(p.pages || []).some(x => x.page === name) && !p.writeActions.some(a => a.action === name)) throw new Error(`exemptAction('${name}'): the plan has no page and no write action of that name${p.pages ? '' : ' (this plan.json lists no pages: run bin/integrity-plan.sh again)'}`);
  if (!String(reason || '').trim()) throw new Error(`exemptAction('${name}'): a reason is needed`);
  exempt[name] = String(reason).replace(/\s+/g, ' ');
}

// Every session still open is signed out before the browser closes: at stop(), and on SIGINT, SIGTERM, SIGHUP or an uncaught error.
// Field run 2026-12-30 (CLI 0.9, 11.18): Ctrl-C left 3 of 3 sessions on their seats (trial licence: 6) until SessionTimeout.
const openSessions = new Set();
let stopping = null, leaving = false;   // leaving: a signal or an uncaught error is ending the process
async function start() {
  // handleSIG*: false: Playwright's own handlers close the browser on Ctrl-C before the sign-out can run
  browser = await pw().chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic'], handleSIGINT: false, handleSIGTERM: false, handleSIGHUP: false });
  if (!start.hooked) {
    start.hooked = true;
    for (const [sig, code] of [['SIGINT', 130], ['SIGTERM', 143], ['SIGHUP', 129]]) process.once(sig, async () => {   // a second one ends it at once
      leaving = true; console.error(`integrity: ${sig}: signing out ${openSessions.size} session(s)`); await stop(); process.exit(code); });
    process.once('uncaughtException', async e => { leaving = true; console.error('integrity: ' + stopWhy(e)); await stop(); process.exit(1); });
  }
  return browser;
}
function stop() {   // one run, however many ways out ask for it
  if (!stopping) stopping = (async () => {
    await Promise.all([...openSessions].map(s => s.close()));
    if (browser) await browser.close().catch(() => {});
  })().finally(() => { stopping = null; });
  return stopping;
}
async function settle(page, ms = 600) {
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(ms);
}

// Capture: every runtimeOperation this page sends, named by the plan. `who` = the user key (tests/users.json).
// Never write a password-like value to the capture (it is gitignored too): members and params whose name looks like a
// secret are replaced before the line is written. The replay of such a request is then not faithful, said in the line.
const SECRET = /pass|pwd|secret|token|apikey|api_key|credential/i;
// The same names in what this script prints (console, results.jsonl, integrity.txt): the attribute is named, its value never.
const isSecret = k => SECRET.test(String(k).split('.').pop());
const HIDDEN = 'changed (value hidden)';
function redact(body) {
  let n = 0;
  const walk = o => {
    if (!o || typeof o !== 'object') return;
    for (const k of Object.keys(o)) {
      const name = k.split('.').pop();
      if (SECRET.test(name) && o[k] !== null && typeof o[k] !== 'object') { o[k] = '[redacted]'; n++; }
      else if (SECRET.test(name) && o[k] && typeof o[k] === 'object' && 'value' in o[k]) { o[k] = { value: '[redacted]' }; n++; }
      else walk(o[k]);
    }
  };
  walk(body);
  return n;
}
function attach(page, who, sink) {
  page.on('response', async r => {
    if (!r.url().includes('/xas/')) return;
    const raw = r.request().postData() || '';
    if (!raw.includes('"runtimeOperation"')) return;
    let body; try { body = JSON.parse(raw); } catch { return; }
    const redacted = redact(body);
    let op; try { op = OPS()[body.operationId]; } catch { op = null; }
    let res = {}; try { res = await r.json(); } catch {}
    const rec = { t: new Date().toISOString(), who, opId: body.operationId, action: op ? op.name : '?', type: op ? op.t : '?', status: r.status(),
      write: !!op && WRITE_T.has(op.t), body, redacted: redacted || undefined, commits: res.commits || [], deletes: res.deletes || [],
      openForm: (res.instructions || []).some(i => i.type === 'open_form'),
      types: Object.fromEntries([...(res.objects || []), ...(res.partialObjects || [])].map(o => [o.guid, o.objectType])) };
    if (sink) sink.push(rec);
    ensureDir(CAPTURE); fs.appendFileSync(CAPTURE, JSON.stringify(rec) + '\n');
  });
}

// A session of its own (its own browser context), so two of them can act at the same moment.
async function session(who, opts = {}) {
  const login = U[who] || who;
  const pass = opts.password || CREDS[login] || CREDS[who] || process.env.DEMO_PW || '';
  if (!String(pass).trim()) throw new Error('no password for ' + login + ': set DEMO_PW or INTEGRITY_CREDS; nothing was sent');
  const context = await browser.newContext({ viewport: { width: opts.width || 1280, height: 900 } });
  const page = await context.newPage();
  page.setDefaultTimeout(15000);
  page.on('dialog', d => d.accept().catch(() => {}));
  const s = { who, login, page, context, log: [] };
  if (opts.capture !== false) attach(page, who, s.log);
  await page.goto(BASE + '/login.html', { waitUntil: 'networkidle' });
  await page.fill('#usernameInput', login);
  await page.fill('#passwordInput', pass);
  let closed = null;
  s.close = () => closed || (closed = (async () => {
    try {
      await s.signedIn;   // a sign-in already sent takes its seat when it answers
      await page.waitForLoadState('networkidle', { timeout: 5000 }).catch(() => {});   // a sign-out beside a running request is answered 200 and keeps the seat (11.18)
      const done = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"logout"'), { timeout: 10000 });
      done.catch(() => {});   // no client on the page: evaluate throws first, and this one is then nobody's
      await page.evaluate(() => window.mx.logout()); await done;
      await context.route('**/*', rt => rt.abort()).catch(() => {});
    } catch {}
    await context.close().catch(() => {}); openSessions.delete(s);
  })());
  if (leaving) return new Promise(() => {});   // stop() has its list already: this sign-in would keep its seat. The handler ends the process
  openSessions.add(s);
  s.signedIn = page.click('#loginButton').then(() => page.waitForURL(u => !String(u).includes('login.html'), { timeout: 20000 }));
  await s.signedIn
    .catch(async () => { throw new Error('login failed for ' + who + ': ' + (await page.textContent('body').catch(() => '')).replace(/\s+/g, ' ').slice(0, 160)); });
  await settle(page, 1200);
  s.roles = await page.evaluate(() => { try { return window.mx.session.getUserRoleNames(); } catch { return []; } }).catch(() => []);
  s.call = body => page.evaluate(async b => {
    const tok = window.mx && window.mx.session && window.mx.session.sessionData && window.mx.session.sessionData.csrftoken;
    const r = await fetch('/xas/', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Csrf-Token': tok || '' }, body: JSON.stringify(b) });
    const txt = await r.text(); let json = null; try { json = JSON.parse(txt); } catch {}
    return { status: r.status, json, text: txt.slice(0, 240) };
  }, body);
  return s;
}

// Snapshot: every parameterless list the snapshot user may read, reduced to counts, tallies and sums.
function flatten(o, idx) {
  if (!o || !o.guid) return null;
  const e = idx[o.guid] || (idx[o.guid] = { type: o.objectType, a: {} });
  for (const [k, v] of Object.entries(o.attributes || {})) {
    if (v && typeof v === 'object' && v.guid) { e.a[k] = String(v.guid); flatten(v, idx); }
    else if (v && typeof v === 'object' && 'value' in v) e.a[k] = v.value;
  }
  return e;
}
async function snapshot(s) {
  const t0 = Date.now(); const counts = {}; const idx = {}; let calls = 0;
  for (const [id, op] of Object.entries(OPS())) {
    if (op.t !== 'retrieve' || Object.keys(op.params || {}).length) continue;
    if (op.roles && op.roles.length && s.roles && s.roles.length && !op.roles.some(r => s.roles.includes(r))) continue;
    if (!own((op.widget || '').split('.')[0] + '.x')) continue;
    calls++;
    const r = await s.call({ action: 'runtimeOperation', operationId: id, params: {}, options: { offset: 0, amount: 500, sort: [], wantCount: true, extraXpath: '' }, changes: {}, objects: [] });
    if (r.status !== 200 || !r.json) continue;
    if (typeof r.json.count === 'number') counts[op.widget] = r.json.count;
    for (const o of [...(r.json.objects || []), ...(r.json.partialObjects || [])]) flatten(o, idx);
  }
  // values: every visible object's numbers and short texts, so a movement that keeps every total (a transfer posted
  // twice moves stock between two locations) still shows; sums and tallies make the diff readable.
  const entities = {}, tallies = {}, sums = {}, distinct = {}, values = {};
  for (const [g, e] of Object.entries(idx)) {
    if (!own(e.type)) continue;
    entities[e.type] = (entities[e.type] || 0) + 1;
    for (const [k, v] of Object.entries(e.a)) {
      if (/^System\.|date|time|changed|created/i.test(k)) continue;
      const key = e.type + '.' + k;
      const num = typeof v === 'number' ? v : (typeof v === 'string' && /^-?\d+(\.\d+)?$/.test(v) ? Number(v) : null);
      if ((num !== null && Math.abs(num) < 1e11) || (typeof v === 'string' && v.length < 40 && !/^\d{6,}$/.test(v)) || typeof v === 'boolean') values[e.type + '#' + g + '.' + k] = v;
      if (num !== null && Math.abs(num) < 1e11 && !/number$|^id$/i.test(k)) sums[key] = (sums[key] || 0) + num;
      else if (typeof v === 'string' && v.length < 40 && !/^\d{6,}$/.test(v)) { (distinct[key] = distinct[key] || new Set()).add(v); tallies[key + '=' + v] = (tallies[key + '=' + v] || 0) + 1; }
      else if (typeof v === 'boolean') tallies[key + '=' + v] = (tallies[key + '=' + v] || 0) + 1;
    }
  }
  for (const k of Object.keys(tallies)) { const base = k.slice(0, k.indexOf('=')); if (distinct[base] && distinct[base].size > 15) delete tallies[k]; }
  for (const k of Object.keys(sums)) sums[k] = Math.round(sums[k] * 1000) / 1000;
  return { counts, entities, tallies, sums, values, idx, calls, ms: Date.now() - t0 };
}
function diff(a, b) {
  const out = [];
  for (const part of ['counts', 'entities', 'tallies', 'sums']) {
    const keys = new Set([...Object.keys(a[part]), ...Object.keys(b[part])]);
    for (const k of keys) if ((a[part][k] || 0) !== (b[part][k] || 0)) {
      // a tally key carries the value itself: Mod.Ent.Attr=value
      const attr = part === 'tallies' ? k.slice(0, k.indexOf('=')) : k;
      if ((part === 'tallies' || part === 'sums') && isSecret(attr)) { const t = `${attr} ${HIDDEN}`; if (!out.includes(t)) out.push(t); } else out.push(`${k} ${a[part][k] || 0}->${b[part][k] || 0}`);
    }
  }
  // A changed value on an object both snapshots saw (objects that appear or vanish are already in the counts).
  for (const k of Object.keys(a.values || {})) if (k in (b.values || {}) && String(a.values[k]) !== String(b.values[k])) out.push(isSecret(k) ? `${k} ${HIDDEN}` : `${k} ${a.values[k]}->${b.values[k]}`);
  return out;
}
const refused = r => r.status !== 200 || !r.json || !!(r.json && (r.json.type === 'exception' || r.json.errorMessage));

// Case open (e): a parameterless entry action called and left unsaved must not change data.
async function openSweep(sessions, snapUser) {
  let before = await snapshot(snapUser);
  for (const a of plan().writeActions.filter(x => x.cases.includes('open'))) {
    const s = sessions.find(x => !a.roles.length || (x.roles || []).some(r => a.roles.includes(r)));
    if (!s) continue;   // no session of an allowed role: stays owed, named in the report
    const r = await s.call({ action: 'runtimeOperation', operationId: a.opIds[0], params: {}, validationGuids: [], changes: {}, objects: [] });
    const after = await snapshot(snapUser); const d = diff(before, after); before = after;
    const ok = d.length === 0 || !!allowed[a.action];
    record({ action: a.action, case: 'open', who: s.who, pass: ok, status: r.status, changed: d.slice(0, 8), decided: allowed[a.action] || undefined,
      detail: d.length ? 'opening it and leaving without saving changed data: ' + d.slice(0, 4).join('; ') : 'no data changed' });
  }
}

// The first DB_LIMIT rows of each persistable entity in two groups of modules: those with a page in the plan, and those a
// BRD names (plan.modules). Any other module is NOT read; the answer and the report name the ones that were. Read through
// the CLI's (app-query ...) on the app the MCP server started: { rows: { "Mod.Ent": Map(id -> {attribute: value}) },
// modules }, or { why } when that is not possible (the app runs from a package, no .mendix-port, a server another client
// holds, or the server's app is not the one at BASE). It sees what no list of the admin shows.
const DB_LIMIT = 5000;
const pyCmd = () => ['python3', 'python', 'py'].find(c => { try { return require('child_process').execFileSync(c, ['-c', 'import sys;print(sys.version_info[0])'], { stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim() === '3'; } catch { return false; } });
let PYC;
function readRows(text) {   // the printed value ((Mod.Ent (("Attr" "v") ...) ...) ...): a list reader for symbols and strings
  const start = text.indexOf('(value '); if (start < 0) return null;
  let i = start + 6; const n = text.length;
  const next = () => {
    while (i < n && /\s/.test(text[i])) i++;
    if (text[i] === '(') { i++; const l = []; for (;;) { while (i < n && /\s/.test(text[i])) i++; if (i >= n) throw new Error('cut off'); if (text[i] === ')') { i++; return l; } l.push(next()); } }
    if (text[i] === '"') { let s = ''; i++; while (text[i] !== '"') { if (i >= n) throw new Error('cut off'); if (text[i] === '\\') s += text[i++]; s += text[i++]; } i++; return s; }
    let s = ''; while (i < n && !/[\s()]/.test(text[i])) s += text[i++]; if (!s) throw new Error('unreadable'); return s;
  };
  const out = {};
  for (const [ent, rows] of next().flat()) {
    const m = out[ent] = new Map();
    for (const r of rows) { const id = (r.find(c => /\.ID$/.test(c[0])) || ['', JSON.stringify(r)])[1]; m.set(id, Object.fromEntries(r.map(c => [c[0], c[1]]))); }
  }
  return out;
}
// Two addresses are one app when host and port agree; localhost, 127.0.0.1 and ::1 are one host.
function sameApp(a, b) {
  const k = u => { const x = new URL(u); return (/^(localhost|127\.0\.0\.1|\[::1\])$/.test(x.hostname) ? 'local' : x.hostname) + ':' + (x.port || (x.protocol === 'https:' ? '443' : '80')); };
  try { return k(a) === k(b); } catch { return false; }
}
let SAME_APP = false;   // asked until it holds, then once per run
function dbSnapshot() {
  if (process.env.INTEGRITY_DB === 'off') return { why: 'INTEGRITY_DB=off', off: true };   // chosen: the only reason that does not keep the result INCOMPLETE
  const call = path.join(ROOT, 'bin/mcp-call.py');
  if (!fs.existsSync(call)) return { why: 'no bin/mcp-call.py' };
  let pl; try { pl = plan(); } catch (e) { return { why: e.message }; }
  const mods = [...new Set((pl.pages || []).map(p => p.page.split('.')[0]).concat(pl.modules || []))].filter(m => /^\w+$/.test(m));
  const ask = f => require('child_process').execFileSync(PYC, [call, 'read', f], { cwd: ROOT, timeout: 60000, maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'pipe'] }).toString();
  const form = `(let ((app (map qualified-name (modules)))) (map (lambda (m) (map (lambda (e) (list (qualified-name e) (map cdr (app-query (string-append "SELECT * FROM " (datum->string (qualified-name e) 'display)) '(limit ${DB_LIMIT}))))) (persistable-entities m))) (filter (lambda (m) (member m app)) '(${mods.join(' ')}))))`;
  try {
    PYC = PYC || pyCmd(); if (!PYC) return { why: 'no Python 3' };
    if (!SAME_APP) {   // rows of another app than the browser uses would call every page clean
      const st = ask('(app-status)'); const at = (/\(url "([^"]+)"\)/.exec(st) || [])[1];
      if (!at && /\(app running\b|\(state running\)/.test(st)) return { why: `the MCP server's app gave no address, so it cannot be compared with ${BASE}` };
      if (!at) return { why: 'the MCP server runs no app: ' + st.replace(/\s+/g, ' ').slice(0, 120) };
      if (!sameApp(at, BASE)) return { why: `the MCP server's app is ${at}, the browser uses ${BASE}: not the same app, no database rows used` };
      SAME_APP = true;
    }
    const text = ask(form);
    const rows = readRows(text); return rows ? { rows, modules: mods } : { why: 'app-query: ' + text.slice(0, 160) };
  } catch (e) { return { why: ('app-query did not answer: ' + String((e.stdout || '') + (e.stderr || '') || e.message)).replace(/\s+/g, ' ').slice(0, 200) }; }
}
function dbDiff(a, b) {
  const out = [];
  for (const ent of new Set([...Object.keys(a), ...Object.keys(b)])) {
    const x = a[ent] || new Map(), y = b[ent] || new Map();
    const added = [...y.keys()].filter(k => !x.has(k)).length, gone = [...x.keys()].filter(k => !y.has(k)).length;
    if (added) out.push(`${ent}: ${added} row(s) created`);
    if (gone) out.push(`${ent}: ${gone} row(s) deleted`);
    for (const [k, r] of y) if (x.has(k)) { const was = x.get(k); const ch = Object.keys(r).filter(c => r[c] !== was[c]); if (ch.length) out.push(`${ent}: ${ch.map(c => (isSecret(c) ? `${c} ${HIDDEN}` : `${c} "${was[c]}"->"${r[c]}"`)).join(', ')}`); }
  }
  return out;
}

// Case page: every page of the app opened by one user per role and left, nothing pressed. Viewing must not change data.
// Two apps shipped it wrong: a data source microflow committed the row it was only asked to show. Three measures, any
// of them fails the case: the database rows (dbSnapshot, when the MCP server runs the app), the `commits` / `deletes`
// the page's own requests answered with (only objects the page holds), and the admin's lists. A page that needs an
// object is opened by the function tests/integrity.js gives with I.openPage(page, async s => {...}); without it: owed.
// opts.navigate replaces the client call in tests.
const openers = {};
function openPage(page, fn) { openers[page] = fn; }
const pageRun = { asked: false, db: '', opens: 0, refused: 0, unread: 0, unreadWhy: '', noRows: '' };
async function pageSweep(sessions, snapUser, opts = {}) {
  const pages = plan().pages || []; pageRun.asked = true;
  const dbOf = opts.db || dbSnapshot;
  const seen = new Set(); const users = sessions.filter(s => { const k = (s.roles || []).slice().sort().join('+') || s.who; if (seen.has(k)) return false; seen.add(k); return true; });
  const navigate = opts.navigate || (async (s, p) => {
    const err = await s.page.evaluate(async f => { try { await window.mx.ui.openForm2(f, {}, undefined, undefined, { location: 'content' }); return ''; } catch (e) { return String(e.message || e); } }, p.page.replace('.', '/') + '.page.xml');
    if (err) throw new Error(err);
  });
  let before = await snapshot(snapUser); let db0 = dbOf(); let lost = false;
  if (!db0.rows && !db0.off) db0 = dbOf();   // one more try, as after an opening
  const useDb = !!db0.rows;
  if (!useDb && !db0.off && pages.length) pageRun.noRows = db0.why || 'no answer';   // the weaker measure was not chosen: owed
  pageRun.db = useDb ? `database rows of ${Object.keys(db0.rows).length} entities${db0.modules ? ` (modules ${db0.modules.join(', ')})` : ''}, commits, lists` : `commits and lists only (${db0.why})`;
  const cut = db0.rows ? Object.entries(db0.rows).filter(([, m]) => m.size >= DB_LIMIT).map(([e]) => e) : [];
  if (cut.length) record({ note: `page case: only the first ${DB_LIMIT} rows are read of ${cut.join(', ')}` });
  for (const p of pages) {
    if (p.params.length && !openers[p.page]) { record({ owedPage: p.page, why: `needs ${p.params.join(', ')}: give tests/integrity.js an I.openPage('${p.page}', async s => {...}) that clicks to it` }); continue; }
    let shown = 0; const refusals = [];
    for (const s of users) {
      const sent = []; let denied = false; const pending = [];
      if (lost) { const again = dbOf(); if (again.rows) { db0 = again; lost = false; } }   // a new starting point; the opening that lost it stays owed
      const onRes = r => { if (!r.url().includes('/xas/')) return; pending.push((async () => { let j; try { j = await r.json(); } catch { return; } if (j.type === 'exception') { denied = true; return; } sent.push(...(j.commits || []).map(g => 'committed ' + ((j.objects || []).find(o => o.guid === g) || {}).objectType), ...(j.deletes || []).map(() => 'deleted an object')); })()); };
      s.page.on('response', onRes);
      let err = '';
      try { await (openers[p.page] ? openers[p.page](s) : navigate(s, p)); await settle(s.page, 500); } catch (e) { err = String(e.message).split('\n')[0]; }
      s.page.off('response', onRes); await Promise.all(pending);
      const rendered = !err && (!p.widgets.length || await s.page.evaluate(ws => ws.some(w => document.querySelector('.mx-name-' + w)), p.widgets).catch(() => false));
      const after = await snapshot(snapUser); let db1 = useDb ? dbOf() : db0; if (useDb && !db1.rows) db1 = dbOf();   // one more try
      const read = !useDb || (!lost && !!db1.rows);
      const d = [...new Set([...(useDb && read ? dbDiff(db0.rows, db1.rows) : []), ...sent, ...diff(before, after)])];
      before = after; if (useDb && db1.rows) { db0 = db1; lost = false; } else if (useDb) lost = true;
      const ok = !d.length || !!allowed[p.page];
      // The rows were the measure and could not be read for this opening: owed, never "no data changed".
      if (!read && !d.length) {
        pageRun.unread++; pageRun.unreadWhy = db1.why || 'no rows before it'; shown++;
        record({ owedPage: p.page, why: `opened by ${s.who}, but the database rows could not be read: ${pageRun.unreadWhy}` }); continue;
      }
      // a role without access proves nothing about the page: never a pass
      if (!d.length && (!rendered || denied)) { pageRun.refused++; refusals.push(`${s.who}: ${denied ? 'refused by access' : err || 'nothing of the page rendered'}`); continue; }
      shown++; pageRun.opens++;
      record({ action: p.page, page: p.page, case: 'page', who: s.who, pass: ok, changed: d.slice(0, 8), decided: allowed[p.page] || undefined,
        detail: d.length ? `${s.who} only opened the page and data changed: ${d.slice(0, 3).join('; ')}${p.sources.length ? ` (data source ${p.sources.join(', ')})` : ''}` : `${s.who} opened it, no data changed` });
    }
    if (!shown) record({ owedPage: p.page, why: `no signed-in role could open it (${refusals.join('; ').slice(0, 160)})` });
  }
}

// Case replay (b, c): every captured write request sent again once the scenario has ended — Back + submit, a stale
// second tab, an edit/reopen after the final state. The capturing user's own session sends it.
async function replay(sessions, snapUser, captured) {
  const last = new Map();
  for (const c of captured) {
    if (!c.write || c.status !== 200) continue;
    if (c.redacted) { record({ note: `replay skipped for ${c.action}: the capture redacted ${c.redacted} password-like value(s); sending it would write the placeholder` }); continue; }
    const a = plan().writeActions.find(x => x.action === c.action);
    if (!a || !a.cases.includes('replay')) continue;
    last.set(c.action + JSON.stringify(c.body.params || {}), c);
  }
  let before = await snapshot(snapUser);
  for (const c of last.values()) {
    const s = sessions.find(x => x.who === c.who) || sessions[0];
    const r = await s.call(c.body);
    const after = await snapshot(snapUser); const d = diff(before, after); before = after;
    const ok = d.length === 0 || !!allowed[c.action];
    record({ action: c.action, case: 'replay', who: s.who, pass: ok, status: r.status, refused: refused(r), changed: d.slice(0, 8), decided: allowed[c.action] || undefined,
      detail: d.length ? 'the same request sent a second time changed data again: ' + d.slice(0, 4).join('; ') : (refused(r) ? 'refused' : 'no data changed') });
  }
}

// Case owner (d): for each ownership invariant — another user of the owner role replays the owner's requests (reads must
// return nothing of the record, writes must change nothing), and every role that sent a write carrying the record replays
// it with the owner field pointing at someone else (the owner must not change).
async function ownership(inv, ownerS, peerS, sessions, snapUser, captured) {
  const snap0 = await snapshot(snapUser);
  let before = snap0;   // rolling, as in replay and openSweep: one real change must not fail every later case
  const isRec = g => (snap0.idx[g] && snap0.idx[g].type === inv.entity) || captured.some(c => c.types && c.types[g] === inv.entity);
  const guidsOf = b => Object.values(b.params || {}).map(p => p && p.guid).filter(Boolean);
  const mine = captured.filter(c => c.who === ownerS.who && c.status === 200 && !c.redacted && guidsOf(c.body).some(isRec));
  let n = 0;
  for (const c of mine.slice(-12)) {
    const r = await peerS.call(c.body);
    const op = OPS()[c.opId] || {};
    let ok; let detail;
    if (op.t === 'retrieve' || op.t === 'retrieveByMicroflow') {
      const got = r.json ? [...(r.json.objects || []), ...(r.json.partialObjects || [])].filter(o => o.objectType === inv.entity) : [];
      ok = refused(r) || got.length === 0; detail = ok ? 'peer read nothing' : `peer ${peerS.who} read ${got.length} ${inv.entity} of ${ownerS.who} through ${op.widget || c.action}`;
    } else {
      const after = await snapshot(snapUser); const d = diff(before, after); before = after;
      ok = d.length === 0; detail = ok ? (refused(r) ? 'refused' : 'no data changed') : `peer ${peerS.who} changed ${ownerS.who}'s record: ` + d.slice(0, 3).join('; ');
    }
    n++;
    record({ action: c.action, case: 'owner', invariant: inv.id, who: peerS.who, pass: ok, status: r.status, detail });
  }
  // Tamper: the owner field rewritten in a captured write that carries the record. The client protocol sends a changed
  // member as changes[guid].members[attr] = {value}; values the server signed carry a hash, a tampered one has none, so
  // the server's member access rules decide. Read back through whichever session's lists show the owner field.
  const attr = inv.ownerAttribute;
  const viewers = [snapUser, ...sessions.filter(x => x !== snapUser)];
  // Each viewer's parameterless lists first, then the parameterised reads that viewer's journeys sent (a case's contact
  // list): the owner field is often shown only below a parent record.
  const readsOf = v => captured.filter(c => c.who === v.who && c.status === 200 && Object.keys(c.body.params || {}).length && /^retrieve/.test((OPS()[c.opId] || {}).t || ''));
  const look = async (v, g) => {
    const sn = await snapshot(v); if (sn.idx[g] && sn.idx[g].a[attr] !== undefined) return { idx: sn.idx, val: sn.idx[g].a[attr] };
    const idx = {};
    for (const c of readsOf(v)) { const r = await v.call(c.body); if (r.json) for (const o of [...(r.json.objects || []), ...(r.json.partialObjects || [])]) flatten(o, idx); if (idx[g] && idx[g].a[attr] !== undefined) return { idx: { ...sn.idx, ...idx }, val: idx[g].a[attr] }; }
    return null;
  };
  const ownerNow = async g => { for (const v of viewers) { const x = await look(v, g); if (x) return { v, sn: x, val: x.val }; } return null; };
  const carriers = captured.filter(c => c.write && c.status === 200 && !c.redacted && guidsOf(c.body).some(isRec));
  const seen = new Set();
  for (const c of carriers) {
    if (seen.has(c.action + c.who)) continue; seen.add(c.action + c.who);
    const g = guidsOf(c.body).find(isRec);
    const before = await ownerNow(g);
    const cur = before && before.val;
    const all = { ...(before ? before.sn.idx : {}) }; for (const v of viewers) Object.assign(all, (await snapshot(v)).idx);
    const curType = cur && all[cur] ? all[cur].type : null;
    const other = Object.entries(all).find(([k, v]) => curType && v.type === curType && k !== cur);
    // Not a result: the case did not run, so it stays owed (a missing measurement is never a pass, nor a defect).
    if (!cur || !other) { record({ note: `owner tamper not run for ${c.action} (${c.who}): ${attr} of ${g} is in no list any signed-in user reads; show it in one grid, or assert it in tests/integrity.js` }); continue; }
    const body = JSON.parse(JSON.stringify(c.body));
    body.changes = body.changes || {}; body.changes[g] = body.changes[g] || {}; body.changes[g].members = body.changes[g].members || {};
    body.changes[g].members[attr] = { value: other[0] };
    for (const s of [sessions.find(x => x.who === c.who), peerS].filter(Boolean)) {
      const r = await s.call(body);
      const back = await look(before.v, g); const now = back ? back.val : undefined;
      const ok = now === cur;
      if (!ok && now) {   // put the owner back, so the next case starts from the truth
        const fix = JSON.parse(JSON.stringify(body)); fix.changes[g].members[attr] = { value: cur }; await s.call(fix).catch(() => {});
      }
      n++;
      record({ action: c.action, case: 'owner', invariant: inv.id, who: s.who, pass: ok, status: r.status,
        detail: ok ? `${attr} unchanged after a tampered request (read back as ${before.v.who})` : `${s.who} re-assigned ${inv.entity} ${g}: ${attr} ${cur} -> ${now}` });
    }
  }
  return n;
}

// A barrier: each session's request for one of opIds is held until every session has sent one, then all go at the
// same millisecond. Two clicks in Promise.all land up to a second apart and a race passes by luck (field run
// 2026-12-21: the same unguarded build was caught on one run and passed on the next without it).
async function barrier(sessions, opIds, offset = 0, ms = 8000) {
  let waiting = []; let open = false; let synced = false;
  // The first held request goes at once, the others `offset` ms later: the window that loses an update is the
  // microflow's read-to-commit, so race() tries a few offsets, not only the same millisecond.
  const go = () => { if (open) return; open = true; const w = waiting; waiting = []; w.forEach((f, i) => (i && offset ? setTimeout(f, offset * i) : f())); };
  const handler = async route => {
    const b = route.request().postData() || '';
    if (!open && opIds.some(id => b.includes('"operationId":"' + id + '"'))) {
      await new Promise(res => { waiting.push(res); if (waiting.length >= sessions.length) { synced = true; go(); } else setTimeout(go, ms); });
    }
    await route.continue().catch(() => {});
  };
  for (const s of sessions) await s.page.route(u => new URL(u).pathname.startsWith('/xas'), handler);
  // lift() removes the hold and returns whether every session's request was held and released together; false =
  // the 8 s fallback let them through one by one (a submit that never sent the operation, a changed button).
  return async () => { for (const s of sessions) await s.page.unroute(u => new URL(u).pathname.startsWith('/xas'), handler).catch(() => {}); return synced; };
}

// Case race (a): two sessions prepare, then submit together (barrier on the action's operations), once per offset;
// measure() before and after each round; expect() judges each round; one failed round fails the case.
async function race({ action, invariant, name, a, b, setup, prepare, submit, measure, expect, offsets }) {
  const t0 = Date.now(); const rounds = [];
  // Six rounds inside 10 ms. Field sweep 2026-12-21 (EssentialsBank 565ff12, no stock lock): the update was lost at
  // +0 and +10 ms and not at +5, +15..+40; three single rounds at +0 caught it once. A lost update is luck per round.
  const offs = offsets || (process.env.INTEGRITY_RACE_OFFSETS || '0,5,10,0,5,10').split(',').map(Number);
  const wa = (plan().writeActions || []).find(x => x.action === action);
  for (const off of offs) {
    let verdict, m0, m1, outs, synced = !wa;
    try {
      if (setup) await setup(rounds.length);   // fresh data per round (a new balance), so round 2 is not judged on round 1's leftovers
      await prepare(a, 0); await prepare(b, 1);
      m0 = await measure();
      const lift = wa ? await barrier([a, b], wa.opIds, off) : null;
      outs = await Promise.all([submit(a, 0).catch(e => 'error: ' + e.message), submit(b, 1).catch(e => 'error: ' + e.message)]);
      if (lift) synced = await lift();
      m1 = await measure();
      verdict = expect({ m0, m1, outs });
    } catch (e) { verdict = 'script: ' + String(e.message).split('\n')[0]; }
    rounds.push({ offset: off, pass: verdict === true, synced, before: m0, after: m1, outcomes: outs, why: verdict === true ? '' : String(verdict) });
    if (verdict !== true) break;   // one lost update is the finding; the remaining rounds add nothing
  }
  const bad = rounds.find(x => !x.pass);
  const unsynced = rounds.filter(x => x.pass && !x.synced).length;
  // A passing round the barrier did not synchronise proved nothing: it is not a pass. No synchronised round at all =
  // the case did not run (owed), never green.
  if (!bad && unsynced === rounds.length) {
    return record({ owed: `${action} race — barrier did not fire in ${unsynced} of ${rounds.length} round(s): the submits never sent ${wa ? wa.opIds.length + ' operation(s) of the action' : 'the action'} together` });
  }
  const r = record({ action, case: 'race', invariant, name, pass: !bad, rounds, ms: Date.now() - t0,
    detail: bad ? `round ${rounds.length} of ${offs.length} (second request +${bad.offset} ms): ${bad.why}` : `serialised in ${rounds.length - unsynced} of ${offs.length} synchronised rounds (offsets ${offs.join('/')} ms${unsynced ? `; ${unsynced} round(s) not synchronised, not counted` : ''})` });
  if (invariant) invariantOf(invariant, r);
  return r;
}
// A setter racing a mover (audit "set to counted" vs a shipment while it is open): begin, move, finish, judge.
async function interleave({ action, invariant, name, begin, move, finish, measure, expect }) {
  const t0 = Date.now(); let verdict, m;
  try { m = { m0: await measure() }; await begin(); m.m1 = await measure(); await move(); m.m2 = await measure(); await finish(); m.m3 = await measure(); verdict = expect(m); }
  catch (e) { verdict = 'script: ' + String(e.message).split('\n')[0]; }
  const r = record({ action, case: 'race', invariant, name, pass: verdict === true, measured: m, ms: Date.now() - t0,
    detail: verdict === true ? 'the movement made between the read and the set survives' : String(verdict) });
  if (invariant) invariantOf(invariant, r);
  return r;
}

// (f) Invariants. bound and unique are checked on the snapshot; ownership / final-state are asserted by their cases;
// conservation and custom by invariant(id, fn) in tests/integrity.js.
function invariant(id, pass, detail) { return record({ invariant: id, case: 'invariant', pass: !!pass, detail }); }
const invariantOf = (id, r) => invariant(id, r.pass, `asserted by the ${r.case} case on ${r.action}: ${String(r.detail).slice(0, 120)}`);
function assertInvariants(snap) {
  for (const inv of plan().invariants) {
    const objs = Object.values(snap.idx).filter(e => e.type === inv.entity);
    if (inv.kind === 'bound') {
      const vals = objs.map(e => e.a[inv.attribute]).filter(v => v !== undefined && v !== null).map(Number);
      if (!vals.length) continue;   // not visible in any list: stays unasserted, named in the report
      const bad = vals.filter(v => (inv.min != null && v < inv.min) || (inv.max != null && v > inv.max));
      invariant(inv.id, bad.length === 0, `${vals.length} ${inv.entity}.${inv.attribute} read; ${bad.length} outside the bound${bad.length ? ': ' + bad.slice(0, 5).join(', ') : ''}`);
    } else if (inv.kind === 'unique') {
      const match = objs.filter(e => Object.entries(inv.where || {}).every(([k, v]) => String(e.a[k]) === String(v)));
      if (!objs.length) continue;
      const per = {}; for (const e of match) { const k = inv.per ? String(e.a[inv.per]) : '*'; per[k] = (per[k] || 0) + 1; }
      const dup = Object.entries(per).filter(([, n]) => n > 1);
      invariant(inv.id, dup.length === 0, `${match.length} matching ${inv.entity}; ${dup.length} parent(s) with more than one`);
    } else if (inv.kind === 'ownership' || inv.kind === 'final-state') {
      const rs = results.filter(r => r.invariant === inv.id || (inv.kind === 'final-state' && r.case === 'replay' && inv.writeActions.some(w => w.action === r.action)));
      if (!rs.length) continue;
      const bad = rs.filter(r => !r.pass);
      invariant(inv.id, bad.length === 0, `${rs.length} case(s) touch it; ${bad.length} FAIL`);
    }
  }
}

function sha() { try { return require('child_process').execSync('git rev-parse --short HEAD', { cwd: ROOT, stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim(); } catch { return ''; } }
// The report. First line = the obligation's denominator. Auto lines never use "NOT DONE:" — only exemptAction() does,
// so an action nobody exercised can never be "accounted for" by the report itself.
// stopped: why the run ended early (stopWhy). The cases that did run are kept; the result is never a PASS.
function finish(stopped) {
  const p = plan(); const lines = []; let covered = 0;
  const has = (a, c) => results.some(r => r.action === a && r.case === c);
  const owed = [];
  for (const a of p.writeActions) {
    if (exempt[a.action]) continue;
    const missing = a.cases.filter(c => !has(a.action, c));
    if (missing.length) owed.push(`owed: ${a.action} — ${missing.join(', ')} (${a.widgets.slice(0, 2).join(' ') || 'no page widget'})`);
    else covered++;
  }
  const asserted = new Set(results.filter(r => r.case === 'invariant').map(r => r.invariant));
  const fails = results.filter(r => r.pass === false);
  const invN = p.invariants.length;
  // A planned page that is not measured is owed; a plan without `pages` owes none. A page nobody can open is
  // I.exemptAction(page, reason): `not opened:`, never `NOT DONE:`, which the obligation counts against write actions.
  const pg = p.pages || []; const isPage = a => pg.some(x => x.page === a);
  const seenPages = new Set(results.filter(r => r.case === 'page').map(r => r.page));
  const owedPages = results.filter(r => r.owedPage && isPage(r.owedPage) && !exempt[r.owedPage]).map(r => [r.owedPage, r.why]);
  for (const x of pg) if (!seenPages.has(x.page) && !exempt[x.page] && !owedPages.some(o => o[0] === x.page)) owedPages.push([x.page, 'not opened in this run']);
  const pagesDone = pg.every(x => seenPages.has(x.page)) && !owedPages.length && !pageRun.noRows;
  lines.push(`INTEGRITY: ${covered} of ${p.writeActions.length} write actions covered; ${asserted.size} of ${invN} invariants asserted; ${fails.length} FAIL — RESULT: ${fails.length ? 'FAIL' : (!stopped && covered === p.writeActions.length && asserted.size === invN && invN > 0 && pagesDone ? 'PASS' : 'INCOMPLETE')}`);
  const s = sha(); if (s) lines.push(`VALID AT ${s}`);
  if (stopped) lines.push(`stopped: ${stopped}`);
  lines.push(`run: ${new Date().toISOString()}, ${Math.round((Date.now() - T0) / 1000)} s, ${results.length} case result(s); plan ${path.relative(ROOT, PLAN_FILE)} (${p.writeActions.length} write actions, ${invN} invariants)`);
  if (!p.pages) lines.push('pages: not planned (an older plan.json): run bin/integrity-plan.sh again');
  else lines.push(`pages: ${seenPages.size} of ${pg.length} opened without pressing anything, ${pageRun.opens} page-role opens (${pageRun.refused} refused by access or not rendered), ${results.filter(r => r.case === 'page' && !r.pass).length} FAIL; measured by ${pageRun.db || 'nothing: the page case did not run'}${pageRun.unread ? `; database rows NOT read after ${pageRun.unread} opening(s): ${pageRun.unreadWhy}` : ''}`);
  for (const r of fails) lines.push(`fail: ${r.action || r.invariant} ${r.case} — ${String(r.detail).slice(0, 220)}`);
  if (pageRun.noRows) {
    lines.push(`owed measurement: INTEGRITY_DB=off runs without the database rows (weaker: commits and lists only); or run the app with the MCP server and run this again. The rows could not be read: ${pageRun.noRows}`);
    console.log(lines[lines.length - 1]);
  }
  for (const [a, why] of Object.entries(exempt)) if (!seenPages.has(a)) lines.push(`${isPage(a) ? 'not opened' : 'NOT DONE'}: ${a} — ${why}`);
  for (const inv of p.invariants) if (!asserted.has(inv.id)) lines.push(`owed: invariant ${inv.id} (${inv.kind}) — not asserted: ${inv.rule}`);
  for (const r of results.filter(x => x.owed)) lines.push(`owed: ${String(r.owed).slice(0, 220)}`);
  lines.push(...owed);
  for (const [page, why] of owedPages) lines.push(`owed page: ${page} — ${String(why).slice(0, 220)}`);
  for (const [a, why] of Object.entries(allowed)) lines.push(`decided: ${a} may ${(p.pages || []).some(x => x.page === a) ? 'change data when it opens' : 'repeat'} — ${why}`);
  for (const r of results.filter(x => x.note)) lines.push(`note: ${String(r.note).slice(0, 220)}`);
  for (const r of results.filter(x => x.pass)) lines.push(`pass: ${r.action || r.invariant} ${r.case} — ${String(r.detail).slice(0, 160)}`);
  if (stopped) console.log(`integrity: stopped before the end; what ran is in ${path.relative(ROOT, REPORT)}`);
  ensureDir(REPORT); fs.writeFileSync(REPORT, lines.join('\n') + '\n');
  console.log(lines[0]);
  return { covered, total: p.writeActions.length, asserted: asserted.size, invariants: invN, fails: fails.length, pagesOwed: owedPages.length };
}

function loadCapture() { try { return fs.readFileSync(CAPTURE, 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l)); } catch { return []; } }

// One line: Playwright's further lines quote what was typed, and that can be a password. A known password goes from the first too.
function stopWhy(e, file) {
  let s = String((e && e.message) || e).split('\n')[0];
  for (const p of [process.env.DEMO_PW, ...Object.values(CREDS)]) if (p && String(p).trim()) s = s.split(String(p)).join('<password>');
  const at = file && /integrity\.js:(\d+)/.exec((e && e.stack) || '');
  return (file ? 'tests/integrity.js' + (at ? ' line ' + at[1] : '') + ': ' : '') + s.slice(0, 220);
}

// The default run: needs plan.json, a capture, tests/users.json. tests/integrity.js (optional) exports
// async (I, ctx) => { ... } for the races and custom invariants; it runs first, on the data the capture left.
async function run() {
  plan(); await start();
  const roles = Object.keys(U); const sessions = []; let stopped = '';
  try {
    for (const r of roles) { try { sessions.push(await session(r, { capture: false })); } catch (e) { record({ note: 'no session for ' + r + ': ' + stopWhy(e).slice(0, 120) }); } }
    const snapRole = process.env.INTEGRITY_SNAPSHOT_ROLE || 'admin';
    const snapUser = sessions.find(x => x.who === snapRole) || sessions[0];
    if (!snapUser) throw new Error('no session could sign in: tests/users.json + DEMO_PW or INTEGRITY_CREDS');
    const captured = loadCapture();
    if (!captured.length) {
      const why = `${path.relative(ROOT, CAPTURE)} is empty or missing: no replay or owner case can run. Run the journeys with INTEGRITY_CAPTURE=1 first; a tests/lib.js installed before the hook has none (bin/sync-project.sh warns; copy the two-line hook from login() of project-bin/journeys-lib.js)`;
      console.error('integrity: ' + why); record({ owed: 'capture — ' + why });
    }
    const custom = path.join(ROOT, 'tests/integrity.js');
    if (fs.existsSync(custom)) try { await require(custom)(module.exports, { sessions, snapUser, captured }); } catch (e) { stopped = stopWhy(e, true); throw e; }
    await replay(sessions, snapUser, captured);
    for (const inv of plan().invariants.filter(i => i.kind === 'ownership')) {
      const owners = sessions.filter(x => (x.roles || []).some(r => inv.ownerRoles.includes(r)));
      const ownerS = owners.find(x => captured.some(c => c.who === x.who));
      const peerS = owners.find(x => x !== ownerS);
      if (ownerS && peerS) await ownership(inv, ownerS, peerS, sessions, snapUser, captured);
      else record({ note: `ownership ${inv.id}: needs two signed-in users of ${inv.ownerRoles.join('/')} and a capture by one of them` });
    }
    await openSweep(sessions, snapUser);
    if (plan().pages) await pageSweep(sessions, snapUser);
    assertInvariants(await snapshot(snapUser));
  } catch (e) {
    stopped = stopped || stopWhy(e); throw new Error(stopped);
  } finally {
    try { process.exitCode = finish(stopped).fails ? 1 : 0; } finally { await stop(); }   // stop() signs every session out
  }
}

module.exports = { BASE, ROOT, U, plan, start, stop, settle, session, attach, redact, snapshot, diff, record, openSweep, pageSweep, openPage, dbSnapshot, dbDiff, readRows, replay, ownership, barrier, race, interleave,
  invariant, assertInvariants, allowRepeat, exemptAction, finish, stopWhy, loadCapture, results, run };
if (require.main === module) {
  if (process.argv[2] === 'run') run().catch(e => { console.error('integrity: ' + stopWhy(e)); process.exitCode = 2; });
  else { console.error('usage: node bin/integrity-lib.js run   (see the header)'); process.exitCode = 2; }
}
