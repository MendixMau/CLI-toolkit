#!/usr/bin/env node
// node tests/journey.js [area...]   Areas: tests/areas/*.js, each { name, run(h) }. Without names: all, two at a time;
// a8 and a9 (administration, mails) run alone at the end, because they change the settings of the whole server.
const fs = require('fs'), path = require('path'), { spawn } = require('child_process');
const dir = path.join(__dirname, 'areas'), all = fs.readdirSync(dir).filter(f => f.endsWith('.js')).map(f => f.slice(0, -3)).sort();
const names = process.argv.slice(2);
if (names.length === 1) { const h = require('./h'); (async () => { try { await require(path.join(dir, names[0]))(h); } catch (e) { await h.step(names[0] + '-end', 'area ran to its end', () => { throw e; }); } process.exitCode = await h.finish() ? 1 : 0; })(); }
else { const todo = names.length ? names : all; let bad = 0, pass = 0, total = 0; const t0 = Date.now();
  const one = async () => { while (todo.length) { const n = todo.shift(); await new Promise(r => { let out = ''; const c = spawn(process.execPath, [__filename, n], { env: process.env }); c.stdout.on('data', d => out += d); c.stderr.on('data', d => out += d); c.on('close', code => { const m = out.match(/# (\d+) of (\d+)/); if (m) { pass += +m[1]; total += +m[2]; } if (code) bad++; console.log(`== ${n}\n${out.trim()}`); r(); }); }); } };
  const last = todo.filter(n => /^a[89]/.test(n)); for (const n of last) todo.splice(todo.indexOf(n), 1);
  Promise.all([one(), one()]).then(() => { todo.push(...last); return one(); }).then(() => { console.log(`RESULT ${bad ? 'FAIL' : 'PASS'}: ${pass} of ${total} steps pass, ${Math.round((Date.now() - t0) / 1000)} s`); process.exit(bad ? 1 : 0); }); }
