#!/usr/bin/env node
// look-capture.js — parallel LOOK screenshots plus look-dom-check.js in the same visit (bin/fast-look.sh step 3).
//
//   BASE=http://localhost:<port> DEMO_PW=... node bin/look-capture.js --inventory <inventory.json> --pages <Q1,Q2|@file>
//        --out <dir> [--root .] [--widths 1280,900,390] [--n 6] [--roles admin,staff] [--recipes tests/look-recipes.json]
//        [--state .mendix-serve/fast-look] [--keep-sessions] [--no-axe]
//
// The page list is the model's (bin/model-impact.py inventory), never a list kept here. A page is reached by:
//   1. its recipe in tests/look-recipes.json (project-owned), else
//   2. its URL when it has one and no required parameter: /p/<url>, else
//   3. nothing: recorded `norecipe` and listed in the packet as NOT DONE — K of N, never silence.
// Recipe file: { "dateFormat": "<regex for look-dom-check badDate>", "pages": { "<Module.Page>": { "roles": ["admin"],
//   "steps": [ {"go": "items"}, {"row": ["itemGrid", "Size 4"]}, {"first": "kitGrid"}, {"click": "editButton"},
//              {"tab": ["partnerTabs", "All partners"]}, {"page": "<Module.Other>"}, {"waitFor": "<css>"} ] } } }
// A popup page (its layout is a popup in the model) waits for the dialog after its last step.
// Accounts: tests/users.json ({"role label": "login name"}, the journeys' file) and $DEMO_PW, signed in ONCE per role;
// the session is kept as a Playwright storageState under --state (0600, git-ignored .mendix-serve/) and reused by every
// worker. After sign-in the role's user roles are read from the client (mx.session.getUserRoleNames()), and a page is
// shot only for the roles whose module roles open it (the model's AllowedModuleRoles); roles the client does not
// report are tried, and a refusal is recorded, not failed. Sessions are signed out on every way out: the end, a sign-in that
// fails, an error, SIGINT, SIGTERM, SIGHUP (trial licence: 6 seats), unless --keep-sessions.
// Ready signal, no fixed sleeps: no request in flight for 150 ms, no Mendix progress or grid loader, DOM quiet 100 ms,
// then a chart-idle wait (Plotly re-lays out after a resize: E2's labelOverlap flaked in 5 of 9 runs without it).
// Field run (speed experiment E2, 4 CPUs): N=6-8 is the knee — 11 s for one module (96 visits), 52 s for the app (392).
// Accessibility: axe-core (from the project's tests/ or .mendix-serve/, or AXE_PATH) runs once per page and role, at the first width, and
// lands in the row as `axe`; not installed or --no-axe = `axe.why`, which the packet prints as UNMEASURED.
// Opening "New" pages creates draft objects: shoot a runtime whose data you can throw away (skills/fast-look.md).
// Out: <out>/results.jsonl (one line per page x role x width), <out>/shots/<role>/<Module>/<Page>-<w>.png,
// <out>/timing.json. Exit 0 · 1 a visit failed (not refused) · 2 bad input / no Playwright / sign-in failed.
'use strict';
const fs = require('fs'); const path = require('path');
const DC = require('./look-dom-check');

const A = process.argv.slice(2);
const opt = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : (A[i + 1] && !A[i + 1].startsWith('--') ? A[i + 1] : true); };
const die = m => { console.error('look-capture: ' + m); process.exit(2); };
const BASE = (process.env.BASE || '').replace(/\/$/, ''); if (!BASE) die('BASE is not set (bin/warm-app.sh url prints it)');
const ROOT = path.resolve(opt('root', '.'));
const OUT = path.resolve(opt('out') || die('--out <dir> is required'));
const N = Math.max(1, +opt('n', 6)); const WIDTHS = String(opt('widths', '1280,900,390')).split(',').map(Number).filter(Boolean);
const STATE = path.resolve(ROOT, opt('state', '.mendix-serve/fast-look'));
const inv = JSON.parse(fs.readFileSync(opt('inventory') || die('--inventory <file> is required'), 'utf8'));
let want = String(opt('pages') || die('--pages <list|@file> is required'));
if (want.startsWith('@')) want = fs.readFileSync(want.slice(1), 'utf8');
want = want.split(/[\s,]+/).filter(Boolean);
const recFile = path.resolve(ROOT, opt('recipes', 'tests/look-recipes.json'));
const REC = fs.existsSync(recFile) ? JSON.parse(fs.readFileSync(recFile, 'utf8')) : {};
const RECP = REC.pages || {};
const users = (() => { try { return JSON.parse(fs.readFileSync(path.join(ROOT, 'tests/users.json'), 'utf8')); } catch { return {}; } })();
let roles = opt('roles') ? String(opt('roles')).split(',') : Object.keys(users);
if (!roles.length) die('no roles: tests/users.json is empty or missing, and no --roles given');
if (!process.env.DEMO_PW) die('DEMO_PW is not set (the demo users\' password; skills/mendixcli-build-loop.md "Demo passwords")');
let chromium;
try { ({ chromium } = require(process.env.PLAYWRIGHT_PATH || 'playwright')); }
catch { try { ({ chromium } = require(require.resolve('playwright', { paths: [path.join(ROOT, 'tests'), ROOT] }))); } catch { die('no Playwright (npm i -D playwright in tests/, or PLAYWRIGHT_PATH)'); } }
fs.mkdirSync(OUT, { recursive: true }); fs.mkdirSync(STATE, { recursive: true, mode: 0o700 });
const AXE = opt('no-axe') ? { why: 'left out of this run (--changed)' } : DC.axeSource(ROOT);
const PAGES = Object.fromEntries(inv.pages.map(p => [p.qname, p]));

// ---------- ready signal ----------
function track(page) {
  const net = page.__net = { inflight: new Set(), last: Date.now() };
  page.on('request', r => { if (/^(websocket|eventsource)$/.test(r.resourceType())) return; r.__t = Date.now(); net.inflight.add(r); net.last = Date.now(); });
  page.on('framenavigated', f => { if (f === page.mainFrame()) net.inflight.clear(); });
  const done = r => { net.inflight.delete(r); net.last = Date.now(); };
  page.on('requestfinished', done); page.on('requestfailed', done);
  DC.attach(page);
}
const BUSY = '.mx-progress, .mx-progress-indicator, .widget-datagrid .spinner, .widget-datagrid-loader, .mx-dataview-loading';
async function ready(page, max = 15000) {
  const t0 = Date.now(); const net = page.__net;
  while (Date.now() - t0 < max) {
    for (const r of net.inflight) if (Date.now() - r.__t > 5000) net.inflight.delete(r);   // open 5 s = a long poll
    if (net.inflight.size === 0 && Date.now() - net.last >= 150) {
      const ok = await page.evaluate(([busy]) => new Promise(res => {
        if (document.readyState !== 'complete' || !window.mx || document.querySelector(busy)) return res(false);
        let t; const ob = new MutationObserver(() => { clearTimeout(t); t = setTimeout(fin, 100); });
        const fin = () => { ob.disconnect(); res(!document.querySelector(busy)); };
        ob.observe(document.body, { subtree: true, childList: true, attributes: true, characterData: true });
        t = setTimeout(fin, 100); setTimeout(() => { ob.disconnect(); res(false); }, 1500);
      }), [BUSY]).catch(() => false);
      if (ok && net.inflight.size === 0) return Date.now() - t0;
      if (/login\.html/.test(page.url())) return Date.now() - t0;
    }
    await new Promise(r => setTimeout(r, 40));
  }
  return -1;
}
// Charts (Mendix Charts = Plotly) lay out again after a resize: wait for their afterplot to go quiet (max 1.5 s).
async function chartIdle(page) {
  return page.evaluate(() => new Promise(res => {
    const plots = [...document.querySelectorAll('.js-plotly-plot')]; if (!plots.length) return res(0);
    let t = setTimeout(() => res(1), 400); const stop = setTimeout(() => res(3), 1500);
    for (const p of plots) if (p.on) p.on('plotly_afterplot', () => { clearTimeout(t); t = setTimeout(() => { clearTimeout(stop); res(2); }, 200); });
  })).catch(() => -1);
}

// ---------- reaching a page ----------
const stepsOf = (q, seen = new Set()) => {
  if (seen.has(q)) throw new Error('recipe loop at ' + q); seen.add(q);
  const r = RECP[q]; const p = PAGES[q];
  if (r && r.steps) return r.steps.flatMap(s => s.page ? stepsOf(s.page, seen) : [s]);
  if (p && p.url && !p.params.some(x => x.required)) return [{ go: p.url }];
  return null;
};
const offered = async (p, n) => { try { await p.locator('.mx-name-' + n).first().waitFor({ state: 'visible', timeout: 4000 }); } catch { throw new Error('REFUSED: ' + n + ' not offered'); } };
async function run(p, s) {
  if (s.go !== undefined) {
    const u = /^https?:/.test(s.go) ? s.go : BASE + (s.go.startsWith('/') ? s.go : '/p/' + s.go);
    await p.goto(u, { waitUntil: 'domcontentloaded' }); await ready(p);
    if (/login\.html/.test(p.url())) throw new Error('REFUSED: ' + s.go + ' landed on sign-in');
  } else if (s.click) { await offered(p, s.click); await p.locator('.mx-name-' + s.click).first().click(); await ready(p); }
  else if (s.row) { await p.locator(`.mx-name-${s.row[0]} .tr, .mx-name-${s.row[0]} [role="row"], .mx-name-${s.row[0]} li`).filter({ hasText: s.row[1] }).first().click(); await ready(p); }
  else if (s.first) { await p.locator(`.mx-name-${s.first} .td:visible, .mx-name-${s.first} li:visible`).first().click(); await ready(p); }
  else if (s.tab) { await p.locator('.mx-name-' + s.tab[0]).getByText(s.tab[1], { exact: true }).click(); await ready(p); }
  else if (s.waitFor) { await p.locator(s.waitFor).first().waitFor({ state: 'visible', timeout: 10000 }); await ready(p); }
  else throw new Error('unknown recipe step ' + JSON.stringify(s));
}

// ---------- sign in once per role, sign out on every way out ----------
let browser, signing = null, aborted = false, leaving = false, signedOut = null;
// Sign out every role that has a session, and prove it: the logout POST must answer 200. Field run 2026-12-21: a sign-out
// fired before the client had loaded did nothing, the trial runtime ran out of its 6 seats on the third run, and every
// sign-in failed. After the POST the client would load index.html and open an anonymous session: block further requests first.
// Field run 2026-12-30 (CLI 0.9, 11.18): a refused second role, SIGINT and SIGTERM each left the signed-in roles on their seats.
function signOutAll() {   // one run, however many ways out ask for it
  leaving = true;   // no worker may open another page or context from here: a request beside the sign-out keeps the seat
  if (!signedOut) signedOut = (async () => {
    const said = []; if (opt('keep-sessions') || !browser) return said;
    if (signing) await signing.catch(() => {});   // a sign-in already sent takes its seat when it answers
    for (const c of browser.contexts()) await c.close().catch(() => {});   // no request may still run on a session being signed out
    for (const r of roles.filter(x => fs.existsSync(stateFile(x)))) { try { const ctx = await browser.newContext({ storageState: stateFile(r) }); const p = await ctx.newPage(); track(p);
      await p.goto(BASE + '/', { waitUntil: 'domcontentloaded', timeout: 10000 }); await ready(p, 8000);
      if (/login\.html/.test(p.url())) { said.push(r + ':expired'); } else {
        const done = p.waitForResponse(x => x.url().includes('/xas/') && (x.request().postData() || '').includes('"action":"logout"'), { timeout: 10000 });
        done.catch(() => {});   // no client on the page: evaluate throws first, and this one is then nobody's
        await p.evaluate(() => { window.mx.logout(); }); const res = await done;
        await ctx.route('**/*', x => x.abort()).catch(() => {}); said.push(r + ':' + res.status()); }
      await ctx.close(); fs.rmSync(stateFile(r), { force: true }); } catch (e) { said.push(r + ':FAILED ' + String(e.message).split('\n')[0].slice(0, 60)); } }
    return said;
  })();
  return signedOut;
}
for (const [sig, code] of [['SIGINT', 130], ['SIGTERM', 143], ['SIGHUP', 129]]) process.once(sig, async () => {   // a second one ends it at once
  aborted = true; console.error(`look-capture: ${sig}: signed out ${(await signOutAll()).join(', ') || 'nobody'}`); process.exit(code); });
const stateFile = r => path.join(STATE, `state-${r.replace(/[^\w-]/g, '_')}.json`);
async function signIn(browser, role) {
  const f = stateFile(role); const login = users[role] || role;
  const probe = async ctx => { const p = await ctx.newPage(); track(p); await p.goto(BASE + '/', { waitUntil: 'domcontentloaded' }); await ready(p);
    const ok = !/login\.html/.test(p.url());
    const ur = ok ? await p.evaluate(() => (window.mx && mx.session && mx.session.getUserRoleNames) ? mx.session.getUserRoleNames() : null).catch(() => null) : null;
    return { ok, ur }; };
  if (fs.existsSync(f)) { const ctx = await browser.newContext({ storageState: f }); const r = await probe(ctx); await ctx.close(); if (r.ok) return { how: 'reused', userRoles: r.ur }; }
  const ctx = await browser.newContext(); const p = await ctx.newPage(); track(p);
  await p.goto(BASE + '/login.html', { waitUntil: 'domcontentloaded' });
  await p.fill('#usernameInput', login); await p.fill('#passwordInput', process.env.DEMO_PW); await p.click('#loginButton');
  try { await p.waitForURL(u => !String(u).includes('login.html'), { timeout: 20000 }); await ctx.storageState({ path: f }); fs.chmodSync(f, 0o600); }   // saved at once: from here the seat is taken
  catch { const said = await p.textContent('#loginMessage', { timeout: 1000 }).catch(() => '');
    await ctx.close(); throw new Error(`sign-in failed for role ${role} (${login}): ${(said || '').trim().slice(0, 120)} — a trial runtime has 6 seats: a session that was never signed out holds one until it expires; (app-log 'error) says "Maximum number of sessions exceeded"`); }
  await ready(p);
  const ur = await p.evaluate(() => (window.mx && mx.session && mx.session.getUserRoleNames) ? mx.session.getUserRoleNames() : null).catch(() => null);
  await ctx.storageState({ path: f }); fs.chmodSync(f, 0o600); await ctx.close();
  return { how: 'signed-in', userRoles: ur };
}

(async () => {
  // Roles whose demo user (the model's, when the session switched demo users on) opens none of the pages are not
  // signed in at all: each sign-in costs ~1.3 s and a licence seat.
  const demoMR = r => { const du = (inv.demoUsers || {})[users[r] || r]; return du ? new Set(du.flatMap(u => (inv.userRoles || {})[u] || [])) : null; };
  const skipped = roles.filter(r => { const mr = demoMR(r); return mr && !want.some(q => PAGES[q] && (!PAGES[q].roles.length || PAGES[q].roles.some(x => mr.has(x)))); });
  roles = roles.filter(r => !skipped.includes(r));
  if (!roles.length) die('no role opens any of these pages (tests/users.json against the model\'s demo users)');
  const T0 = Date.now();
  // handleSIG*: false: Playwright's own handlers close the browser on Ctrl-C before the sign-out above can run
  browser = await chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic'], handleSIGINT: false, handleSIGTERM: false, handleSIGHUP: false });
  const tLaunch = Date.now() - T0; const t1 = Date.now(); const sess = {};
  for (const r of roles) { if (aborted) return; sess[r] = await (signing = signIn(browser, r)); }
  if (aborted) return;
  const tLogin = Date.now() - t1;
  const access = (role, page) => {   // module roles of the role's user roles vs the page's allowed module roles
    const ur = sess[role].userRoles; if (!ur || !page.roles.length || !inv.userRoles) return true;
    const mr = new Set(ur.flatMap(u => inv.userRoles[u] || [])); return page.roles.some(x => mr.has(x));
  };
  const log = fs.createWriteStream(path.join(OUT, 'results.jsonl'), { flags: 'w' });
  const units = []; const norecipe = []; const unknown = []; const noRole = [];
  for (const q of want) {
    const pg = PAGES[q]; if (!pg) { unknown.push(q); continue; }
    let steps; try { steps = stepsOf(q); } catch (e) { steps = null; }
    if (!steps) { norecipe.push(q); log.write(JSON.stringify({ page: q, module: pg.module, norecipe: pg.params.length ? 'needs ' + pg.params.map(x => x.name).join(', ') + ' (no recipe in tests/look-recipes.json)' : 'no URL and no recipe' }) + '\n'); continue; }
    const rr = (RECP[q] && RECP[q].roles) ? RECP[q].roles.filter(r => roles.includes(r)) : roles;
    const ok = rr.filter(r => access(r, pg));
    if (!ok.length) { noRole.push(q); log.write(JSON.stringify({ page: q, module: pg.module, norecipe: 'no signed-in role opens it (' + pg.roles.join(', ') + ')' }) + '\n'); continue; }
    for (const role of ok) units.push({ q, pg, role, steps });
  }
  units.sort((a, b) => b.steps.length - a.steps.length);   // longest first: better packing
  const okDate = REC.dateFormat || null; let qi = 0, axeMs = 0, visits = 0, timeouts = 0, fails = 0;
  const t2 = Date.now();
  async function worker(id) {
    const ctxs = {};
    const pageFor = async role => {
      if (!ctxs[role]) { const ctx = await browser.newContext({ storageState: stateFile(role) }); const p = await ctx.newPage(); p.setDefaultTimeout(10000); track(p);
        p.on('dialog', d => d.dismiss().catch(() => {})); ctxs[role] = p; }
      return ctxs[role];
    };
    while (qi < units.length && !leaving) {
      const u = units[qi++]; const p = await pageFor(u.role); if (leaving) break; let esc = false, axed = false;   // axe and Escape are tried once per page and role
      for (const w of WIDTHS) {
        const vh = w < 768 ? 844 : 900; await p.setViewportSize({ width: w, height: vh });
        const rec = { page: u.q, module: u.pg.module, role: u.role, w, popup: u.pg.popup, worker: id }; const ts = Date.now(); DC.begin(p);
        try {
          for (const s of u.steps) await run(p, s);
          if (u.pg.popup) await p.locator('.modal-dialog').last().waitFor({ state: 'visible', timeout: 10000 });
          const rd = await ready(p, 4000); if (rd < 0) { rec.readyTimeout = 1; timeouts++; }
          const wrong = await p.evaluate(DC.elsewhere, (u.steps[u.steps.length - 1] || {}).go !== undefined); if (wrong) rec.wrongPage = wrong;   // shot all the same: the reviewer sees it
          const tA = Date.now(); let grown = false;
          if (!u.pg.popup) {   // Atlas scrolls inside .region-content: grow the viewport by the hidden part, then check what is shot
            const extra = await p.evaluate(() => Math.max(0, ...[...document.querySelectorAll('.region-content, .mx-scrollcontainer-center, .mx-scrollcontainer-wrapper')].map(e => e.scrollHeight - e.clientHeight)));
            if (extra > 4) { await p.setViewportSize({ width: w, height: Math.min(vh + extra + 8, 6000) }); await ready(p, 1500); grown = true; }
          }
          await chartIdle(p);
          const tG = Date.now(); rec.check = await DC.run(p, w, { okDate }); const tC = Date.now();
          const f = path.join(OUT, 'shots', u.role, u.pg.module, `${u.pg.name}-${w}.png`); fs.mkdirSync(path.dirname(f), { recursive: true });
          await p.screenshot({ path: f, fullPage: !u.pg.popup && !grown });
          if (grown) await p.setViewportSize({ width: w, height: vh });
          if (w >= 768 && !esc && !u.pg.popup) { esc = true; const m = await DC.escapeNav(p, w); if (m) rec.check.flags.escapeNav = [m]; }
          const tX = Date.now(); if (!axed) { axed = true; rec.axe = await DC.axe(p, AXE); }
          rec.file = path.relative(OUT, f).split(path.sep).join('/');
          rec.t = { nav: tA - ts, grow: tG - tA, check: tC - tG, shot: tX - tC, axe: Date.now() - tX }; axeMs += rec.t.axe; rec.ok = 1;
        } catch (e) { const m = String(e.message).split('\n')[0].slice(0, 160); if (m.startsWith('REFUSED')) rec.refused = m; else { rec.fail = m; fails++; } }
        rec.ms = Date.now() - ts; visits++; log.write(JSON.stringify(rec) + '\n');
        if (rec.refused || rec.fail) break;   // the other widths would fail the same way
        // a popup chain re-runs from its first step at the next width: close any dialog left open
        if (u.pg.popup) await p.keyboard.press('Escape').catch(() => {});
      }
    }
    for (const p of Object.values(ctxs)) await p.context().close().catch(() => {});
  }
  await Promise.all([...Array(Math.min(N, Math.max(1, units.length)))].map((_, i) => worker(i)));
  const tCapture = Date.now() - t2;
  if (aborted) return;   // the signal handler signs out and exits
  const out = await signOutAll();
  await browser.close(); await new Promise(r => log.end(r));
  let load = ''; try { load = fs.readFileSync('/proc/loadavg', 'utf8').split(' ').slice(0, 3).join(' '); } catch { /* not Linux */ }
  const summary = { n: N, widths: WIDTHS, roles, rolesSkipped: skipped, pages: want.length, units: units.length, visits, timeouts, fails,
    axe: AXE.version || AXE.why, axeMs, norecipe, noRole, unknown, logins: Object.fromEntries(Object.entries(sess).map(([k, v]) => [k, v.how])),
    signedOut: out, launchMs: tLaunch, loginMs: tLogin, captureMs: tCapture, totalMs: Date.now() - T0, loadavg: load, at: new Date().toISOString() };
  fs.writeFileSync(path.join(OUT, 'timing.json'), JSON.stringify(summary, null, 1) + '\n'); console.log(JSON.stringify(summary));
  process.exit(fails ? 1 : 0);
})().catch(async e => { if (aborted) return; console.error('look-capture: ' + String(e.message).split('\n')[0]); await signOutAll().catch(() => {}); process.exit(2); });
