#!/usr/bin/env node
// test-guard.js — keeps a build from testing too much. Installed as bin/test-guard.js; used by bin/journeys-run.js and
// bin/mendix-gate.sh test (skills/testing-shape.md §3 "The test guard"). Also: node bin/test-guard.js report.
// PROJECT.md: a line `Test guard: on` makes it refuse (exit 3 in the gate, 2 in journeys-run); no line = it only warns;
// `off` = it does nothing. `Test minutes per row: N` sets the limit (10). When on, it refuses: a run that names neither
// --row <id> nor --close <Module>; a whole set for a row; a row past its minutes; a test that passed on the same app
// and test code; a second whole run of one module close (when the first had a PASS); a second run while one is going.
// --why "<reason>" overrules every refusal and is written down. No log yet, or no model found: nothing counts as passed.
// Log: docs/progress/TEST-TIME.tsv (started, row, test, result, seconds, fingerprint, why).
// Lock: one file in the OS temp dir (MXTK_TEST_LOCK overrides) holding the runner's pid; a dead pid does not hold it.
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), crypto = require('crypto');
const HEAD = 'started\trow\ttest\tresult\tseconds\tfingerprint\twhy\n';
const lockFile = () => process.env.MXTK_TEST_LOCK || path.join(os.tmpdir(), 'mxtk-test-run.lock');
const logFile = root => path.join(root, 'docs/progress/TEST-TIME.tsv');
const read = f => { try { return fs.readFileSync(f, 'utf8'); } catch (e) { return ''; } };
const rows = root => read(logFile(root)).split(/\r?\n/).slice(1).filter(Boolean).map(l => {
  const [started, row, test, result, seconds, fp, why] = l.split('\t');
  return { started, row, test, result, seconds: Number(seconds) || 0, fp, why };
});
// Tests that ran together share a start time and count once.
function used(all, row) {
  const longest = {};
  for (const l of all) if (l.row === row) longest[l.started] = Math.max(longest[l.started] || 0, l.seconds);
  return Object.values(longest).reduce((a, b) => a + b, 0);
}
function settings(root) {
  const t = read(path.join(root, 'PROJECT.md'));
  const line = label => (t.match(new RegExp('^[ \\t>*-]*' + label + '[ \\t*]*:[ \\t*`]*([A-Za-z0-9]+)', 'im')) || [])[1];
  return { mode: (line('Test guard') || 'warn').toLowerCase(), minutes: Number(line('Test minutes per row')) || 10 };
}
// What is under test: the saved model and app sources (of every app of the project) plus the test code.
// '' = no model found, and then nothing is ever "already passed".
function fingerprint(root, apps, extra) {
  const h = crypto.createHash('sha256'); let model = 0;
  const add = f => { try { h.update(path.relative(root, f).replace(/\\/g, '/') + '\0'); h.update(fs.readFileSync(f)); return 1; } catch (e) { return 0; } };
  const walk = (dir, keep, fn) => {
    let list; try { list = fs.readdirSync(dir, { withFileTypes: true }); } catch (e) { return; }
    for (const d of list.sort((a, b) => (a.name < b.name ? -1 : 1))) {
      if (/^(node_modules|\.git|proxies|theme-cache|deployment)$/.test(d.name)) continue;
      const f = path.join(dir, d.name);
      if (d.isDirectory()) walk(f, keep, fn); else if (keep.test(d.name)) fn(f);
    }
  };
  let dirs = apps;
  if (!dirs || !dirs.length) {
    let many = []; try { many = fs.readdirSync(path.join(root, 'apps')).map(a => path.join(root, 'apps', a)); } catch (e) { /* one app */ }
    dirs = [root, path.join(root, 'app'), ...many];
    if (process.env.MENDIX_PROJECT) dirs.push(path.dirname(path.resolve(root, process.env.MENDIX_PROJECT)));
  }
  for (const d of [...new Set(dirs)]) {
    let mprs = []; try { mprs = fs.readdirSync(d).filter(n => n.endsWith('.mpr')).sort(); } catch (e) { continue; }
    if (!mprs.length) continue;
    if (fs.existsSync(path.join(d, 'mprcontents'))) walk(path.join(d, 'mprcontents'), /./, f => { model += add(f); });
    else for (const m of mprs) model += add(path.join(d, m));
    for (const s of ['theme', 'themesource', 'javasource', 'javascriptsource', 'widgets', 'userlib', 'resources']) walk(path.join(d, s), /./, add);
  }
  if (!model) return '';
  walk(path.join(root, 'tests'), /\.[cm]?[jt]s$/, add);
  for (const f of extra || []) add(f);
  return h.digest('hex').slice(0, 12);
}
const alive = pid => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };
// Returns the pid that holds the lock, or 0 when it is ours now (or cannot be made: a lock never stops a first test).
function takeLock(pid) {
  const f = lockFile();
  for (let i = 0; i < 2; i++) {
    try { fs.writeFileSync(f, String(pid), { flag: 'wx' }); return 0; } catch (e) { if (e.code !== 'EEXIST') return 0; }
    const holder = Number(read(f));
    if (holder && holder !== pid && alive(holder)) return holder;
    if (!holder) { try { if (Date.now() - fs.statSync(f).mtimeMs < 10000) return -1; } catch (e) { continue; } }
    try { fs.unlinkSync(f); } catch (e) { return 0; }
  }
  return 0;
}
const freeLock = pid => { try { if (Number(read(lockFile())) === pid) fs.unlinkSync(lockFile()); } catch (e) { /* gone */ } };

// o: { root, runner: 'journey'|'testflow', names: [], full: bool (the whole set), row, close, why, apps, files, pid }
// -> { ok, lines: [messages], run: state for end() }
function begin(o) {
  const set = settings(o.root);
  if (set.mode === 'off') return { ok: true, lines: [], run: null };
  const pid = o.pid || process.pid, why = String(o.why || '').replace(/\s+/g, ' ').trim();
  const row = o.close ? 'close:' + o.close : (o.row || '-');
  const tests = (o.names.length ? o.names : ['*']).map(n => o.runner + ':' + n);
  const fp = fingerprint(o.root, o.apps, o.files), all = rows(o.root), no = [];
  const holder = takeLock(pid);
  if (holder) no.push(`another test run is going (pid ${holder > 0 ? holder : '?'}, ${lockFile()}): wait for it to end`);
  if (row === '-') no.push('the run names neither its row nor the module it closes: add --row <id> or --close <Module>');
  else if (!o.close) {
    if (o.full) no.push(`row ${row} asks for the whole set: a row runs only what its change touches, so name those tests (the whole set runs once, with --close <Module>)`);
    const u = used(all, row);
    if (u >= set.minutes * 60) no.push(`row ${row} has used ${Math.floor(u / 60)} minutes of testing, the limit is ${set.minutes}: record an unreliable check as open and move on`);
  }
  if (o.close && o.full) {   // the one whole run of a module close: it repeats what rows ran, on purpose
    const before = all.find(l => l.row === row && l.result === 'PASS' && l.test.startsWith(o.runner + ':') && String(l.why).startsWith('[full]'));
    if (before) no.push(`module ${o.close} had its whole run at ${before.started}: run only the tests that failed, by name`);
  } else if (fp) {
    const done = tests.filter(t => { const l = all.filter(x => x.test === t && x.fp === fp && x.result !== 'NONE').pop(); return l && l.result === 'PASS'; });
    if (done.length) no.push(`already passed on this app and test code: ${done.map(t => t.slice(o.runner.length + 1)).join(', ')}`);
  }
  const refused = set.mode === 'on' && !why && no.length > 0;
  const lines = no.map(m => (refused ? 'test-guard: REFUSED: ' : why ? 'test-guard: overruled (--why): ' : 'test-guard: WARN: ') + m);
  if (refused) lines.push('test-guard: nothing ran. --why "<reason>" overrules this and is written down.');
  else if (no.length && set.mode !== 'on') lines.push('test-guard: warning only; a line `Test guard: on` in PROJECT.md makes these refusals.');
  if (refused) { if (!holder) freeLock(pid); return { ok: false, lines, run: null }; }
  return { ok: true, lines, run: { pid, row, tests, fp, full: !!(o.close && o.full), why, started: new Date().toISOString() } };
}
// results: 'PASS'|'FAIL'|'NONE' for all, or { name: result }. seconds: the wall time of the run.
function end(root, run, results, seconds) {
  if (!run) return;
  try {
    fs.mkdirSync(path.dirname(logFile(root)), { recursive: true });
    if (!fs.existsSync(logFile(root))) fs.writeFileSync(logFile(root), HEAD);
    const why = (run.full ? '[full] ' : '') + run.why;
    fs.appendFileSync(logFile(root), run.tests.map(t => [run.started, run.row, t,
      typeof results === 'string' ? results : results[t.slice(t.indexOf(':') + 1)] || 'NONE',
      Math.round(seconds), run.fp, why].join('\t') + '\n').join(''));
  } finally { freeLock(run.pid); }
}
// The shell's two calls: begin ... [-- names] (exit 3 = refused), then end --result R --seconds S.
function main(argv) {
  const [what, ...rest] = argv, o = { root: path.resolve(__dirname, '..'), names: [], apps: [] };
  for (let i = 0; i < rest.length; i++) {
    const a = rest[i];
    if (a === '--') { o.names = rest.slice(i + 1); break; }
    if (a === '--app') o.apps.push(path.resolve(rest[++i]));
    else if (a.startsWith('--')) o[a.slice(2)] = rest[++i];
  }
  o.root = path.resolve(o.root); o.pid = Number(o.pid) || process.ppid;
  const state = `${lockFile()}.${o.pid}`;
  if (what === 'begin') {
    o.full = !o.names.length || (o.names.length === 1 && o.names[0] === o.close);
    const g = begin(o);
    for (const l of g.lines) console.log(l);
    try { fs.writeFileSync(state, JSON.stringify(g.run)); } catch (e) { /* the run goes unlogged */ }
    return g.ok ? 0 : 3;
  }
  if (what === 'end') {
    let run = null; try { run = JSON.parse(read(state)); fs.unlinkSync(state); } catch (e) { /* nothing to log */ }
    end(o.root, run, o.result || 'NONE', Number(o.seconds) || 0); return 0;
  }
  if (what === 'report') {
    const all = rows(o.root);
    for (const r of new Set(all.map(l => l.row))) console.log(`${r}\t${(used(all, r) / 60).toFixed(1)} min`);
    return 0;
  }
  console.error('usage: node bin/test-guard.js report | begin --runner <r> [--row R|--close M] [--why W] [-- names] | end --result PASS|FAIL|NONE --seconds S');
  return 2;
}
if (require.main === module) process.exitCode = main(process.argv.slice(2));
module.exports = { begin, end, fingerprint, settings, used };
