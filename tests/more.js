// The proofs behind tests/empty.sh (T-34), badevent.sh (T-35), restart.sh (T-36) and daily2.sh (T-39), and the result
// line of proofs that run outside the browser: node tests/more.js <empty|badevent|restart|daily2|record> ...
const H = require('./h.js'), { X } = require('./journeys.js'), db = require('./db.js'), http = require('http');
const { U, login, logout, step, menu, day, show } = H; const BASE = process.env.BASE || 'http://localhost:8080';
const one = sql => Object.values(db.q(sql)[0] || { x: '' })[0]; const lines = w => db.q(`SELECT * FROM FoodSafety.AuditLine WHERE ${w}`);
const M = {};
M.record = async (id, name, ok) => { H.record({ row: id, scenario: 'proof', step: name, result: ok === '0' ? 'PASS' : 'FAIL', evidence: '', defect: ok === '0' ? '' : 'see the output of the script' }); return ok === '0'; };
// every menu item of every role, and every button that opens an empty form
async function walk(name, wantRows) {
  const roles = [U.inspector, U.lead, U.legal, U.contactPetra, U.auditor, U.admin];
  const tour = async u => { const s = await login(u), p = s.page, errs = []; p.on('pageerror', e => errs.push(String(e).slice(0, 120))); p.on('response', r => { if (r.status() >= 500) errs.push(r.status() + ' ' + r.url()); });
    let rows = 0, pages = 0; await step('T-34', name, u + ': every page opens', p, async () => { const items = await p.locator('.region-topbar .mx-navbar-item a:visible').allInnerTexts();
      for (const i of items.map(x => x.trim()).filter(Boolean)) { await menu(p, i); await H.settle(p, 500); pages++; rows += await p.locator('.widget-datagrid-grid-body .tr .td:visible, .mx-listview-item:visible').count(); const e = await H.errors(p); if (e) errs.push(i + ': ' + e); if (!await p.locator('.sp-page:visible').count()) errs.push(i + ': no page');
        const b = p.locator('.sp-page .btn:visible').filter({ hasText: /^(Add|Plan|Declare|Export|Run|Settings|Open settings)/ }).first(); if (await b.count()) { await b.click(); await H.settle(p, 700); const f = await H.errors(p); if (f) errs.push(i + ' form: ' + f); const c = p.locator('.modal-dialog:visible .mx-name-btnCancel').first(); if (await c.count()) await c.click(); await p.waitForTimeout(300); } }
      console.log(`   ${u}: ${pages} pages, ${rows} cells`); return (!errs.length && pages > 0 && (!wantRows || rows > 3)) || errs.join(' # ') || `${rows} rows`; }); await logout(s); };
  for (let i = 0; i < roles.length; i += 3) await Promise.all(roles.slice(i, i + 3).map(tour));
}
M.empty = async () => {
  db.seed(); db.app(`(execute-app-oql! ${['Answer', 'ExtensionRequest', 'CorrectiveAction', 'Penalty', 'Sample', 'LabLogLine', 'LabEvent', 'Inspection', '\\"Conflict\\"', 'ContactLink', 'Establishment', 'ChecklistQuestion', 'ChecklistVersion', 'Holiday', 'AuditLine'].map(e => `"DELETE FROM FoodSafety.${e}"`).join(' ')})`);
  if (one('SELECT COUNT(*) AS N FROM FoodSafety.Inspection') !== '0') throw new Error('not empty');
  await walk('empty', false); await H.stop(); db.seed(); await H.start(); await walk('control', true);
};
M.badevent = async () => {
  db.seed(); let second = 'none', since = []; const T0 = 1700000000000, ev = (n, id, r, o = {}) => ({ eventId: id, sequence: T0 + n, requestId: r, labReference: 'LAB-9', sampleNumber: 'S-1', result: 'PASS', measuredValue: 1.5, limit: 10, unit: 'cfu/g', completedAt: '2026-03-01T09:30:00Z', ...o });
  const srv = http.createServer((q, r) => { let b = ''; q.on('data', d => b += d).on('end', () => { r.setHeader('Content-Type', 'application/json'); if (q.method === 'POST') { second = JSON.parse(b).requestId; r.statusCode = 202; return r.end(JSON.stringify({ requestId: second, labReference: 'LAB-9', status: 'RECEIVED' })); }
    since.push(+new URL(q.url, 'http://x').searchParams.get('since')); const all = [ev(1, 'E1', 'demo-request-S-0002'), { eventId: 'E2', sequence: T0 + 2, result: 'MAYBE' }, ev(3, 'E3', 'nobody'), ev(4, 'E1', 'demo-request-S-0002'), ev(5, 'E5', second, { measuredValue: 'much' }), ev(6, 'E6', second, { result: 'FAIL' })]; const s = since[since.length - 1]; r.end(JSON.stringify({ results: s ? [] : all, lastSequence: T0 + 6 })); }); });
  await new Promise(r => srv.listen(9191, '127.0.0.1', r)); db.app('(execute-app-oql! "UPDATE FoodSafety.Settings SET LabBaseUrl = \'http://localhost:9191\'")');
  const s = await login(U.inspectorSouth), p = s.page; let no;
  await step('T-35', 'hand in', 'the address of the settings is used at the next call', p, async () => { await X.inspection(p, 'I-0008'); no = await X.addSample(p, 'Cold soup', 'LISTERIA'); await H.click(p, 'btnHandIn'); const m = await X.refusal(p); return (/accepted/.test(m) && second !== 'none') || m; }); await logout(s);
  const a = await login(U.admin), q = a.page;
  await step('T-35', 'bad events', 'good results before and after are recorded; malformed and unknown are Ignored, the repeat is a Duplicate', q, async () => { await menu(q, 'Laboratory log'); const t = await X.sync(q); const st = db.q('SELECT SampleNumber, State, Result FROM FoodSafety.Sample').filter(x => ['S-0002', no].includes(x.SampleNumber)).map(x => x.State + ' ' + x.Result).join(); return (/Processed\s*2/.test(t) && /Duplicate\s*1/.test(t) && /Ignored\s*3/.test(t) && /Completed PASS/.test(st) && /Completed FAIL/.test(st)) || t + st; });
  await step('T-35', 'bad events', 'the next fetch asks from the last sequence', q, async () => { await X.sync(q); return (since.length === 2 && since[0] === 0 && since[1] === T0 + 6) || since.join(); }); await logout(a); srv.close(); srv.closeAllConnections && srv.closeAllConnections();
};
M.restart = async () => {
  const s = await login(U.leadSouth2), p = s.page; const mark = 'Restart ' + Date.now();
  await step('T-36', 'change', 'a change is saved', p, async () => { await menu(p, 'Establishments'); await H.fill(p, 'gridEstablishmentsFilter1', 'E-005'); await H.settle(p, 900); await H.open(p, 'gridEstablishments', 'E-005'); await H.click(p, 'btnChange'); await H.fill(p, 'fldAddress', mark); await H.click(p, 'btnSave'); return (await H.text(p, 'establishmentView')).includes(mark); }); await logout(s); await H.stop();
  const n = one('SELECT COUNT(*) AS N FROM FoodSafety.AuditLine'); db.app('(stop-app!)'); if (await fetch(BASE + '/login.html').then(() => true, () => false)) throw new Error('still running'); db.app('(start-app!)'); await H.start();
  const t = await login(U.leadSouth2), q = t.page; await step('T-36', 'read back', 'after a stop and a start the change is there and no demo data was added', q, async () => { await menu(q, 'Establishments'); await H.fill(q, 'gridEstablishmentsFilter1', 'E-005'); await H.settle(q, 900); await H.open(q, 'gridEstablishments', 'E-005'); const m = one('SELECT COUNT(*) AS N FROM FoodSafety.AuditLine'); return ((await H.text(q, 'establishmentView')).includes(mark) && m === n) || `${n} lines, now ${m}`; }); await logout(t);
};
M.daily2 = async () => {
  const flow = f => db.app(`(import (mendix debugger)) (run-microflow! 'FoodSafety.${f})`); db.seed(); await X.lab('reset', {}); await X.lab('complete', { sampleNumber: 'S-0002', result: 'PASS' });
  await step('T-39', 'daily', 'the flow of the 02:00 event: today, by system, four changes and one run line', null, async () => { flow('SE_Daily_Process'); const l = lines("UserName = 'system'").filter(x => x.Event !== 'Demo data loaded'), e = l.map(x => x.Event).sort().join(); return (l.length === 5 && /Became late/.test(e) && /Became overdue/.test(e) && /Lapsed/.test(e) && /Planned/.test(e) && /Daily processing run/.test(e)) || l.length + e; });
  await step('T-39', 'daily', 'a second run on the same day changes nothing', null, async () => { const n = lines("UserName = 'system'").length; flow('SE_Daily_Process'); return lines("UserName = 'system'").length === n + 1; });
  await step('T-39', 'laboratory', 'with the setting off the 10-minute event calls nothing', null, async () => { await X.lab('requests', undefined, 'DELETE'); flow('SE_Lab_Synchronise'); return (await X.calls()).length === 0; });
  await step('T-39', 'laboratory', 'with the setting on it fetches and records the result, by system', null, async () => { db.seed(); await X.lab('requests', undefined, 'DELETE'); /* a new runtime session: the CLI keeps the object it read before */ db.app('(execute-app-oql! "UPDATE FoodSafety.Settings SET AutoSync = true")'); flow('SE_Lab_Synchronise'); const c = (await X.calls()).length, l = lines("RecordNumber = 'S-0002'"); return (c === 1 && l.length === 1 && l[0].UserName === 'system' && l[0].NewState === 'Completed') || c + JSON.stringify(l); });
};
(async () => { let ok = true; const w = process.argv[2]; const log = console.log; let fails = 0; console.log = (...a) => { if (/"result":"(FAIL|SKIPPED)"/.test(String(a[0]))) fails++; log(...a); };
  if (w === 'record') process.exit((await M.record(...process.argv.slice(3))) ? 0 : 1);
  await H.start(); try { await M[w](); } catch (e) { fails++; log('FAIL ' + e.message); } await H.stop(); log(`${w}: ${fails ? 'FAIL' : 'PASS'}`); process.exit(fails ? 1 : 0); })();
