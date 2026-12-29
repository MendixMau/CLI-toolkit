#!/usr/bin/env node
// test-guard.js — keeps a build from testing too much. Installed as bin/test-guard.js; asked by bin/journeys-run.js and
// bin/mendix-gate.sh test (skills/testing-shape.md §3 "The test guard"). Also: node bin/test-guard.js report (minutes per row).
// Works only with a line `Test guard: on` in PROJECT.md. `Test minutes per row: N` sets the limit (10). It refuses:
//   a test that passed on the same app and test code; a second --module run on the same app and test code (when the first
//   had a PASS; the red and NOT RUN ids then run by id); a row past its minutes; a run while another is going; a run
//   that names neither --row <id> nor --module <M>, because its minutes would count for no row. Ids that a --module run
//   already covered need no name: they are that close's re-run.
// --why "<reason>" overrules every refusal and is written down. Refused = exit 3 here, 2 from the two callers.
// It fails open: without that line, a model or this file (or node), tests run as before. Without a log yet it refuses
// nothing and starts the log.
// Log: docs/progress/TEST-TIME.tsv (started, row, test, result, seconds, fingerprint, why).
// Lock: one file in the OS temp dir (MXTK_TEST_LOCK overrides) holding the runner's pid; a dead pid does not hold it.
// MXTK_TEST_GUARD_PARENT: set by a --module run for the plan's Run commands, which are part of that run: not asked again.
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), crypto = require('crypto');
const HEAD = 'started\trow\ttest\tresult\tseconds\tfingerprint\twhy\n';
const lockFile = () => process.env.MXTK_TEST_LOCK || path.join(os.tmpdir(), 'mxtk-test-run.lock');
const logFile = root => path.join(root, 'docs/progress/TEST-TIME.tsv');
const read = f => { try { return fs.readFileSync(f, 'utf8'); } catch (e) { return ''; } };
const rows = root => read(logFile(root)).split(/\r?\n/).slice(1).filter(Boolean).map(l => {
  const [started, row = '', test = '', result, seconds, fp, why = ''] = l.split('\t');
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
  return { on: /^on$/i.test(line('Test guard') || ''), minutes: Number(line('Test minutes per row')) || 10 };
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
    for (const s of ['theme', 'themesource', 'javasource', 'javascriptsource', 'widgets', 'userlib', 'vendorlib', 'resources']) walk(path.join(d, s), /./, add);
  }
  if (!model) return '';
  walk(path.join(root, 'tests'), /^users\.json$|\.([cm]?[jt]s|sh|py)$/, add);
  for (const f of extra || []) add(f);
  return h.digest('hex').slice(0, 12);
}
const alive = pid => { try { process.kill(pid, 0); return true; } catch (e) { return e.code === 'EPERM'; } };
// Returns the pid that holds the lock, or 0 when it is ours now (or cannot be made: a lock never stops a first test).
// file: another lock than the guard's own (bin/journeys-run.js keeps one per project and app address, guard on or off).
function takeLock(pid, file) {
  const f = file || lockFile();
  for (let i = 0; i < 2; i++) {
    try { fs.writeFileSync(f, String(pid), { flag: 'wx' }); return 0; } catch (e) { if (e.code !== 'EEXIST') return 0; }
    const holder = Number(read(f));
    if (holder && holder !== pid && alive(holder)) return holder;
    if (!holder) { try { if (Date.now() - fs.statSync(f).mtimeMs < 10000) return -1; } catch (e) { continue; } }
    try { fs.unlinkSync(f); } catch (e) { return 0; }
  }
  return 0;
}
const freeLock = (pid, file) => { const f = file || lockFile(); try { if (Number(read(f)) === pid) fs.unlinkSync(f); } catch (e) { /* gone */ } };

// The lock of a journeys run (bin/journeys-run.js): one per project and app address, the project first so that busy() finds them all.
const sha = x => crypto.createHash('sha1').update(x).digest('hex').slice(0, 10);
const runLockFile = (root, base) => path.join(os.tmpdir(), `mxtk-journeys-${sha(root)}-${sha(base)}.lock`);
// The live pid of a test run of this project, or 0: its journeys locks and, with the guard on, the guard's. mine: the caller's own run.
function busy(root, mine) {
  let l = []; try { l = fs.readdirSync(os.tmpdir()).filter(n => n.startsWith(`mxtk-journeys-${sha(root)}-`)).map(n => path.join(os.tmpdir(), n)); } catch (e) { /* none */ }
  for (const f of [...l, ...(settings(root).on ? [lockFile()] : [])]) { const p = Number(read(f)); if (p && p !== mine && alive(p)) return p; }
  return 0;
}

// o: { root, runner: 'journey'|'testflow', names: [], full: bool (a whole module close), row, module, why, apps, files, pid }
// -> { ok, lines: [messages], run: state for end(), null = not guarded }
function begin(o) {
  const open = { ok: true, lines: [], run: null }, set = settings(o.root);
  if (!set.on || process.env.MXTK_TEST_GUARD_PARENT) return open;
  const fp = fingerprint(o.root, o.apps, o.files);
  if (!fp) return { ...open, lines: ['test-guard: no model found: this run is not guarded'] };
  const pid = o.pid || process.pid, why = String(o.why || '').replace(/\s+/g, ' ').trim();
  const tests = (o.names.length ? o.names : ['*']).map(n => o.runner + ':' + n);
  const first = !fs.existsSync(logFile(o.root)), all = rows(o.root), no = [];
  let row = o.module ? 'close:' + o.module.toLowerCase() : (o.row || '-');
  if (row === '-') { const c = tests.map(t => all.filter(l => l.test === t && l.row.startsWith('close:')).pop()); if (c.every(Boolean)) row = c[0].row; }
  const holder = takeLock(pid);
  if (holder) no.push(`another test run is going (pid ${holder > 0 ? holder : '?'}, ${lockFile()}): wait for it to end`);
  if (row === '-') no.push('the run names neither its row nor the module it closes: add --row <id> or --module <M>');
  else if (!row.startsWith('close:') && used(all, row) >= set.minutes * 60) {
    no.push(`row ${row} has used ${Math.floor(used(all, row) / 60)} minutes of testing, the limit is ${set.minutes}: record an unreliable check as open and move on`);
  }
  if (o.module && o.full) {   // the one full run of a module close: it repeats what rows ran, on purpose
    const before = all.find(l => l.row === row && l.fp === fp && l.result === 'PASS' && l.test.startsWith(o.runner + ':') && l.why.startsWith('[full]'));
    if (before) no.push(`module ${o.module} had its full run on this app and test code at ${before.started}: run only what was red or NOT RUN, by id`);
  } else {
    const done = tests.filter(t => { const l = all.filter(x => x.test === t && x.fp === fp && x.result !== 'NONE').pop(); return l && l.result === 'PASS'; });
    if (done.length) no.push(`already passed on this app and test code: ${done.map(t => t.slice(o.runner.length + 1)).join(', ')}`);
  }
  const refused = !first && !why && no.length > 0;
  const lines = no.map(m => (refused ? 'test-guard: REFUSED: ' : why ? 'test-guard: overruled (--why): ' : 'test-guard: WARN (no log yet, so not refused): ') + m);
  if (refused) {
    lines.push('test-guard: nothing ran. --why "<reason>" overrules this and is written down.');
    if (!holder) freeLock(pid);
    return { ok: false, lines, run: null };
  }
  return { ok: true, lines, run: { pid, row, tests, fp, full: !!(o.module && o.full), why, started: new Date().toISOString() } };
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
    o.full = !o.names.length || (o.names.length === 1 && o.names[0] === o.module);
    const g = begin(o);
    for (const l of g.lines) console.log(l);
    try { fs.writeFileSync(state, JSON.stringify(g.run)); } catch (e) { /* the run goes unlogged */ }
    return g.ok ? 0 : 3;
  }
  if (what === 'end') {
    let run = null; try { run = JSON.parse(read(state)); fs.unlinkSync(state); } catch (e) { /* nothing to log */ }
    end(o.root, run, o.result || 'NONE', Number(o.seconds) || 0); return 0;
  }
  if (what === 'busy') {
    const p = busy(o.root, Number(rest[rest.indexOf('--pid') + 1])); if (p) console.log(`a test run is using the app (pid ${p})`);
    return p ? 3 : 0;
  }
  if (what === 'report') {
    const all = rows(o.root);
    for (const r of new Set(all.map(l => l.row))) console.log(`${r}\t${(used(all, r) / 60).toFixed(1)} min`);
    return 0;
  }
  console.error('usage: node bin/test-guard.js report | begin --runner <r> [--row R|--module M] [--why W] [-- names] | end --result PASS|FAIL|NONE --seconds S | busy --pid P');
  return 2;
}
if (require.main === module) process.exitCode = main(process.argv.slice(2));
module.exports = { begin, end, fingerprint, settings, used, takeLock, freeLock, runLockFile };
