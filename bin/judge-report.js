#!/usr/bin/env node
// judge-report.js — render docs/judge/judge.json into docs/judge/REPORT.html and compute the verdict
// (skills/build-judge.md, "Output"). Installed as bin/judge-report.js beside judge-report.template.html (a PAIR:
// the template is read from this script's own directory).
//
//   node bin/judge-report.js docs/judge/judge.json [--out docs/judge/REPORT.html]
//
// The verdict is computed here, never taken from the judge: DEMO-READY = all six aspects (ui, architecture, works,
// testing, video, security) graded at least good AND 0 P1 findings. A grade above its ceiling is capped and the
// report says so: poor = any P1 in the aspect; fair = more than 3 P2, any P2 under security, or a check NOT RUN (with or without a reason); good = at most
// 3 P2 and every check run; excellent = 0 P2. A missing aspect reads "unmeasured" and blocks the verdict, and so
// does a missing packageSha256 (not judged on its own runtime). A FAIL check with no P1/P2 finding caps at fair.
// Check results must be PASS, FAIL, NOT RUN[: reason] or N/A[: reason] (else exit 2).
// pairwise (UI check 5, optional): {reference, runs: [{build, reference, tie}] x 3}, pair wins per sub-judge run; a run is
// won by the side with more pair wins. Visual = better (this build won 2+ runs), worse (the reference won 2+), else same.
// A ui grade of good or better needs visual >= same: worse caps ui at fair. It never raises a grade; a ui P1 still caps
// it at poor (X2 §6, 2026-12-16).
// Prints one line: `JUDGE VERDICT: DEMO-READY|NOT DEMO-READY — <P1 count> P1, <P2> P2 · ui good, ...`.
// Exit: 0 DEMO-READY · 1 NOT DEMO-READY · 2 unreadable or invalid judge.json.
//
// Producer: the judge agent writes judge.json (agents/judge-agent.md, skills/build-judge.md); this is its one reader.
'use strict';
const fs = require('fs');
const path = require('path');

const ASPECTS = [['ui', 'UI'], ['architecture', 'Architecture'], ['works', 'Does it work'], ['testing', 'Testing'],
  ['video', 'Demo video'], ['security', 'Security and secrets']];
const GRADES = ['poor', 'fair', 'good', 'excellent'];
const SEV = ['P1', 'P2', 'P3'];

function die(msg) { console.error('judge-report: ' + msg); process.exit(2); }
const esc = s => String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const cls = s => String(s || '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

function problems(j) {
  const p = [];
  if (!j || typeof j !== 'object') return ['judge.json is not an object'];
  if (!j.app) p.push('missing "app"');
  if (!Array.isArray(j.aspects)) p.push('"aspects" must be a list');
  if (!Array.isArray(j.findings)) p.push('"findings" must be a list (empty is fine)');
  (j.aspects || []).forEach((a, i) => {
    if (!ASPECTS.some(([id]) => id === a.id)) p.push(`aspect ${i + 1}: unknown id "${a.id}" (one of ${ASPECTS.map(x => x[0]).join(', ')})`);
    if (!GRADES.includes(a.grade)) p.push(`aspect ${a.id}: grade "${a.grade}" is not one of ${GRADES.join(', ')}`);
    (a.checks || []).forEach(c => { if (!RESULT_OK(c.result)) p.push(`aspect ${a.id}, check "${c.name}": result "${c.result}" is not PASS, FAIL, NOT RUN[: reason] or N/A[: reason]`); });
  });
  (j.findings || []).forEach((f, i) => {
    if (!SEV.includes(f.severity)) p.push(`finding ${f.id || i + 1}: severity "${f.severity}" is not P1/P2/P3`);
    if (!ASPECTS.some(([id]) => id === f.aspect)) p.push(`finding ${f.id || i + 1}: unknown aspect "${f.aspect}"`);
    if (!Array.isArray(f.evidence) || f.evidence.length === 0) p.push(`finding ${f.id || i + 1}: no evidence (rule 2: every finding cites what this judge produced)`);
  });
  if (j.pairwise !== undefined) {
    const w = j.pairwise || {}, runs = w.runs;
    if (!w.reference || typeof w.reference !== 'string') p.push('pairwise: "reference" must name the reference build (repo@commit)');
    if (!Array.isArray(runs) || runs.length !== 3) p.push('pairwise: "runs" must hold the 3 sub-judge runs (build-judge.md UI check 5)');
    else runs.forEach((r, i) => ['build', 'reference', 'tie'].forEach(k => {
      if (!Number.isInteger(r && r[k]) || r[k] < 0) p.push(`pairwise run ${i + 1}: "${k}" must be a pair count (0 or more)`);
    }));
  }
  return p;
}

// The pairwise visual verdict (better / same / worse) with its run counts, or null when there was no comparison.
function pairwise(j) {
  if (!j.pairwise) return null;
  const runs = j.pairwise.runs, won = runs.filter(r => r.build > r.reference).length, lost = runs.filter(r => r.reference > r.build).length;
  return { won, lost, of: runs.length, ref: j.pairwise.reference, visual: won >= 2 ? 'better' : lost >= 2 ? 'worse' : 'same' };
}

// A check result: PASS, FAIL, NOT RUN (optionally ": reason"), N/A (optionally ": reason"). Anything else is invalid.
const RESULT_OK = r => /^(PASS|FAIL|NOT RUN|N\/A)\b/i.test(String(r || '').trim());
const isNotRun = r => /^NOT RUN\b/i.test(String(r || '').trim());
const isFail = r => /^FAIL\b/i.test(String(r || '').trim());

// The grade an aspect may carry at most, from its own findings and checks.
function ceiling(aspect, findings) {
  const mine = findings.filter(f => f.aspect === aspect.id);
  const p1 = mine.filter(f => f.severity === 'P1').length, p2 = mine.filter(f => f.severity === 'P2').length;
  const checks = aspect.checks || [];
  const unrun = checks.filter(c => isNotRun(c.result)).length;
  // a FAIL with no P1/P2 finding behind it in the aspect is an ungraded failure: at most fair
  const bareFail = checks.some(c => isFail(c.result)) && !mine.some(f => f.severity === 'P1' || f.severity === 'P2');
  if (p1) return { grade: 'poor', why: `${p1} P1` };
  // a security P2 blocks, as in gate-check.sh stage6_judge_check: a build was released over a P2 read across users (2026-12-24)
  const manyP2 = p2 > 3 || (aspect.id === 'security' && p2 > 0);
  if (manyP2 || unrun || bareFail) return { grade: 'fair', why: [manyP2 ? `${p2} P2` : '', unrun ? `${unrun} check(s) NOT RUN` : '', bareFail ? 'a FAIL check with no P1/P2 finding' : ''].filter(Boolean).join(', ') };
  if (p2) return { grade: 'good', why: `${p2} P2` };
  return { grade: 'excellent', why: '' };
}

function evaluate(j) {
  const findings = j.findings || [];
  const rows = ASPECTS.map(([id, name]) => {
    const a = (j.aspects || []).find(x => x.id === id);
    if (!a) return { id, name, grade: 'unmeasured', given: null, capped: false, why: 'not judged', checks: [] };
    const c = ceiling(a, findings);
    const pw = id === 'ui' ? pairwise(j) : null;
    if (pw && pw.visual === 'worse' && GRADES.indexOf(c.grade) > GRADES.indexOf('fair')) {
      c.grade = 'fair'; c.why = [c.why, `pairwise visual worse than ${pw.ref} (lost ${pw.lost} of ${pw.of} runs)`].filter(Boolean).join(', ');
    }
    const g = GRADES.indexOf(a.grade) > GRADES.indexOf(c.grade) ? c.grade : a.grade;
    return { id, name: a.name || name, grade: g, given: a.grade, capped: g !== a.grade, why: c.why, summary: a.summary || '', checks: a.checks || [] };
  });
  const p1 = findings.filter(f => f.severity === 'P1').length, p2 = findings.filter(f => f.severity === 'P2').length;
  // skills/build-judge.md rule 8: a verdict about a runtime the judge did not build from the commit is unmeasured
  const ownRuntime = /^[0-9a-f]{64}$/i.test(String(j.packageSha256 || ''));
  const ready = ownRuntime && p1 === 0 && rows.every(r => r.grade === 'good' || r.grade === 'excellent');
  const line = `JUDGE VERDICT: ${ready ? 'DEMO-READY' : 'NOT DEMO-READY'} — ${p1} P1, ${p2} P2 · ` + rows.map(r => `${r.id} ${r.grade}${r.capped ? ' (capped from ' + r.given + ')' : ''}`).join(', ')
    + (ownRuntime ? '' : ' · unmeasured: no packageSha256 (not judged on its own runtime built from the commit)');
  return { rows, p1, p2, ready, line };
}

function link(p) {
  const s = String(p);
  return /^(https?:|\.{0,2}\/|[\w.-]+\/)|\.(png|jpe?g|webm|mp4|html|json|log|txt|md)$/i.test(s) && !/\s/.test(s)
    ? `<a href="${esc(s)}">${esc(s)}</a>` : `<span class="mono">${esc(s)}</span>`;
}

function render(j, ev, template) {
  const sevOrder = f => SEV.indexOf(f.severity) * 1000 + ASPECTS.findIndex(([id]) => id === f.aspect);
  const findings = [...(j.findings || [])].sort((a, b) => sevOrder(a) - sevOrder(b));
  const shots = [...new Set([...(j.shots || []), ...findings.flatMap(f => f.evidence || [])].filter(s => /\.(png|jpe?g)$/i.test(s)))];
  const b = [];
  b.push(`<h1>Build judge — ${esc(j.app)}</h1>`);
  b.push(`<p class="lede">Judged ${esc(j.judged || '')} at commit <code>${esc(j.commit || '?')}</code>${j.packageSha256 ? `, package sha256 <code>${esc(String(j.packageSha256).slice(0, 16))}…</code>` : ' (no package sha: not its own runtime?)'} on ${esc(j.base || '?')} by ${esc(j.judge || 'a fresh judge agent')}. Rubric: skills/build-judge.md. Bar: every aspect at least good and 0 P1.</p>`);
  b.push(`<div class="verdict ${ev.ready ? 'verdict-pass' : 'verdict-fail'}">${ev.ready ? 'DEMO-READY' : 'NOT DEMO-READY'}<small>${esc(ev.line)}</small></div>`);
  b.push('<h2>Aspects</h2><div class="scroll"><table><tr><th>Aspect</th><th>Grade</th><th class="num">P1</th><th class="num">P2</th><th class="num">P3</th><th>Checks</th><th>Summary</th></tr>');
  for (const r of ev.rows) {
    const n = s => findings.filter(f => f.aspect === r.id && f.severity === s).length;
    const checks = r.checks.map(c => `<div><span class="v r-${cls(c.result)}">${esc(c.result)}</span> ${esc(c.name)}${c.denominator ? ' — <b>' + esc(c.denominator) + '</b>' : ''}</div>`).join('');
    b.push(`<tr><td>${esc(r.name)}</td><td><span class="v g-${r.grade}">${r.grade}</span>${r.capped ? `<div class="note">capped from ${esc(r.given)}: ${esc(r.why)}</div>` : ''}</td><td class="num">${n('P1')}</td><td class="num">${n('P2')}</td><td class="num">${n('P3')}</td><td>${checks}</td><td>${esc(r.summary || r.why)}</td></tr>`);
  }
  b.push('</table></div>');
  b.push(`<h2>Findings (${findings.length})</h2>`);
  if (findings.length) {
    b.push('<div class="scroll"><table><tr><th>Id</th><th>Sev</th><th>Aspect</th><th>Finding</th><th>Expected</th><th>Evidence</th><th>Re-run</th></tr>');
    for (const f of findings) b.push(`<tr><td class="mono">${esc(f.id)}</td><td><span class="v s-${f.severity}">${f.severity}</span></td><td>${esc(f.aspect)}</td><td><b>${esc(f.title)}</b>${f.where ? '<br><span class="mono">' + esc(f.where) + '</span>' : ''}</td><td>${esc(f.expected)}</td><td class="ev">${(f.evidence || []).map(link).join('')}</td><td class="mono">${esc(f.rerun)}</td></tr>`);
    b.push('</table></div>');
  } else b.push('<p>No findings.</p>');
  const pw = pairwise(j);
  if (pw) {
    b.push(`<h2>Reference comparison (UI check 5): visual ${pw.visual} — won ${pw.won}, lost ${pw.lost} of ${pw.of} runs against ${esc(pw.ref)}</h2>`);
    b.push('<div class="scroll"><table><tr><th>Sub-judge run</th><th class="num">This build</th><th class="num">Reference</th><th class="num">Tie</th></tr>');
    j.pairwise.runs.forEach((r, i) => b.push(`<tr><td>${i + 1}</td><td class="num">${r.build}</td><td class="num">${r.reference}</td><td class="num">${r.tie}</td></tr>`));
    b.push('</table></div>');
  }
  if ((j.notRun || []).length) b.push(`<h2>Not run</h2><ul>${j.notRun.map(x => `<li>${esc(typeof x === 'string' ? x : (x.check + ': ' + x.reason))}</li>`).join('')}</ul>`);
  b.push(`<h2>Parity with the mxcli route (${(j.parity || []).length} instruments)</h2>`);
  if ((j.parity || []).length) {
    b.push('<div class="scroll"><table><tr><th>Upstream Stage 6 instrument</th><th>Mendix CLI equivalent</th><th>Ran in this build</th><th>Evidence</th></tr>');
    for (const p of j.parity) b.push(`<tr><td>${esc(p.upstream)}</td><td>${esc(p.ham)}</td><td><span class="v r-${cls(p.ran)}">${esc(p.ran)}</span></td><td class="ev">${[].concat(p.evidence || []).map(link).join('')}</td></tr>`);
    b.push('</table></div>');
  } else b.push('<p class="note">No parity table: the testing aspect cannot be graded good without one.</p>');
  b.push(`<h2>Demo videos (${(j.videos || []).length})</h2>`);
  if ((j.videos || []).length) {
    b.push('<div class="videos">');
    for (const v of j.videos) b.push(`<figure><video controls preload="metadata" src="${esc(v.file)}"></video><figcaption class="mono">${link(v.file)} ${v.bytes ? Number(v.bytes).toLocaleString('en-US') + ' bytes' : ''} ${v.mp4 ? '· ' + link(v.mp4) : '· ' + esc(v.mp4Note || 'no mp4')}</figcaption></figure>`);
    b.push('</div>');
  } else b.push('<p class="note">No video.</p>');
  b.push(`<h2>Screenshots (${shots.length})</h2><div class="shots">${shots.map(s => `<figure><a href="${esc(s)}"><img loading="lazy" src="${esc(s)}" alt=""></a><figcaption>${esc(s)}</figcaption></figure>`).join('')}</div>`);
  return template.replace('{{APP}}', esc(j.app)).replace('<!--JUDGE:BODY-->', b.join('\n'));
}

function main() {
  const args = process.argv.slice(2);
  const src = args.find(a => !a.startsWith('--'));
  if (!src) die('usage: judge-report.js <judge.json> [--out <REPORT.html>]');
  const oi = args.indexOf('--out');
  const out = oi >= 0 ? args[oi + 1] : path.join(path.dirname(src), 'REPORT.html');
  let j;
  try { j = JSON.parse(fs.readFileSync(src, 'utf8')); } catch (e) { die('cannot read ' + src + ': ' + e.message); }
  const p = problems(j);
  if (p.length) { p.forEach(x => console.error('judge-report: ' + x)); process.exit(2); }
  const tplPath = path.join(__dirname, 'judge-report.template.html');
  let tpl;
  try { tpl = fs.readFileSync(tplPath, 'utf8'); } catch (e) { die('template not found beside this script: ' + tplPath); }
  const ev = evaluate(j);
  fs.writeFileSync(out, render(j, ev, tpl));
  console.log(ev.line);
  console.log('judge-report: wrote ' + out);
  return ev.ready ? 0 : 1;
}

if (require.main === module) process.exit(main());
module.exports = { evaluate, problems, ceiling };
