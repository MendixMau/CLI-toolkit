#!/usr/bin/env node
// render-diagrams.js: draws the Mermaid blocks of a generated page as SVG inside that page.
//
//   node bin/render-diagrams.js <page.html> [<page.html> ...]
//
// A `<pre class="mermaid">` shows its raw source when nothing draws it (one field build: 8 of 8 diagrams in the
// blueprint a person had to sign off). After this the page needs no script and no network. The source stays in the page
// as a <details> under each picture; the markdown stays canonical. Run it after every regeneration of the page; a page
// with no undrawn block is left as it is. bin/gate-check.sh names a page this was not run on.
//
// Needs Playwright (PLAYWRIGHT_PATH, or one the project or this machine has) and mermaid.min.js (MERMAID_JS, or the npm
// package `mermaid` in the project, its tests/ or MXTK_NODE_MODULES). It installs nothing; it prints the command.
// Exit: 0 all drawn · 1 a block does not parse (named; it keeps its source, the others are drawn) · 2 could not run.
'use strict';
const fs = require('fs'), path = require('path'), os = require('os');
const pages = process.argv.slice(2).map(p => path.resolve(p));
const die = m => { console.error('render-diagrams: ' + m); process.exit(2); };
if (!pages.length || pages.some(p => /^-/.test(path.basename(p)))) die('usage: node bin/render-diagrams.js <page.html> ...');
for (const p of pages) if (!fs.existsSync(p)) die('no such page: ' + p);
const CACHE = path.join(os.homedir(), '.cache', 'mxtk-mermaid');
const up = [...new Set(pages.map(p => path.dirname(path.dirname(p))))];
const paths = [...up, ...up.map(d => path.join(d, 'tests')), process.cwd(), CACHE, process.env.MXTK_NODE_MODULES].filter(Boolean);
const find = id => { try { return require.resolve(id, { paths }); } catch { try { return require.resolve(id); } catch { return null; } } };
const mm = process.env.MERMAID_JS || find('mermaid/dist/mermaid.min.js');
if (!mm || !fs.existsSync(mm)) die(`no mermaid library. Run: npm install --prefix "${CACHE}" mermaid@13   then run this again`);
let chromium;
try { ({ chromium } = require(process.env.PLAYWRIGHT_PATH || find('playwright') || 'playwright')); }
catch { die('no Playwright. Run: npm i -D playwright && npx playwright install chromium   (in the project\'s tests/)'); }
const BLOCK = /<pre class=(["'])mermaid\1[^>]*>([\s\S]*?)<\/pre>/g;
const text = s => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, '&');
// Mermaid shrinks a picture to the text column. One wider than WIDE keeps its own size instead, and the figure scrolls.
const WIDE = 900;
const readable = svg => svg.replace(/<svg[^>]*>/, t => {
  const w = +(t.match(/viewBox="\S+ \S+ (\S+) /) || [])[1];
  return w > WIDE ? t.replace(/\swidth="[^"]*"/, ` width="${Math.ceil(w)}"`).replace(/max-width:\s*[^;"]*;?/, 'max-width: none;') : t;
});
(async () => {
  const browser = await chromium.launch(); let bad = 0;
  try {
    const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
    await page.addScriptTag({ path: mm });
    await page.evaluate(() => window.mermaid.initialize({ startOnLoad: false, securityLevel: 'strict', theme: 'neutral', flowchart: { htmlLabels: false } }));
    for (const f of pages) {
      const html = fs.readFileSync(f, 'utf8'); const out = []; let n = 0, drawn = 0;
      // An SVG's id is the scope of its styles, so a second run must not reuse one that is in the page already.
      let id = Math.max(0, ...[...html.matchAll(/<svg[^>]*?\sid="d(\d+)"/g)].map(m => +m[1]));
      for (const m of html.matchAll(BLOCK)) {
        n++; const r = await page.evaluate(async ([id, src]) => {
          try { return { svg: (await window.mermaid.render(id, src)).svg }; } catch (e) { return { err: String(e && e.message || e) }; }
        }, [`d${++id}`, text(m[2])]);
        if (r.err) { bad++; console.error(`render-diagrams: ${path.basename(f)} diagram ${n}: ${r.err.split('\n').slice(0, 4).join(' / ')}`); out.push(m[0]); continue; }
        drawn++; out.push(`<figure class="diagram" style="margin:16px 0;overflow-x:auto">${readable(r.svg)}<details><summary>Diagram source</summary><pre>${m[2]}</pre></details></figure>`);
      }
      if (drawn) { let i = 0; fs.writeFileSync(f, html.replace(BLOCK, () => out[i++])); }
      console.log(`render-diagrams: ${path.basename(f)}: ${drawn} of ${n} diagram(s) drawn`);
    }
  } finally { await browser.close(); }
  process.exit(bad ? 1 : 0);
})().catch(e => die(String(e && e.message || e).split('\n')[0]));
