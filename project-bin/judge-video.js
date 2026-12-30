#!/usr/bin/env node
// judge-video.js — record demo videos of a running Mendix app from a small JSON step script (skills/build-judge.md,
// aspect 5). Installed as bin/judge-video.js. Generic: every page, user and label comes from the script.
//
//   node bin/judge-video.js <script.json> [--out <dir>] [--base <url>] [--validate]
//
// --validate parses and checks the script, prints the plan (takes, steps), opens no browser.
// Output (default <dir> = the script's folder): <take>.webm per take, <take>.mp4 when ffmpeg is on PATH
// (else video.json says "ffmpeg not found"), <take>-<shot>.png for shot steps, video.json:
//   {base, ffmpeg, takes:[{name, user, steps, done, status, failedStep, error, logout, webm, webmBytes, mp4, mp4Bytes}]}
//   logout: "confirmed" or "NOT CONFIRMED (...)" (a session may be left on the server: check before the next run)
// Refuses to record (exit 2) before the pre-judge gate passed (skills/build-judge.md "The pre-judge gate"): in a project
// with bin/mendix-gate.sh, not `Build type: poc`, it needs a passing `pre-judge:` line in docs/progress/STAGE6-CLOSE.md
// whose commit is in this repository with no app change since,
// or, for the judge, docs/judge/judge.json of this very commit with ui, works and testing graded (an older judge's
// report merged into the build unlocks nothing). --validate is never refused.
// Exit: 0 every take finished · 1 a take stopped at a step (its video is still saved) · 2 bad script or no Playwright.
//
// Script:
//   { "base": "http://localhost:8080",              // or --base, or env BASE
//     "password": {"env": "DEMO_PW"} | {"file": "/path/x.pw"},   // read here, never printed; a take may override
//     "viewport": {"width": 1280, "height": 800},     // optional
//     "slowMo": 250,                                  // optional, ms between actions (readable video)
//     "takes": [ { "name": "operator-main", "user": "demo_operator", "steps": [ ... ] } ] }
// Steps (one key "do"; selector OR text names the element; a step fails on timeout, which ends the take):
//   {"do":"login"}                       sign in as the take's user on /login.html (Mendix ids)
//   {"do":"click", "text":"New"}         | {"do":"click","selector":".mx-name-btnSave"}; "role":"button|link|tab|menuitem" narrows text
//   {"do":"fill", "label":"Name"|"selector":"...", "value":"..."}   value "{{now}}" -> a unique stamp
//   {"do":"pick", "widget":"comboName", "text":"Option"}            Mendix combo box by widget name
//   {"do":"expect", "text":"Saved"}      | {"do":"expect","selector":"...","count":3}; "absent":true inverts
//   {"do":"caption", "text":"Supervisor approves"}  overlay caption for the next steps ("" clears)
//   {"do":"wait", "ms":1000}             | {"do":"settle"}
//   {"do":"shot", "name":"approved"}     screenshot beside the video
//   {"do":"goto", "path":"/p/..."}       allowed, but a demo taps through: prefer click
//   {"do":"logout"}                      mx.logout(), confirmed by the server; ends the take (no new anonymous session)
//
// Producer: the judge writes the script (skills/build-judge.md aspect 5); nothing else reads video.json but the
// judge report (bin/judge-report.js, its "videos" list).
'use strict';
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const { createRequire } = require('module');

const STEP_KINDS = ['login', 'click', 'fill', 'pick', 'expect', 'caption', 'wait', 'settle', 'shot', 'goto', 'logout'];

function die(msg) { console.error('judge-video: ' + msg); process.exit(2); }

function parseArgs(argv) {
  const a = { script: null, out: null, base: null, validate: false };
  for (let i = 0; i < argv.length; i++) {
    const x = argv[i];
    if (x === '--out') a.out = argv[++i];
    else if (x === '--base') a.base = argv[++i];
    else if (x === '--validate') a.validate = true;
    else if (x === '-h' || x === '--help') { console.log(fs.readFileSync(__filename, 'utf8').split('\n').slice(1, 38).map(l => l.replace(/^\/\/ ?/, '')).join('\n')); process.exit(0); }
    else if (!a.script) a.script = x;
    else die('unexpected argument: ' + x);
  }
  if (!a.script) die('usage: judge-video.js <script.json> [--out <dir>] [--base <url>] [--validate]');
  return a;
}

// Returns a list of problems; empty = valid.
function validate(s) {
  const p = [];
  if (!s || typeof s !== 'object') return ['script is not a JSON object'];
  if (!Array.isArray(s.takes) || s.takes.length === 0) p.push('no takes: "takes" must be a non-empty list');
  const names = new Set();
  (s.takes || []).forEach((t, i) => {
    const w = `take ${i + 1}${t && t.name ? ' (' + t.name + ')' : ''}`;
    if (!t || typeof t.name !== 'string' || !/^[A-Za-z0-9._-]+$/.test(t.name)) p.push(`${w}: "name" must be a file-safe word`);
    else if (names.has(t.name)) p.push(`${w}: duplicate name`); else names.add(t.name);
    if (!Array.isArray(t && t.steps) || t.steps.length === 0) { p.push(`${w}: no steps`); return; }
    t.steps.forEach((st, j) => {
      const sw = `${w} step ${j + 1}`;
      if (!st || !STEP_KINDS.includes(st.do)) { p.push(`${sw}: "do" must be one of ${STEP_KINDS.join(', ')}`); return; }
      if (st.do === 'login' && !t.user) p.push(`${sw}: login needs the take's "user"`);
      if ((st.do === 'click') && !st.text && !st.selector) p.push(`${sw}: click needs "text" or "selector"`);
      if (st.do === 'fill' && ((!st.label && !st.selector) || st.value === undefined)) p.push(`${sw}: fill needs "label" or "selector" and "value"`);
      if (st.do === 'pick' && (!st.widget || !st.text)) p.push(`${sw}: pick needs "widget" and "text"`);
      if (st.do === 'expect' && !st.text && !st.selector) p.push(`${sw}: expect needs "text" or "selector"`);
      if (st.do === 'goto' && !st.path) p.push(`${sw}: goto needs "path"`);
      if (st.do === 'shot' && !/^[A-Za-z0-9._-]+$/.test(st.name || '')) p.push(`${sw}: shot needs a file-safe "name"`);
      if (st.do === 'logout' && t.steps.slice(j + 1).some(x => x && !['caption', 'wait'].includes(x.do))) p.push(`${sw}: logout must end the take (only caption or wait after it)`);
    });
  });
  const pw = s.password;
  if (pw && !(pw.env || pw.file)) p.push('"password" must be {"env": NAME} or {"file": path}');
  return p;
}

// Why this project may not record yet, or '' when it may.
function notYet(root, scriptFile) {
  const rd = f => { try { return fs.readFileSync(f, 'utf8'); } catch (e) { return ''; } }, reg = rd(path.join(root, 'PROJECT.md'));
  if (!fs.existsSync(path.join(root, 'bin', 'mendix-gate.sh')) || (/^\W*(Build type|Entry mode):\W*poc\b/im.test(reg) && !/^\W*Build type:.*\bfull\b/im.test(reg))) return '';
  const lines = rd(path.join(root, 'docs/progress/STAGE6-CLOSE.md')).split(/\r?\n/).filter(l => /^\s*([-*]\s*)?pre-judge\s*:/.test(l));
  // The app this line judged is the app in the working tree: same path rule as gate-check.sh app_moved(). A later app commit is
  // accepted when a "re-run:" line names it as its fix and the last such line's commit is this app; gate-check 6 judges the lines.
  const isApp = x => !/^(docs|design|tests|architecture|analysis)\//.test(x) && /\.mpr$|(^|\/)(mprcontents|theme|themesource|javasource|javascriptsource|widgets|userlib|resources)\//.test(x);
  const reruns = rd(path.join(root, 'docs/progress/STAGE6-CLOSE.md')).split(/\r?\n/)
    .map(l => l.match(/^\s*(?:[-*]\s*)?re-run\s*:\s*full ([0-9a-f]{7,40}), fix ((?:[0-9a-f]{7,40}[ ,+]+)+)\((?:local|shared): .+\), ran .+, commit ([0-9a-f]{7,40})\b/)).filter(Boolean);
  const holds = (a, b) => { try { execFileSync('git', ['-C', root, 'merge-base', '--is-ancestor', a, b], { stdio: 'ignore' }); return true; } catch (e) { return false; } };
  // A fix comes after its full run: an older commit named as one would excuse a pre-judge line from before that run.
  const named = sha => { let c = ''; const fixes = reruns.flatMap(m => m[2].match(/[0-9a-f]{7,40}/g).filter(f => holds(m[1], f) && !holds(f, m[1])));
    try { return execFileSync('git', ['-C', root, 'log', '--format=@%H', '--name-only', '--relative', sha + '..HEAD'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], maxBuffer: 1 << 28 })
      .split('\n').every(x => { if (x[0] === '@') { c = x.slice(1); return true; } return !isApp(x) || fixes.some(f => c.startsWith(f)); }); } catch (e) { return false; } };
  const moved = (sha, last) => { let out; try { out = execFileSync('git', ['-C', root, 'diff', '--name-only', '--relative', sha, '--'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], maxBuffer: 1 << 28 }); }
    catch (e) { return `its commit ${sha} is not in this repository (a shallow clone? git fetch --unshallow)`; }
    const f = out.split('\n').find(isApp);
    if (f && !last && reruns.length && !moved(reruns[reruns.length - 1][3], true) && named(sha)) return '';
    return f ? `the app was rebuilt since its commit ${sha} (${f}): run the pre-judge gate again` : ''; };
  let stale = '';
  const passed = l => { const m = l.match(/works (\d+) of (\d+), ui (\d+) of (\d+), testing (\d+) of (\d+), 0 P1, commit ([0-9a-f]{7,40})\b/);
    return !!m && [1, 3, 5].every(i => m[i] === m[i + 1] && Number(m[i]) > 0) && !(stale = stale || moved(m[7])); };
  if (lines.length && lines.every(passed)) return '';
  let j = null; try { j = JSON.parse(rd(path.join(path.dirname(path.resolve(scriptFile)), '..', 'judge.json'))); } catch (e) { /* not the judge */ }
  let head = ''; try { head = execFileSync('git', ['-C', root, 'rev-parse', 'HEAD'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim(); } catch (e) { /* no git */ }
  if (j && /^[0-9a-f]{7,40}$/.test(j.commit || '') && head.startsWith(j.commit) && ['ui', 'works', 'testing'].every(id => (j.aspects || []).some(a => a.id === id && a.grade))) return '';
  return (lines.length ? 'the pre-judge line in docs/progress/STAGE6-CLOSE.md does not pass: ' + (stale || lines.find(l => !passed(l)).trim()) : 'no pre-judge line in docs/progress/STAGE6-CLOSE.md')
    + '. The video comes last: prove works, UI and testing on a fresh start first (skills/build-judge.md "The pre-judge gate"); the judge grades those three in judge.json first';
}

function readPassword(spec) {
  const s = spec || { env: 'DEMO_PW' };
  if (s.file) { try { return fs.readFileSync(s.file, 'utf8').replace(/\r?\n$/, ''); } catch (e) { return null; } }
  return process.env[s.env] || null;
}

function loadPlaywright(scriptDir) {
  const tries = [process.env.PLAYWRIGHT_PATH, 'playwright'].filter(Boolean);
  const bases = [path.join(process.cwd(), 'tests', 'x.js'), path.join(process.cwd(), 'x.js'), path.join(scriptDir, 'x.js'), __filename];
  for (const b of bases) for (const t of tries) { try { return createRequire(b)(t); } catch (e) { /* next */ } }
  // npm is npm.cmd on Windows: execFileSync does not resolve the .cmd shim (Git Bash maps names, Node does not)
  for (const npm of process.platform === 'win32' ? ['npm.cmd', 'npm'] : ['npm']) {
    try { const g = execFileSync(npm, ['root', '-g'], { encoding: 'utf8', shell: process.platform === 'win32' }).trim(); return createRequire(path.join(g, 'x.js'))('playwright'); } catch (e) { /* next */ }
  }
  return null;
}

// Every occurrence of the password, not the first only.
function redact(text, secret) { return secret ? String(text).split(secret).join('***') : String(text); }

function hasFfmpeg() { try { execFileSync('ffmpeg', ['-version'], { stdio: 'ignore' }); return true; } catch (e) { return false; } }

// Overlay: a caption bar and a visible cursor with a click ripple, re-installed on every navigation.
const OVERLAY = `(() => {
  if (window.__jv) return; window.__jv = 1;
  const add = () => {
    const c = document.createElement('div'); c.id = '__jv_cur';
    c.style.cssText = 'position:fixed;z-index:2147483647;width:18px;height:18px;margin:-9px 0 0 -9px;border-radius:50%;background:rgba(220,38,38,.55);border:2px solid #fff;pointer-events:none;left:-40px;top:-40px;transition:left .12s,top .12s';
    const b = document.createElement('div'); b.id = '__jv_cap';
    b.style.cssText = 'position:fixed;z-index:2147483646;left:0;right:0;bottom:0;padding:10px 18px;font:600 18px/1.3 system-ui,sans-serif;color:#fff;background:rgba(17,24,39,.82);pointer-events:none;display:none';
    b.textContent = sessionStorage.getItem('__jv_caption') || ''; b.style.display = b.textContent ? 'block' : 'none';
    document.body.appendChild(c); document.body.appendChild(b);
    addEventListener('mousemove', e => { c.style.left = e.clientX + 'px'; c.style.top = e.clientY + 'px'; }, true);
    addEventListener('mousedown', e => { const r = document.createElement('div');
      r.style.cssText = 'position:fixed;z-index:2147483647;left:' + e.clientX + 'px;top:' + e.clientY + 'px;width:10px;height:10px;margin:-5px 0 0 -5px;border-radius:50%;border:3px solid rgba(220,38,38,.9);pointer-events:none;transition:all .45s ease-out';
      document.body.appendChild(r); requestAnimationFrame(() => { r.style.width = r.style.height = '44px'; r.style.margin = '-22px 0 0 -22px'; r.style.opacity = '0'; });
      setTimeout(() => r.remove(), 600); }, true);
  };
  if (document.body) add(); else addEventListener('DOMContentLoaded', add);
})()`;

async function settle(page, ms = 600) {
  await page.waitForLoadState('networkidle', { timeout: 15000 }).catch(() => {});
  await page.waitForFunction(() => !document.querySelector('.mx-progress'), null, { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(ms);
}

function locate(page, st) {
  if (st.selector) return page.locator(st.selector).first();
  if (st.role) return page.getByRole(st.role, { name: st.text }).first();
  return page.getByText(st.text, { exact: !!st.exact }).first();
}

async function moveTo(page, loc) {   // move the visible cursor to the element before acting on it
  const box = await loc.boundingBox().catch(() => null);
  if (box) await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2, { steps: 12 });
}

// Sign out through the client and wait for the server's answer: a take that stops mid-way must not strand a
// session (trial runtimes allow 6; field calibration 2026-12-11: failed takes used them up).
const SIGNED_OUT = '<html><body style="margin:0;height:100vh;display:grid;place-items:center;font:600 22px system-ui,sans-serif;color:#334155;background:#f8fafc">Signed out</body></html>';
async function signOut(page, ctx) {
  // Block every request but the logout POST BEFORE calling mx.logout(): the client's reload of index.html (a NEW
  // anonymous session, one more seat) can then never race ahead of the block. Logout therefore ends a take.
  // A page load (the client's own reload) is answered locally with the signed-out page, so the server never sees it;
  // every other request is aborted. Service workers are blocked per context, else the app's offline page answers.
  await page.context().route('**/*', r => {
    const q = r.request();
    if (q.url().includes('/xas/') && (q.postData() || '').includes('"action":"logout"')) return r.continue();
    if (q.resourceType() === 'document') return r.fulfill({ contentType: 'text/html', body: SIGNED_OUT });
    return r.abort();
  }).catch(() => {});
  const answered = page.waitForResponse(r => r.url().includes('/xas/') && (r.request().postData() || '').includes('"action":"logout"'), { timeout: 10000 }).catch(() => null);
  await page.evaluate(() => window.mx && window.mx.logout && window.mx.logout()).catch(() => {});
  const res = await answered;
  ctx.logout = res && res.status() === 200 ? 'confirmed' : 'NOT CONFIRMED (' + (res ? 'HTTP ' + res.status() : 'no answer in 10 s') + '): a session may be left on the server';
  // Replace the client before it notices the blocked requests: else the last frame is its connection-error dialog.
  await page.setContent(SIGNED_OUT).catch(() => {});
  ctx.loggedIn = false;
}

async function runStep(page, st, ctx) {
  switch (st.do) {
    case 'login': {
      await page.goto(ctx.base + '/login.html', { waitUntil: 'networkidle' });
      await page.fill('#usernameInput', ctx.user);
      await page.fill('#passwordInput', ctx.password || '');
      await moveTo(page, page.locator('#loginButton'));
      ctx.signing = page.click('#loginButton').then(() => page.waitForURL(u => !String(u).includes('login.html'), { timeout: 20000 })).then(() => { ctx.loggedIn = true; });
      await ctx.signing;
      return settle(page, 1200);
    }
    case 'click': { const l = locate(page, st); await l.waitFor({ state: 'visible' }); await moveTo(page, l); await l.click(); return settle(page); }
    case 'fill': {
      const l = st.selector ? page.locator(st.selector).first() : page.getByLabel(st.label, { exact: !!st.exact }).first();
      await moveTo(page, l); await l.click();
      await l.fill(String(st.value).replace(/\{\{now\}\}/g, ctx.stamp));
      return page.waitForTimeout(200);
    }
    case 'pick': {
      const w = page.locator('.mx-name-' + st.widget).first();
      const input = w.locator('input, .widget-combobox-input-container, [role="combobox"]').first();
      await moveTo(page, input); await input.click(); await page.waitForTimeout(500);
      const opt = page.locator('.widget-combobox-menu-list li, [role="option"]').filter({ hasText: st.text }).first();
      await moveTo(page, opt); await opt.click({ timeout: 8000 });
      return page.waitForTimeout(400);
    }
    case 'expect': {
      const l = st.selector ? page.locator(st.selector) : page.getByText(st.text, { exact: !!st.exact });
      if (st.absent) { await page.waitForTimeout(500); if (await l.count()) throw new Error('expected absent but found: ' + (st.text || st.selector)); return; }
      if (st.count !== undefined) { const n = await l.count(); if (n !== st.count) throw new Error(`expected ${st.count} of ${st.text || st.selector}, found ${n}`); return; }
      return l.first().waitFor({ state: 'visible' });
    }
    case 'caption': {
      const t = st.text || '';
      await page.evaluate(t => { sessionStorage.setItem('__jv_caption', t); const b = document.getElementById('__jv_cap'); if (b) { b.textContent = t; b.style.display = t ? 'block' : 'none'; } }, t);
      return page.waitForTimeout(st.ms || 900);
    }
    case 'wait': return page.waitForTimeout(st.ms || 1000);
    case 'settle': return settle(page, st.ms || 800);
    case 'shot': return page.screenshot({ path: path.join(ctx.out, `${ctx.take}-${st.name}.png`), fullPage: false });
    case 'goto': await page.goto(ctx.base + st.path, { waitUntil: 'networkidle' }); return settle(page, 1000);
    case 'logout': {
      await signOut(page, ctx);
      return page.waitForTimeout(800);
    }
  }
}

async function main() {
  const a = parseArgs(process.argv.slice(2));
  let s;
  try { s = JSON.parse(fs.readFileSync(a.script, 'utf8')); } catch (e) { die('cannot read script ' + a.script + ': ' + e.message); }
  const problems = validate(s);
  if (problems.length) { problems.forEach(x => console.error('judge-video: ' + x)); process.exit(2); }
  const base = (a.base || s.base || process.env.BASE || 'http://localhost:8080').replace(/\/$/, '');
  const out = path.resolve(a.out || path.dirname(path.resolve(a.script)));
  const ffmpeg = hasFfmpeg();
  const plan = s.takes.map(t => `${t.name} (${t.user || 'no user'}): ${t.steps.length} steps`);
  if (a.validate) {
    console.log(`judge-video: script OK: ${s.takes.length} takes, ${s.takes.reduce((n, t) => n + t.steps.length, 0)} steps, base ${base}, out ${out}, mp4 ${ffmpeg ? 'yes' : 'no (ffmpeg not found)'}`);
    plan.forEach(l => console.log('  ' + l));
    return 0;
  }
  const early = notYet(path.resolve(__dirname, '..'), a.script);
  if (early) die('REFUSED: ' + early);
  const pw = loadPlaywright(path.dirname(path.resolve(a.script)));
  if (!pw) die('Playwright not found: npm i -D playwright in tests/ (or PLAYWRIGHT_PATH)');
  fs.mkdirSync(out, { recursive: true });
  // handleSIG*: false: Playwright's own handlers close the browser on Ctrl-C before the sign-out below can run
  const browser = await pw.chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic'], slowMo: s.slowMo || 0, handleSIGINT: false, handleSIGTERM: false, handleSIGHUP: false });
  let leaving = false, now = null;   // the take being recorded; a stopped recording signs its user out first (trial licence: 6 seats)
  for (const [sig, code] of [['SIGINT', 130], ['SIGTERM', 143], ['SIGHUP', 129]]) process.once(sig, async () => {   // a second one ends it at once
    leaving = true; if (now) { await (now.ctx.signing || Promise.resolve()).catch(() => {});
      if (now.ctx.loggedIn && !now.ctx.logout) {   // a sign-out beside a running request is answered 200 and keeps the seat (11.18): let the page load first
        await now.page.waitForLoadState('networkidle', { timeout: 5000 }).catch(() => {}); await signOut(now.page, now.ctx).catch(() => {}); } }
    console.error(`judge-video: ${sig}: stopped; sign-out ${(now && now.ctx.logout) || 'not needed'}`); process.exit(code); });
  const viewport = s.viewport || { width: 1280, height: 800 };
  const results = [];
  for (const t of s.takes) {
    const password = readPassword(t.password || s.password);
    const r = { name: t.name, user: t.user || null, steps: t.steps.length, done: 0, status: 'PASS', failedStep: null, error: null };
    if (t.steps.some(x => x.do === 'login') && !password) { r.status = 'NOT RUN'; r.error = 'no password (script "password" source is empty)'; results.push(r); continue; }
    const context = await browser.newContext({ viewport, recordVideo: { dir: out, size: viewport }, serviceWorkers: 'block' });
    await context.addInitScript(OVERLAY);
    const page = await context.newPage();
    page.setDefaultTimeout(15000);
    page.on('dialog', d => d.accept().catch(() => {}));
    const ctx = { base, user: t.user, password, out, take: t.name, stamp: new Date().toISOString().replace(/\D/g, '').slice(4, 14) };
    now = { page, ctx };
    try {
      for (const st of t.steps) {
        if (leaving) await new Promise(() => {});   // no step, and no sign-in of a next take, beside the sign-out: the handler ends the process
        await runStep(page, st, ctx);
        r.done++;
      }
      await page.waitForTimeout(1200);
    } catch (e) {
      r.status = 'FAIL'; r.failedStep = r.done + 1;
      r.error = redact(String(e.message).split('\n')[0], password).slice(0, 300);
      await page.screenshot({ path: path.join(out, `${t.name}-failed.png`) }).catch(() => {});
      await page.waitForTimeout(1500);
    }
    if (ctx.loggedIn) await signOut(page, ctx).catch(() => {});
    if (ctx.logout) r.logout = ctx.logout;
    const video = page.video();
    await context.close();
    const tmp = video ? await video.path() : null;
    if (tmp && fs.existsSync(tmp)) {
      const webm = path.join(out, t.name + '.webm');
      fs.renameSync(tmp, webm);
      r.webm = path.basename(webm); r.webmBytes = fs.statSync(webm).size;
      if (ffmpeg) {
        const mp4 = path.join(out, t.name + '.mp4');
        try {
          execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', webm, '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', mp4]);
          r.mp4 = path.basename(mp4); r.mp4Bytes = fs.statSync(mp4).size;
        } catch (e) { r.mp4 = null; r.mp4Error = 'ffmpeg failed: ' + String(e.message).split('\n')[0]; }
      } else r.mp4 = null;
    }
    results.push(r);
    console.log(`judge-video: ${r.name} ${r.status} ${r.done} of ${r.steps} steps${r.failedStep ? ' (stopped at step ' + r.failedStep + ': ' + r.error + ')' : ''}${r.webmBytes ? ', ' + r.webm + ' ' + r.webmBytes + ' bytes' : ''}${r.mp4Bytes ? ', ' + r.mp4 + ' ' + r.mp4Bytes + ' bytes' : ''}${r.logout && r.logout !== 'confirmed' ? ', logout ' + r.logout : ''}`);
  }
  await browser.close();
  fs.writeFileSync(path.join(out, 'video.json'), JSON.stringify({ base, ffmpeg: ffmpeg ? 'yes' : 'ffmpeg not found: webm only', takes: results }, null, 2) + '\n');
  const finished = results.filter(r => r.status === 'PASS').length;
  console.log(`judge-video: ${finished} of ${results.length} takes finished; video.json in ${out}`);
  return finished === results.length ? 0 : 1;
}

if (require.main === module) main().then(c => process.exit(c), e => { console.error('judge-video: ' + e.message); process.exit(2); });
module.exports = { validate, notYet, STEP_KINDS };
