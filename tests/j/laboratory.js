// Laboratory journeys (TEST-PLAN T-501, T-503..T-507) against the supplied mock (sources/mock), which must run on port 9090.
// The /control calls are made by this test only, never by the app. Expectations come from sources/SPEC.md.
const cp = require('child_process'); const path = require('path');
const h = require('../helpers.js');
const { L, fresh, query, clickBtn, fillField, save, closeAll, msg, dlg, text, gridRows, signIn, auditLines } = h;
const MOCK = 'http://127.0.0.1:9090';
const ctl = async (what, body, method = 'POST') => { const r = await fetch(MOCK + '/control/' + what, { method, body: body ? JSON.stringify(body) : undefined, headers: { 'Content-Type': 'application/json' } }); return r.json().catch(() => ({})); };
const mode = (m, extra = {}) => ctl('mode', { mode: m, ...extra });
const requests = async () => (await ctl('requests', null, 'GET')).requests;
const all = (...checks) => { const bad = checks.filter(c => !c[0]).map(c => c[1]); return bad.length ? bad.join('; ') : true; };
const start = async () => { await fresh(); await ctl('reset'); };

async function openInspection(p, num) { await L.goto(p, 'inspections'); await p.locator('.mx-name-openInspection').filter({ hasText: num }).first().click(); await L.settle(p, 1200); }
async function openSample(p, insp, num) {
  await openInspection(p, insp);
  await p.locator('li').filter({ hasText: num }).filter({ has: p.locator('.mx-name-openSample') }).last().locator('.mx-name-openSample').click(); await L.settle(p, 1200);
}
async function take(p, name, test = 'HISTAMINE', insp = 'I-0008') {
  await openInspection(p, insp); await clickBtn(p, 'Take sample');
  await fillField(p, 'ProductName', name); await dlg(p).getByText(test).click(); await save(p);
}
const label = async (p, card, name) => { const t = await text(p, '.mx-name-' + card); const m = t.split(' | '); return m[m.indexOf(name) + 1]; };
const chip = p => p.locator('.sp-title .ham-badge, .sp-title .sp-chip').first().innerText();
const log = p => gridRows(p, 'sampleLog');          // time, call, attempt, outcome, status, detail
const outcomes = async p => (await log(p)).map(r => r[3]);
const submit = async p => { await clickBtn(p, 'Submit inspection'); if (await h.isOpen(p)) { const b = dlg(p).getByRole('button', { name: 'Submit', exact: true }); if (await b.count()) await b.click(); } await L.settle(p, 1200); };
async function answerAll(p) {
  await openInspection(p, 'I-0008');
  const n = await p.locator('.mx-name-answerCompliant').count();
  for (let i = 0; i < n; i++) { await p.locator('.mx-name-answerCompliant').nth(i).click(); await L.settle(p, 350); }
}

module.exports = (T, TAGS) => {
  for (const id of ['T-501', 'T-503', 'T-504', 'T-505', 'T-506', 'T-507']) TAGS[id] = { serial: true };

  T['T-501'] = async () => {
    await start(); const s = await signIn('inspector.tomas'); const p = s.page;
    const run = (n, f) => L.step('T-501', 'take a sample and hand it in', n, p, f);
    await run('name of 101 characters and a future time refused, typed text stays', async () => {
      await openInspection(p, 'I-0008'); await clickBtn(p, 'Take sample');
      const name = 'x'.repeat(101); const f = h.field(p, 'ProductName'); await f.fill(name); await p.waitForTimeout(400);
      const typed = (await f.inputValue()).length;
      const at = h.field(p, 'TakenAt'); await at.fill('26 Dec 2099 10:00'); await at.press('Tab'); await p.waitForTimeout(300);
      await dlg(p).getByText('LISTERIA').click(); await save(p);
      const t = await text(p, '.modal-dialog'); const still = await h.isOpen(p); const kept = await h.field(p, 'ProductName').inputValue(); await closeAll(p);
      return all([still, 'the form closed'], [/future/i.test(t), 'no message about the future time: ' + t.slice(0, 200)], [typed === 100 || /100 characters/.test(t), '101 characters accepted'], [kept.length >= 100, 'typed name lost']);
    });
    await run('S-0003 is New', async () => { await take(p, 'Fresh tuna'); await openSample(p, 'I-0008', 'S-0003'); return all([(await chip(p)) === 'New', 'state ' + await chip(p)], [(await requests()).length === 0, 'sent already']); });
    await run('hand in: Sent, reference, one Accepted line, one request at the mock', async () => {
      await clickBtn(p, 'Hand in'); await L.settle(p, 1500);
      const r = await requests(); const o = await outcomes(p); const ref = await label(p, 'dataCard', 'Laboratory reference');
      return all([(await chip(p)) === 'Sent', 'state ' + await chip(p)], [/^LAB-/.test(ref), 'reference ' + ref], [o.length === 1 && o[0] === 'Accepted', 'log ' + o], [r.length === 1 && JSON.stringify(r[0]).includes('E-006') && JSON.stringify(r[0]).includes('S-0003'), 'requests at the mock: ' + JSON.stringify(r).slice(0, 300)], [!(await p.getByRole('button', { name: 'Hand in', exact: true }).count()), 'Hand in still offered']);
    });
    let first;
    await run('second sample rejected with the message of the laboratory', async () => {
      await mode('reject'); await take(p, 'Smoked eel'); await openSample(p, 'I-0008', 'S-0004'); await clickBtn(p, 'Hand in'); await L.settle(p, 1500);
      const r = await requests(); first = r[r.length - 1]; const e = await label(p, 'dataCard', 'Last error');
      return all([(await chip(p)) === 'Rejected', 'state ' + await chip(p)], [e && e !== 'none', 'last error ' + e], [(await outcomes(p))[0] === 'Rejected', 'log ' + await outcomes(p)]);
    });
    await run('correct and hand in again: Sent, new request id, attempts 1', async () => {
      await mode('normal'); await clickBtn(p, 'Edit sample'); await fillField(p, 'ProductName', 'Smoked eel fillet'); await save(p);
      await clickBtn(p, 'Hand in'); await L.settle(p, 1500); const r = await requests(); const last = r[r.length - 1]; const id = x => (JSON.stringify(x).match(/"requestId": ?"([^"]+)"/) || JSON.stringify(x).match(/requestId[^a-z0-9]+([a-z0-9-]{20,})/i) || [])[1];
      return all([(await chip(p)) === 'Sent', 'state ' + await chip(p)], [id(first) && id(last) && id(first) !== id(last), `request ids ${id(first)} / ${id(last)}`], [(await label(p, 'dataCard', 'Attempts')) === '1', 'attempts ' + await label(p, 'dataCard', 'Attempts')], [/Smoked eel fillet/.test(JSON.stringify(last)), 'old name sent']);
    });
    await L.logout(s);
    await L.step('T-501', 'take a sample and hand it in', 'audit lines Taken and Handed in', (await signIn('auditor.selma')).page, async () => { await L.stop(); await L.start(); const a = (await auditLines()).filter(r => r[3] === 'S-0003'); return all([a.length === 2 && a[0][4] === 'Handed in' && a[1][4] === 'Taken', JSON.stringify(a)]); });
  };

  T['T-503'] = async () => {
    await start(); const s = await signIn('inspector.tomas'); const p = s.page;
    const run = (n, f) => L.step('T-503', 'laboratory down, then up', n, p, f);
    await take(p, 'Fresh tuna'); await openSample(p, 'I-0008', 'S-0003'); let id;
    await run('hand in with the laboratory failing: Retry', async () => { await mode('failing'); await clickBtn(p, 'Hand in'); await L.settle(p, 1500); return all([(await chip(p)) === 'Retry', 'state ' + await chip(p)], [(await outcomes(p))[0] === 'Technical failure', 'log ' + await outcomes(p)]); });
    await run('three synchronisations: Failed after 4 attempts, 4 lines', async () => {
      for (let i = 0; i < 3; i++) { await clickBtn(p, 'Synchronise with laboratory'); await L.settle(p, 1200); await closeAll(p); }
      const o = (await log(p)).filter(r => r[1] === 'Hand in sample'); const r = await requests(); id = r.map(x => JSON.stringify(x).match(/"requestId": ?"([^"]+)"/)).filter(Boolean).map(m => m[1]);
      return all([(await chip(p)) === 'Failed', 'state ' + await chip(p)], [o.length === 4, o.length + ' lines'], [o.map(r => r[2]).sort().join() === '1,2,3,4', 'attempts ' + o.map(r => r[2])]);
    });
    await run('a fourth synchronisation does not try again', async () => {
      if (await p.getByRole('button', { name: 'Synchronise with laboratory', exact: true }).count()) { await clickBtn(p, 'Synchronise with laboratory'); await closeAll(p); }
      const o = (await log(p)).filter(r => r[1] === 'Hand in sample'); return all([(await chip(p)) === 'Failed' && o.length === 4, `${await chip(p)}, ${o.length} lines`]);
    });
    await L.logout(s); const c = await signIn('lead.celia');
    await L.step('T-503', 'laboratory down, then up', 'the lead hands in again: Sent, attempts 1, same request id', c.page, async () => {
      await mode('normal'); await openSample(c.page, 'I-0008', 'S-0003'); await clickBtn(c.page, 'Hand in'); await L.settle(c.page, 1500);
      const r = JSON.stringify(await requests()); const ids = new Set([...r.matchAll(/S-0003/g)].length ? [...r.matchAll(/"requestId\\?": ?\\?"([^"\\]+)/g)].map(m => m[1]) : []);
      return all([(await chip(c.page)) === 'Sent', 'state ' + await chip(c.page)], [(await label(c.page, 'dataCard', 'Attempts')) === '1', 'attempts ' + await label(c.page, 'dataCard', 'Attempts')], [ids.size === 1, ids.size + ' request ids: ' + r.slice(0, 200)]);
    });
    await L.logout(c); const s2 = await signIn('inspector.tomas');
    await L.step('T-503', 'laboratory down, then up', 'slow laboratory: Retry shown within 10 seconds', s2.page, async () => {
      await take(s2.page, 'Mackerel'); await openSample(s2.page, 'I-0008', 'S-0004'); await mode('slow', { slowSeconds: 8 }); const t0 = Date.now();
      await s2.page.getByRole('button', { name: 'Hand in', exact: true }).click(); await s2.page.locator('.sp-title').getByText('Retry', { exact: true }).waitFor({ timeout: 12000 }).catch(() => {}); const ms = Date.now() - t0;
      return all([(await chip(s2.page)) === 'Retry', 'state ' + await chip(s2.page)], [ms < 10000, ms + ' ms']);
    });
    await L.step('T-503', 'laboratory down, then up', 'the retry is accepted as the same request: Sent', s2.page, async () => { await mode('normal'); await clickBtn(s2.page, 'Synchronise with laboratory'); await L.settle(s2.page, 1500); await closeAll(s2.page); return all([(await chip(s2.page)) === 'Sent', 'state ' + await chip(s2.page)]); });
    await L.logout(s2);
  };

  T['T-504'] = async () => {
    await start(); const s = await signIn('inspector.tomas'); const p = s.page;
    await L.step('T-504', 'a failed test lowers the score', 'submitted with S-0002 waiting: 100.0, A', p, async () => { await answerAll(p); await submit(p); await closeAll(p); const t = await text(p); return all([/Submitted/.test(t), 'not submitted'], [/100\.0/.test(t), 'no 100.0'], [/Rating \| A/.test(t), 'rating: ' + (t.match(/Rating \| [^|]*/) || [])[0]]); });
    await L.logout(s); const c = await signIn('lead.celia'); const q = c.page; const run = (n, f) => L.step('T-504', 'a failed test lowers the score', n, q, f);
    await run('approve refused while S-0002 waits', async () => { await openInspection(q, 'I-0008'); const b = q.getByRole('button', { name: 'Approve', exact: true }); if (!(await b.count())) return /sample/i.test(await text(q)) || 'no Approve button and no reason'; await b.first().click(); await L.settle(q, 900); const e = await text(q, '.modal-dialog').catch(() => ''); await closeAll(q); await openInspection(q, 'I-0008'); return all([/sample/i.test(e), 'message: ' + e], [/Submitted/.test(await text(q)), 'approved']); });
    await run('FAIL received: Completed, 90.0, C', async () => { await ctl('complete', { sampleNumber: 'S-0002', result: 'FAIL' }); await openSample(q, 'I-0008', 'S-0002'); await clickBtn(q, 'Synchronise with laboratory'); await L.settle(q, 1500); await closeAll(q); const st = await chip(q); await openInspection(q, 'I-0008'); const t = await text(q); return all([st === 'Completed', 'sample ' + st], [/90\.0/.test(t), 'no 90.0'], [/Rating \| C/.test(t), 'rating: ' + (t.match(/Rating \| [^|]*/) || [])[0]]); });
    await run('approve: Critical action for the failed test and a follow-up', async () => {
      await clickBtn(q, 'Approve'); await L.settle(q, 1500); const y = q.locator('.modal-dialog .btn-primary'); if (await y.count()) { await y.last().click(); await L.settle(q, 1500); } await closeAll(q); const t = await text(q); await L.goto(q, 'inspections'); const g = await text(q, '.mx-name-inspectionGrid');
      return all([/Approved/.test(t), 'not approved'], [/Failed laboratory test: Smoked salmon/.test(t), 'no action: ' + t.slice(0, 400)], [/Critical/.test(t), 'not Critical'], [/I-0011 \|[^I]*Grand Regent Hotel[^I]*Follow-up/.test(g), 'no follow-up: ' + g.slice(0, 300)]);
    });
    await L.logout(c);
  };

  T['T-505'] = async () => {
    await start(); const s = await signIn('inspector.tomas'); const p = s.page;
    await take(p, 'Fresh tuna'); await openSample(p, 'I-0008', 'S-0003'); await clickBtn(p, 'Hand in'); await L.settle(p, 1500); await L.logout(s);
    await ctl('complete', { sampleNumber: 'S-0003', result: 'PASS' }); await ctl('complete', { sampleNumber: 'S-0003', result: 'FAIL' }); await ctl('complete', { sampleNumber: 'S-0002', result: 'PASS' });
    const w = await signIn('admin.wanda', 'laboratory-log'); const q = w.page; const run = (n, f) => L.step('T-505', 'bad and repeated results', n, q, f);
    const events = async () => (await gridRows(q, 'labLogGrid')).filter(r => r[1] === 'Fetch results' && r[2]);   // time, call, sample, attempt, outcome, status, detail
    await run('Processed, Ignored, Processed', async () => { await clickBtn(q, 'Synchronise with laboratory'); await L.settle(q, 1500); await closeAll(q); const e = (await events()).map(r => r[2] + ' ' + r[4]).sort(); return all([e.join() === 'S-0002 Processed,S-0003 Ignored,S-0003 Processed', e.join()]); });
    await run('nothing new: no lines for results', async () => { const n = (await events()).length; await clickBtn(q, 'Synchronise with laboratory'); await L.settle(q, 1500); await closeAll(q); return all([(await events()).length === n, `${n} then ${(await events()).length}`]); });
    await run('duplicates are recognised', async () => { await mode('duplicate'); await clickBtn(q, 'Synchronise with laboratory'); await L.settle(q, 2000); await closeAll(q); const e = (await events()).map(r => r[4]); return all([e.filter(x => x === 'Duplicate').length === 6, 'duplicates ' + e.join()], [e.filter(x => x === 'Processed').length === 2, 'processed again: ' + e.join()]); });
    await L.logout(w); const c = await signIn('lead.celia');
    await L.step('T-505', 'bad and repeated results', 'S-0003 stays PASS, S-0002 completed', c.page, async () => { await openSample(c.page, 'I-0008', 'S-0003'); const a = await text(c.page, '.mx-name-resultCard'); await openSample(c.page, 'I-0008', 'S-0002'); const b = await text(c.page, '.mx-name-resultCard'); return all([/PASS/i.test(a) && !/FAIL/i.test(a), a], [/PASS/i.test(b), b]); });
    await L.logout(c); await mode('normal');
  };

  T['T-506'] = async () => {
    await start(); const s = await signIn('inspector.tomas'); const p = s.page; const run = (n, f) => L.step('T-506', 'cancel samples', n, p, f);
    await take(p, 'Fresh tuna'); await mode('failing'); await openSample(p, 'I-0008', 'S-0003'); await clickBtn(p, 'Hand in'); await L.settle(p, 1500);
    await run('a Retry sample without a reason refused', async () => { await clickBtn(p, 'Cancel sample'); await clickBtn(p, 'Cancel sample', dlg(p)); const open = await h.isOpen(p); const t = await text(p, '.modal-dialog'); return all([open && /reason/i.test(t) && /Enter/.test(t), t]); });
    await run('with a reason Cancelled, and final', async () => { await fillField(p, 'Reason', 'Taken from the wrong shelf'); await save(p, 'Cancel sample'); await L.settle(p, 1000); const n = await p.getByRole('button', { name: /^(Hand in|Edit sample|Cancel sample)$/ }).count(); return all([(await chip(p)) === 'Cancelled', 'state ' + await chip(p)], [n === 0, n + ' buttons left'], [/wrong shelf/.test(await text(p)), 'reason not shown']); });
    await run('a New sample blocks submitting', async () => { await take(p, 'Mussels'); await answerAll(p); await submit(p); const e = await text(p, '.modal-dialog').catch(() => ''); await closeAll(p); await openInspection(p, 'I-0008'); return all([/sample/i.test(e), 'message: ' + e], [/In progress/.test(await text(p)), 'submitted with a New sample']); });
    await L.logout(s); const c = await signIn('lead.celia');
    await L.step('T-506', 'cancel samples', 'cancelling I-0008 cancels the New sample, the Sent one waits', c.page, async () => {
      const q = c.page; await openInspection(q, 'I-0008'); await clickBtn(q, 'Cancel inspection'); await fillField(q, 'Reason', 'Building closed'); await save(q, 'Cancel inspection'); await L.settle(q, 1200); await closeAll(q);
      const x = query("//Laboratory.Sample[SampleNumber='S-0004']"), y = query("//Laboratory.Sample[SampleNumber='S-0002']");
      return all([/Cancelled/.test(await text(q)), 'inspection not cancelled'], [/Cancelled/.test(x) && /Inspection cancelled/.test(x), x.slice(0, 300)], [/Sent/.test(y), y.slice(0, 300)]);
    });
    await L.logout(c); await mode('normal');
  };

  T['T-507'] = async () => {
    // "Laboratory stopped" is played with an address nobody listens on, so that the shared mock keeps running.
    await start(); const w = await signIn('admin.wanda', 'administration'); const q = w.page; const run = (n, pg, f) => L.step('T-507', 'laboratory stopped', n, pg, f);
    const setUrl = async url => { await L.goto(q, 'administration'); await clickBtn(q, 'Change settings'); await fillField(q, 'LabBaseUrl', url); await save(q); return !(await h.isOpen(q)); };
    await run('another laboratory address is saved', q, async () => (await setUrl('http://localhost:9099')) || 'settings not saved');
    const s = await signIn('inspector.tomas'); const p = s.page;
    await run('hand in gives Retry, no error', p, async () => { await take(p, 'Fresh tuna'); await openSample(p, 'I-0008', 'S-0003'); await clickBtn(p, 'Hand in'); await L.settle(p, 1500); return all([(await chip(p)) === 'Retry', 'state ' + await chip(p)], [/No connection/.test(await label(p, 'dataCard', 'Last error')), await label(p, 'dataCard', 'Last error')], [!/error occurred/i.test(String(await msg(p))), 'error box']); });
    await run('synchronise says that fetching results failed, sequence stays', p, async () => { const before = query('//Laboratory.LabState'); await clickBtn(p, 'Synchronise with laboratory'); await L.settle(p, 1500); const m = await text(p, '.modal-dialog').catch(() => ''); await closeAll(p); const seq = x => (x.match(/LastSequence[^0-9]*([0-9]+)/) || [])[1]; return all([/fetching results failed/i.test(m), 'message: ' + m], [seq(before) === seq(query('//Laboratory.LabState')), 'sequence changed']); });
    await run('the administrator reads the log', q, async () => { await L.goto(q, 'laboratory-log'); const g = await gridRows(q, 'labLogGrid'); return all([g.length >= 3, g.length + ' lines'], [g.some(r => /No connection/.test(r[6]) && r[5] === ''), 'no line without HTTP status']); });
    await run('address back: Sent at the next synchronisation', p, async () => { if (!(await setUrl('http://localhost:9090'))) return 'settings not saved'; await clickBtn(p, 'Synchronise with laboratory'); await L.settle(p, 1500); await closeAll(p); return all([(await chip(p)) === 'Sent', 'state ' + await chip(p)]); });
    await L.logout(s); await L.logout(w);
  };
};
