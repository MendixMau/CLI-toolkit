// Security and robustness journeys (TEST-PLAN T-801, 803, 805..809, 811). Expectations come from sources/SPEC.md
// (BR-03, 04, 06, 19, 50, 51, state tables 5.x). T-812 (empty database) and T-813 (restart) are not in this file.
const h = require('../helpers.js');
const { L, fresh, query, signIn, auditLines, gridRows, clickBtn, fillField, save, dlg, closeAll, msg, text } = h;
const step = L.step;
const wait = (p, ms = 900) => L.settle(p, ms);
const all = (...c) => { const bad = c.filter(x => !x[0]).map(x => x[1]); return bad.length ? bad.join('; ') : true; };
const count = (x, user) => {
  const out = query(x, user);
  if (!/\(value/.test(out)) throw new Error('query failed: ' + out.slice(0, 200));
  return (out.match(/\(row /g) || []).length;
};
const attr = (x, name) => (new RegExp(`\\("${name}" "([^"]*)"\\)`).exec(query(x)) || [])[1];
const insp = n => `//Inspections.Inspection[InspectionNumber='${n}']`;
const act = n => `//Inspections.CorrectiveAction[ActionNumber='${n}']`;
const pen = n => `//Penalties.Penalty[PenaltyNumber='${n}']`;

// ---- page helpers
const link = (p, widget, key) => p.locator(`.mx-name-${widget}`).filter({ hasText: key }).first();
async function open(p, route, widget, key) { await L.goto(p, route); await link(p, widget, key).click(); await wait(p, 1200); }
const openInsp = (p, n) => open(p, 'inspections', 'openInspection', n);
const openAct = (p, n) => open(p, 'actions', 'openAction', n);
const openPen = (p, n) => open(p, 'penalties', 'openPenalty', n);
const openEst = async (p, code) => { await L.goto(p, 'establishments'); await p.getByText(code, { exact: true }).first().click(); await wait(p, 1200); };
const button = (p, name) => p.getByRole('button', { name, exact: true }).locator('visible=true').first();
const dlgButton = (p, name) => dlg(p).getByRole('button', { name, exact: true });
const confirmBtn = p => dlg(p).locator('.btn-primary, .btn-danger').last();
const press = async (p, name) => { await button(p, name).click(); await wait(p); };
const fillIn = async (p, widget, value) => { await dlg(p).locator(`.mx-name-${widget}`).locator('input, textarea').first().fill(value); await p.keyboard.press('Tab'); await p.waitForTimeout(500); };
// Two clicks in the same task: the fastest double press there is.
const doublePress = async (loc, p) => { await loc.evaluate(b => { b.click(); b.click(); }); await wait(p, 2500); };
const errorPopup = async p => /An error occurred/i.test(await msg(p));
async function answerAll(p, n) {
  await openInsp(p, n); await press(p, 'Start inspection'); await closeAll(p); await openInsp(p, n);
  const c = await p.locator('.mx-name-answerCompliant').count();
  for (let i = 0; i < c; i++) { await p.locator('.mx-name-answerCompliant').nth(i).click(); await wait(p, 350); }
}
// audit lines of one record, newest first: [time, user, kind, number, event, old, new, detail]
const linesOf = async num => (await auditLines()).filter(r => r[3] === num);
const events = (l, e) => l.filter(r => r[4] === e);

// ---- /xas/ (the client's own channel). Every call carries the session's CSRF token.
const api = (p, body) => p.evaluate(async b => {
  const tok = window.mx && mx.session && mx.session.sessionData && mx.session.sessionData.csrftoken;
  const r = await fetch('/xas/', { method: 'POST', headers: Object.assign({ 'Content-Type': 'application/json' }, tok ? { 'X-Csrf-Token': tok } : {}), body: b });
  return { status: r.status, text: await r.text() };
}, typeof body === 'string' ? body : JSON.stringify(body));
// Everything the client sends and receives on /xas/ while f runs.
async function capture(p, f) {
  const calls = []; const pending = [];
  const on = res => {
    if (!res.url().includes('/xas/')) return;
    pending.push((async () => { calls.push({ body: res.request().postData() || '', status: res.status(), text: await res.text().catch(() => '') }); })());
  };
  p.on('response', on);
  try { await f(); await wait(p); } finally { p.off('response', on); await Promise.all(pending); }
  return calls;
}
const objects = calls => calls.flatMap(c => { try { return JSON.parse(c.text).objects || []; } catch (e) { return []; } });
const value = (o, a) => o.attributes && o.attributes[a] && o.attributes[a].value;
const operation = calls => calls.find(c => /"action":"runtimeOperation"/.test(c.body));

module.exports = (T, TAGS) => {
  for (const id of ['T-801', 'T-803', 'T-805', 'T-806', 'T-807', 'T-808', 'T-809', 'T-811']) TAGS[id] = { serial: true };

  T['T-801'] = async () => {
    await fresh();
    const inspections = { 'inspector.ravi': 5, 'inspector.elke': 4, 'inspector.yuna': 2, 'inspector.tomas': 4, 'lead.amara': 6, 'lead.bjorn': 4, 'legal.fenna': 6, 'legal.hugo': 5, 'auditor.selma': 10, 'admin.wanda': 0 };
    const actions = { 'contact.petra': 8, 'inspector.ravi': 5, 'inspector.yuna': 5, 'legal.hugo': 7, 'legal.fenna': 10 };
    for (const [user, want] of Object.entries(inspections)) {
      const s = await signIn(user); const p = s.page;
      await step('T-801', 'inspection rows', user, p, async () => {
        const q = count('//Inspections.Inspection', user);
        await L.goto(p, 'inspections');
        if (user === 'admin.wanda') return all([q === 0, `query gives ${q} rows`], [(await p.locator('.mx-name-inspectionGrid').count()) === 0, 'inspection grid shown to the administrator']);
        const nums = async () => (await gridRows(p, 'inspectionGrid')).map(r => r[0]).filter(x => /^I-\d{4}$/.test(x));
        const rows = await nums();
        await p.getByPlaceholder('Search number').fill('I-00'); await wait(p, 1500);
        const found = await nums();
        return all([q === want, `query as user: ${q}, expected ${want}`], [rows.length === want, `page lists ${rows.length} (${rows}), expected ${want}`], [found.length === want, `search finds ${found.length}`]);
      });
      await L.logout(s);
    }
    for (const [user, want] of Object.entries(actions)) {
      const s = await signIn(user); const p = s.page;
      await step('T-801', 'action list', user, p, async () => {
        const q = count('//Inspections.CorrectiveAction', user);
        await L.goto(p, 'actions');
        const rows = (await gridRows(p, 'actionGrid')).filter(r => /^A-\d{4}$/.test(r[0]));
        return all([q === want, `query as user: ${q}, expected ${want}`], [rows.length === want, `page lists ${rows.length}, expected ${want}`]);
      });
      await L.logout(s);
    }
    const s = await signIn('legal.hugo'); const p = s.page;
    await step('T-801', 'conflict', 'hugo never finds E-006 penalties or inspections', p, async () => {
      const q = count(pen('P-0003'), 'legal.hugo');
      await L.goto(p, 'penalties'); const rows = await gridRows(p, 'penaltyGrid');
      await p.getByPlaceholder('Search number').fill('P-0003'); await wait(p, 1500);
      const found = (await gridRows(p, 'penaltyGrid')).filter(r => /P-0003/.test(r[0]));
      await L.goto(p, 'inspections'); await p.getByPlaceholder('Search establishment').fill('Grand Regent'); await wait(p, 1500);
      const ins = (await gridRows(p, 'inspectionGrid')).filter(r => /^I-/.test(r[0]));
      return all([q === 0, 'P-0003 readable'], [rows.some(r => /P-0001/.test(r[0])) && !rows.some(r => /P-0003|Grand Regent/.test(r.join(' '))), 'penalty list: ' + JSON.stringify(rows)],
        [!found.length, 'search finds P-0003'], [!ins.length, 'inspections of E-006 found: ' + JSON.stringify(ins)]);
    });
    await L.logout(s);
  };

  T['T-803'] = async () => {
    await fresh();
    // ---- reads: the ids are taken from what the rightful user's own client receives
    const ids = {};
    {
      const a = await signIn('lead.amara'); const p = a.page;
      const c1 = objects(await capture(p, () => openInsp(p, 'I-0004')));
      ids['I-0004'] = (c1.find(o => value(o, 'InspectionNumber') === 'I-0004') || {}).guid;
      ids['answer of I-0004'] = (c1.find(o => o.objectType === 'Inspections.Answer') || {}).guid;
      await L.logout(a);
      const v = await signIn('auditor.selma'); const q = v.page;
      const c2 = objects(await capture(q, () => openInsp(q, 'I-0007')));
      ids['S-0001'] = (c2.find(o => value(o, 'SampleNumber') === 'S-0001') || {}).guid;
      const c3 = objects(await capture(q, () => openPen(q, 'P-0002')));
      ids['P-0002'] = (c3.find(o => value(o, 'PenaltyNumber') === 'P-0002') || {}).guid;
      await L.logout(v);
    }
    const byId = id => ({ action: 'retrieve_by_ids', params: { ids: [id], schema: {} } });
    const reads = r => { try { return (JSON.parse(r.text).objects || []).length; } catch (e) { return 0; } };
    // CSV file of lead.amara (the download itself is held back, so the file stays on the server)
    const a = await signIn('lead.amara', 'export');
    await a.page.route(/\/xas\//, async r => {
      const res = await r.fetch(); let j; try { j = await res.json(); } catch (e) { return r.fulfill({ response: res }); }
      if ((j.objects || []).some(o => /CsvExport/.test(o.objectType))) delete j.instructions;
      return r.fulfill({ response: res, json: j });
    });
    const csvCalls = await capture(a.page, () => press(a.page, 'Download CSV'));
    ids.csv = (objects(csvCalls).find(o => /CsvExport/.test(o.objectType)) || {}).guid;
    await step('T-803', 'reads', 'ids found and readable by the rightful user', a.page, async () => {
      const missing = Object.entries(ids).filter(x => !x[1]).map(x => x[0]);
      if (missing.length) return 'no id for ' + missing;
      const bad = [];
      for (const k of ['I-0004', 'answer of I-0004']) if (!reads(await api(a.page, byId(ids[k])))) bad.push(k);
      const v = await signIn('auditor.selma');
      for (const k of ['I-0004', 'answer of I-0004', 'S-0001', 'P-0002']) if (!reads(await api(v.page, byId(ids[k])))) bad.push('auditor ' + k);
      await L.logout(v);
      return !bad.length || 'positive control: not readable: ' + bad;
    });
    const hidden = { 'contact.oliver': ['I-0004', 'answer of I-0004', 'S-0001', 'P-0002', 'csv'], 'inspector.yuna': ['I-0004', 'answer of I-0004', 'S-0001', 'P-0002', 'csv'], 'admin.wanda': ['I-0004', 'answer of I-0004', 'S-0001', 'P-0002', 'csv'], 'auditor.viktor': ['csv'] };
    for (const [user, keys] of Object.entries(hidden)) {
      const s = await signIn(user);
      await step('T-803', 'reads', 'not readable by ' + user, s.page, async () => {
        const got = [];
        for (const k of keys) {
          if (reads(await api(s.page, byId(ids[k])))) got.push(k);
          if (k === 'csv') { const f = await s.page.evaluate(async g => { const r = await fetch('/file?guid=' + g); return { status: r.status, body: (await r.text()).slice(0, 300) }; }, ids.csv); if (f.status === 200 && /I-00\d\d/.test(f.body)) got.push('csv download'); }
        }
        return !got.length || 'returned to ' + user + ': ' + got;
      });
      await L.logout(s);
    }
    await a.page.unroute(/\/xas\//);
    await step('T-803', 'reads', 'amara downloads her own CSV (positive control)', a.page, async () => {
      const f = await a.page.evaluate(async g => { const r = await fetch('/file?guid=' + g); return { status: r.status, body: (await r.text()).slice(0, 300) }; }, ids.csv);
      return (f.status === 200 && /I-00\d\d/.test(f.body)) || `status ${f.status}: ${f.body.slice(0, 100)}`;
    });
    await L.logout(a);

    // ---- writes: record the call of the rightful user, put the data back, replay it as others, then as the rightful user
    const writes = [
      { name: 'approve I-0007', right: 'lead.celia', wrong: ['contact.oliver', 'inspector.yuna', 'auditor.viktor', 'admin.wanda', 'lead.amara'],
        state: () => attr(insp('I-0007'), 'State'), before: 'Submitted', after: 'Approved',
        ui: async p => { await openInsp(p, 'I-0007'); await press(p, 'Approve'); return () => confirmBtn(p).click(); } },
      { name: 'verify A-0004', right: 'inspector.ravi', wrong: ['contact.oliver', 'contact.petra', 'inspector.yuna', 'auditor.viktor', 'admin.wanda'],
        state: () => attr(act('A-0004'), 'State'), before: 'Reported', after: 'Verified',
        ui: async p => { await openAct(p, 'A-0004'); await press(p, 'Verify'); return () => confirmBtn(p).click(); } },
      { name: 'save establishment E-001', right: 'lead.amara', wrong: ['contact.oliver', 'inspector.yuna', 'auditor.viktor', 'admin.wanda', 'lead.celia'],
        state: () => attr("//Establishments.Establishment[Code='E-001']", 'Name'), before: 'Golden Ladle Bistro', after: 'Golden Ladle Changed',
        ui: async p => { await openEst(p, 'E-001'); await press(p, 'Edit'); await fillIn(p, 'inName', 'Golden Ladle Changed'); return () => dlgButton(p, 'Save').click(); } },
      { name: 'daily run', right: 'admin.wanda', wrong: ['contact.oliver', 'inspector.yuna', 'auditor.viktor', 'lead.amara', 'legal.fenna'],
        state: () => attr(act('A-0003'), 'State'), before: 'Open', after: 'Overdue',
        ui: async p => { await L.goto(p, 'daily-processing'); return () => button(p, 'Run daily processing').click(); } },
    ];
    for (const w of writes) {
      await fresh();
      let s = await signIn(w.right); let body;
      const go = await w.ui(s.page);
      body = (operation(await capture(s.page, go)) || {}).body;
      const recorded = w.state();
      const signed = /"hash":/.test(body || '');
      await fresh();
      for (const user of w.wrong) {
        const u = await signIn(user);
        await step('T-803', w.name, 'refused for ' + user, u.page, async () => {
          if (!body || recorded !== w.after) return `harness: the call of ${w.right} was not recorded (state ${recorded})`;
          const r = await api(u.page, body);
          return w.state() === w.before || `status ${r.status}, state is now ${w.state()}`;
        });
        await L.logout(u);
      }
      await fresh();
      s = await signIn(w.right);
      await step('T-803', w.name, 'the same call works for ' + w.right, s.page, async () => {
        const anon = await L.browser().newContext(); const ap = await anon.newPage();
        await ap.goto(L.BASE + '/login.html'); const x = await api(ap, body); await anon.close();
        if (w.state() !== w.before) return `anonymous call (status ${x.status}) changed the data`;
        let send = body;
        if (signed) {   // hold this session's own call back, then send it by hand
          const press2 = await w.ui(s.page);
          await s.page.route(/\/xas\//, r => { if (/"action":"runtimeOperation"/.test(r.request().postData() || '') && /validationGuids/.test(r.request().postData())) { send = r.request().postData(); return r.abort(); } return r.continue(); });
          await press2(); await wait(s.page, 1500); await s.page.unroute(/\/xas\//);
          if (w.state() !== w.before) return 'harness: the held call still changed the data';
        }
        const r = await api(s.page, send);
        return w.state() === w.after || `status ${r.status} ${r.text.slice(0, 200)}; state ${w.state()}`;
      });
      await L.logout(s);
    }

    // ---- crafted writes: another state or actor sent along
    await fresh();
    const r = await signIn('inspector.ravi'); const p = r.page;
    await openAct(p, 'A-0004'); await press(p, 'Verify');
    const calls = await capture(p, () => confirmBtn(p).click());
    const body = (operation(calls) || {}).body;
    await fresh();
    const s = await signIn('inspector.ravi', 'actions');
    await step('T-803', 'crafted', 'commit of State by the client is refused', s.page, async () => {
      if (!body) return 'harness: no verify call recorded';
      const id = JSON.parse(body).params.Action.guid;
      const res = await api(s.page, { action: 'commit', params: { guids: [id] }, changes: { [id]: { State: { value: 'Verified' } } }, objects: [] });
      const st = attr(act('A-0004'), 'State');
      return st === 'Reported' || `status ${res.status}, A-0004 is ${st}`;
    });
    await step('T-803', 'crafted', 'changes sent with a real call are ignored, audit names ravi', s.page, async () => {
      const b = JSON.parse(body); const id = b.params.Action.guid;
      b.changes = { [id]: { State: { value: 'Open' }, Deadline: { value: 0 }, Description: { value: 'forged' } } };
      b.params.ActingUser = 'lead.amara';
      const res = await api(s.page, b);
      const st = attr(act('A-0004'), 'State'); const d = attr(act('A-0004'), 'Description');
      const l = events(await linesOf('A-0004'), 'Verified');
      return all([d !== 'forged', `status ${res.status}: the forged description was stored`], [st === 'Reported' ? res.status !== 200 : st === 'Verified', 'state ' + st],
        [st === 'Reported' || (l.length === 1 && l[0][1] === 'inspector.ravi'), 'audit: ' + JSON.stringify(l)]);
    });
    await L.logout(s);
  };

  T['T-805'] = async () => {
    const run = (n, p, f) => step('T-805', 'double press', n, p, f);
    await fresh();
    let s = await signIn('inspector.ravi'); let p = s.page;
    await answerAll(p, 'I-0006'); await press(p, 'Submit inspection');
    await run('Submit', p, async () => {
      await doublePress(dlgButton(p, 'Submit'), p); const m = await msg(p);
      const l = events(await linesOf('I-0006'), 'Submitted');
      return all([attr(insp('I-0006'), 'State') === 'Submitted', 'state'], [l.length === 1, l.length + ' Submitted lines'], [!/An error occurred/.test(m), 'error pop-up']);
    });
    await L.logout(s);

    s = await signIn('lead.celia'); p = s.page;
    await openInsp(p, 'I-0007'); await press(p, 'Approve');
    await run('Approve', p, async () => {
      await doublePress(confirmBtn(p), p); const bad = await errorPopup(p);
      const l = events(await linesOf('I-0007'), 'Approved');
      const n = count("//Inspections.CorrectiveAction[Inspections.CorrectiveAction_Inspection/Inspections.Inspection/InspectionNumber='I-0007']");
      return all([l.length === 1, l.length + ' Approved lines'], [n === 1, n + ' actions for I-0007, expected 1 (Q5)'], [!bad, 'error pop-up']);
    });
    await L.logout(s);

    s = await signIn('inspector.tomas'); p = s.page;
    const product = 'Double ' + Date.now();
    await openInsp(p, 'I-0008'); await press(p, 'Take sample');
    await fillField(p, 'ProductName', product); await dlg(p).getByText('LISTERIA').click(); await save(p);
    await openInsp(p, 'I-0008');
    const openNew = async () => { await p.locator('li').filter({ hasText: product }).last().locator('.mx-name-openSample').click(); await wait(p, 1200); };
    await openNew();
    await run('Hand in', p, async () => {
      await doublePress(button(p, 'Hand in'), p); const bad = await errorPopup(p);
      const sent = (await (await fetch('http://127.0.0.1:9090/control/requests')).json()).requests.filter(r => JSON.stringify(r).includes(product));
      const idsSent = new Set(sent.map(r => (/"requestId"\s*:\s*"([^"]+)"/.exec(JSON.stringify(r)) || [])[1]));
      const x = `//Laboratory.Sample[ProductName='${product}']`;
      const num = attr(x, 'SampleNumber');
      const lab = (await gridRows(p, 'sampleLog')).length;
      return all([count(x) === 1, 'samples: ' + count(x)], [sent.length === 1 && idsSent.size === 1, `${sent.length} requests at the laboratory, ${idsSent.size} request ids (${num})`], [lab === 1, lab + ' log lines'], [!bad, 'error pop-up']);
    });
    await L.logout(s);

    s = await signIn('contact.petra'); p = s.page;
    await openAct(p, 'A-0005'); await press(p, 'Report as done'); await fillIn(p, 'inNote', 'Labels fixed');
    await run('Report done', p, async () => {
      await doublePress(dlgButton(p, 'Report as done'), p); const m = await msg(p);
      const l = events(await linesOf('A-0005'), 'Reported done');
      return all([attr(act('A-0005'), 'State') === 'Reported', 'state ' + attr(act('A-0005'), 'State')], [l.length === 1, l.length + ' "Reported done" lines: ' + JSON.stringify(await linesOf('A-0005'))], [!/An error occurred/.test(m), 'error pop-up']);
    });
    await L.logout(s);
  };

  T['T-806'] = async () => {
    await fresh();
    const one = await signIn('lead.celia'); const two = await signIn('lead.celia');
    await openInsp(one.page, 'I-0007'); await openInsp(two.page, 'I-0007');
    await step('T-806', 'two tabs', 'approve in tab 2', two.page, async () => {
      await press(two.page, 'Approve'); await confirmBtn(two.page).click(); await wait(two.page, 1500);
      return attr(insp('I-0007'), 'State') === 'Approved' || 'not approved: ' + await msg(two.page);
    });
    await step('T-806', 'two tabs', 'return in tab 1: changed-record message, stays Approved', one.page, async () => {
      const p = one.page; await press(p, 'Return');
      if (await dlg(p).locator('.mx-name-inReason').count()) { await fillIn(p, 'inReason', 'Please check Q5 again'); await confirmBtn(p).click(); await wait(p, 1500); }
      const m = await msg(p); const st = attr(insp('I-0007'), 'State');
      const l = events(await linesOf('I-0007'), 'Returned');
      return all([st === 'Approved', 'state ' + st], [!l.length, 'a Returned line was written'], [/changed/i.test(m) && !/An error occurred/.test(m), 'message: ' + m]);
    });
    await L.logout(one); await L.logout(two);
  };

  T['T-807'] = async () => {
    await fresh();
    const s = await signIn('inspector.ravi'); const p = s.page;
    await answerAll(p, 'I-0006');
    await step('T-807', 'back button', 'submit, Back, submit again', p, async () => {
      await press(p, 'Submit inspection'); await dlgButton(p, 'Submit').click(); await wait(p, 1500); await closeAll(p);
      await p.goBack(); await wait(p, 1500);
      let m = await msg(p);
      if (!(await button(p, 'Submit inspection').count())) await openInsp(p, 'I-0006').catch(() => {});
      if (await button(p, 'Submit inspection').count()) { await press(p, 'Submit inspection'); if (await dlgButton(p, 'Submit').count()) { await dlgButton(p, 'Submit').click(); await wait(p, 1500); } m += ' ' + await msg(p); }
      const l = events(await linesOf('I-0006'), 'Submitted');
      return all([l.length === 1, l.length + ' Submitted lines'], [!/An error occurred/.test(m), 'error pop-up: ' + m]);
    });
    await L.logout(s);
  };

  T['T-808'] = async () => {
    await fresh();
    // route -> [page heading, the user who has the page, users who have not]
    const pages = {
      penalties: ['Penalties', 'legal.fenna', ['inspector.ravi', 'contact.oliver', 'admin.wanda']],
      dashboard: ['Dashboard', 'auditor.viktor', ['inspector.ravi', 'contact.oliver', 'admin.wanda']],
      'daily-processing': ['Daily processing', 'admin.wanda', ['inspector.ravi', 'contact.oliver']],
      checklists: ['Checklists', 'admin.wanda', ['inspector.ravi', 'contact.oliver']],
      inspections: ['Inspections', 'inspector.ravi', ['contact.oliver', 'admin.wanda']],
      export: ['Export inspections', 'lead.amara', ['inspector.ravi', 'contact.oliver', 'admin.wanda']],
      'laboratory-log': ['Laboratory log', 'admin.wanda', ['inspector.ravi', 'contact.oliver']],
      'audit-trail': ['Audit trail', 'admin.wanda', ['inspector.ravi', 'contact.oliver']],
      administration: ['Administration', 'admin.wanda', ['inspector.ravi', 'contact.oliver']],
    };
    const users = [...new Set(Object.values(pages).flatMap(v => [v[1], ...v[2]]))];
    for (const user of users) {
      const s = await signIn(user); const p = s.page;
      for (const [route, [title, right, wrong]] of Object.entries(pages)) {
        if (user !== right && !wrong.includes(user)) continue;
        const allowed = user === right;
        await step('T-808', route, (allowed ? 'shown to ' : 'not shown to ') + user, p, async () => {
          await p.goto(L.BASE + '/p/' + route, { waitUntil: 'networkidle' }); await wait(p, 1200);
          const heads = await p.locator('.region-content h1:visible').allInnerTexts();
          const shown = heads.some(x => x.trim() === title);
          if (allowed) return shown || 'positive control: heading not found, got ' + JSON.stringify(heads);
          const content = (await p.locator('.region-content').count()) ? await p.locator('.region-content').first().innerText() : '';
          return (!shown && !/P-0\d{3}|I-0\d{3}|Run daily processing|Download CSV/.test(content)) || 'page or data renders: ' + content.slice(0, 200);
        });
      }
      await L.logout(s);
    }
  };

  T['T-809'] = async () => {
    await fresh();
    const w = await signIn('admin.wanda', 'checklists'); const p = w.page;
    const openVersion = async v => { await L.goto(p, 'checklists'); await h.openRow(p, 'versionGrid', v); };
    const questions = async v => { await openVersion(v); const g = (await p.locator('.mx-name-questionEditGrid').count()) ? 'questionEditGrid' : 'questionGrid'; return (await gridRows(p, g)).map(r => r.slice(0, 5)); };
    let v1, v2, v3;
    await step('T-809', 'question', 'before: v3 has 9 questions', p, async () => {
      v1 = await questions('1'); v2 = await questions('2'); v3 = await questions('3');
      return (v1.length === 6 && v2.length === 8 && v3.length === 9) || `${v1.length}/${v2.length}/${v3.length}`;
    });
    await step('T-809', 'question', 'remove Q9 from Draft v3: only Q9 gone', p, async () => {
      await openVersion('3');
      await p.locator('.mx-name-questionEditGrid [role=row]').filter({ has: p.locator('[role=gridcell]').filter({ hasText: /^\s*Q9\s*$/ }) }).getByRole('button', { name: 'Remove', exact: true }).click(); await wait(p);
      await confirmBtn(p).click(); await wait(p, 1500);
      const a1 = await questions('1'), a2 = await questions('2'), a3 = await questions('3'); const pts = a3.reduce((s, r) => s + Number(r[4]), 0);
      return all([a3.length === 8 && pts === 83, `v3: ${a3.length} questions, ${pts} points`], [JSON.stringify(a3) === JSON.stringify(v3.filter(r => r[1] !== 'Q9')), 'other questions of v3 changed'],
        [JSON.stringify(a2) === JSON.stringify(v2), 'v2 changed'], [JSON.stringify(a1) === JSON.stringify(v1), 'v1 changed']);
    });
    const links = () => count('//Establishments.ContactLink');
    const codes = () => ['E-002', 'E-003', 'E-006'].filter(c => count(`//Establishments.ContactLink[Establishments.ContactLink_Establishment/Establishments.Establishment/Code='${c}'][Establishments.ContactLink_Profile/Core.Profile/FullName='Petra Yilmaz']`));
    await step('T-809', 'link', 'remove Petra - E-003: her other two links stay', p, async () => {
      const before = links(); const had = codes();
      if (had.length !== 3) return 'precondition: petra is linked to ' + had;
      await openEst(p, 'E-003');
      await p.locator('.mx-name-contactAdminGrid [role=row]').filter({ hasText: 'Petra Yilmaz' }).getByRole('button', { name: 'Remove', exact: true }).click(); await wait(p);
      await confirmBtn(p).click(); await wait(p, 1500);
      return all([codes().join() === 'E-002,E-006', 'petra linked to ' + codes()], [links() === before - 1, `links ${before} -> ${links()}`],
        [count("//Establishments.Establishment") === 7, 'an establishment is gone'], [count("//Core.Profile[FullName='Petra Yilmaz']") === 1, 'the contact is gone']);
    });
    await L.logout(w);
  };

  // Every race: two users (or two tabs) stand before the last button; both are pressed at once; 3 runs.
  T['T-811'] = async () => {
    const reasonReady = async (p, opener, textv) => { await press(p, opener); await fillIn(p, 'inReason', textv); return confirmBtn(p); };
    const confirmReady = async (p, opener) => { await press(p, opener); return confirmBtn(p); };
    const actionsOf = n => count(`//Inspections.CorrectiveAction[Inspections.CorrectiveAction_Inspection/Inspections.Inspection/InspectionNumber='${n}']`);
    const races = [
      { name: 'cancel vs submit I-0006', users: ['lead.amara', 'inspector.ravi'],
        ready: async (a, b) => { await answerAll(b, 'I-0006'); await openInsp(a, 'I-0006'); return [await reasonReady(a, 'Cancel inspection', 'Closed for works'), await confirmReady(b, 'Submit inspection')]; },
        check: async () => {
          const st = attr(insp('I-0006'), 'State'); const l = await linesOf('I-0006');
          const c = events(l, 'Cancelled'), s = events(l, 'Submitted');
          // a lead may cancel a Submitted inspection (5.1), so Submitted then Cancelled is a legal order
          return all([st === 'Cancelled' || (st === 'Submitted' && !c.length), `state ${st} with ${c.length} Cancelled line(s)`], [c.length <= 1 && s.length <= 1 && c.length + s.length >= 1, 'lines ' + JSON.stringify(l)],
            [!(c.length && s.length && c[0][5] !== s[0][6]), 'both from the same state (lost update): ' + JSON.stringify([...c, ...s])]);
        } },
      { name: 'grant vs report done A-0003', users: ['lead.amara', 'contact.petra'],
        ready: async (a, b) => { await openAct(a, 'A-0003'); await openAct(b, 'A-0003'); await press(b, 'Report as done'); await fillIn(b, 'inNote', 'Done'); return [await confirmReady(a, 'Grant more time'), dlgButton(b, 'Report as done')]; },
        check: async () => {
          const st = attr(act('A-0003'), 'State'); const rq = count("//Inspections.ExtensionRequest[State='Granted']"), lp = count("//Inspections.ExtensionRequest[State='Lapsed']"), pending = count("//Inspections.ExtensionRequest[State='Pending']");
          return all([st === 'Reported', 'action state ' + st], [rq + lp === 1 && pending === 0, `requests granted ${rq}, lapsed ${lp}, pending ${pending}`], [events(await linesOf('A-0003'), 'Reported done').length === 1, 'Reported done lines']);
        } },
      { name: 'withdraw vs first approval P-0002', users: ['legal.fenna', 'legal.hugo'],
        ready: async (a, b) => { await openPen(a, 'P-0002'); await openPen(b, 'P-0002'); await press(a, 'Withdraw'); await dlg(a).locator('textarea').first().fill('Wrong amount'); await a.keyboard.press('Tab'); await a.waitForTimeout(500); await press(b, 'Approve'); const hb = (await dlg(b).count()) ? confirmBtn(b) : null; return [confirmBtn(a), hb]; },
        check: async () => {
          const st = attr(pen('P-0002'), 'State'); const l = await linesOf('P-0002');
          const w = events(l, 'Withdrawn').length, f = events(l, 'First approval').length;
          return all([w + f === 1, `${w} Withdrawn and ${f} First approval lines`], [(w && st === 'Draft') || (f && st === 'Approved'), 'state ' + st]);
        } },
      { name: 'hand in twice', users: ['inspector.tomas', 'inspector.tomas'],
        ready: async (a, b) => {
          const product = 'Race ' + Date.now(); races.product = product;
          await openInsp(a, 'I-0008'); await press(a, 'Take sample'); await fillField(a, 'ProductName', product); await dlg(a).getByText('LISTERIA').click(); await save(a);
          for (const p of [a, b]) { await openInsp(p, 'I-0008'); await p.locator('li').filter({ hasText: product }).last().locator('.mx-name-openSample').click(); await wait(p, 1200); }
          return [button(a, 'Hand in'), button(b, 'Hand in')];
        },
        check: async () => {
          const sent = (await (await fetch('http://127.0.0.1:9090/control/requests')).json()).requests.filter(r => JSON.stringify(r).includes(races.product));
          return sent.length === 1 || sent.length + ' requests at the laboratory for one sample';
        } },
      { name: 'daily run twice', users: ['admin.wanda', 'admin.zeno'],
        ready: async (a, b) => { await L.goto(a, 'daily-processing'); await L.goto(b, 'daily-processing'); return [button(a, 'Run daily processing'), button(b, 'Run daily processing')]; },
        check: async () => {
          const planned = count("//Inspections.Inspection[Inspections.Inspection_Establishment/Establishments.Establishment/Code='E-007']");
          const o = events(await linesOf('A-0003'), 'Became overdue').length, late = events(await linesOf('P-0003'), 'Became late').length;
          return all([planned === 1, planned + ' inspections for E-007'], [o === 1, o + ' "Became overdue" lines for A-0003'], [late === 1, late + ' "Became late" lines for P-0003'], [count('//Inspections.Inspection') === 11, count('//Inspections.Inspection') + ' inspections']);
        } },
      { name: 'two plans for E-007', users: ['lead.amara', 'lead.bjorn'],
        ready: async (a, b) => {
          for (const p of [a, b]) { await L.goto(p, 'inspections'); await press(p, 'Plan inspection'); await L.pickCombo(p, 'pickEstablishment', 'E-007'); await fillIn(p, 'inPlannedDate', h.show(h.W(5))); }
          return [dlgButton(a, 'Plan'), dlgButton(b, 'Plan')];
        },
        check: async () => {
          const n = count("//Inspections.Inspection[Inspections.Inspection_Establishment/Establishments.Establishment/Code='E-007']");
          return n === 1 || n + ' open inspections for E-007';
        } },
      { name: 'two approvals of I-0007', users: ['lead.celia', 'lead.dario'],
        ready: async (a, b) => { await openInsp(a, 'I-0007'); await openInsp(b, 'I-0007'); return [await confirmReady(a, 'Approve'), await confirmReady(b, 'Approve')]; },
        check: async () => {
          const l = events(await linesOf('I-0007'), 'Approved').length; const n = actionsOf('I-0007');
          return all([l === 1, l + ' Approved lines'], [n === 1, n + ' actions']);
        } },
      { name: 'two creates on I-0004', users: ['legal.fenna', 'legal.hugo'],
        ready: async (a, b) => { await openInsp(a, 'I-0004'); await openInsp(b, 'I-0004'); return [button(a, 'Create penalty'), button(b, 'Create penalty')]; },
        check: async () => {
          const n = count("//Penalties.Penalty[Penalties.Penalty_Inspection/Inspections.Inspection/InspectionNumber='I-0004']");
          return n === 1 || n + ' penalties for I-0004';
        } },
    ];
    const only = process.env.RACES;   // for a rerun of some races: RACES='daily|plans'
    for (const race of races.filter(r => !only || new RegExp(only).test(r.name))) {
      for (let run = 1; run <= 3; run++) {
        await fresh();
        const a = await signIn(race.users[0]); const b = await signIn(race.users[1]);
        await step('T-811', race.name, 'run ' + run, a.page, async () => {
          const [x, y] = await race.ready(a.page, b.page);
          if (!x || !y) return 'harness: no confirm button to race';
          await Promise.all([x.evaluate(e => e.click()), y.evaluate(e => e.click())]);
          await wait(a.page, 2500); await wait(b.page, 500);
          const said = `tab 1: ${await msg(a.page)} / tab 2: ${await msg(b.page)}`;
          if (/An error occurred/.test(said)) return 'error pop-up: ' + said;
          const r = await race.check();
          return r === true ? true : r + ' | said: ' + said.slice(0, 300);
        });
        await L.logout(a); await L.logout(b);
      }
    }
  };
};
