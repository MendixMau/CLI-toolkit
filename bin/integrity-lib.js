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
//     unsaved; owner = the owner's requests replayed by another user of the same role, and the owner field tampered;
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
function exemptAction(action, reason) { exempt[action] = reason; }

async function start() { browser = await pw().chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic'] }); return browser; }
async function stop() { if (browser) await browser.close().catch(() => {}); }
async function settle(page, ms = 600) {
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(ms);
}

// Capture: every runtimeOperation this page sends, named by the plan. `who` = the user key (tests/users.json).
// Never write a password-like value to the capture (it is gitignored too): members and params whose name looks like a
// secret are replaced before the line is written. The replay of such a request is then not faithful, said in the line.
const SECRET = /pass|pwd|secret|token|apikey|api_key|credential/i;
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
  await page.click('#loginButton');
  await page.waitForURL(u => !String(u).includes('login.html'), { timeout: 20000 })
    .catch(async () => { throw new Error('login failed for ' + who + ': ' + (await page.textContent('body').catch(() => '')).replace(/\s+/g, ' ').slice(0, 160)); });
  await settle(page, 1200);
  s.roles = await page.evaluate(() => { try { return window.mx.session.getUserRoleNames(); } catch { return []; } }).catch(() => []);
  s.call = body => page.evaluate(async b => {
    const tok = window.mx && window.mx.session && window.mx.session.sessionData && window.mx.session.sessionData.csrftoken;
    const r = await fetch('/xas/', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Csrf-Token': tok || '' }, body: JSON.stringify(b) });
    const txt = await r.text(); let json = null; try { json = JSON.parse(txt); } catch {}
    return { status: r.status, json, text: txt.slice(0, 240) };
  }, body);
  s.close = async () => {
    try {
      const done = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"logout"'), { timeout: 10000 });
      await page.evaluate(() => window.mx.logout()); await done;
      await context.route('**/*', rt => rt.abort()).catch(() => {});
    } catch {}
    await context.close().catch(() => {});
  };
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
    for (const k of keys) if ((a[part][k] || 0) !== (b[part][k] || 0)) out.push(`${k} ${a[part][k] || 0}->${b[part][k] || 0}`);
  }
  // A changed value on an object both snapshots saw (objects that appear or vanish are already in the counts).
  for (const k of Object.keys(a.values || {})) if (k in (b.values || {}) && String(a.values[k]) !== String(b.values[k])) out.push(`${k} ${a.values[k]}->${b.values[k]}`);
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
function finish() {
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
  lines.push(`INTEGRITY: ${covered} of ${p.writeActions.length} write actions covered; ${asserted.size} of ${invN} invariants asserted; ${fails.length} FAIL — RESULT: ${fails.length ? 'FAIL' : (covered === p.writeActions.length && asserted.size === invN && invN > 0 ? 'PASS' : 'INCOMPLETE')}`);
  const s = sha(); if (s) lines.push(`VALID AT ${s}`);
  lines.push(`run: ${new Date().toISOString()}, ${Math.round((Date.now() - T0) / 1000)} s, ${results.length} case result(s); plan ${path.relative(ROOT, PLAN_FILE)} (${p.writeActions.length} write actions, ${invN} invariants)`);
  for (const r of fails) lines.push(`fail: ${r.action || r.invariant} ${r.case} — ${String(r.detail).slice(0, 220)}`);
  for (const [a, why] of Object.entries(exempt)) lines.push(`NOT DONE: ${a} — ${why}`);
  for (const inv of p.invariants) if (!asserted.has(inv.id)) lines.push(`owed: invariant ${inv.id} (${inv.kind}) — not asserted: ${inv.rule}`);
  for (const r of results.filter(x => x.owed)) lines.push(`owed: ${String(r.owed).slice(0, 220)}`);
  lines.push(...owed);
  for (const [a, why] of Object.entries(allowed)) lines.push(`decided: ${a} may repeat — ${why}`);
  for (const r of results.filter(x => x.note)) lines.push(`note: ${String(r.note).slice(0, 220)}`);
  for (const r of results.filter(x => x.pass)) lines.push(`pass: ${r.action || r.invariant} ${r.case} — ${String(r.detail).slice(0, 160)}`);
  ensureDir(REPORT); fs.writeFileSync(REPORT, lines.join('\n') + '\n');
  console.log(lines[0]);
  return { covered, total: p.writeActions.length, asserted: asserted.size, invariants: invN, fails: fails.length };
}

function loadCapture() { try { return fs.readFileSync(CAPTURE, 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l)); } catch { return []; } }

// The default run: needs plan.json, a capture, tests/users.json. tests/integrity.js (optional) exports
// async (I, ctx) => { ... } for the races and custom invariants; it runs first, on the data the capture left.
async function run() {
  plan(); await start();
  const roles = Object.keys(U); const sessions = [];
  try {
    for (const r of roles) { try { sessions.push(await session(r, { capture: false })); } catch (e) { record({ note: 'no session for ' + r + ': ' + String(e.message).slice(0, 120) }); } }
    const snapRole = process.env.INTEGRITY_SNAPSHOT_ROLE || 'admin';
    const snapUser = sessions.find(x => x.who === snapRole) || sessions[0];
    if (!snapUser) throw new Error('no session could sign in: tests/users.json + DEMO_PW or INTEGRITY_CREDS');
    const captured = loadCapture();
    if (!captured.length) {
      const why = `${path.relative(ROOT, CAPTURE)} is empty or missing: no replay or owner case can run. Run the journeys with INTEGRITY_CAPTURE=1 first; a tests/lib.js installed before the hook has none (bin/sync-project.sh warns; copy the two-line hook from login() of project-bin/journeys-lib.js)`;
      console.error('integrity: ' + why); record({ owed: 'capture — ' + why });
    }
    const custom = path.join(ROOT, 'tests/integrity.js');
    if (fs.existsSync(custom)) await require(custom)(module.exports, { sessions, snapUser, captured });
    await replay(sessions, snapUser, captured);
    for (const inv of plan().invariants.filter(i => i.kind === 'ownership')) {
      const owners = sessions.filter(x => (x.roles || []).some(r => inv.ownerRoles.includes(r)));
      const ownerS = owners.find(x => captured.some(c => c.who === x.who));
      const peerS = owners.find(x => x !== ownerS);
      if (ownerS && peerS) await ownership(inv, ownerS, peerS, sessions, snapUser, captured);
      else record({ note: `ownership ${inv.id}: needs two signed-in users of ${inv.ownerRoles.join('/')} and a capture by one of them` });
    }
    await openSweep(sessions, snapUser);
    assertInvariants(await snapshot(snapUser));
  } finally {
    const sum = finish();
    for (const s of sessions) await s.close();
    await stop();
    process.exitCode = sum.fails ? 1 : 0;
  }
}

module.exports = { BASE, ROOT, U, plan, start, stop, settle, session, attach, redact, snapshot, diff, record, openSweep, replay, ownership, barrier, race, interleave,
  invariant, assertInvariants, allowRepeat, exemptAction, finish, loadCapture, results, run };
if (require.main === module) {
  if (process.argv[2] === 'run') run().catch(e => { console.error('integrity: ' + e.message); process.exitCode = 2; });
  else { console.error('usage: node bin/integrity-lib.js run   (see the header)'); process.exitCode = 2; }
}
