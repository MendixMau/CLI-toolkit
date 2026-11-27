#!/usr/bin/env node
// node journeys-lib-r2-harness.js <lib.js>
// Drives the REAL project-bin/journeys-lib.js (no browser, no app) for the helpers added from field run build1:
//   CONTROL mode (F-13), loginRefused (F-15), rowByText and messageDialog (F-16); nav (field run build2 F-11).
// Stub pages record what the lib asked for; the selectors themselves are build1's working test code
// (tests/req.js, tests/t05.js there), which ran against a real 11.16.1 React client. Not proven here: the DOM.
// Prints "ok - ..." / "FAIL - ..." and "SCORE: p/n"; exit 1 on any failure.
'use strict';
const fs = require('fs');
const path = require('path');
const os = require('os');
const libSrc = process.argv[2];
if (!libSrc) { console.error('usage: journeys-lib-r2-harness.js <lib.js>'); process.exit(2); }
let P = 0, F = 0;
const ok = (c, m, got) => { if (c) { P++; console.log('  ok   - ' + m); } else { F++; console.log('  FAIL - ' + m + (got !== undefined ? '\n         got: ' + JSON.stringify(got) : '')); } };
const ENV = ['CONTROL', 'JOURNEY_TAG', 'JOURNEY_USERS', 'PLAYWRIGHT_PATH', 'SHOTS_DIR', 'BASE', 'DEMO_PW'];
function load(dir, env) {
  for (const k of ENV) delete process.env[k];
  Object.assign(process.env, { SHOTS_DIR: path.join(dir, 'shots') }, env);
  fs.mkdirSync(path.join(dir, 'tests'), { recursive: true });
  const dst = path.join(dir, 'tests', 'lib.js');
  fs.copyFileSync(libSrc, dst);
  delete require.cache[require.resolve(dst)];
  const l = console.log, e = console.error; console.log = () => {}; console.error = () => {};
  try { return require(dst); } finally { console.log = l; console.error = e; }
}
const quiet = async f => { const l = console.log, e = console.error; console.log = () => {}; console.error = () => {}; try { return await f(); } finally { console.log = l; console.error = e; } };
const exists = (d, f) => fs.existsSync(path.join(d, 'tests', f));

// A login page stub. refuse: the click leaves the URL on login.html and shows #loginMessage.
function loginPage({ refuse, message = 'The username or password you entered is incorrect.' }) {
  const st = { url: 'about:blank', gotos: 0, waits: [], evaluated: 0, routed: 0, filled: {} };
  const context = { route: async () => { st.routed++; }, close: async () => {} };
  const page = {
    st, context: () => context,
    goto: async u => { st.url = u; st.gotos++; },
    fill: async (s, v) => { st.filled[s] = v; },
    click: async () => { if (!refuse) st.url = st.url.replace('login.html', 'index.html'); },
    waitForURL: async (pred, o) => { if (!pred(st.url)) { await new Promise(r => setTimeout(r, 5)); throw new Error('timeout ' + o.timeout); } },
    waitForTimeout: async ms => { st.waits.push(ms); },
    waitForLoadState: async () => {}, waitForFunction: async () => {},
    url: () => st.url,
    locator: sel => ({
      waitFor: async () => { if (sel !== '#loginMessage' || !refuse) { await new Promise(r => setTimeout(r, 5)); throw new Error('not visible'); } },
      innerText: async () => (sel === '#loginMessage' && refuse ? '  ' + message + '\n' : ''),
    }),
    waitForResponse: async () => ({ status: () => 200 }),
    evaluate: async () => { st.evaluated++; },
  };
  return page;
}

(async () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'journeys-lib-r2.'));
  try {
    // ---- F-13: CONTROL mode ----
    for (const [env, file, log] of [[{ CONTROL: '1' }, 'results-control.jsonl', 'journey-log-control.jsonl'],
                                     [{ CONTROL: 'mutant' }, 'results-control.jsonl', 'journey-log-control-mutant.jsonl'],
                                     [{ CONTROL: '1', JOURNEY_TAG: 'break2' }, 'results-control.jsonl', 'journey-log-break2.jsonl'],
                                     [{ CONTROL: '0' }, 'results.jsonl', 'journey-log.jsonl'],
                                     [{}, 'results.jsonl', 'journey-log.jsonl']]) {
      const d = fs.mkdtempSync(path.join(dir, 'c.'));
      const lib = load(d, env);
      await quiet(async () => { lib.plan('T-03', 1); await lib.step('T-03', 'mutant', 'race', null, async () => 'deliberate red'); });
      const other = file === 'results.jsonl' ? 'results-control.jsonl' : 'results.jsonl';
      const lines = exists(d, file) ? fs.readFileSync(path.join(d, 'tests', file), 'utf8').trim().split('\n').map(JSON.parse) : [];
      ok(lines.length === 2 && lines[1].status === 'FAIL' && !exists(d, other) && exists(d, log),
        `${JSON.stringify(env)}: plan + FAIL step in tests/${file}, none in tests/${other}, log ${log}`, { lines, other: exists(d, other) });
      ok(lib.CONTROL === (file === 'results-control.jsonl'), `${JSON.stringify(env)}: lib.CONTROL is ${file === 'results-control.jsonl'}`);
    }

    // ---- F-15: loginRefused ----
    const lib = load(fs.mkdtempSync(path.join(dir, 'l.')), { DEMO_PW: 'x', JOURNEY_USERS: '{"requester":"req_alice"}' });
    let p = loginPage({ refuse: true });
    const t0 = Date.now();
    let r = await quiet(() => lib.loginRefused('requester', null, p));
    ok(r.refused === true && r.signedIn === false && /incorrect/.test(r.message) && r.message === r.message.trim(), 'a refused sign-in: refused true, message read and trimmed', r && { refused: r.refused, message: r.message });
    ok(p.st.gotos === 1 && !p.st.waits.some(ms => ms >= 60000) && Date.now() - t0 < 5000, 'no retry and no 60 s wait on a refusal', p.st);
    ok(p.st.filled['#usernameInput'] === 'req_alice' && p.st.filled['#passwordInput'] === 'x', 'persona map and DEMO_PW used', p.st.filled);
    p = loginPage({ refuse: false });
    r = await quiet(() => lib.loginRefused('demo_user', 'pw', p));
    ok(r.refused === false && r.signedIn === true && p.st.evaluated === 1 && p.st.routed === 1, 'an unexpected sign-in: refused false, logged out at once (logout POST, requests blocked)', { r: { refused: r.refused, signedIn: r.signedIn }, st: p.st });
    const pw2 = path.join(dir, 'pw-stub.js');
    fs.writeFileSync(pw2, `module.exports = { chromium: { launch: async () => ({ close: async () => {}, newContext: async () => {
      const u = { v: 'about:blank' }; const ctx = { route: async () => {}, close: async () => {} };
      ctx.newPage = async () => ({ context: () => ctx, setDefaultTimeout() {}, on() {}, goto: async x => { u.v = x; }, fill: async () => {},
        click: async () => { u.v = u.v.replace('login.html', 'index.html'); }, waitForURL: async () => {}, waitForLoadState: async () => {},
        waitForFunction: async () => {}, waitForTimeout: async () => {}, textContent: async () => '', url: () => u.v,
        locator: () => ({ waitFor: async () => { throw new Error('no'); }, innerText: async () => '' }),
        waitForResponse: async () => ({ status: () => 200 }), evaluate: async () => {} });
      return ctx; } }) } };`);
    const lib3 = load(fs.mkdtempSync(path.join(dir, 's.')), { PLAYWRIGHT_PATH: pw2 });
    let err = '';
    try { await lib3.loginRefused('x'); } catch (e) { err = e.message; }
    ok(/start\(\) first/.test(err), 'loginRefused without a page and before start() says so', err);
    await lib3.start();
    r = await quiet(() => lib3.loginRefused('demo_user'));
    ok(r.signedIn === true && r.refused === false && r.context && r.page, 'own context: returns page and context to screenshot and close');
    let s = null; err = '';
    try { s = await quiet(() => lib3.login('someone')); } catch (e) { err = e.message; }
    ok(s && !err, 'after an unexpected sign-in was logged out, login() is allowed again (no session counted open)', err);

    // ---- F-16: rowByText / messageDialog ----
    const calls = [];
    const listPage = { locator: (sel, opt) => { calls.push({ sel, opt }); return { sel, opt }; } };
    const loc = lib.rowByText(listPage, 'requisitionListView', 'REQ-42');
    ok(loc.sel === '.mx-name-requisitionListView li[class*="mx-name-index-"]' && loc.opt && loc.opt.hasText === 'REQ-42',
      'rowByText: li.mx-name-index-N rows under .mx-name-<list>, filtered by text', calls);
    const dlg = (visible, text) => {
      const st = { clicked: 0, has: null };
      const d = { waitFor: async () => { if (!visible) throw new Error('timeout'); }, innerText: async () => text,
                  locator: () => ({ first: () => ({ click: async () => { st.clicked++; } }) }) };
      return { st, waitForTimeout: async () => {},
               locator: (sel, opt) => { if (sel === '.modal-dialog:visible') { st.has = opt && opt.has; st.sel = sel; return { last: () => d }; } return { okButton: sel }; } };
    };
    let dp = dlg(true, 'Amount must be\n more than 0.  OK');
    const m = await lib.messageDialog(dp);
    ok(m && m.text === 'Amount must be more than 0. OK' && dp.st.has && dp.st.has.okButton === 'button:has-text("OK")',
      'messageDialog: the last visible .modal-dialog that has an OK button; text normalised', { m, st: dp.st });
    await m.ok();
    ok(dp.st.clicked === 1, 'messageDialog().ok() clicks its OK button');
    dp = dlg(false, '');
    ok(await lib.messageDialog(dp, 10) === null, 'messageDialog: null when no message dialog shows');

    // ---- build2 F-11: nav(page, caption), the top-menu item (selector from build2 tests/journeys/common.js) ----
    const navPage = (count) => {
      const st = { sels: [], clicks: 0, settled: 0 };
      return { st, waitForLoadState: async () => { st.settled++; }, waitForFunction: async () => {}, waitForTimeout: async () => {},
               locator: sel => { st.sels.push(sel); return { count: async () => count, first: () => ({ click: async () => { st.clicks++; } }) }; } };
    };
    let np = navPage(2);
    await lib.nav(np, 'My requisitions');
    ok(np.st.sels[0] === '.mx-navbar-item a[title="My requisitions"]' && np.st.clicks === 1 && np.st.settled === 1,
      'nav: clicks the first .mx-navbar-item a[title="<caption>"] once, then settles', np.st);
    np = navPage(1); await lib.nav(np, 'Say "hi"');
    ok(np.st.sels[0] === '.mx-navbar-item a[title="Say \\"hi\\""]', 'nav: a quote in the caption is escaped in the selector', np.st.sels);
    np = navPage(0); err = '';
    try { await lib.nav(np, 'Departments'); } catch (e) { err = e.message; }
    ok(/no top-menu item with caption "Departments"/.test(err) && np.st.clicks === 0, 'nav: no such item throws, nothing clicked', err);
  } finally { fs.rmSync(dir, { recursive: true, force: true }); }
  console.log('SCORE: ' + P + '/' + (P + F));
  process.exit(F ? 1 : 0);
})().catch(e => { console.error(e && e.stack || e); process.exit(1); });
