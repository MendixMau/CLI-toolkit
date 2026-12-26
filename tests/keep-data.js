// T-813: node tests/keep-data.js : start a stripped copy with run/start.sh, change something, restart with --keep-data.
// The change and its audit line are still there and the demo data is not loaded twice. Exit 0 PASS, 1 FAIL.
const cp = require('child_process'), fs = require('fs'), os = require('os'), path = require('path');
const PORT = process.env.COPY_NO || '4', C = path.join(os.tmpdir(), 'safeplate-keep-data');
process.env.BASE = process.env.SAFEPLATE_URL = `http://localhost:808${PORT}`; process.env.SAFEPLATE_CONFIGURATION = 'Copy';
const H = require('./helpers.js'); const { L } = H;
const start = (...a) => { const r = cp.spawnSync(path.join(C, 'run/start.sh'), a, { encoding: 'utf8', timeout: 400000 }); if (!/^READY$/m.test(r.stdout)) throw new Error('no READY: ' + r.stdout + r.stderr); };
let bad = 0; const ok = (name, good, seen) => { console.log((good ? 'PASS ' : 'FAIL ') + name + ' : ' + seen); if (!good) bad++; };
const see = async () => {
  await L.start();
  const s = await H.signIn('auditor.selma', 'inspections'); const n = (await H.gridRows(s.page, 'inspectionGrid')).length; await L.logout(s);
  const a = await H.auditLines(); await L.stop();
  return { n, assigned: a.filter(r => r.includes('Assigned') && r.includes('I-0005')).length, loaded: a.filter(r => r.includes('Loaded')).length, lines: a.length };
};
(async () => {
  cp.execFileSync('bash', [path.join(__dirname, 'app-copy.sh'), C, PORT], { stdio: 'inherit' });
  start();
  const first = await see(); ok('demo data loaded once', first.n === 10 && first.loaded === 1 && first.assigned === 0, JSON.stringify(first));
  await L.start(); const s = await H.signIn('lead.amara', 'inspections');
  await s.page.locator('.mx-name-inspectionGrid .tr:has-text("I-0005") .mx-name-openInspection').click(); await L.settle(s.page);
  await H.clickBtn(s.page, 'Assign inspector'); await L.pickCombo(s.page, 'pickInspector', 'Elke'); await H.save(s.page); await L.settle(s.page);
  await L.logout(s); await L.stop();
  const before = await see(); ok('the change is written', before.assigned === 1, JSON.stringify(before));
  start('--keep-data');
  const kept = await see(); ok('kept after a restart with --keep-data, demo data not loaded twice', JSON.stringify(kept) === JSON.stringify(before), JSON.stringify(kept));
  start();
  const again = await see(); ok('a start without the option is back at the demo data (control)', JSON.stringify(again) === JSON.stringify(first), JSON.stringify(again));
})().catch(e => { bad++; console.log('FAIL ' + e.message.slice(0, 600)); }).finally(async () => {
  try { await L.stop(); } catch (e) { /* closed */ }
  cp.spawnSync(path.join(C, 'run/stop.sh')); fs.rmSync(C, { recursive: true, force: true }); process.exit(bad ? 1 : 0);
});
