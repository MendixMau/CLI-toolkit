// T-812: node tests/empty-db.js : a stripped copy on an EMPTY database with DemoMode off. First nobody can sign in; then only the people
// are added (no work data): every menu page of every role opens without an error and says that there is nothing; the daily run makes nothing.
const cp = require('child_process'), fs = require('fs'), os = require('os'), path = require('path');
const PORT = process.env.COPY_NO || '5', C = path.join(os.tmpdir(), 'safeplate-empty-db');
process.env.BASE = `http://localhost:808${PORT}`; process.env.APP_ROOT = C;
const H = require('./helpers.js'); const { L } = H;
let bad = 0; const ok = (name, good, seen) => { console.log((good ? 'PASS ' : 'FAIL ') + name + ' : ' + seen); if (!good) bad++; };
const env = { ...process.env, MX_Oversight_DemoMode: 'false', MX_Oversight_DemoPassword: process.env.DEMO_PW, TZ: 'UTC' };
const serve = a => cp.spawnSync('bash', ['bin/mendix-serve.sh', a], { cwd: C, env, encoding: 'utf8', timeout: 120000 });
(async () => {
  cp.execFileSync('bash', [path.join(__dirname, 'app-copy.sh'), C, PORT], { stdio: 'inherit' });
  fs.writeFileSync(path.join(C, '.mendix-port'), '4880' + PORT + '\n'); serve('start');
  const call = f => cp.spawnSync('python3', ['bin/mcp-call.py', 'apply', f, '--app', 'SafePlate'], { cwd: C, encoding: 'utf8', timeout: 400000 });
  let st = call(`(let ((r (start-app! '(configuration "Copy")))) "started")`);
  // a slow first start is answered with "in-progress"; the next call waits for it
  for (let i = 0; i < 6 && /in-progress/.test(st.stdout || ''); i++) st = call(`(if (app-running?) "started" "not started")`);
  if (!/started/.test(st.stdout || '')) throw new Error('no start: ' + String(st.stdout).slice(0, 300));
  await L.start();
  let got = ''; try { const s = await L.login('admin.wanda'); got = 'signed in'; await L.logout(s); } catch (e) { got = 'refused'; }
  ok('demo mode off: no demo user exists', got === 'refused', got);
  await L.stop();
  const people = H.mcp('apply', "(run-microflow! 'Oversight.SUB_Demo_People)"); let made = 0;
  for (let i = 0; i < 30 && made < 17; i++) { await new Promise(r => setTimeout(r, 1000)); made = (JSON.stringify(H.query('//Core.Profile')).match(/(inspector|lead|legal|contact|auditor|admin)\.[a-z]+/g) || []).length; }
  ok('only the 17 people are added', made >= 17, made + (made ? '' : ' : ' + people.slice(0, 500)));
  await L.start();
  for (const user of ['inspector.tomas', 'lead.amara', 'legal.fenna', 'contact.quinn', 'auditor.selma', 'admin.wanda']) {
    const s = await H.signIn(user), p = s.page; await L.settle(p);
    const items = [...new Set((await p.locator('.region-sidebar a, .region-topbar a').allInnerTexts()).map(t => t.trim()).filter(t => t && t !== 'Sign out'))];
    const faults = [];
    for (const c of items) {
      await L.menu(p, c); await L.settle(p);
      const t = await H.text(p);
      if (/An error occurred|not allowed/i.test(await p.locator('body').innerText())) faults.push(c + ': error');
      const mute = await p.locator('.widget-datagrid:visible').evaluateAll(gs => gs.filter(g => g.querySelectorAll('[role=gridcell]').length === 0 && !/No |Nothing|There /i.test(g.innerText)).length);
      if (mute) faults.push(c + ': an empty list without a text');
      if (t.length < 20) faults.push(c + ': blank page');
      if (c === 'Dashboard' && user === 'lead.amara' && !/[–—-]/.test(t)) faults.push('no dash for the average');
      if (c === 'Daily processing') {
        await H.clickBtn(p, 'Run daily processing'); await L.settle(p);
        const yes = p.locator('.modal-dialog .btn-primary'); if (await yes.count()) { await yes.last().click(); await L.settle(p); }
        const r = await p.locator('body').innerText(); const nums = (await p.locator('.mx-name-resultCard').innerText()).replace(/\d\d \w{3} \d{4}/g, '').match(/\b\d+\b/g) || [];
        if (nums.some(n => n !== '0') || !nums.length || /An error occurred/.test(r)) faults.push('daily run: ' + (await H.text(p)).slice(0, 300));
      }
    }
    ok(user + ' opens every menu page on an empty database', items.length > 0 && !faults.length, items.length + ' pages' + (faults.length ? '; ' + faults.join('; ') : ''));
    await L.logout(s);
  }
})().catch(e => { bad++; console.log('FAIL ' + e.message.slice(0, 600)); }).finally(async () => {
  try { await L.stop(); } catch (e) { /* closed */ }
  serve('stop'); fs.rmSync(C, { recursive: true, force: true }); process.exit(bad ? 1 : 0);
});
