#!/usr/bin/env node
// look-tiles.js — one review image per page x role for the fast-look reviewer (bin/fast-look.sh step 4).
//
//   node bin/look-tiles.js --results <capture-dir> [--root .] [--out <capture-dir>/tiles] [--freeze <commit>]
//
// Layout (speed experiment E4, the variant a Sonnet reviewer read reliably; tall contact sheets were unreadable):
//   top row     WIREFRAME 1280 | built 1280
//   bottom row  WIREFRAME 390  | built 390 | built 900
// long side <= 1568 px, short side <= 1200 px, JPEG q85. A page taller than 920 px is cut into part 1 (y 0-900) and
// part 2 (y 900-1600); below 1600 px the full-size shot is the evidence (the report cites it). A page with no
// wireframe gets a grey "no wireframe" box, never a silent gap.
// Wireframes come from the SIGNED-OFF set, as bin/wireframe-pairs.js reads them: --freeze, else PROJECT.md
// `Wireframes frozen: <commit>`, else the first commit that touched a .mpr, else the working tree; matched to the page
// by name (case, _ and - ignored); `.wf-contract, .wf-notes, .wf-state` hidden.
// Built with the same Playwright the capture uses (an HTML page per tile, screenshotted): no Pillow, runs wherever
// look-capture.js runs. Producer of what it reads: look-capture.js (results.jsonl, shots/); consumer of what it
// writes: bin/fast-look-packet.py (tiles/INDEX.json) and the reviewer. Exit 0 · 2 bad input / no Playwright.
'use strict';
const fs = require('fs'); const path = require('path'); const { execFileSync } = require('child_process'); const { pathToFileURL } = require('url');
const A = process.argv.slice(2);
const opt = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; };
const die = m => { console.error('look-tiles: ' + m); process.exit(2); };
const RES = path.resolve(opt('results') || die('--results <capture-dir> is required'));
const ROOT = path.resolve(opt('root', '.'));
const OUT = path.resolve(opt('out', path.join(RES, 'tiles')));
let chromium;
try { ({ chromium } = require(process.env.PLAYWRIGHT_PATH || 'playwright')); }
catch { try { ({ chromium } = require(require.resolve('playwright', { paths: [path.join(ROOT, 'tests'), ROOT] }))); } catch { die('no Playwright'); } }
const W = 1568, H = 1200, PAD = 8, GAP = 8, CAP = 20, HDR = 24;
const pngSize = f => { const b = Buffer.alloc(24); const fd = fs.openSync(f, 'r'); fs.readSync(fd, b, 0, 24, 0); fs.closeSync(fd); return [b.readUInt32BE(16), b.readUInt32BE(20)]; };
const norm = s => s.toLowerCase().replace(/[_-]/g, '');
const git = a => execFileSync('git', ['-C', ROOT, ...a], { encoding: 'buffer', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] });
const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

const rows = fs.readFileSync(path.join(RES, 'results.jsonl'), 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l)).filter(r => r.ok);
const shots = {}; for (const r of rows) shots[`${r.page}|${r.role}|${r.w}`] = path.join(RES, r.file);
// One tile per page for its first role; another role gets its own tile only when its page lays out differently (a
// shot of another size at some width) — E4 dropped staff rows identical to admin the same way. Every role's full
// shots stay under shots/<role>/ and every role's visit was dom-checked.
const pairs = []; const same = {};
for (const q of [...new Set(rows.map(r => r.page))].sort()) {
  const rs = [...new Set(rows.filter(r => r.page === q).map(r => r.role))];
  const first = rs[0]; pairs.push(`${q}|${first}`);
  for (const role of rs.slice(1)) {
    const differs = [...new Set(rows.filter(r => r.page === q).map(r => r.w))].some(w => {
      const a = shots[`${q}|${first}|${w}`], b = shots[`${q}|${role}|${w}`]; if (!a || !b) return true;
      const [x, y] = [pngSize(a), pngSize(b)]; return x[0] !== y[0] || Math.abs(x[1] - y[1]) > 8; });
    if (differs) pairs.push(`${q}|${role}`); else (same[`${q}|${first}`] = same[`${q}|${first}`] || []).push(role);
  }
}

// ---------- wireframes ----------
const wd = ['design/wireframes', 'app/design/wireframes'].find(d => fs.existsSync(path.join(ROOT, d)));
function freeze() {
  if (opt('freeze')) return opt('freeze');
  for (const reg of ['PROJECT.md', 'app/PROJECT.md']) { const f = path.join(ROOT, reg); if (!fs.existsSync(f)) continue;
    const m = /wireframes frozen[^0-9a-f]{0,12}([0-9a-f]{7,40})/i.exec(fs.readFileSync(f, 'utf8')); if (m) return m[1]; }
  try { return git(['log', '--reverse', '--format=%h', '--', '*.mpr']).toString().trim().split('\n')[0] || null; } catch { return null; }
}
const fz = wd ? freeze() : null;
const wfIndex = {};   // normalized page name -> html text
if (wd) {
  let names = [];
  if (fz) { try { names = git(['ls-tree', '--name-only', fz, wd + '/']).toString().split('\n').filter(n => n.endsWith('.html')); } catch { names = []; } }
  if (names.length) for (const n of names) wfIndex[norm(path.basename(n, '.html'))] = () => git(['show', `${fz}:${n}`]).toString();
  else for (const n of fs.readdirSync(path.join(ROOT, wd)).filter(n => n.endsWith('.html'))) wfIndex[norm(path.basename(n, '.html'))] = () => fs.readFileSync(path.join(ROOT, wd, n), 'utf8');
}

(async () => {
  const t0 = Date.now(); fs.mkdirSync(path.join(OUT, 'wf'), { recursive: true });
  const browser = await chromium.launch({ args: ['--use-mock-keychain', '--password-store=basic', '--allow-file-access-from-files'] });
  const ctx = await browser.newContext({ deviceScaleFactor: 1 }); const page = await ctx.newPage();
  const wfShot = async (name, w) => {
    const k = norm(name); if (!wfIndex[k]) return null;
    const f = path.join(OUT, 'wf', `${name}-${w}.png`); if (fs.existsSync(f)) return f;
    const base = pathToFileURL(path.join(ROOT, wd)).href + '/';
    const html = wfIndex[k]().replace(/<head([^>]*)>/i, `<head$1><base href="${base}"><style>.wf-contract,.wf-notes,.wf-state{display:none!important}</style>`);
    const tmp = path.join(OUT, 'wf', `.${name}-${w}.html`); fs.writeFileSync(tmp, html);
    await page.setViewportSize({ width: w, height: 900 }); await page.goto(pathToFileURL(tmp).href, { waitUntil: 'load' }).catch(() => {});
    await page.screenshot({ path: f, fullPage: true }); fs.rmSync(tmp, { force: true }); return f;
  };
  const index = [];
  for (const pr of pairs) {
    const [q, role] = pr.split('|'); const name = q.split('.').pop();
    const g = w => shots[`${q}|${role}|${w}`] || null;
    const wf1280 = await wfShot(name, 1280), wf390 = await wfShot(name, 390);
    const label = role + (same[pr] ? ` (= ${same[pr].join(', ')})` : '');
    const top = [[wf1280, 'WIREFRAME 1280', 1280], [g(1280), `built 1280 · ${label}`, 1280]];
    const bot = [[wf390, 'WIREFRAME 390', 390], [g(390), 'built 390', 390], [g(900), 'built 900', 900]];
    const dims = x => x[0] ? pngSize(x[0]) : [x[2] === 1280 ? 320 : 200, 60];
    const tall = Math.max(...[...top, ...bot].filter(x => x[0]).map(x => dims(x)[1]), 0);
    const segs = tall > 920 ? [[0, 900], [900, 1600]] : [[0, 900]];
    const topW = top.reduce((a, x) => a + dims(x)[0], 0) + GAP, botW = bot.reduce((a, x) => a + dims(x)[0], 0) + 2 * GAP;
    for (let i = 0; i < segs.length; i++) {
      const [y0, y1] = segs[i]; const seg = y1 - y0;
      const s1 = Math.min(0.75, (W - 2 * PAD - GAP) / topW);
      const s2 = Math.min((W - 2 * PAD - 2 * GAP) / botW, (H - 2 * PAD - HDR - 2 * CAP - GAP - seg * s1) / seg);
      const cell = (x, s) => {
        const [iw, ih] = dims(x); const w = Math.max(1, Math.round(iw * s));
        if (!x[0]) return { w, h: 60 + CAP, html: `<div class="cap ${x[1].startsWith('WIRE') ? 'wf' : ''}">${esc(x[1])}</div><div class="none">${x[1].startsWith('WIRE') ? 'no wireframe' : 'not shot'}</div>` };
        const vis = Math.max(0, Math.min(y1, ih) - y0); const h = vis > 0 ? Math.round(vis * s) : 40;
        const img = vis > 0 ? `<div style="width:${w}px;height:${h}px;overflow:hidden"><img src="${pathToFileURL(x[0]).href}" style="width:${w}px;margin-top:${-Math.round(y0 * s)}px"></div>` : '<div class="none" style="height:40px">(page ends above)</div>';
        return { w, h: h + CAP, html: `<div class="cap ${x[1].startsWith('WIRE') ? 'wf' : ''}">${esc(x[1])}</div>${img}` };
      };
      const T = top.map(x => cell(x, s1)), B = bot.map(x => cell(x, s2));
      const cw = Math.min(W, Math.max(T.reduce((a, c) => a + c.w, 0) + GAP, B.reduce((a, c) => a + c.w, 0) + 2 * GAP) + 2 * PAD);
      const th = Math.max(...T.map(c => c.h)), bh = Math.max(...B.map(c => c.h));
      const ch = Math.min(H, PAD + HDR + th + GAP + bh + PAD);
      const part = segs.length > 1 ? `  part ${i + 1}/${segs.length} (page y ${y0}-${y1})` : '  (page y 0-900)';
      const html = `<!doctype html><html><head><meta charset="utf-8"><style>
        body{margin:0;background:#f3f4f6;font:14px DejaVu Sans,Arial,sans-serif;width:${cw}px;height:${ch}px;overflow:hidden}
        .hdr{position:absolute;left:${PAD}px;top:${PAD}px;font-weight:bold;font-size:16px;color:#111827}
        .row{position:absolute;left:${PAD}px;display:flex;gap:${GAP}px;align-items:flex-start}
        .t{background:#fff;outline:1px solid #6b7280}.cap{height:${CAP}px;line-height:${CAP}px;padding:0 4px;background:#1f2937;color:#fff;white-space:nowrap;overflow:hidden}
        .cap.wf{background:#7c3aed}.none{background:#e6e6e6;color:#6e6e6e;height:60px;padding:20px 6px;box-sizing:border-box}</style></head><body>
        <div class="hdr">${esc(q)} — ${esc(label)}${part}</div>
        <div class="row" style="top:${PAD + HDR}px">${T.map(c => `<div class="t" style="width:${c.w}px">${c.html}</div>`).join('')}</div>
        <div class="row" style="top:${PAD + HDR + th + GAP}px">${B.map(c => `<div class="t" style="width:${c.w}px">${c.html}</div>`).join('')}</div></body></html>`;
      const hf = path.join(OUT, `.tile.html`); fs.writeFileSync(hf, html);
      await page.setViewportSize({ width: cw, height: ch }); await page.goto(pathToFileURL(hf).href, { waitUntil: 'load' });
      const fn = path.join(OUT, `${q}-${role}${segs.length > 1 ? '-p' + (i + 1) : ''}.jpg`);
      await page.screenshot({ path: fn, type: 'jpeg', quality: 85, clip: { x: 0, y: 0, width: cw, height: ch } });
      index.push({ page: q, role, sameAs: same[pr] || [], part: i + 1, parts: segs.length, file: path.relative(OUT, fn).split(path.sep).join('/'), size: [cw, ch], wireframe: !!wf1280 });
    }
  }
  fs.rmSync(path.join(OUT, '.tile.html'), { force: true });
  await browser.close();
  fs.writeFileSync(path.join(OUT, 'INDEX.json'), JSON.stringify({ freeze: fz, wireframes: wd || null, tiles: index }, null, 1) + '\n');
  console.log(JSON.stringify({ tiles: index.length, pages: new Set(index.map(t => t.page)).size, withWireframe: index.filter(t => t.wireframe).length, ms: Date.now() - t0 }));
})().catch(e => { console.error('look-tiles: ' + String(e.message).split('\n')[0]); process.exit(2); });
