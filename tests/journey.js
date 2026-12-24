#!/usr/bin/env node
// node tests/journey.js [area...]   Areas: tests/areas/*.js, each { name, run(h) }. Without names: all, two at a time;
// a8 and a9 (administration, mails) run alone at the end, because they change the settings of the whole server.
const fs = require('fs'), path = require('path'), { spawn } = require('child_process');
const dir = path.join(__dirname, 'areas'), all = fs.readdirSync(dir).filter(f => f.endsWith('.js')).map(f => f.slice(0, -3)).sort();
const names = process.argv.slice(2);
if (names.length === 1) { const h = require('./h'); (async () => { try { await require(path.join(dir, names[0]))(h); } catch (e) { await h.step(names[0] + '-end', 'area ran to its end', () => { throw e; }); } process.exitCode = await h.finish() ? 1 : 0; })(); }
else { const want = n => !names.length || names.includes(n); let bad = 0, pass = 0, total = 0; const t0 = Date.now();
  // Two lanes side by side (about 4 sessions). a1 reads the public pages of harbourlight, so nothing beside it publishes there; what is not named goes to the first lane.
  const B = ['a7-design', 'a6-media', 'a2-entries'].filter(want), last = all.filter(n => /^a[89]/.test(n) && want(n)), A = all.filter(n => want(n) && !B.includes(n) && !last.includes(n));
  const lane = async list => { for (const n of list) await new Promise(r => { let out = ''; const c = spawn(process.execPath, [__filename, n], { env: process.env }); c.stdout.on('data', d => out += d); c.stderr.on('data', d => out += d); c.on('close', code => { const m = out.match(/# (\d+) of (\d+)/); if (m) { pass += +m[1]; total += +m[2]; } if (code) bad++; console.log(`== ${n}\n${out.trim()}`); r(); }); }); };
  Promise.all([lane(A), lane(B)]).then(() => lane(last)).then(() => { console.log(`RESULT ${bad ? 'FAIL' : 'PASS'}: ${pass} of ${total} steps pass, ${Math.round((Date.now() - t0) / 1000)} s`); process.exit(bad ? 1 : 0); }); }
