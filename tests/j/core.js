// Core: T-101 holidays, T-102 settings, T-103 audit trail, T-104 start pages (health)
const H = require('../helpers.js');
const { L, fresh, query, add, T: today, W, show, text, dlg, clickBtn, fillField, field, save, msg, isOpen, closeAll, gridRows, openRow, signIn, auditLines } = H;
const step = L.step;

const count = x => (query(x).match(/\(row /g) || []).length;
const inspectionsOf = code => count(`//Inspections.Inspection[Inspections.Inspection_Establishment/Establishments.Establishment/Code='${code}']`);

module.exports = (T) => {
  T['T-101'] = async () => {
    await fresh();
    const day = W(1, add(today(), 2));   // first working day after T+2
    const w = await signIn('admin.wanda', 'administration');
    await step('T-101', 'holiday', 'added', w.page, async () => {
      await clickBtn(w.page, 'Add holiday'); await fillField(w.page, 'HolidayDate', show(day)); await fillField(w.page, 'Name', 'Test day'); await save(w.page);
      const r = await gridRows(w.page, 'holidayGrid');
      return r.some(x => x[0] === show(day) && x[1] === 'Test day') || `holiday ${show(day)} not in the list: ${JSON.stringify(r)}`;
    });
    const a = await signIn('lead.amara', 'inspections');
    const before = inspectionsOf('E-003');
    const plan = async () => {
      await clickBtn(a.page, 'Plan inspection'); await L.pickCombo(a.page, 'pickEstablishment', 'E-003');
      await fillField(a.page, 'PlannedDate', show(day)); await save(a.page, 'Plan');
    };
    await step('T-101', 'holiday', 'plan-refused', a.page, async () => {
      await plan(); const m = await msg(a.page); const n = inspectionsOf('E-003');
      if (n !== before) return `planned on the holiday ${show(day)}: E-003 has ${n} inspections, had ${before}`;
      if (!/working day|holiday/i.test(m) || !(await isOpen(a.page))) return 'no refusal message about the working day: ' + m;
      return (await field(a.page, 'PlannedDate').inputValue()) !== '' || 'the typed date was not kept';
    });
    await closeAll(a.page);
    await step('T-101', 'holiday', 'removed', w.page, async () => {
      await w.page.locator('.mx-name-holidayGrid [role=row]').filter({ hasText: 'Test day' }).getByRole('button', { name: 'Remove' }).click();
      await w.page.locator('.modal-dialog .btn-primary').last().click(); await L.settle(w.page, 1200);
      const r = await gridRows(w.page, 'holidayGrid');
      return (!r.some(x => x[1] === 'Test day') && r.length === 2) || JSON.stringify(r);
    });
    await step('T-101', 'holiday', 'plan-accepted', a.page, async () => {
      await L.goto(a.page, 'inspections'); await plan();
      if (inspectionsOf('E-003') !== before + 1) return 'the same plan was not accepted after removing the holiday: ' + await msg(a.page);
      await L.goto(a.page, 'inspections');
      return (await text(a.page)).includes(show(day)) || 'the new inspection is not listed with ' + show(day);
    });
    await L.logout(a); await L.logout(w);
  };

  T['T-102'] = async () => {
    await fresh();
    const w = await signIn('admin.wanda', 'administration');
    const settings = async p => { await L.goto(p, 'administration'); return text(p, '.mx-name-settingsList'); };
    const has = (t, label, v) => t.includes(`${label} | ${v}`);
    await step('T-102', 'settings', 'demo-values', w.page, async () => {
      const t = await settings(w.page);
      const want = [['Laboratory address', 'http://localhost:9090'], ['Automatic synchronisation', 'Off'], ['Rate Critical (EUR)', '400'], ['Rate Major (EUR)', '150'], ['Rate Minor (EUR)', '45'], ['Second approval from (EUR)', '1,000']];
      const bad = want.filter(([l, v]) => !has(t, l, v)).map(x => x.join('='));
      return !bad.length || `missing ${bad} in: ${t}`;
    });
    const z = await signIn('admin.zeno', 'administration');
    await clickBtn(z.page, 'Change settings');   // the older form, left open
    await step('T-102', 'settings', 'save-500', w.page, async () => {
      await clickBtn(w.page, 'Change settings'); await fillField(w.page, 'RateCritical', '500'); await save(w.page);
      const t = await settings(w.page);
      if (!has(t, 'Rate Critical (EUR)', '500')) return 'not saved: ' + t + ' ' + await msg(w.page);
      const r = (await auditLines()).filter(x => x[2] === 'Settings');
      return (r.length === 1 && r[0][1] === 'admin.wanda' && r[0][4] === 'Changed' && /400 to 500/.test(r[0][7])) || 'audit: ' + JSON.stringify(r);
    });
    await step('T-102', 'settings', 'stale-form-refused', z.page, async () => {
      await fillField(z.page, 'RateMajor', '200'); await save(z.page);
      const m = await msg(z.page); const t = await settings(w.page);
      if (!has(t, 'Rate Critical (EUR)', '500') || !has(t, 'Rate Major (EUR)', '150')) return 'the older form overwrote the newer save: ' + t;
      return /changed/i.test(m) || 'no message that the record has changed: ' + m;
    });
    await step('T-102', 'settings', '5001-refused', w.page, async () => {
      await clickBtn(w.page, 'Change settings'); await fillField(w.page, 'RateMinor', '5001'); await save(w.page);
      const m = await msg(w.page); const kept = await field(w.page, 'RateMinor').inputValue().catch(() => '');
      await closeAll(w.page); const t = await settings(w.page);
      if (!has(t, 'Rate Minor (EUR)', '45')) return '5001 was saved: ' + t;
      return (/5000|5,000/.test(m) && /5,?001/.test(kept)) || `message "${m}", typed value kept "${kept}"`;
    });
    await L.logout(z); await L.logout(w);
  };

  T['T-103'] = async () => {
    await fresh();
    const a = await signIn('lead.amara', 'inspections');
    const inspectorOf = () => query("//Inspections.Inspection[InspectionNumber='I-0005']").match(/Inspection_Inspector" "(\d*)"/)?.[1] || '';
    const assign = async who => {
      await openRow(a.page, 'inspectionGrid', 'I-0005').catch(async () => { await a.page.locator('.region-content [role=row]').filter({ hasText: 'I-0005' }).getByRole('button').first().click(); await L.settle(a.page, 1500); });
      await clickBtn(a.page, 'Assign inspector');
      const offered = await L.pickCombo(a.page, 'pickInspector', who).then(() => true, () => false);
      if (offered) await save(a.page);
      return offered;
    };
    await step('T-103', 'audit', 'ravi-refused', a.page, async () => {
      const offered = await assign('Ravi'); const m = await msg(a.page);
      if (inspectorOf()) return 'ravi was assigned to I-0005 although the last two inspections of E-002 were both his';
      console.log('refusal: offered=' + offered + ' message=' + m);
      return !offered || /last two|rotation|two inspections/i.test(m) || 'no message that names the reason: ' + m;
    });
    await a.page.keyboard.press('Escape'); await closeAll(a.page);
    await step('T-103', 'audit', 'elke-accepted', a.page, async () => {
      await L.goto(a.page, 'inspections'); await assign('Elke');
      return !!inspectorOf() || 'elke was not assigned: ' + await msg(a.page);
    });
    await L.logout(a);
    const s = await signIn('auditor.selma', 'audit-trail');
    await step('T-103', 'audit', 'selma-newest-line', s.page, async () => {
      const r = await gridRows(s.page, 'auditGrid'); const n = r[0] || [];
      if (!(n[1] === 'lead.amara' && n[3] === 'I-0005' && n[4] === 'Assigned')) return 'newest line: ' + JSON.stringify(n);
      return r.filter(x => x[3] === 'I-0005').length === 1 || 'lines for I-0005: ' + JSON.stringify(r.filter(x => x[3] === 'I-0005'));
    });
    await step('T-103', 'audit', 'filter-by-user', s.page, async () => {
      await s.page.locator('.mx-name-auditGridFilter3 input').fill('lead.amara'); await L.settle(s.page, 2000);
      const r = await gridRows(s.page, 'auditGrid');
      return (r.length === 1 && r.every(x => x[1] === 'lead.amara')) || 'filtered rows: ' + JSON.stringify(r);
    });
    await L.logout(s);
    const w = await signIn('admin.wanda', 'audit-trail');
    await step('T-103', 'audit', 'admin-no-inspection-line', w.page, async () => {
      const r = await gridRows(w.page, 'auditGrid');
      if (!r.length) return 'the administrator sees no audit lines at all';
      const bad = r.filter(x => x[2] === 'Inspection' || /^[IAPS]-\d/.test(x[3]));
      return !bad.length || 'admin sees: ' + JSON.stringify(bad);
    });
    await L.logout(w);
  };

  T['T-104'] = async () => {
    await fresh();
    const names = /Golden Ladle|Harbour Fish|Mill Lane|Grand Regent|Sunny Days|I-000\d|P-000\d/;
    const ctx = await L.browser().newContext(); const p = await ctx.newPage();
    await step('T-104', 'anonymous', 'no-data-before-sign-in', p, async () => {
      for (const route of ['/', '/p/establishments', '/p/audit-trail', '/p/my-establishments', '/p/inspections']) {
        await p.goto(L.BASE + route, { waitUntil: 'networkidle' }); await L.settle(p, 800);
        const b = await p.textContent('body');
        if (names.test(b)) return route + ' shows data without sign-in';
        if (!(await p.locator('#usernameInput').count())) return route + ' is not the sign-in page: ' + p.url();
      }
      for (const xpath of ['//Establishments.Establishment', '//Inspections.Inspection', '//Core.Profile']) {
        const r = await p.evaluate(async x => { const res = await fetch('/xas/', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ action: 'retrieve_by_xpath', params: { xpath: x, schema: {}, count: true } }) }); return { status: res.status, body: (await res.text()).slice(0, 2000) }; }, xpath);
        if (r.status === 200 && /"objects":\s*\[\s*\{/.test(r.body)) return `anonymous /xas/ read of ${xpath} returns objects`;
      }
      return true;
    });
    await ctx.close();
    const users = [
      ['inspector.ravi', 'Ravi Castellan', 'I-0006 A-0004'], ['inspector.elke', 'Elke Brandvold', ''], ['inspector.tomas', 'Tomas Iriarte', 'I-0008'], ['inspector.yuna', 'Yuna Hale', ''],
      ['lead.amara', 'Amara Quist', 'I-0005 A-0003'], ['lead.bjorn', 'Bjorn Selwyn', 'I-0005 A-0003'], ['lead.celia', 'Celia Marchetti', 'I-0007'], ['lead.dario', 'Dario Penhale', 'I-0007'],
      ['legal.fenna', 'Fenna Oduya', 'P-0002'], ['legal.hugo', 'Hugo Lanthier', 'P-0002'],
      ['contact.oliver', 'Oliver Strand', 'E-001 E-004'], ['contact.petra', 'Petra Yilmaz', 'E-002 E-003 E-006'], ['contact.quinn', 'Quinn Abara', ''],
      ['auditor.selma', 'Selma Roth', ''], ['auditor.viktor', 'Viktor Lund', ''], ['admin.wanda', 'Wanda Teague', ''], ['admin.zeno', 'Zeno Falk', ''],
    ];
    const landing = [], content = [];
    for (let i = 0; i < users.length; i++) {
      const [u, full, parts] = users[i];
      if (i % 4 === 0) { await L.stop(); await L.start(); }   // batches of four: every session of the batch before is signed out
      let s;
      try { s = await L.login(u); } catch (e) { landing.push(u + ': ' + e.message.slice(0, 100)); continue; }
      const url = s.page.url().replace(L.BASE, ''); const all = await text(s.page, 'body'); const t = await text(s.page);
      await L.shot(s.page, `T-104-${u}`);
      if (!all.includes(full)) landing.push(`${u}: name not shown`);
      const role = u.split('.')[0];
      if (role === 'contact') {
        if (!url.startsWith('/p/my-establishments')) landing.push(`${u}: lands on ${url}`);
        const codes = [...new Set(t.match(/E-00\d/g) || [])].sort().join(' ');
        if (codes !== parts) landing.push(`${u}: My establishments shows "${codes}", expected "${parts}"`);
        if (u === 'contact.quinn' && /I-000|A-000|P-000/.test(t)) landing.push('quinn sees records');
      } else {
        if (/my-establishments|login/.test(url) || !/Home/.test(all)) landing.push(`${u}: lands on ${url}, not Home`);
        const missing = parts.split(' ').filter(x => x && !t.includes(x));
        if (missing.length) content.push(`${u} misses ${missing.join(',')}`);
        if (u === 'inspector.yuna' && /[IA]-000\d/.test(t)) content.push('yuna (no assignments) sees records');
        if (role === 'auditor' && !/dashboard|overdue/i.test(t)) content.push(`${u}: no dashboard`);
        if (role === 'admin') {
          const links = await s.page.locator('.region-content').first().locator('a, button').allInnerTexts();
          const miss = ['Administration', 'Checklists', 'Audit'].filter(x => !links.some(l => l.includes(x)));
          if (miss.length) content.push(`${u}: no link to ${miss.join(',')}`);
        }
      }
      await L.logout(s);
    }
    await L.stop(); await L.start();
    await step('T-104', 'start-pages', 'every-user-lands', null, async () => !landing.length || landing.join(' ; '));
    await step('T-104', 'start-pages', 'role-content-SC-01', null, async () => !content.length || content.join(' ; '));
  };
};
