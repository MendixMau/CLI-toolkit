#!/usr/bin/env node
// journeys-run.js — run the project's journeys in lanes at once, under the licence's session cap. Installed as bin/journeys-run.js.
//
//   node bin/journeys-run.js [--row <id>] [--why "<reason>"] [--lanes N|auto] [--budget 5] [--restore seed | --no-restore]
//                            [--plan] [--file tests/journeys.js] [ids...]     --row and --why: for bin/test-guard.js (its header)
//
//   node bin/journeys-run.js --smoke [ids...]   after a fix: the plan's smoke set plus the ids that were red or that the fix touches
//   node bin/journeys-run.js --module <M>|all [--lanes N]   the module-close run: every proof docs/progress/TEST-PLAN.md plans
//
// --module reads the plan, not the journeys file, for what is owed: each row whose Module cell names <M> (`all`: every
// row) is one planned proof. A row with a command in its `Run` cell (a testflow gate, a restart, a row-lock race, a
// health check: anything outside tests/journeys.js) runs after the journeys, one at a time, from the project root:
// exit 0 = PASS, 1 = FAIL, any other exit = NOT RUN with its last line (mendix-gate.sh test: 3 = no testflow). A row
// without one is the journey with its id. It ends on a denominator, `module-close <M>: 9 of 10 planned proofs ran
// (journey 7 of 7, testflow 1 of 1, restart 1 of 2); ...`, names each proof NOT RUN, and exits 1 while there is one
// (field: a build's "full" run skipped its restart, row-lock and health proofs, which lived in other files, and read
// green). It appends {t, run, module_run, planned, ran, not_run} to tests/results.jsonl; bin/lib/obligation-check.sh
// (journeys) reads it when the plan has a Kind column. A journey that threw before it recorded any PASS or FAIL step (no
// seed snapshot, no sign-in) tested nothing: NOT RUN, with the crash as its reason; a crash behind a recorded step is a red.
// First it lays out the flows, of every module, that are new or changed since M's brief (layOut below; `Auto layout: off` in PROJECT.md: not).
// Once per module close; after a red, run the red and the NOT RUN ids alone (`node bin/journeys-run.js T-07 T-12`; a planned
// Run command runs by its id too): the obligation adds them up.
//
// --smoke reads one line of the plan, `Smoke set: T-01, T-12, T-31`: the few journeys (about 3 minutes) that show the app still
// starts, signs in and does its main thing. The full run stays at module close and release.
// Before any run (not --plan), each REFUSED with exit 2 unless --why "<reason>" is given, and named with its remedy:
//   a test id that two rows of the plan carry, when this run needs it (--plan says it too);
//   another run of this project on the same app address (a lock in the OS temp dir; a dead run does not hold it);
//   seed data that is not what the plan declares: `Seed counts: orders 10, actions 10, users 5+` in the plan (N exact, N+ at
//   least), measured by the journeys file: module.exports = { T, TAGS, SEED }, SEED = async () => ({ orders: 10, ... }).
//   With --no-restore a difference is a warning: you chose the data as it is.
// A journey that a red one makes pointless is not started: TAGS['T-05'] = { after: 'T-03' } runs T-05 behind T-03 in the same
// line (T-03 is added when only T-05 was asked for); so does the plan's optional column `Needs` (T-05's cell: T-03), also for a
// row with a Run command; T-03 red = T-05 `SKIPPED (cascade of T-03/<step>)`. Inside one journey
// tests/lib.js record() does the same for the steps. SKIPPED counts as neither PASS nor FAIL: the proof is still owed.
//
// The journeys file exports its journeys and what each one touches (skills/parallel-journeys.md):
//   module.exports = { T, TAGS };                 T['T-03'] = async () => { ... }   (guard its own main: require.main === module)
//   TAGS['T-03'] = { touches: ['stock:Newborn diapers@Main', 'stock:Baby wipes@Main'] };   shared data keys it writes or asserts on
//   TAGS['T-04'] = { lane: 'tampons' };          same lane as every journey with that lane (an ordering it relies on)
//   TAGS['T-13'] = { serial: true };             reads a global count: runs alone in the serial tail, after every lane
//   TAGS['T-18'] = { touches: [] };              touches nothing another journey asserts on: free to go anywhere
// An UNTAGGED journey runs in the serial tail: a suite nobody tagged runs exactly as before, one journey at a time.
// Plan: journeys that share a key (or a lane) form one group, in file order; groups are packed into N lanes by their
// last measured time (tests/journey-times.json, written here; 60 s when unknown); lanes run at once in ONE browser
// (tests/lib.js tab mode: one session per user), then the tail runs. --lanes auto (the default) = min(CPUs, free RAM /
// 700 MB, session budget, groups). --plan prints the plan and exits without a browser.
// Before the run, through bin/mcp-call.py when the server is free (one client at a time before CLI 0.9): (app-users) warns about seats
// already held (a leaked session holds one until SessionTimeout) and lowers the budget by them; (restore-app-data! "seed")
// restores the seed snapshot when (app-data-snapshots) lists it (skills/parallel-journeys.md "Seed snapshot").
// A run estimated at 3 minutes or more also gets the app's uptime from the log its start writes (appUptime below): a trial
// runtime stops itself 2 to 4 hours after its start, so a run that would end past 2 hours is named before it begins. A
// warning, never a refusal; --plan prints it too.
// Results are tests/lib.js's own: step lines in tests/results.jsonl and results-steps.jsonl, screenshots under
// docs/progress/snapshots/scenarios, one RUN_ID per process; the gates read them unchanged.
// Exit: 0 every step PASS · 1 a step FAILed or a journey crashed · 2 could not run (no journeys file, refused budget).
// Producer of its input: the journeys file is written per skills/journey-proof.md (Stage 5); TAGS per parallel-journeys.md.
'use strict';
const fs = require('fs'), path = require('path'), os = require('os'), cp = require('child_process');
const ROOT = path.resolve(process.env.JOURNEYS_ROOT || path.join(__dirname, '..'));
const CAP = Number(process.env.SESSION_CAP || 6);
const DEFAULT_MS = 60000;

function parseArgs(argv) {
  const o = { lanes: 'auto', budget: Number(process.env.SESSION_BUDGET || 5), restore: 'seed', plan: false, smoke: false, module: '', file: path.join(ROOT, 'tests/journeys.js'), ids: [] };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--lanes') o.lanes = argv[++i];
    else if (a === '--budget') o.budget = Number(argv[++i]);
    else if (a === '--restore') o.restore = argv[++i];
    else if (a === '--no-restore') o.restore = '';
    else if (a === '--plan') o.plan = true;
    else if (a === '--smoke') o.smoke = true;
    else if (a === '--module') { o.module = argv[++i] || ''; if (!o.module || o.module.startsWith('--')) throw new Error('--module needs a module name or all'); }
    else if (a === '--row' || a === '--why') { o[a.slice(2)] = argv[++i] || ''; if (!o[a.slice(2)] || o[a.slice(2)].startsWith('--')) throw new Error(a + ' needs a value'); }
    else if (a === '--file') o.file = path.resolve(argv[++i]);
    else if (a.startsWith('--')) throw new Error('unknown option ' + a);
    else o.ids.push(a);
  }
  if (o.module && o.smoke) throw new Error('--module already runs every proof of the module: pass --module or --smoke, not both');
  if (o.module && o.ids.length) throw new Error('--module takes its ids from TEST-PLAN.md: pass --module or ids, not both');
  return o;
}

// Groups and lanes. ids in file order; tags {id: {touches, lane, serial}}; ms {id: last time}; n lanes. Pure, for the fixture.
// Phase 1: the tagged, non-serial journeys. Phase 2 (the tail, after every phase-1 lane has finished): the serial and the
// untagged ones. In either phase, journeys sharing a key (a touches entry, or lane:<name>) are one group, in file order.
// In the tail a serial journey with no touches shares the key '@tail' (global readers line up), and one untagged journey
// puts the whole tail in one line: nobody said what it touches.
function group(list, tags, keysOf) {
  const parent = {}, find = x => (parent[x] === x ? x : (parent[x] = find(parent[x]))), owner = {};
  for (const id of list) {
    parent[id] = id;
    for (const k of keysOf(id)) { if (owner[k]) parent[find(id)] = find(owner[k]); else owner[k] = id; }
  }
  const g = new Map();
  for (const id of list) { const r = find(id); if (!g.has(r)) g.set(r, []); g.get(r).push(id); }
  return [...g.values()];
}
function pack(groups, ids, w, n) {
  const gs = groups.map(g => ({ ids: g, ms: g.reduce((s, id) => s + w(id), 0), first: ids.indexOf(g[0]) }));
  const lanes = Array.from({ length: Math.max(1, Math.min(n, gs.length || 1)) }, () => ({ groups: [], ms: 0 }));
  for (const g of [...gs].sort((a, b) => b.ms - a.ms || a.first - b.first)) {
    const l = lanes.reduce((a, b) => (b.ms < a.ms ? b : a)); l.groups.push(g); l.ms += g.ms;
  }
  return lanes.filter(l => l.groups.length).map(l => ({ ids: l.groups.sort((a, b) => a.first - b.first).flatMap(g => g.ids), ms: l.ms }));
}
function plan(ids, tags, ms, n) {
  const w = id => ms[id] || DEFAULT_MS, before = id => afterOf(tags, id).filter(x => ids.includes(x));
  const leads = new Set(ids.flatMap(before));   // a journey and the ones after it share a key, so one line, in this order
  const keys = id => { const t = tags[id] || {}; return [...(t.touches || []), ...(t.lane ? ['lane:' + t.lane] : []), ...before(id).map(x => 'after:' + x), ...(leads.has(id) ? ['after:' + id] : [])]; };
  const untagged = ids.filter(id => !tags[id]);
  const last = id => !tags[id] || tags[id].serial || before(id).some(last);   // behind a tail journey = in the tail
  const p1 = ids.filter(id => !last(id)), p2 = ids.filter(last);
  const lanes = pack(group(p1, tags, keys), ids, w, n);
  const g2 = untagged.length ? (p2.length ? [p2] : []) : group(p2, tags, id => { const t = tags[id] || {}; return t.lane || (t.touches || []).length ? keys(id) : ['@tail', ...keys(id)]; });
  const tail = pack(g2, ids, w, n);
  return { lanes, tail, untagged, tailMs: Math.max(0, ...tail.map(l => l.ms)) };
}

// TAGS[id].after, as a list. inOrder: ids with the journeys they come after put in front of them (added when missing), or
// {error} for an unknown id or a circle. Without any `after` the ids come back as they were.
let NEEDS = {};   // the plan's Needs column, {id: [journey ids]}; apart from TAGS, so that an untagged journey stays untagged
const afterOf = (tags, id) => [...new Set([].concat((tags[id] || {}).after || [], NEEDS[id] || []))];
function readNeeds(rows, T) {   // a word that is no journey is named and left out: an older plan may use the column for prose
  NEEDS = {}; const odd = [];
  for (const r of rows) for (const x of r.needs || []) { if (x === r.id) continue; if (typeof T[x] === 'function') (NEEDS[r.id] = NEEDS[r.id] || []).push(x); else odd.push(`${x} (${r.id})`); }
  if (odd.length && !readNeeds.said) { readNeeds.said = true; console.log(`journeys-run: WARN the plan's Needs column names what is no journey, left out: ${odd.join(', ')}`); }
}
function inOrder(ids, tags, known) {
  const out = [], open = new Set(); let error = '';
  const put = id => {
    if (out.includes(id) || error) return;
    if (open.has(id)) { error = `after / Needs goes in a circle through ${id}`; return; }
    open.add(id);
    for (const x of afterOf(tags, id)) { if (known(x)) put(x); else error = error || `TAGS['${id}'].after names ${x}, which is no journey`; }
    out.push(id);
  };
  ids.forEach(put);
  return error ? { error } : { ids: out };
}

function autoLanes(budget, groups) {
  const cpus = (os.availableParallelism ? os.availableParallelism() : os.cpus().length) || 1;
  const ram = Math.floor(os.freemem() / (700 * 1024 * 1024));
  return { n: Math.max(1, Math.min(cpus, ram, budget, groups || 1)), why: `CPUs ${cpus}, free RAM ${Math.round(os.freemem() / 1048576)} MB / 700, budget ${budget}, groups ${groups}` };
}

// (app-users) answers the live user NAMES (one per user, however many sessions it holds), captured on CLI 0.9:
// (read (dry-run) (revisions 1 1) (value ())) when nobody is signed in; the names are the quoted strings after (value.
// Returns null when the answer is not a result (an error, a 409). (app-status)/(app-statistics) refresh only at the
// runtime's 5-minute sweep: never count seats with them.
function parseAppUsers(text) {
  if (!/\(value\b/.test(text || '') || /\(error\b|MML\d{4}/.test(text)) return null;
  const v = text.slice(text.indexOf('(value'));
  return [...v.matchAll(/"((?:[^"\\]|\\.)*)"/g)].map(m => m[1]);
}
// (app-data-snapshots), captured on CLI 0.9: (read (dry-run) (revisions 1 1) (value ((snapshot seed (created "2026-12-21T08:07:02Z")))))
function parseSnapshots(text) {
  if (!/\(value\b/.test(text || '')) return null;
  return [...text.matchAll(/\(snapshot\s+"?([^\s"()]+)"?/g)].map(m => m[1]);
}
// Python 3 by name: Git Bash maps python3 -> python3.exe for bash, but Node spawns what it is given, so try each name.
// On Windows a name can exist and still not be Python: the Microsoft Store stub (python3.exe / python.exe in
// WindowsApps) exits 9009 with "Python was not found"; cmd's "not recognized" is 9009 too; py without a Python 3 says
// "No suitable Python runtime". Those try the next name; any other exit is mcp-call.py's own answer.
const NOT_PYTHON = /Python was not found|is not recognized as an internal or external command|No suitable Python runtime|No installed Python|Requested Python version .* not installed/i;
function mcp(kind, forms, spawn = cp.spawnSync) {
  const names = process.env.PYTHON ? [[process.env.PYTHON]] : [['python3'], ['python'], ['py', '-3']];
  const tried = [];
  for (const [py, ...pre] of names) {
    const r = spawn(py, [...pre, path.join(__dirname, 'mcp-call.py'), kind, forms], { encoding: 'utf8', timeout: 120000 });
    const out = (r.stdout || '') + (r.stderr || '') + (r.error ? String(r.error.message) : '');
    if ((r.error && r.error.code === 'ENOENT') || (r.status !== 0 && (r.status === 9009 || NOT_PYTHON.test(out)))) {
      tried.push([py, ...pre].join(' ') + (r.error ? ' (not found)' : ` (exit ${r.status}: not Python 3)`)); continue;
    }
    return { ok: r.status === 0, out, code: r.status };
  }
  return { ok: false, noPython: true, out: 'no Python 3 for bin/mcp-call.py: tried ' + tried.join(', ') + '; set PYTHON to one', code: null };
}

// How long the running app has been up, from the log the CLI's start writes: <app>/.mendix-cache/cli/run/runtime.log, or
// $MXTK_RUNTIME_LOG. The CLI empties it at every start and restart; a reload (a page or flow change) leaves both the log
// and the trial clock running. bin/warm-app.sh's stamp cannot say this: it is written after a reload too. Log times are the
// runtime's local time, UTC in a container on any host: the newest line's time against the file's own mtime gives the
// difference, in quarter hours. {file, up (minutes), trial}, or null: no log, no start in it, or a runtime that shut down.
function appUptime(root = ROOT, now = Date.now()) {
  let apps = []; try { apps = fs.readdirSync(path.join(root, 'apps')).map(d => path.join(root, 'apps', d)); } catch (e) { /* one app */ }
  const files = process.env.MXTK_RUNTIME_LOG ? [process.env.MXTK_RUNTIME_LOG]
    : [path.join(root, 'app'), root, ...apps].map(d => path.join(d, '.mendix-cache', 'cli', 'run', 'runtime.log'));
  const found = [];
  for (const file of files) {
    try {
      const { size, mtimeMs } = fs.statSync(file), part = 4 << 20, fd = fs.openSync(file, 'r');   // the start is at the head, the newest line at the end
      const read = from => { const b = Buffer.alloc(Math.min(size, part)); fs.readSync(fd, b, 0, b.length, from); return b.toString('utf8'); };
      let head, tail; try { head = read(0); tail = size > part ? read(size - part) : head; } finally { fs.closeSync(fd); }
      const stamp = /^(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d)\.\d+ /gm, ms = m => new Date(m[1] + 'T' + m[2]).getTime();
      const start = [...head.matchAll(/^(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d)\.\d+ INFO - Core: Mendix Runtime successfully started/gm)].pop(), last = [...tail.matchAll(stamp)].pop();
      if (!start || !last || /INFO - Core: Mendix Runtime is now shut down/.test(tail)) continue;
      const zone = Math.round((mtimeMs - ms(last)) / 900000) * 900000;
      found.push({ file: path.relative(root, file).split(path.sep).join('/'), up: Math.max(0, Math.round((now - ms(start) - zone) / 60000)), trial: /started using a trial license/.test(head) });
    } catch (e) { /* no log here */ }
  }
  return found.sort((a, b) => b.up - a.up)[0] || null;
}
// The line to print before a run of estMs, or ''.
const LONG_MS = 3 * 60000, TRIAL_SAFE_MIN = 120;
function uptimeNote(u, estMs) {
  if (estMs < LONG_MS) return '';
  if (!u) return 'app uptime not checked: no running app in app/.mendix-cache/cli/run/runtime.log (set MXTK_RUNTIME_LOG for an app started another way)';
  const est = Math.ceil(estMs / 60000);
  if (!u.trial || u.up + est <= TRIAL_SAFE_MIN) return '';
  return `WARN the app has been up ${u.up} min (${u.file}) and this run takes about ${est} min: a trial runtime stops itself 2 to 4 hours after its start, and the journeys after that read as failures. ` +
    (est > TRIAL_SAFE_MIN ? 'No fresh start covers that: split the run by ids, or use more lanes.'
      : 'Start it afresh first (the data stays): (stop-app!) through bin/mcp-call.py apply, then bin/warm-app.sh up. A reload does not reset the clock.');
}

// The planned proofs in TEST-PLAN.md: [{id, modules, kind, run}]. A table counts when its header has a Module column (the
// rule of obligation-check.sh _ob_journeys_results_ran: Id column else the first, markdown around a cell ignored).
// Kind (default journey) and Run are optional columns; a `|` inside a Run cell is written `\|`.
function planRows(text) {
  const rows = [], bare = x => x.replace(/^[\s`*]+|[\s`*]+$/g, ''); let h = null;
  for (const ln of (text || '').split(/\r?\n/)) {
    if (!/^\s*\|/.test(ln)) { h = null; continue; }
    const c = ln.trim().replace(/^\|/, '').replace(/(?<!\\)\|$/, '').split(/(?<!\\)\|/).map(x => x.trim().replace(/\\\|/g, '|'));
    if (!h) { const l = c.map(x => bare(x).toLowerCase()), m = l.findIndex(x => x === 'module' || x === 'modules'); h = { m, id: Math.max(0, l.indexOf('id')), k: l.indexOf('kind'), r: l.indexOf('run'), n: l.indexOf('needs') }; continue; }
    if (h.m < 0 || c.every(x => /^:?-+:?$/.test(x))) continue;   // the separator is dashes in EVERY cell: a stub row's Module cell is `-`
    // Only with a Kind column is Run a command: an older plan's own "Run" column (a date, a result) is never executed.
    // Its cell loses its wrapping backticks and nothing else (`bash tests/lock-*` ends on a glob).
    const run = h.k >= 0 && h.r >= 0 ? (c[h.r] || '').replace(/^(`+)([\s\S]*)\1$/, '$2').trim() : '', id = bare(c[h.id] || '');
    if (id) rows.push({ id, modules: (c[h.m] || '').split(/[\s,;/]+/).map(x => x.replace(/[`*]/g, '')).filter(Boolean),
      kind: ((h.k >= 0 && bare(c[h.k] || '').replace(/^[-–—]$/, '')) || 'journey').toLowerCase(), run: /^[-–—]?$/.test(run) ? '' : run,
      ...(h.n >= 0 ? { needs: (c[h.n] || '').split(/[\s,;]+/).map(bare).filter(x => x && !/^[-–—]$/.test(x)) } : {}) });
  }
  return rows;
}

// The plan's own settings for a run: `Smoke set: T-01, T-02` and `Seed counts: orders 10, users 5+`, each on a line of its own.
function planLine(text, label) { const m = new RegExp('^[ \\t>*-]*' + label + '[ \\t*]*:[ \\t*]*(.+)$', 'im').exec(text || ''); return m ? m[1].replace(/[`*]/g, '').trim() : ''; }
const smokeSet = text => planLine(text, 'Smoke set').split(/[\s,;]+/).map(x => x.replace(/[.]$/, '')).filter(Boolean);
function seedCounts(text) {   // [{name, n, min}]; a part that is no "<name> <number>" comes back in bad
  const out = [], bad = [];
  for (const p of planLine(text, 'Seed counts').split(/[,;]/).map(x => x.trim().replace(/[.]$/, '')).filter(Boolean)) { const m = /^(.+?)\s+(\d+)(\+?)$/.exec(p); if (m) out.push({ name: m[1], n: Number(m[2]), min: !!m[3] }); else bad.push(p); }
  return { out, bad };
}
function seedFaults(want, got) {
  return want.filter(w => { const n = Number((got || {})[w.name]); return !(w.min ? n >= w.n : n === w.n); })
    .map(w => `${w.name}: ${(got || {})[w.name] === undefined ? 'not measured by SEED' : got[w.name]}, the plan says ${w.n}${w.min ? ' or more' : ''}`);
}
const twice = rows => [...new Set(rows.map(r => r.id).filter((id, i, a) => a.indexOf(id) !== i))];
// One way out of every refusal: --why, which is printed and kept in tests/results-steps.jsonl. true = go on.
function overrule(o, what) {
  if (!o.why) { console.error('journeys-run: REFUSED: ' + what + '\n  nothing ran. --why "<reason>" runs it anyway and is written down.'); return false; }
  console.log(`journeys-run: overruled (--why ${o.why}): ${what}`);
  const L = o.plan ? null : harness(); if (L) L.record({ note: 'journeys-run overruled: ' + what.split('\n')[0], why: o.why });
  return true;
}
const dupText = d => `${d.join(', ')}: more than one row of the test plan has this id, so one of the two proofs never counts. Give each proof its own id (one test for two modules is one row: \`Packing, Approval\`)`;
// One run at a time per project and app address: two runs share sessions and data, and each turns the other red. A run that a
// planned Run command starts belongs to the run that called it.
function runLock(o, L) {
  if (process.env.MXTK_TEST_GUARD_PARENT || runLock.file) return true;
  let G; try { G = require(path.join(__dirname, 'test-guard.js')); } catch (e) { G = {}; }
  if (!G.takeLock) { console.log('journeys-run: no run lock: bin/test-guard.js is missing or older (the toolkit\'s bin/sync-project.sh installs it)'); return true; }
  const f = G.runLockFile ? G.runLockFile(ROOT, L.BASE || '') : path.join(os.tmpdir(), `mxtk-journeys-${require('crypto').createHash('sha1').update(ROOT + '|' + (L.BASE || '')).digest('hex').slice(0, 12)}.lock`);
  const holder = G.takeLock(process.pid, f);
  if (holder) return overrule(o, `another journeys run of this project is going on ${L.BASE || 'this app'} (pid ${holder > 0 ? holder : '?'}). Wait for it to end; if that process is no test run, delete ${f}`);
  runLock.file = f; process.on('exit', () => G.freeLock(process.pid, f));
  return true;
}

// docs/progress/TEST-PLAN.md, else a plan with test rows at one of the two paths used before 2026-12-23 (the rule of the
// toolkit's bin/lib/test-plan.sh, with planRows as the test for rows). '' = none.
let planAt;   // asked several times a run, said once
function planPath() { return planAt === undefined ? (planAt = findPlan()) : planAt; }
function findPlan() {
  const now = 'docs/progress/TEST-PLAN.md'; if (fs.existsSync(path.join(ROOT, now))) return path.join(ROOT, now);
  const old = ['architecture/test-plan.md', 'docs/test-plan.md'].find(p => fs.existsSync(path.join(ROOT, p)) && planRows(fs.readFileSync(path.join(ROOT, p), 'utf8')).length);
  if (!old) return '';
  console.log(`journeys-run: NOTE: the test plan is at the old path ${old}, still read; move it to ${now}`);
  return path.join(ROOT, old);
}

// --module: the module-close run (header).
async function moduleRun(o) {
  const planFile = planPath();
  if (!planFile) { console.error('journeys-run: no docs/progress/TEST-PLAN.md: --module runs what the plan names'); return 2; }
  const all = o.module.toLowerCase() === 'all';
  const owed = planRows(fs.readFileSync(planFile, 'utf8')).filter(r => all || r.modules.some(m => m.toLowerCase() === o.module.toLowerCase()));
  const rows = owed.filter((r, i, a) => a.findIndex(x => x.id === r.id) === i), dup = twice(owed);
  if (!rows.length) { console.error(`journeys-run: no TEST-PLAN.md row names ${all ? 'a module' : 'module ' + o.module} (a table with a Module column)`); return 2; }
  if (dup.length && !overrule(o, dupText(dup))) return 2;
  return runProofs(o, rows, all ? 'all' : o.module);
}

// Is this run needed (bin/test-guard.js)? Asked before the app is touched. null = refused, else a function that logs the
// verdicts. A project without that file, or a guard that breaks, runs as before.
function askGuard(o, names, module) {
  let G, g; try { G = require(path.join(__dirname, 'test-guard.js')); g = G.begin({ root: ROOT, runner: 'journey', names, full: !!module, module, row: o.row, why: o.why, files: [o.file] }); } catch (e) { return () => {}; }
  for (const line of g.lines) console.log(line);
  if (!g.ok) return null;
  const began = Date.now(); let logged = false;
  const log = seen => {   // seen: {id: PASS|FAIL}. A FAIL under an id outside this run belongs to nobody: then nothing counts as passed.
    if (logged) return; logged = true;
    const loose = Object.keys(seen).some(id => seen[id] === 'FAIL' && !names.includes(id));
    const res = Object.fromEntries(names.map(id => [id, loose && seen[id] === 'PASS' ? 'NONE' : seen[id]]));
    try { G.end(ROOT, g.run, res, (Date.now() - began) / 1000); } catch (e) { console.log('journeys-run: test-guard log not written: ' + e.message); }
  };
  process.on('exit', () => log({}));   // stopped or refused later: the time counts, nothing counts as passed
  return log;
}

// Before the tests of a module close: Studio Pro's auto layout for the flows the module added or gave other steps (bin/mendix-gate.sh
// layout --changed, header there). Here because every module ends on this run and its LOOK comes after it. It only prints; an older gate would take the
// word for a row and lay out the whole app, so it is not asked.
function layOut(module) {
  const gate = path.join(__dirname, 'mendix-gate.sh'); let src = ''; try { src = fs.readFileSync(gate, 'utf8'); } catch (e) { return; }
  if (!/^do_layout_changed\(\)/m.test(src)) return;
  const r = cp.spawnSync(process.env.MXTK_BASH || 'bash', [gate, 'layout', module, '--changed'], { cwd: ROOT, env: { ...process.env, MXTK_LAYOUT_FOR: String(process.pid) }, encoding: 'utf8', maxBuffer: 16 * 1024 * 1024 });
  const text = ((r.stdout || '') + (r.stderr || '')).trimEnd(); if (text) console.log(text);
}

// The step lines of this process's run so far, and the first red step behind a journey: its own FAIL, or the one it was skipped for.
function runLines(L, since) {
  let ls = []; try { ls = fs.readFileSync(path.join(ROOT, 'tests/results.jsonl'), 'utf8').split('\n'); } catch (e) { /* none yet */ }
  return ls.flatMap(l => { let r; try { r = JSON.parse(l); } catch (e) { return []; } return (L.RUN_ID ? r.run === L.RUN_ID : r.t >= since) ? [r] : []; });
}
function cascadeFrom(lines, id) {
  const r = lines.find(x => x.id === id && (x.status === 'FAIL' || x.status === 'SKIPPED')); return r ? (r.status === 'FAIL' ? id + '/' + r.step : r.cascade) : '';
}

const crashes = {};   // id -> the first line of what its journey threw (runOne)
const isCrash = x => x.scenario === 'harness' && x.step === 'crash';   // the line runOne writes; obligation-check.sh knows it by the same two fields

// Runs planned rows, journeys first. module: the name its module_run line and headline carry; '' = a re-run of some ids.
async function runProofs(o, rows, module) {
  const T = loadJourneys(o, true); if (!T) return 2;
  const why = {};
  const js = rows.filter(r => !r.run && typeof T.T[r.id] === 'function'), cmds = rows.filter(r => r.run);
  for (const r of rows) if (!r.run && !js.includes(r)) why[r.id] = 'no journey of that id in ' + path.relative(ROOT, o.file) + ' and no command in its Run cell';
  const pf = planPath(); readNeeds(planRows(pf ? fs.readFileSync(pf, 'utf8') : ''), T.T);
  const walk = [...new Set([...js.map(r => r.id), ...cmds.flatMap(r => NEEDS[r.id] || [])])];   // main() adds what these need in turn
  if (o.plan) {
    let rc = 0; if (walk.length) rc = await main({ ...o, full: module === 'all', module: '', ids: walk });
    cmds.forEach(r => console.log(`then ${r.id} (${r.kind}): ${r.run}`));
    for (const id of Object.keys(why)) console.log(`NOT RUNNABLE ${id}: ${why[id]}`);
    return rc || (Object.keys(why).length ? 1 : 0);
  }
  const L = harness(); if (!L) { console.error('journeys-run: no tests/lib.js (bin/init-project.sh installs it)'); return 2; }
  if (!runLock(o, L)) return 2;
  if (module) layOut(module);   // before the guard and the tests read the model
  const logRun = askGuard(o, rows.map(r => r.id), module); if (!logRun) return 2;
  let couldNot = 0; const since = new Date().toISOString();
  if (walk.length) { const rc = await main({ ...o, full: module === 'all', module: '', ids: walk }); if (rc === 2) { couldNot = 1; [...js, ...cmds.filter(r => NEEDS[r.id])].forEach(r => { why[r.id] = 'the journeys could not run (above)'; }); } }
  for (const r of cmds) {   // after the journeys and their sign-out: a restart proof ends every session
    if (why[r.id]) continue;
    const lines = NEEDS[r.id] ? runLines(L, since) : [], up = (NEEDS[r.id] || []).map(id => cascadeFrom(lines, id)).find(Boolean);
    if (up) { L.record({ row: r.id, scenario: r.kind, step: 'not started', result: 'SKIPPED', cascade: up }); continue; }
    const t = Date.now();
    console.log(`journeys-run: ${r.id} (${r.kind}): ${r.run}`);
    const x = cp.spawnSync(process.env.MXTK_BASH || 'bash', ['-c', r.run], { cwd: ROOT, env: { ...process.env, MXTK_TEST_GUARD_PARENT: '1' }, encoding: 'utf8', timeout: Number(process.env.JOURNEY_TIMEOUT_MS || 900000), maxBuffer: 64 * 1024 * 1024 });
    const text = ((x.stdout || '') + (x.stderr || '')).trimEnd(); if (text) console.log(text.split('\n').slice(-20).join('\n'));
    const last = (text.split('\n').pop() || '').trim().slice(0, 200);
    if (!x.error && (x.status === 0 || x.status === 1)) L.record({ row: r.id, scenario: r.kind, step: r.run.slice(0, 200), result: x.status ? 'FAIL' : 'PASS', ...(x.status ? { defect: last } : {}) });
    else why[r.id] = (x.error ? String(x.error.message) : 'exit ' + x.status) + (last ? ': ' + last : '');
    L.record({ note: 'proof-time', id: r.id, kind: r.kind, ms: Date.now() - t });
  }
  // What ran is what left a step line in this process's run: a journey that recorded no step proved nothing,
  // and one whose only line is the runner's own crash line neither (field: 19 of 19 crashed on missing seed data, "19 of 19 ran").
  const file = path.join(ROOT, 'tests/results.jsonl'), seen = {}, skip = {}, tested = {};
  for (const x of runLines(L, since)) if (x.status === 'SKIPPED') skip[x.id] = x.cascade; else if (/^(PASS|FAIL)$/.test(x.status)) { seen[x.id] = seen[x.id] === 'FAIL' ? 'FAIL' : x.status; if (!isCrash(x)) tested[x.id] = 1; }
  // The journeys never started: this was no full run, so the guard must allow it again. A crash stays a FAIL for the guard: as
  // "no result" an older PASS on the same code would refuse the very re-run that the crashed id now owes.
  logRun(couldNot ? {} : seen);
  const ran = rows.filter(r => tested[r.id]), notRun = rows.filter(r => !tested[r.id]), red = ran.filter(r => seen[r.id] === 'FAIL');
  const kinds = [...new Set(rows.map(r => r.kind))].map(k => `${k} ${ran.filter(r => r.kind === k).length} of ${rows.filter(r => r.kind === k).length}`);
  console.log(`${module ? 'module-close ' + module : 're-run'}: ${ran.length} of ${rows.length} planned proofs ran (${kinds.join(', ')}); ${ran.length - red.length} PASS, ${red.length} FAIL`);
  for (const r of notRun) console.log(`  NOT RUN: ${r.id} (${r.kind}): ${why[r.id] || (r.id in crashes ? 'crashed before its first step: ' + crashes[r.id] : r.id in skip ? 'SKIPPED (cascade of ' + skip[r.id] + ')' : 'it recorded no PASS or FAIL step')}`);
  if (red.length) {   // the skipped ones go with the red they waited for, the crashed ones are owed too
    const again = [...red, ...notRun.filter(r => r.id in skip || r.id in crashes)].map(r => r.id);
    console.log(`  red: ${red.map(r => r.id).join(', ')}: fix, then run only ${smokeOf().length ? 'these with the smoke set: node bin/journeys-run.js --smoke' : 'these ids: node bin/journeys-run.js'} ${again.join(' ')} (a fix in shared code: also what its kind owes, skills/testing-shape.md §3)`);
  }
  if (module && !couldNot) fs.appendFileSync(file, JSON.stringify({ t: new Date().toISOString(), run: L.RUN_ID, module_run: module, planned: rows.length, ran: ran.length, not_run: notRun.map(r => r.id) }) + '\n');
  if (module && !couldNot) { try { require(path.join(__dirname, 'test-report.js')).auto(ROOT); } catch (e) { console.log('journeys-run: no test report written: ' + String(e.message).split('\n')[0]); } }   // a page for people; never changes the exit code
  return couldNot ? 2 : (red.length || notRun.length ? 1 : 0);
}

const smokeOf = () => { const f = planPath(); return f ? smokeSet(fs.readFileSync(f, 'utf8')) : []; };
const harness = () => { for (const f of [path.join(ROOT, 'tests/lib.js'), path.join(__dirname, 'journeys-lib.js')]) if (fs.existsSync(f)) return require(f); return null; };
// The journeys file's {T, TAGS}, or null after saying why not. optional: a missing file is no journeys (--module).
function loadJourneys(o, optional) {
  if (optional && !fs.existsSync(o.file)) return { T: {}, TAGS: {} };
  if (!fs.existsSync(o.file)) { console.error('journeys-run: no ' + path.relative(ROOT, o.file)); return null; }
  const src = fs.readFileSync(o.file, 'utf8');
  // Requiring a file whose main runs unguarded would start a second, sequential run: refuse before require().
  if (!/module\.exports\s*=\s*\{[^}]*\bT\b|exports\.T\s*=/.test(src) || !/require\.main\s*===?\s*module/.test(src)) {
    console.error('journeys-run: ' + path.relative(ROOT, o.file) + ' must export its journeys (module.exports = { T, TAGS }) and guard its own main with `if (require.main === module)`; see skills/parallel-journeys.md');
    return null;
  }
  const J = require(o.file); return { T: J.T || {}, TAGS: J.TAGS || {}, SEED: J.SEED };
}

async function main(given) {
  let o = given; if (!o) { try { o = parseArgs(process.argv.slice(2)); } catch (e) { console.error('journeys-run: ' + e.message); return 2; } }
  if (o.module) return moduleRun(o);
  const J = loadJourneys(o, !given && o.ids.length > 0); if (!J) return 2;
  const { T, TAGS, SEED } = J;
  const pf = given ? '' : planPath(), planText = pf ? fs.readFileSync(pf, 'utf8') : '';
  if (o.smoke) {
    const s = smokeSet(planText);
    if (!s.length) { console.error('journeys-run: --smoke needs a line `Smoke set: T-01, T-12` in docs/progress/TEST-PLAN.md: the few journeys (about 3 minutes) that show the app still starts, signs in and does its main thing'); return 2; }
    console.log(`journeys-run: smoke set ${s.join(', ')}` + (o.ids.length ? `, with ${o.ids.join(', ')}` : ''));
    o = { ...o, ids: [...new Set([...s, ...o.ids])] };
  } else if (!given && !o.ids.length && Object.keys(T).length > 5) console.log('journeys-run: NOTE: this is every journey of the file. After a fix, run what was red or touched: --smoke <ids>; the full run is once per module close (--module <M>) and once for the release (--module all)');
  let ids = o.ids.length ? o.ids : Object.keys(T);
  const dup = twice(planRows(planText)).filter(id => ids.includes(id));
  if (dup.length && !overrule(o, dupText(dup))) return 2;
  const missing = ids.filter(id => typeof T[id] !== 'function');
  if (missing.length && !given) {   // a planned proof with a Run command, re-run by its id after a red module close
    const rows = planRows(planText);
    if (missing.every(id => rows.some(r => r.id === id && r.run))) return runProofs(o, ids.map(id => rows.find(r => r.id === id && r.run) || { id, modules: [], kind: 'journey', run: '' }), '');
  }
  if (missing.length) { console.error('journeys-run: no journey ' + missing.join(', ')); return 2; }
  for (const [id, t] of Object.entries(TAGS)) {
    const extra = Object.keys(t || {}).filter(k => !['touches', 'lane', 'serial', 'after'].includes(k));
    if (extra.length) console.log(`journeys-run: TAGS['${id}'] has unknown key(s) ${extra.join(', ')} (touches, lane, serial, after)`);
  }
  if (!given) readNeeds(planRows(planText), T);
  const ord = inOrder(ids, TAGS, id => typeof T[id] === 'function'), asked = ids;
  if (ord.error) { console.error('journeys-run: ' + ord.error); return 2; }
  ids = ord.ids; const added = ids.filter(id => !asked.includes(id));
  if (added.length) console.log(`journeys-run: added ${added.join(', ')}: what was asked for needs the data it leaves (Needs in the plan, or TAGS after)`);
  const timesFile = path.join(ROOT, 'tests/journey-times.json');
  let times = {}; try { times = JSON.parse(fs.readFileSync(timesFile, 'utf8')); } catch (e) { /* first run */ }
  let budget = o.budget;
  if (!(budget >= 1)) { console.error('journeys-run: --budget must be >= 1'); return 2; }
  if (budget > CAP - 1) console.log(`journeys-run: WARN budget ${budget} leaves no spare seat under the licence cap ${CAP} (a human, a LOOK or a judge on this runtime is refused)`);
  const L = harness();
  const tabs = !!(L && L.inLane && L.sessions && L.sessions.mode === 'tabs');
  const probe = plan(ids, TAGS, times, ids.length);
  let n, one = '';   // one: why nothing runs side by side, for the line below
  if (o.lanes === 'auto') { const a = autoLanes(budget, probe.lanes.length); n = a.n; if (n < 2 && probe.lanes.length > 1) one = `--lanes auto gave 1 (${a.why})`; console.log(`journeys-run: --lanes auto = ${n} (${a.why})`); }
  else { n = Math.max(1, parseInt(o.lanes, 10) || 1); if (n < 2) one = '--lanes 1 was given: <say why>'; else if (budget < 2) one = `the session budget is ${budget}`; if (n > budget) { console.log(`journeys-run: --lanes ${n} capped at the session budget ${budget}`); n = budget; } }
  if (n > 1 && !tabs) {
    console.log(L && L.inLane ? 'journeys-run: JOURNEY_TABS=0 (one context per sign-in): lanes would multiply sessions past the cap; running 1 lane'
      : 'journeys-run: tests/lib.js predates tab mode and lanes (compare: diff -u <toolkit>/project-bin/journeys-lib.js tests/lib.js); running 1 lane');
    one = L && L.inLane ? 'JOURNEY_TABS=0, one context per sign-in' : 'tests/lib.js predates tab mode and lanes'; n = 1;
  }
  const p = plan(ids, TAGS, times, n);
  const s = ms => Math.round(ms / 1000) + ' s';
  p.lanes.forEach((l, i) => console.log(`lane ${i + 1}: ${l.ids.join(', ')} (est ${s(l.ms)})`));
  p.tail.forEach((l, i) => console.log(`tail ${i + 1} (after every lane): ${l.ids.join(', ')} (est ${s(l.ms)})`));
  if (p.untagged.length) console.log(`untagged (in the tail until tagged): ${p.untagged.join(', ')}`);
  if (ids.length > 1 && p.lanes.length < 2 && p.tail.length < 2) {   // a slow run must say so, not look like the normal one
    if (!one) one = p.untagged.length === ids.length ? 'no journey has a TAGS entry' : 'the tags leave nothing to run side by side (shared keys or serial)';
    console.log(`journeys-run: ONE LANE, no two journeys run side by side: ${one}` + (o.full ? `\n  for docs/progress/STAGE6-CLOSE.md: one lane: ${one}` : ''));
  }
  const est = Math.max(0, ...p.lanes.map(l => l.ms)) + p.tailMs;
  console.log(`estimate: ${s(est)}`);
  const note = uptimeNote(est < LONG_MS ? null : appUptime(), est); if (note) console.log('journeys-run: ' + note);
  if (o.plan) return 0;
  if (!L) { console.error('journeys-run: no tests/lib.js (bin/init-project.sh installs it)'); return 2; }
  if (!given && !runLock(o, L)) return 2;
  const logRun = given ? () => {} : askGuard(o, asked, ''); if (!logRun) return 2;   // given: runProofs asked for the whole run

  // Scripts of the project's own that sign in and can leave without signing out: named here, because this runner is what every project runs.
  const scan = path.join(__dirname, 'harness-scan.sh');
  if (fs.existsSync(scan)) for (const l of String(cp.spawnSync(process.env.MXTK_BASH || 'bash', [scan], { cwd: ROOT, encoding: 'utf8', timeout: 20000 }).stdout || '').split('\n')) {
    const [kind, file, why] = l.split('\t'); if (why && kind !== 'own-sign-out') console.log(`journeys-run: WARN ${file}: ${why}`);
  }

  // Seats held before the run, and the seed snapshot. Other MCP clients may stay connected (CLI 0.9); nothing else may restart the app or reset its data now.
  const u = mcp('read', '(app-users)'); const held = u.ok ? parseAppUsers(u.out) : null;
  if (held === null) console.log(u.noPython
    ? `journeys-run: SKIPPED the seat check before the run (${u.out}): sessions other clients hold are not counted; budget stays ${budget}`
    : 'journeys-run: seat check skipped: (app-users) through bin/mcp-call.py did not answer (' + (u.out.trim().split('\n').pop() || 'exit ' + u.code).slice(0, 160) + ')');
  else if (held.length) {
    console.log(`journeys-run: WARN ${held.length} user(s) already signed in before the run (${held.join(', ')}): each holds at least one of the ${CAP} seats. ` +
      'A leaked session (a killed run, a closed browser) frees after SessionTimeout: ~66 s with run-settings.scm\'s dev values, 10-15 min without.');
    budget = Math.min(budget, CAP - 1 - held.length);
    if (budget < 1) { console.error(`journeys-run: REFUSED: no seat left under the cap ${CAP} with one spare; wait for the leaks to expire or sign them out`); return 2; }
    console.log(`journeys-run: session budget lowered to ${budget}`);
  } else console.log('journeys-run: (app-users): no user signed in before the run');
  process.env.SESSION_BUDGET = String(budget); if (L.sessions) L.sessions.budget = budget;
  let restored = false;
  if (o.restore) {
    const sn = mcp('read', '(app-data-snapshots)'); const names = sn.ok ? parseSnapshots(sn.out) : null;
    if (names && names.includes(o.restore)) {
      const t = Date.now(); const r = mcp('apply', `(restore-app-data! "${o.restore}")`);
      if (!r.ok) { console.error('journeys-run: restore of snapshot ' + o.restore + ' failed: ' + r.out.trim().slice(0, 300)); return 2; }
      restored = true; console.log(`journeys-run: restored data snapshot "${o.restore}" (${s(Date.now() - t)})`);
    } else if (sn.noPython) console.log(`journeys-run: SKIPPED the restore of snapshot "${o.restore}" (${sn.out}): running on the data as it is`);
    else console.log(`journeys-run: no data snapshot "${o.restore}"${names === null ? ' (could not list them)' : ''}: running on the data as it is (skills/parallel-journeys.md "Seed snapshot")`);
  }

  const JT = Number(process.env.JOURNEY_TIMEOUT_MS || 900000);
  let aborted = false;   // Ctrl-C / SIGTERM: tests/lib.js signs out and exits; start nothing new meanwhile
  const runOne = async id => {
    if (aborted) return;
    const up = afterOf(TAGS, id).map(x => cascadeFrom(runLines(L, since), x)).find(Boolean);
    if (up) { console.log(`journeys-run: ${id} not started: SKIPPED (cascade of ${up})`); L.record({ row: id, scenario: 'chain', step: 'not started', result: 'SKIPPED', cascade: up }); return; }
    const t = Date.now(); let timer;
    const guard = new Promise((_, rej) => { if (JT > 0) timer = setTimeout(() => rej(new Error(`timeout: journey ran over ${JT} ms (JOURNEY_TIMEOUT_MS)`)), JT); });
    let crashed = false;
    await Promise.race([T[id](), guard]).catch(e => { crashed = true; crashes[id] = String(e && e.message || e).split('\n')[0].slice(0, 200); L.record({ row: id, scenario: 'harness', step: 'crash', result: 'FAIL', defect: String(e && e.message || e).slice(0, 300) }); });
    clearTimeout(timer); const ms = Date.now() - t;
    if (!crashed && !aborted) times[id] = ms;   // a crashed or interrupted journey's time would skew the next plan (field: lane est 79 s, ran 345 s)
    L.record({ note: 'journey-time', id, ms, lane: (L.lane ? L.lane().name : ''), kept: !crashed && !aborted });
  };
  const t0 = Date.now(); L.record({ note: 'journeys-run', lanes: p.lanes.map(l => l.ids.join(',')), tail: p.tail.map(l => l.ids.join(',')), budget, mode: L.sessions && L.sessions.mode });
  const inLane = L.inLane || ((l, fn) => fn());   // an older tests/lib.js: 1 lane, no lane-aware helpers
  const since = new Date(t0).toISOString();
  await L.start();   // after it: tests/lib.js's own SIGINT/SIGTERM handlers sign out and exit
  for (const sig of ['SIGINT', 'SIGTERM']) process.on(sig, () => { aborted = true; });
  const want = seedCounts(given ? (f => f ? fs.readFileSync(f, 'utf8') : '')(planPath()) : planText);
  if (want.bad.length) console.log(`journeys-run: WARN \`Seed counts:\` in the plan has a part that is no "<name> <number>": ${want.bad.join('; ')}`);
  if (want.out.length) {
    let bad; const n = want.out.length;
    if (typeof SEED !== 'function') console.log(`journeys-run: WARN the plan declares ${n} seed count(s) and ${path.relative(ROOT, o.file)} exports no SEED function: the data is not checked`);
    else {
      try { bad = seedFaults(want.out, await SEED()); } catch (e) { bad = ['SEED could not count: ' + String(e && e.message || e).split('\n')[0]]; }
      if (!bad.length) console.log(`journeys-run: seed data as planned: ${n} of ${n} count(s)`);
      else if (!o.restore) console.log(`journeys-run: WARN seed data (--no-restore): ${bad.join('; ')}`);
      else if (!overrule(o, `the test data is not the planned seed: ${bad.join('; ')}. A red on this data says nothing about the app. ` +
        (restored ? `The snapshot "${o.restore}" itself is not the seed: load the demo data on an empty database and save it again, or correct the plan` : 'Start on empty data so the seed loads, save the snapshot (skills/parallel-journeys.md "Seed snapshot"), or correct the plan'))) { await L.stop(); return 2; }
    }
  }
  try {
    await Promise.all(p.lanes.map((l, i) => inLane({ name: 'L' + (i + 1), idx: i }, async () => { for (const id of l.ids) await runOne(id); })));
    await Promise.all(p.tail.map((l, i) => inLane({ name: 'T' + (i + 1), idx: i }, async () => { for (const id of l.ids) await runOne(id); })));
  } finally {
    await L.stop();
    try { fs.writeFileSync(timesFile, JSON.stringify(times, null, 2) + '\n'); } catch (e) { /* read-only tree */ }
  }
  const wall = Date.now() - t0;
  let pass = 0, fail = 0, skipped = 0; const seen = {};
  for (const r of runLines(L, since)) {
    if (r.status === 'PASS') pass++; else if (r.status === 'FAIL') fail++; else { if (r.status === 'SKIPPED') skipped++; continue; }
    seen[r.id] = seen[r.id] === 'FAIL' ? 'FAIL' : r.status;
  }
  logRun(seen);
  if (held !== null) {   // every session this run opened was signed out; anything listed now is someone else's, or a leak
    const a = mcp('read', '(app-users)'); const after = parseAppUsers(a.out);
    console.log('journeys-run: (app-users) after the run: ' + (after === null ? (a.noPython ? 'SKIPPED (' + a.out + ')' : 'no answer') : after.length ? after.join(', ') + ' (still signed in: another client, or a sign-out the runtime has not applied yet; it frees after SessionTimeout)' : 'nobody signed in'));
  }
  const peak = L.sessions ? L.sessions.peak : '?';
  L.record({ note: 'journeys-run done', wall_ms: wall, pass, fail, skipped, peak_sessions: peak, budget });
  console.log(`journeys-run: ${pass} PASS, ${fail} FAIL${skipped ? `, ${skipped} SKIPPED (cascade: fix the first red of each, then run it again)` : ''}, wall ${s(wall)}, ${p.lanes.length} lane(s) + ${p.tail.length} tail line(s), peak sessions ${peak} of budget ${budget}`);
  return fail ? 1 : (pass ? 0 : 1);
}

if (require.main === module) main().then(c => { process.exitCode = c; }, e => { console.error('journeys-run: ' + (e && e.stack || e)); process.exitCode = 2; });
module.exports = { plan, planRows, inOrder, smokeSet, seedCounts, seedFaults, autoLanes, appUptime, uptimeNote, parseAppUsers, parseSnapshots, parseArgs, mcp };
