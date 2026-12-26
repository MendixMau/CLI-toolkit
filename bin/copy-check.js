#!/usr/bin/env node
// copy-check.js: tests that still assert text this change removed from the model. Installed as bin/copy-check.js.
//
//   node bin/copy-check.js                 the commit being made: HEAD against the index (bin/commit-guard.sh pre-commit asks it)
//   node bin/copy-check.js <from> [<to>]   two commits; <to> left out = the index
//
// WHY. A row that rewords a button, a message or a date format turns tests red that found nothing wrong. Whoever runs the
// suite next reads that as a fault in the app. The row that changes the words changes the test, in the same commit
// (skills/mendixcli-build-loop.md "Test cadence").
// WHAT IT READS. The .mxunit files of both sides (BSON): captions, messages, string templates, widget texts, custom formats
// and the quoted literals in expressions. A quoted string (or plain /regex/) in tests/ is named when it is part of a text the
// change removed and stands in no string of the new model. So a word that is still used anywhere is never named.
// NOT SEEN: text in Java, JavaScript actions, the theme or the data; a string a test builds from parts; an .mpr without
// mprcontents/ (it says so). A quiet run is no proof that no test needs a change.
// Exit: 0 nothing named, or nothing to compare · 1 named · 2 could not run. The hook only warns on 1.
// Needs git and node, no app. Read-only.
'use strict';
const cp = require('child_process'), path = require('path');
const ROOT = path.resolve(process.env.COPY_CHECK_ROOT || path.join(__dirname, '..'));
const git = (args, input) => cp.execFileSync('git', args, { cwd: ROOT, input, maxBuffer: 1 << 30, stdio: ['pipe', 'pipe', 'pipe'] });
// {path: blob} of one side, paths relative to the project root. '' = the index.
function tree(rev) {
  const out = {};
  for (const l of git(rev ? ['ls-tree', '-r', '-z', rev] : ['ls-files', '-s', '-z']).toString('utf8').split('\0')) {
    const m = rev ? /^\d+ blob ([0-9a-f]+)\t([\s\S]+)$/.exec(l) : /^\d+ ([0-9a-f]+) 0\t([\s\S]+)$/.exec(l);
    if (m) out[m[2]] = m[1];
  }
  return out;
}
function blobs(shas) {
  const ask = [...new Set(shas)], out = {}; if (!ask.length) return out;
  const b = git(['cat-file', '--batch'], ask.join('\n') + '\n');
  for (let o = 0; o < b.length;) {
    const e = b.indexOf(10, o), [sha, , size] = b.toString('utf8', o, e).split(' ');
    out[sha] = b.subarray(e + 1, e + 1 + Number(size)); o = e + 2 + Number(size);
  }
  return out;
}
// Every string of a BSON document: cb(type of the element it is in, key, value). A binary element is skipped.
function strings(b, cb, o = 0) {
  const end = o + b.readInt32LE(o), own = []; let type = ''; o += 4;
  while (o < end - 1) {
    const t = b[o++], z = b.indexOf(0, o), key = b.toString('utf8', o, z); o = z + 1;
    if (t === 2) { const n = b.readInt32LE(o), v = b.toString('utf8', o + 4, o + 3 + n); if (key === '$Type') type = v; else own.push([key, v]); o += 4 + n; }
    else if (t === 3 || t === 4) { strings(b, cb, o); o += b.readInt32LE(o); }
    else if (t === 5) o += 5 + b.readInt32LE(o);
    else if (t === 1 || t === 9 || t === 17 || t === 18) o += 8;
    else if (t === 16) o += 4; else if (t === 8) o += 1; else if (t === 7) o += 12;
    else if (t !== 10) throw new Error('BSON element type ' + t);
  }
  for (const [k, v] of own) cb(type, k, v);
}
// What a user can read in one unit. all: every string of the unit, for "is it still used".
function texts(b, seen, all) {
  strings(b, (type, key, v) => {
    if (!v) return;
    if (all) all.add(v);
    if (/(Translation|StringTemplate)$/.test(type) && key === 'Text' || /^Custom\w*Format$/.test(key)) seen.add(v.trim());
    else if (/'/.test(v)) for (const m of v.matchAll(/'((?:[^']|'')+)'/g)) seen.add(m[1].replace(/''/g, "'").trim());
  });
}
const esc = s => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
// part stands in text as whole words
const within = (part, text) => new RegExp('(^|[^\\p{L}\\p{N}])' + esc(part) + '($|[^\\p{L}\\p{N}])', 'u').test(text);
function literals(src) {
  const out = [];
  src.split('\n').forEach((line, i) => {
    if (/^\s*(\/\/|\*|#)/.test(line)) return;
    for (const m of line.matchAll(/'((?:[^'\\]|\\.)+)'|"((?:[^"\\]|\\.)+)"|`((?:[^`\\]|\\.)+)`|\/([\p{L}\p{N} .,:_-]+)\/[a-z]*/gu)) {
      const s = (m[1] || m[2] || m[3] || m[4]).replace(/\\(.)/g, '$1').trim();
      if (s.length >= 4 && /\p{L}{2}/u.test(s) && !/^[A-Z0-9]*_[A-Z0-9_]*$/.test(s)) out.push({ s, line: i + 1 });   // the last test: not an ENV_NAME
    }
  });
  return out;
}
function check(from, to) {
  const a = tree(from), b = tree(to), unit = f => /(^|\/)mprcontents\/.*\.mxunit$/.test(f);
  const changed = Object.keys(a).filter(f => unit(f) && a[f] !== b[f]);
  const v1 = Object.keys(b).filter(f => /\.mpr$/.test(f) && a[f] && a[f] !== b[f] && !Object.keys(b).some(u => unit(u) && u.startsWith(path.posix.join(path.posix.dirname(f), 'mprcontents') + '/')));
  const res = { units: changed.length, v1, removed: 0, tests: 0, hits: [] };
  if (!changed.length) return res;
  const testFiles = Object.keys(b).filter(f => /^tests\/.*\.([cm]?[jt]s|py)$/.test(f) && !/(^|\/)node_modules\//.test(f));
  res.tests = testFiles.length; if (!testFiles.length) return res;
  const was = new Set(), now = new Set(), all = new Set();
  const old = blobs(changed.map(f => a[f])); for (const f of changed) texts(old[a[f]], was);
  const units = Object.keys(b).filter(unit), cur = blobs(units.map(f => b[f])); for (const f of units) texts(cur[b[f]], now, all);
  const gone = [...was].filter(t => t.length >= 4 && !now.has(t)); res.removed = gone.length;
  if (!gone.length) return res;
  const hay = [...all].join('\n'), src = blobs(testFiles.map(f => b[f]));
  for (const f of testFiles) for (const { s, line } of literals(src[b[f]].toString('utf8'))) {
    if (hay.includes(s)) continue;
    const t = gone.find(g => within(s, g)); if (t) res.hits.push({ file: f, line, s, text: t.replace(/\s+/g, ' ').slice(0, 120) });
  }
  return res;
}
function main(argv) {
  let r; try { try { git(['rev-parse', '--verify', '-q', (argv[0] || 'HEAD') + '^{commit}']); } catch (e) { if (argv[0]) throw new Error('no commit ' + argv[0]); console.log('copy-check: no commit yet: nothing to compare'); return 0; }
    r = check(argv[0] || 'HEAD', argv[1] || ''); }
  catch (e) { console.error('copy-check: NOT RUN: ' + String(e.message).split('\n')[0]); return 2; }
  for (const m of r.v1) console.log(`copy-check: NOT CHECKED: ${m} has no mprcontents/ folder, so its texts cannot be read from git`);
  if (!r.hits.length) { if (r.units) console.log(`copy-check: ${r.units} model unit(s) changed, ${r.removed} text(s) removed, none asserted in ${r.tests} test file(s)`); return 0; }
  console.log(`copy-check: ${r.hits.length} test string(s) name text that this change removed from the model:`);
  for (const h of r.hits.slice(0, 20)) console.log(`  ${h.file}:${h.line}  "${h.s}"   was in: "${h.text}"`);
  if (r.hits.length > 20) console.log(`  ... and ${r.hits.length - 20} more`);
  console.log('  Update them in this same commit; better, assert on the mx-name-<widget> hook and the number, not on the words.');
  return 1;
}
if (require.main === module) process.exitCode = main(process.argv.slice(2));
module.exports = { check, strings, literals, within };
