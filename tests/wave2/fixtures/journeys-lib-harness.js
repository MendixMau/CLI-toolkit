#!/usr/bin/env node
// Drives the REAL project-bin/journeys-lib.js without a browser or a Mendix app. Two modes:
//
//   node journeys-lib-harness.js record <lib.js> <project-dir> <local-time> <op>...
//       Installs <lib.js> as <project-dir>/tests/lib.js (as bin/init-project.sh does) and runs, in ONE process
//       (= one run), ops through the real plan()/step()/record(): plan:<id>:<n>, pass:<id>, fail:<id>.
//       <local-time> (e.g. 2026-11-09T11:00:00, local time) is the clock the lib sees, so the results.jsonl
//       lines are the lib's own output at a time a fixture controls. Used by test-stage6-proof.sh.
//
//   node journeys-lib-harness.js selftest <lib.js>
//       Asserts the step / shot / pickCombo / plan / session rules against stub page and browser objects.
//       Prints "ok - ..." / "FAIL - ..." lines and "SCORE: p/n"; exit 1 on any failure.
'use strict';
const fs = require('fs');
const path = require('path');
const os = require('os');

const [mode, libSrc, ...rest] = process.argv.slice(2);
if (!mode || !libSrc) { console.error('usage: record <lib> <dir> <time> <op>... | selftest <lib>'); process.exit(2); }

function install(dir) {
  fs.mkdirSync(path.join(dir, 'tests'), { recursive: true });
  const dst = path.join(dir, 'tests', 'lib.js');
  fs.copyFileSync(libSrc, dst);
  return dst;
}
function fakeClock(local) {
  const Real = Date;
  const now = Real.parse(local);
  if (Number.isNaN(now)) throw new Error('bad time: ' + local);
  global.Date = class extends Real { constructor(...a) { super(...(a.length ? a : [now])); } static now() { return now; } };
}
function fresh(dst) { delete require.cache[require.resolve(dst)]; return require(dst); }

async function record() {
  const [dir, time, ...ops] = rest;
  const dst = install(dir);
  fakeClock(time);
  const log = console.log; console.log = () => {};
  const lib = fresh(dst);
  for (const op of ops) {
    const [kind, id, n] = op.split(':');
    if (kind === 'plan') lib.plan(id, Number(n));
    else if (kind === 'pass') await lib.step(id, 'fixture', 'step', null, async () => true);
    else if (kind === 'fail') await lib.step(id, 'fixture', 'step', null, async () => 'fixture defect');
    else throw new Error('unknown op ' + op);
  }
  console.log = log;
}

// ---- stubs -------------------------------------------------------------------------------------------------
function comboPage(options, { commitOther = false } = {}) {
  const st = { clicked: null, value: '' };
  const optLoc = {
    allInnerTexts: async () => options.slice(),
    nth: i => ({ click: async () => { st.clicked = i; st.value = commitOther ? options[(i + 1) % options.length] : options[i]; } }),
  };
  const input = { count: async () => 1, inputValue: async () => st.value, click: async () => {} };
  const widget = {
    first: () => widget,
    locator: sel => (sel === 'input' ? { first: () => input } : { first: () => ({ click: async () => {} }) }),
    innerText: async () => st.value,
  };
  return { st, waitForTimeout: async () => {}, locator: sel => (sel.startsWith('.mx-name-') ? widget : optLoc) };
}
function shotPage({ failShot = false } = {}) {
  return {
    evaluate: async () => '',
    screenshot: async ({ path: p }) => { if (failShot) throw new Error('Target closed'); fs.writeFileSync(p, 'png'); },
  };
}
function stubPlaywright(file, log) {
  fs.writeFileSync(file, `
const log = ${JSON.stringify(log)};
const fs = require('fs');
const note = x => fs.appendFileSync(log, JSON.stringify(x) + '\\n');
function page() {
  let url = 'about:blank';
  return {
    setDefaultTimeout() {}, on() {},
    goto: async u => { url = u; note({ goto: u }); },
    fill: async (sel, v) => { if (sel === '#usernameInput') note({ user: v }); },
    click: async () => { url = url.replace('login.html', 'index.html'); },
    waitForURL: async () => {}, waitForLoadState: async () => {}, waitForFunction: async () => {}, waitForTimeout: async () => {},
    textContent: async () => '', url: () => url,
    waitForResponse: async () => ({ status: () => 200 }), evaluate: async () => {},
    _setUrl: u => { url = u; },
  };
}
module.exports = { chromium: { launch: async () => ({
  newContext: async () => ({ newPage: async () => page(), route: async () => {}, close: async () => {} }),
  close: async () => {},
}) } };
`);
}

async function selftest() {
  let P = 0, F = 0;
  const ok = (c, m, got) => { if (c) { P++; console.log('  ok   - ' + m); } else { F++; console.log('  FAIL - ' + m + (got !== undefined ? '\n         got: ' + JSON.stringify(got) : '')); } };
  const throws = async (f, re) => { try { await f(); return 'no throw'; } catch (e) { return re.test(e.message) ? true : e.message; } };
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'journeys-lib.'));
  try {
    const shots = path.join(dir, 'not', 'yet', 'there');
    process.env.SHOTS_DIR = shots;
    delete process.env.JOURNEY_USERS; delete process.env.JOURNEY_TAG; delete process.env.PLAYWRIGHT_PATH;
    const dst = install(dir);
    const log = console.log; console.log = () => {};
    const err = console.error; console.error = () => {};
    let lib;
    try { lib = fresh(dst); } finally { console.log = log; }
    ok(lib && typeof lib.step === 'function', 'lib loads with no Playwright installed (lazy require)');
    const quiet = async f => { const l = console.log; console.log = () => {}; try { return await f(); } finally { console.log = l; } };
    const S = (fn, page = null) => quiet(() => lib.step('T-90', 'unit', 's', page, fn));
    await quiet(() => lib.plan("T-90", 12));

    // rule 1: what counts as PASS
    ok(await S(async () => {}) === false, 'empty async fn (returns undefined, no check) is FAIL');
    ok(await S(() => undefined) === false, 'sync fn returning undefined is FAIL');
    ok(await S(async () => true) === true, 'returns true is PASS');
    ok(await S(() => true) === true, 'sync fn returning true is PASS');
    ok(await S(async () => 'the total is wrong') === false, 'returns a string is FAIL');
    ok(await S(async () => false) === false, 'returns false is FAIL');
    ok(await S(async () => ({ page: 1 })) === false, 'returns an object (e.g. a Response) is FAIL, not PASS');
    ok(await S(async () => { throw new Error('boom'); }) === false, 'throws is FAIL');
    ok(await S(async check => { check(1 + 1 === 2, 'math'); }) === true, 'returns nothing after a passing check() is PASS');
    ok(await S(async check => { check(true); check(false, 'second check'); }) === false, 'a failing check() is FAIL');

    // rule 3: shot creates its folder; a failed shot is a FAIL
    ok(await S(async () => true, shotPage()) === true && fs.existsSync(shots), 'shot() creates SHOTS_DIR and the step passes');
    ok(await S(async () => true, shotPage({ failShot: true })) === false, 'a failed screenshot turns a PASS step into FAIL');
    console.error = err;

    const lines = fs.readFileSync(path.join(dir, 'tests', 'results.jsonl'), 'utf8').trim().split('\n').map(JSON.parse);
    const steps = lines.filter(l => l.event !== 'plan');
    const plans = lines.filter(l => l.event === 'plan');
    ok(plans.length === 1 && plans[0].id === 'T-90' && plans[0].steps === 12 && plans[0].run && plans[0].t && plans[0].status === undefined,
      'plan() writes one {t, run, id, event:"plan", steps} line with no status', plans);
    ok(steps.length === 12 && steps.every(l => l.t && l.run === plans[0].run && l.id === 'T-90' && /^(PASS|FAIL)$/.test(l.status) && 'scenario' in l && 'step' in l),
      'every step writes {t, run, id, status, scenario, step} in the same run', steps.length);
    ok(steps.map(l => l.status).join(',') === 'FAIL,FAIL,PASS,PASS,FAIL,FAIL,FAIL,FAIL,PASS,FAIL,PASS,FAIL', 'statuses in order', steps.map(l => l.status));
    const full = fs.readFileSync(path.join(dir, 'tests', 'journey-log.jsonl'), 'utf8');
    ok(/no assertion/.test(full) && /screenshot failed: Target closed/.test(full), 'the full log names the defects (no assertion, screenshot failed)');
    ok(await throws(() => lib.plan('T-90', 3), /twice/) === true, 'plan() twice for one id throws');
    await S(async () => true);
    ok(await throws(() => { lib.plan('T-91', 0); }, /whole number/) === true, 'plan(id, 0) throws');
    await quiet(() => lib.step('T-92', 'unit', 's', null, async () => true));
    ok(await throws(() => lib.plan('T-92', 2), /after its first step/) === true, 'plan() after the first step throws');

    // pickCombo
    const opts = ['Order 1', 'Order 10', 'Order 2', 'Customer A'];
    let p = comboPage(opts);
    ok(await lib.pickCombo(p, 'w', 'Order 1') === 'Order 1' && p.st.clicked === 0, 'exact match wins over a longer substring match ("Order 1" vs "Order 10")');
    p = comboPage(opts);
    ok(await lib.pickCombo(p, 'w', 'der 2') === 'Order 2' && p.st.clicked === 2, 'a unique substring match is picked');
    ok(await throws(() => lib.pickCombo(comboPage(opts), 'w', 'Order'), /ambiguous, 3 options contain/) === true, 'an ambiguous substring fails');
    ok(await throws(() => lib.pickCombo(comboPage(opts), 'w', 'Order 3'), /no option contains/) === true, 'no match fails');
    ok(await throws(() => lib.pickCombo(comboPage(['A', 'A', 'B']), 'w', 'A'), /read exactly/) === true, 'two exact matches fail');
    ok(await throws(() => lib.pickCombo(comboPage(opts, { commitOther: true }), 'w', 'Order 1'), /picked "Order 1" but the widget shows "Order 10/) === true,
      'a read-back that differs from the pick fails');

    // sessions, persona map, HOME_PATH, JOURNEY_TAG: a second lib instance with a stub Playwright
    const pwFile = path.join(dir, 'stub-playwright.js'), pwLog = path.join(dir, 'pw.log');
    stubPlaywright(pwFile, pwLog);
    Object.assign(process.env, { PLAYWRIGHT_PATH: pwFile, JOURNEY_USERS: '{"buyer":"buyer@example.com"}', HOME_PATH: '/p/home', JOURNEY_TAG: 'cp9', BASE: 'http://app' });
    console.log = () => {};
    const lib2 = fresh(dst);
    await lib2.start();
    const a = await lib2.login('buyer');
    const dup = await throws(() => lib2.login('other'), /one session at a time/);
    const b = await lib2.loginSecond('reviewer');
    const third = await throws(() => lib2.loginSecond('third'), /exactly one open session/);
    a.page._setUrl('http://app/login.html');
    await lib2.logout(a); await lib2.logout(b);
    const again = await lib2.login('buyer'); await lib2.logout(again);
    lib2.record({ note: 'tagged' });
    console.log = log;
    const pl = fs.readFileSync(pwLog, 'utf8').trim().split('\n').map(JSON.parse);
    ok(dup === true, 'login() still refuses a second session');
    ok(b && b.page && b.context && b.page !== a.page, 'loginSecond() opens a second, separate session');
    ok(third === true, 'loginSecond() refuses a third session');
    ok(again && again.page, 'after both logouts login() works again');
    ok(pl.some(x => x.user === 'buyer@example.com') && pl.some(x => x.user === 'reviewer'), 'JOURNEY_USERS maps a role; other names pass through', pl);
    ok(pl.some(x => x.goto === 'http://app/p/home'), 'logout() recovers from login.html through HOME_PATH', pl);
    ok(fs.existsSync(path.join(dir, 'tests', 'journey-log-cp9.jsonl')), 'JOURNEY_TAG suffixes the full log');
    process.env.JOURNEY_USERS = '{not json';
    ok(await throws(() => fresh(dst), /JSON|Unexpected|Expected/) === true, 'a broken JOURNEY_USERS fails at load, never signs in as the raw name');
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
  console.log('SCORE: ' + P + '/' + (P + F));
  process.exit(F ? 1 : 0);
}

(mode === 'record' ? record() : mode === 'selftest' ? selftest() : Promise.reject(new Error('unknown mode ' + mode)))
  .catch(e => { console.error(e && e.stack || e); process.exit(1); });
