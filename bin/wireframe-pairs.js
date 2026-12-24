#!/usr/bin/env node
// wireframe-pairs.js — the wireframe beside the built page, one image per page and width, for the
// independent reviewer of the visual round (skills/module-review.md 4d; bin/lib/visual-round.sh).
//
//   node bin/wireframe-pairs.js --shots <dir> [--root .] [--out design/ui-reviews/wireframe-pairs]
//                               [--freeze <commit>] [--widths 1280,390] [--hide ".wf-contract,.wf-notes,.wf-state"]
//
// The wireframes come from the SIGNED-OFF set, never the working tree: --freeze, else the register's
// `Wireframes frozen: <commit>` (design-artifacts.md; the look obligation reads the same line), else the first
// commit that touched a .mpr (the model build started there).
// EquipmentLoans rewrote 14 wireframes to the built app in its release commit and then "matched" them;
// a pair drawn from the frozen set shows the page the user agreed to.
// The built pages are the LOOK's own screenshots (no app start): under --shots, recursively, a file named
// <Page>@<w>.png or <Module>.<Page>@<w>.png (or -<w>), newest first, prototype/ folders skipped; the page is matched to the wireframe by name
// (case, _ and - ignored). A wireframe with no built shot is listed as UNPAIRED, never skipped.
// Out: <out>/<Wireframe>-<w>.png (wireframe left, built right) and <out>/index.html, whose first line
// states "N of M wireframes paired at <widths>". Exit 0 · 1 a wireframe is unpaired · 2 bad input / no Playwright.
// Producer of what it reads: the LOOK at module close (module-review.md stage 5 shots); consumer of its
// output: the review agent, which cites the pair beside each WIREFRAME-MATCH line.
'use strict';
const fs = require('fs');
const path = require('path');
const os = require('os');
const { execFileSync } = require('child_process');
const { createRequire } = require('module');

const opt = { root: '.', out: 'design/ui-reviews/wireframe-pairs', widths: '1280,390', hide: '.wf-contract,.wf-notes,.wf-state' };
const av = process.argv.slice(2);
for (let i = 0; i < av.length; i++) {
  const m = /^--(root|shots|out|freeze|widths|hide)$/.exec(av[i]);
  if (m) opt[m[1]] = av[++i]; else { console.error(`unknown argument ${av[i]}`); process.exit(2); }
}
const die = (m) => { console.error(m); process.exit(2); };
const root = path.resolve(opt.root);
if (!opt.shots) die('usage: wireframe-pairs.js --shots <dir> [--root .] [--out dir] [--freeze commit] [--widths 1280,390]');
const shotsDir = path.resolve(root, opt.shots);
if (!fs.existsSync(shotsDir)) die(`no shots folder ${shotsDir}`);
const widths = opt.widths.split(',').map(Number).filter(Boolean);
const git = (args) => execFileSync('git', ['-C', root, ...args], { encoding: 'buffer', maxBuffer: 1 << 28 });
const norm = (s) => s.toLowerCase().replace(/[_-]/g, '');

const wd = ['design/wireframes', 'app/design/wireframes'].find((d) => fs.existsSync(path.join(root, d)));
if (!wd) die('no design/wireframes (or app/design/wireframes)');

function freezePoint() {
  if (opt.freeze) return [opt.freeze, 'argument'];
  for (const reg of ['PROJECT.md', 'app/PROJECT.md']) {
    const f = path.join(root, reg);
    if (!fs.existsSync(f)) continue;
    const m = /wireframes frozen[^0-9a-f]{0,12}([0-9a-f]{7,40})/i.exec(fs.readFileSync(f, 'utf8'));
    if (m) return [m[1], 'register'];
  }
  try {
    const first = git(['log', '--reverse', '--format=%h', '--', '*.mpr']).toString().trim().split('\n')[0];
    if (first) return [first, 'first model commit'];
  } catch (e) { /* not a git project */ }
  return [null, 'working tree (no freeze point: not a git project, or no model commit yet)'];
}
const [fz, fzFrom] = freezePoint();

// Materialise the frozen design folder (wireframes plus the ds.css and assets they link) in a temp dir.
const designRel = path.posix.dirname(wd);
let srcDesign = path.join(root, designRel);
let tmp = null;
if (fz) {
  tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'wf-pairs-'));
  const files = git(['ls-tree', '-r', '--name-only', fz, '--', designRel]).toString().split('\n').filter(Boolean)
    .filter((f) => !/\/ui-reviews\//.test(f));   // the LOOK's own screenshots are not design input
  for (const f of files) {
    const dst = path.join(tmp, f);
    fs.mkdirSync(path.dirname(dst), { recursive: true });
    fs.writeFileSync(dst, git(['show', `${fz}:${f}`]));
  }
  srcDesign = path.join(tmp, designRel);
  // A wireframe drawn after the sign-off (a change request's new page) has no frozen version: take the
  // current one and say so. A CHANGED one keeps its frozen version; gate-check names the change.
  const later = [];
  for (const f of fs.readdirSync(path.join(root, wd)).filter((n) => n.endsWith('.html'))) {
    const dst = path.join(srcDesign, path.posix.basename(wd), f);
    if (!fs.existsSync(dst)) { fs.mkdirSync(path.dirname(dst), { recursive: true }); fs.copyFileSync(path.join(root, wd, f), dst); later.push(f); }
  }
  if (later.length) console.log(`added after sign-off (current version used): ${later.join(' ')}`);
}
const wfDir = path.join(srcDesign, path.posix.basename(wd));
const wireframes = (fs.existsSync(wfDir) ? fs.readdirSync(wfDir) : []).filter((f) => f.endsWith('.html')).sort();
if (!wireframes.length) die(`no wireframes in ${wd} at ${fz || 'the working tree'}`);

// Built shots: newest per (normalised page name, width).
const shots = new Map();
(function walk(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) { if (!/prototype/i.test(e.name)) walk(p); continue; }   // prototype shots are wireframes
    const m = /^(?:[A-Za-z0-9_]+\.)?([A-Za-z0-9_-]+?)[@-](\d+)\.png$/.exec(e.name);
    if (!m) continue;
    const k = `${norm(m[1])}@${m[2]}`; const t = fs.statSync(p).mtimeMs;
    if (!shots.has(k) || shots.get(k).t < t) shots.set(k, { p, t });
  }
})(shotsDir);

function loadPlaywright() {
  const tries = [process.env.PLAYWRIGHT_PATH, 'playwright'].filter(Boolean);
  const bases = [path.join(root, 'tests', 'x.js'), path.join(root, 'x.js'), __filename];
  for (const b of bases) for (const t of tries) { try { return createRequire(b)(t); } catch (e) { /* next */ } }
  for (const npm of process.platform === 'win32' ? ['npm.cmd', 'npm'] : ['npm']) {
    try { const g = execFileSync(npm, ['root', '-g'], { encoding: 'utf8', shell: process.platform === 'win32' }).trim(); return createRequire(path.join(g, 'x.js'))('playwright'); } catch (e) { /* next */ }
  }
  return null;
}

(async () => {
  const pw = loadPlaywright();
  if (!pw) die('Playwright not found: npm i -D playwright in tests/ (or PLAYWRIGHT_PATH)');
  const outDir = path.resolve(root, opt.out);
  fs.mkdirSync(outDir, { recursive: true });
  const browser = await pw.chromium.launch();
  const rows = []; let paired = 0;
  try {
    for (const wf of wireframes) {
      const name = wf.replace(/\.html$/, '');
      const row = { name, widths: {} };
      for (const w of widths) {
        const built = shots.get(`${norm(name)}@${w}`);
        if (!built) { row.widths[w] = null; continue; }
        const ctx = await browser.newContext({ viewport: { width: w, height: w < 600 ? 844 : 900 } });
        const page = await ctx.newPage();
        await page.goto('file://' + path.join(wfDir, wf).split(path.sep).join('/'));
        if (opt.hide) await page.evaluate((sel) => { for (const e of document.querySelectorAll(sel)) e.style.display = 'none'; }, opt.hide);
        const wfPng = await page.screenshot({ fullPage: true });
        await ctx.close();
        const img = (b) => 'data:image/png;base64,' + b.toString('base64');
        const pctx = await browser.newContext({ viewport: { width: 2 * w + 72, height: 900 } });
        const pp = await pctx.newPage();
        await pp.setContent(`<body style="margin:0;padding:16px;display:flex;gap:40px;align-items:flex-start;background:#6b7280;font:14px system-ui,sans-serif">
          <figure style="margin:0;width:${w}px"><figcaption style="color:#fff;padding:4px 0">WIREFRAME ${name} @${w} (${fz ? 'signed off at ' + fz : 'working tree'})</figcaption><img src="${img(wfPng)}" style="width:${w}px;background:#fff"></figure>
          <figure style="margin:0;width:${w}px"><figcaption style="color:#fff;padding:4px 0">BUILT ${path.relative(root, built.p).split(path.sep).join('/')}</figcaption><img src="${img(fs.readFileSync(built.p))}" style="width:${w}px;background:#fff"></figure></body>`);
        const out = path.join(outDir, `${name}-${w}.png`);
        await pp.screenshot({ path: out, fullPage: true });
        await pctx.close();
        row.widths[w] = path.basename(out);
      }
      if (widths.every((w) => row.widths[w])) paired++;
      rows.push(row);
    }
  } finally { await browser.close(); if (tmp) fs.rmSync(tmp, { recursive: true, force: true }); }
  const head = `${paired} of ${wireframes.length} wireframes paired at ${widths.join(' and ')}`;
  const cells = (r) => widths.map((w) => r.widths[w] ? `<a href="${r.widths[w]}"><img src="${r.widths[w]}" style="max-width:420px"></a>` : 'UNPAIRED: no built shot').join('</td><td>');
  fs.writeFileSync(path.join(outDir, 'index.html'), `<!doctype html><meta charset="utf-8"><title>Wireframe pairs</title>
<p>${head} · wireframes from ${fz || 'the working tree'} (${fzFrom}) · built shots from ${path.relative(root, shotsDir).split(path.sep).join('/')}</p>
<table border="1" cellpadding="6"><tr><th>wireframe</th>${widths.map((w) => `<th>${w}</th>`).join('')}</tr>
${rows.map((r) => `<tr><td>${r.name}</td><td>${cells(r)}</td></tr>`).join('\n')}</table>\n`);
  console.log(head);
  for (const r of rows) for (const w of widths) if (!r.widths[w]) console.log(`UNPAIRED ${r.name}@${w}: no ${r.name}@${w}.png under ${opt.shots}`);
  process.exit(paired === wireframes.length ? 0 : 1);
})().catch((e) => { console.error(e.message); process.exit(2); });
