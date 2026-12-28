#!/usr/bin/env node
// test-report.js — reports/test-report.html: what was planned to be tested, what ran and what it found. Installed as
// bin/test-report.js.
//
//   node bin/test-report.js [--out <file>] [--force]
//
// Reads only what the test run wrote, and nothing kept by hand:
//   the test plan (docs/progress/TEST-PLAN.md, or its older path)     what is owed. Written per skills/testing-shape.md.
//   tests/results.jsonl                                               one line per step. Written by tests/lib.js on every run.
//   docs/integrity/results.jsonl                                      the data checks, for a plan row of Kind integrity
//   tests/results-steps*.jsonl, when still there                      why a step failed, and its screenshot
// Mandatory producer and caller: `node bin/journeys-run.js --module <M>` (the module-close run) writes the results and calls
// this at its end. bin/gate-check.sh <root> 6 asks for the page.
//
// Verdict per planned test, of its newest run (the rule of bin/gate-check.sh stage6_proof_check):
//   failed       a step failed
//   did not run  no result, only skipped steps, only the runner's crash line, or steps skipped behind another test's failure
//   passed       every step passed
// Which rows count is the gate's rule (plan_kinds in bin/gate-check.sh; tests/wave2/test-plan-readers.sh compares them): every row of a table with a Module
// column, and a T- or invariant id of a table with an Id column only. A row marked "N/A <reason>" is not counted; how many is said.
// The page leads with what did NOT run, and prints no pass rate: "95% passed" over the tests that ran hides the ones that
// did not (field: a full run read green while its restart, row-lock and health tests lived in files nobody started).
//
// It never writes a page when no planned test has a result: an empty page would answer the gate's question for nothing.
// A page it did not write itself is left alone (--force replaces it). Exit: 0 written · 2 nothing written, with the reason.
'use strict';
const fs = require('fs'), path = require('path');
const MARK = 'ham test-report.js';
const read = f => { try { return fs.readFileSync(f, 'utf8'); } catch (e) { return ''; } };
const lines = f => read(f).split(/\r?\n/).flatMap(l => { try { const r = JSON.parse(l); return r && typeof r === 'object' ? [r] : []; } catch (e) { return []; } });
const esc = s => String(s === undefined || s === null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const when = t => esc(String(t || '').slice(0, 16).replace('T', ' '));   // from a results line, so escaped like the rest
const many = (n, one, more) => n + ' ' + (n === 1 ? one : more || one + 's');

// The plan's file: the same rule as bin/lib/test-plan.sh. An older path counts only with a table that has a Module or an Id column.
function planFile(root) {
  const at = p => path.join(root, p), now = at('docs/progress/TEST-PLAN.md');
  if (fs.existsSync(now)) return now;
  return ['architecture/test-plan.md', 'docs/test-plan.md'].map(at).find(f => tables(read(f)).length) || '';
}
// [{h: [header names], c: [cells]}] of every table with a Module or an Id column; a table without rows gives one with c: null.
function tables(text) {
  const out = []; let h = null;
  for (const ln of text.split(/\r?\n/)) {
    if (!/^\s*\|/.test(ln)) { h = null; continue; }
    const c = ln.trim().slice(1).replace(/(?<!\\)\|$/, '').split(/(?<!\\)\|/).map(x => x.trim().replace(/\\\|/g, '|'));
    if (!h) { h = c.map(x => bare(x).toLowerCase()); if (h.some(x => /^(id|modules?)$/.test(x))) out.push({ h, c: null }); continue; }
    if (h.some(x => /^(id|modules?)$/.test(x)) && !c.every(x => /^:?-+:?$/.test(x))) out.push({ h, c });
  }
  return out;
}
const bare = x => String(x || '').replace(/^[\s`*]+|[\s`*]+$/g, '');
// {rows, na: [ids], dup: [ids]}: what the plan owes
function owed(text, invariants) {
  const rows = new Map(), na = new Set(), dup = new Set();
  for (const { h, c } of tables(text)) {
    if (!c) continue;
    const at = n => h.indexOf(n), cell = n => (at(n) >= 0 ? bare(c[at(n)]) : ''), m = h.findIndex(x => /^modules?$/.test(x));
    const id = bare(c[Math.max(0, at('id'))]), q = h.findIndex(x => x.startsWith('requirement'));
    if (!id || !(m >= 0 || id.startsWith('T-') || invariants.has(id))) continue;
    if ([bare(c[1]), cell('kind'), cell('status'), cell('result'), cell('run')].some(x => /^N\/A\b\W*\w.{4,}/i.test(x))) { na.add(id); continue; }
    const r = { id, inModule: m >= 0, modules: m < 0 ? [] : (c[m] || '').split(/[\s,;/]+/).map(bare).filter(Boolean), req: q >= 0 ? c[q] || '' : '',
      kind: (cell('kind').replace(/^[-\u2013\u2014]+|[-\u2013\u2014]+$/g, '') || (m >= 0 ? 'journey' : 'other')).toLowerCase() };
    const old = rows.get(id);
    if (!old) rows.set(id, r);
    else if (old.inModule && r.inModule) dup.add(id);
    else { if (!old.modules.length) old.modules = r.modules; old.req = old.req || r.req; old.inModule = old.inModule || r.inModule; }
  }
  return { rows: [...rows.values()], na: [...na], dup: [...dup] };
}

// {rows: [{id, kind, modules, req, verdict, why, steps, at}], na: [ids], outside: [ids], runs, first, last, dup}
function collect(root, plan) {
  const dir = [path.join(root, 'tests'), path.join(root, 'app', 'tests')].find(d => fs.existsSync(path.join(d, 'results.jsonl'))) || path.join(root, 'tests');
  const byId = new Map(), put = (id, r) => { if (!byId.has(id)) byId.set(id, []); byId.get(id).push(r); };
  for (const r of lines(path.join(dir, 'results.jsonl'))) {   // an older line says row, time, result: the gate reads those too
    const id = r.id !== undefined ? r.id : r.row, t = r.t || r.time, status = String(r.status || r.result || '').toUpperCase();
    if (id !== undefined && status && t) put(String(id), { ...r, id: String(id), t: String(t), status });
  }
  const checks = new Map();   // the data checks: the last result of each case counts, the file is append-only
  for (const r of lines(path.join(root, 'docs', 'integrity', 'results.jsonl'))) if ('pass' in r) checks.set(['action', 'invariant', 'case', 'who', 'name'].map(k => r[k]).join('|'), r);
  const { rows, na, dup } = owed(plan, new Set([...checks.values()].map(r => String(r.invariant))));
  const why = new Map();      // the same step in results-steps*.jsonl carries the defect and the screenshot
  let names = []; try { names = fs.readdirSync(dir).filter(n => /^results-steps.*\.jsonl$/.test(n)); } catch (e) { /* no tests folder */ }
  for (const n of names) for (const r of lines(path.join(dir, n))) if (r.row !== undefined) why.set([r.t, r.row, r.step].join('|'), r);
  const runs = new Set(); let first = '', last = '';
  for (const p of rows) {
    let mine = byId.get(p.id) || [];
    if (!mine.length) for (const r of checks.values()) if (r.invariant === p.id || (p.kind === 'integrity' && ![...checks.values()].some(x => x.invariant === p.id)))
      mine.push({ t: r.t, run: 'integrity', status: r.pass === true ? 'PASS' : 'FAIL', scenario: r.action, step: [r.invariant, r.case, r.who, r.name].filter(Boolean).join(', ') });
    const groups = {}; for (const r of mine) (groups[r.run] = groups[r.run] || []).push(r);
    const newest = g => g.reduce((m, r) => (r.t > m ? r.t : m), '');
    const run = Object.keys(groups).sort((a, b) => (newest(groups[a]) < newest(groups[b]) ? -1 : 1)).pop();
    // A test started by its Run command writes its own steps under a run of its own, inside the run that started it.
    p.steps = !run ? [] : mine.filter(r => String(r.run) === run || (r.run > run && r.t <= newest(groups[run]))).sort((a, b) => (a.t < b.t ? -1 : 1));
    p.at = run ? newest(groups[run]) : '';
    for (const s of p.steps) Object.assign(s, { info: why.get([s.t, p.id, s.step].join('|')) || {} });
    const has = v => p.steps.some(s => s.status === v), crash = s => s.scenario === 'harness' && s.step === 'crash';
    const real = p.steps.filter(s => /^(PASS|FAIL)$/.test(s.status) && !crash(s)), behind = p.steps.find(s => s.status === 'SKIPPED');
    if (!real.length) { p.verdict = 'none'; p.why = behind ? 'skipped: waits for ' + (behind.cascade || 'another test') : p.steps.length ? 'crashed before its first step' + (p.steps[0].info.defect ? ': ' + p.steps[0].info.defect : '') : 'no result recorded'; }
    else if (has('FAIL')) p.verdict = 'fail';
    else if (behind) { p.verdict = 'none'; p.why = 'only partly: ' + many(p.steps.filter(s => s.status === 'SKIPPED').length, 'step') + ' skipped, waits for ' + (behind.cascade || 'another test'); }
    else p.verdict = 'pass';
    if (p.at) { runs.add(run); if (!first || p.at < first) first = p.at; if (p.at > last) last = p.at; }
  }
  return { rows, runs: runs.size, first, last, dup, na,
    outside: [...byId.keys()].filter(id => !na.includes(id) && !rows.some(r => r.id === id)) };
}

// The app's name is its .mpr's, in the project folder or in app/ (both layouts); else the folder's.
function appName(root) {
  for (const d of ['app', '.']) { let f; try { f = fs.readdirSync(path.join(root, d)).find(x => x.endsWith('.mpr')); } catch (e) { continue; } if (f) return f.slice(0, -4); }
  return path.basename(root);
}
const headline = n => `${n.all} planned: ${n.none} did not run, ${n.fail} failed, ${n.pass} passed` + (n.runs > 1 ? `, from ${n.runs} separate runs` : '') + (n.na ? `; ${n.na} more marked N/A` : '');
const count = d => { const n = { all: d.rows.length, none: 0, fail: 0, pass: 0, na: d.na.length, runs: d.runs }; for (const r of d.rows) n[r.verdict]++; return n; };

function page(root, d, out) {
  const n = count(d), word = { none: 'Did not run', fail: 'Failed', pass: 'Passed' }, sign = { none: '\u2300', fail: '\u2715', pass: '\u2713' };
  const title = appName(root), badge = v => `<span class="v ${v}">${sign[v]} ${word[v]}</span>`;
  const shot = f => {   // referenced, not copied in; only a file of this project
    const abs = path.resolve(root, String(f || '')), rel = path.relative(root, abs);
    if (!f || rel.startsWith('..') || path.isAbsolute(rel)) return '';
    if (!fs.existsSync(abs)) return '<p class="soft">The screenshot is no longer there.</p>';
    const u = path.relative(path.dirname(out), abs).split(path.sep).map(encodeURIComponent).join('/').replace(/%2E%2E/g, '..');
    return `<a href="${esc(u)}"><img loading="lazy" src="${esc(u)}" alt="The page when this step failed"></a>`;
  };
  const stepLi = s => `<li class="${s.status === 'PASS' ? '' : 'bad'}"><b>${s.status === 'PASS' ? 'Passed' : s.status === 'FAIL' ? 'Failed' : 'Skipped'}</b> ${esc([s.scenario, s.step].filter(Boolean).join(': '))}`
    + (s.status === 'SKIPPED' ? ` <span class="soft">(waits for ${esc(s.cascade || 'an earlier step')})</span>` : '')
    + (s.status === 'FAIL' ? `<p class="defect">${s.info.defect ? esc(s.info.defect) : 'The reason was not kept with the results.'}</p>${shot(s.info.evidence)}` : '') + '</li>';
  const row = r => `<section class="t ${r.verdict}"><h3>${esc(r.id)} ${badge(r.verdict)}</h3><p>${esc(r.req || '')}</p><p class="soft">${esc(r.kind)}${r.modules.length ? ', ' + esc(r.modules.join(', ')) : ''}${r.at ? ', last run ' + when(r.at) + ' UTC' : ''}${r.why ? '. ' + esc(r.why[0].toUpperCase() + r.why.slice(1)) + '.' : ''}</p>`
    + (r.steps.length ? `<details${r.verdict === 'fail' ? ' open' : ''}><summary>${many(r.steps.length, 'step')}</summary><ol>${r.steps.map(stepLi).join('')}</ol></details>` : '') + '</section>';
  const part = (v, head, none) => { const l = d.rows.filter(r => r.verdict === v); return `<h2>${head} (${l.length})</h2>` + (l.length ? l.map(row).join('') : `<p class="soft">${none}</p>`); };
  const kinds = [...new Set(d.rows.map(r => r.kind))].map(k => { const l = d.rows.filter(r => r.kind === k), c = v => l.filter(r => r.verdict === v).length; return `<tr><td>${esc(k)}</td><td>${l.length}</td><td>${c('none')}</td><td>${c('fail')}</td><td>${c('pass')}</td></tr>`; }).join('');
  const notes = [];
  if (n.na) notes.push(`${many(n.na, 'planned test')} marked N/A in the plan, with a reason, and not counted here: ${esc(d.na.join(', '))}.`);
  if (d.runs > 1) notes.push(`These results come from ${d.runs} separate runs, between ${when(d.first)} and ${when(d.last)} UTC. No single run showed them all together.`);
  if (d.dup.length) notes.push(`The plan gives one id to more than one test: ${esc(d.dup.join(', '))}. Only one of each is counted here.`);
  if (d.outside.length) notes.push(`Results without a row in the plan, not counted here: ${esc(d.outside.join(', '))}.`);
  return `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><meta name="generator" content="${MARK}">
<title>Test report: ${esc(title)}</title><style>
:root{--bg:#f8fafc;--surface:#fff;--ink:#1e293b;--soft:#526072;--line:#e2e8f0;--pass:#166534;--fail:#991b1b;--mono:ui-monospace,Menlo,monospace}
*{box-sizing:border-box}body{font:16px/1.55 -apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;background:var(--bg);color:var(--ink);margin:0;padding:32px 16px 64px}
main{max-width:920px;margin:auto}h1{font-size:26px;margin:0 0 16px}h2{font-size:19px;margin:36px 0 10px}h3{font-size:16px;margin:0}p{margin:6px 0}.soft{color:var(--soft);font-size:14px}
.lead{border:2px solid var(--line);border-radius:10px;background:var(--surface);padding:16px 18px;font-size:19px;font-weight:600}
.lead.hole{border:2px dashed #475569;background:repeating-linear-gradient(45deg,#fff,#fff 10px,#eef2f6 10px,#eef2f6 20px)}
.t{background:var(--surface);border:1px solid var(--line);border-left-width:5px;border-radius:8px;padding:12px 14px;margin:8px 0}.t.fail{border-left-color:var(--fail)}.t.none{border:1px dashed #475569;border-left-width:5px}
.v{font-size:13px;font-weight:600;margin-left:6px;white-space:nowrap}.v.pass{color:var(--pass)}.v.fail{color:var(--fail)}.v.none{color:#334155;border:1px dashed #475569;padding:1px 6px;border-radius:5px}
table{border-collapse:collapse;width:100%;background:var(--surface)}th,td{text-align:left;padding:7px 10px;border-bottom:1px solid var(--line)}li{margin:5px 0;overflow-wrap:anywhere}li b{font-weight:500}.bad b{color:var(--fail);font-weight:700}
.defect{font:13px/1.5 var(--mono)}img{max-width:100%;border:1px solid var(--line);border-radius:6px;margin-top:6px}</style></head><body><main>
<h1>Test report: ${esc(title)}</h1>
<p class="lead${n.none ? ' hole' : ''}">${n.none ? `${n.none} of ${n.all} planned tests did not run.` : `All ${n.all} planned tests ran.`} ${n.fail} failed, ${n.pass} passed${n.runs > 1 ? `, put together from ${n.runs} separate runs` : ''}.</p>
${n.none ? '<p>Nothing on this page says anything about the tests that did not run.</p>' : ''}${notes.map(x => `<p class="soft">${x}</p>`).join('')}
${part('none', 'Did not run', 'Every planned test has a result.')}
${part('fail', 'Failed', 'No planned test failed in its newest run.')}
<h2>By kind</h2><table><tr><th>Kind</th><th>Planned</th><th>Did not run</th><th>Failed</th><th>Passed</th></tr>${kinds}</table>
${part('pass', 'Passed', 'No planned test passed.')}
<p class="soft">Made from the test plan and the recorded test results by bin/test-report.js. Each test shows its newest run.</p>
</main></body></html>
`;
}

// {ok, line}: the one way out, so that the caller prints and decides.
function write(root, o = {}) {
  const pf = planFile(root), d = pf ? collect(root, read(pf)) : { rows: [] };
  if (!d.rows.length) return { ok: false, line: 'nothing written: no test plan with test rows (docs/progress/TEST-PLAN.md, a table with an Id and a Module column; rows marked N/A do not count)' };
  if (!d.rows.some(r => r.at)) return { ok: false, line: `nothing written: none of the ${d.rows.length} planned tests has a result in tests/results.jsonl. Run them: node bin/journeys-run.js --module all` };
  const old = ['reports/test-report.html', 'test-report.html'].map(f => path.join(root, f)).find(f => fs.existsSync(f));
  const out = o.out ? path.resolve(o.out) : old || path.join(root, 'reports', 'test-report.html');
  if (!o.force && fs.existsSync(out) && !read(out).includes(`content="${MARK}"`))
    return { ok: false, line: `nothing written: ${path.relative(root, out)} was not made by this script. --force replaces it, --out <file> writes beside it` };
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, page(root, d, out));
  return { ok: true, line: `${path.relative(root, out)}: ${headline(count(d))}` };
}
const auto = root => console.log('test-report: ' + write(root).line);   // bin/journeys-run.js --module, at its end

if (require.main === module) {
  const o = {}, a = process.argv.slice(2); let bad = '';
  for (let i = 0; i < a.length; i++) {
    if (a[i] === '--force') o.force = true;
    else if (a[i] === '--out' && a[i + 1]) o.out = a[++i];
    else bad = a[i];
  }
  if (bad) { console.error('test-report: usage: node bin/test-report.js [--out <file>] [--force]' + (/^(-h|--help)$/.test(bad) ? '' : '; not known: ' + bad)); process.exit(2); }
  const r = write(path.resolve(process.env.JOURNEYS_ROOT || path.join(__dirname, '..')), o);
  (r.ok ? console.log : console.error)('test-report: ' + r.line); process.exitCode = r.ok ? 0 : 2;
}
module.exports = { write, auto, collect, count, headline };
