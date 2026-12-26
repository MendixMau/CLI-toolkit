// Establishments: T-201..T-207 (add/change, stale save, search, contact links, conflicts of interest)
const H = require('../helpers.js');
const { L, fresh, query, add, T: today, W, moveTo, show, text, dlg, clickBtn, fillField, field, save, msg, isOpen, closeAll, gridRows, openRow, signIn, auditLines } = H;
const step = L.step;

const n = x => (query(x).match(/\(row /g) || []).length;
const conflicts = user => n(`//Establishments.Conflict[Establishments.Conflict_Profile/Core.Profile/FullName='${user}']`);
const inspectorId = no => query(`//Inspections.Inspection[InspectionNumber='${no}']`).match(/Inspection_Inspector" "(\d*)"/)?.[1] || '';
const codes = rows => rows.map(r => r[0]).join(' ');
const openEstablishment = async (p, code) => { await L.goto(p, 'establishments'); await openRow(p, 'establishmentGrid', code); };
const listCodes = async p => { await L.goto(p, 'establishments'); return codes(await gridRows(p, 'establishmentGrid')); };
const fact = (t, label) => (t.split(label + ' | ')[1] || '').split(' | ')[0];
async function declare(p, code, reason) {
  await L.goto(p, 'conflicts'); await clickBtn(p, 'Declare conflict');
  await L.pickCombo(p, 'pickEstablishment', code); await fillField(p, 'Reason', reason); await save(p, 'Declare');
}

module.exports = (T) => {
  T['T-201'] = async () => {
    await fresh();
    const due = show(moveTo(add(today(), 30)));
    const a = await signIn('lead.amara', 'establishments'); const p = a.page;
    await step('T-201', 'add', 'district-not-choosable', p, async () => {
      await clickBtn(p, 'Add establishment');
      const labels = await dlg(p).locator('label').allInnerTexts();
      return !labels.some(l => /district|rating|next due|code/i.test(l)) || 'the form lets the lead type: ' + labels.join(', ');
    });
    await step('T-201', 'add', 'added-E-008', p, async () => {
      await fillField(p, 'Name', 'Pier Cafe'); await fillField(p, 'Address', '3 Pier Road, Harrowmere');
      await L.pickCombo(p, 'inKind', 'Restaurant'); await L.pickCombo(p, 'inRiskClass', 'High'); await L.pickCombo(p, 'inSizeClass', 'Small');
      await save(p);
      await L.goto(p, 'establishments');
      const r = (await gridRows(p, 'establishmentGrid')).find(x => x[0] === 'E-008') || [];
      const want = ['E-008', 'Pier Cafe', 'North', 'High', '', due];
      return JSON.stringify(r) === JSON.stringify(want) || `row ${JSON.stringify(r)}, expected ${JSON.stringify(want)}`;
    });
    await step('T-201', 'change', 'name-changed', p, async () => {
      await openEstablishment(p, 'E-008'); await clickBtn(p, 'Edit'); await fillField(p, 'Name', 'Pier Cafe and Grill'); await save(p);
      await openEstablishment(p, 'E-008'); const t = await text(p);
      return (t.includes('Pier Cafe and Grill') && fact(t, 'Next due date') === due && fact(t, 'District') === 'North') || t.slice(0, 300);
    });
    await L.logout(a);
    await step('T-201', 'audit', 'added-changed', null, async () => {
      const r = (await auditLines()).filter(x => x[3] === 'E-008');
      return (r.map(x => x[4]).join() === 'Changed,Added' && r.every(x => x[1] === 'lead.amara')) || 'audit of E-008: ' + JSON.stringify(r);
    });
  };

  T['T-202'] = async () => {
    await fresh();
    const a = await signIn('lead.amara', 'establishments');
    await step('T-202', 'refusal', 'spaces-only-name', a.page, async () => {
      const before = n('//Establishments.Establishment');
      await clickBtn(a.page, 'Add establishment'); await fillField(a.page, 'Name', '   '); await fillField(a.page, 'Address', '9 Kept Street');
      await L.pickCombo(a.page, 'inKind', 'Shop'); await L.pickCombo(a.page, 'inRiskClass', 'Low'); await L.pickCombo(a.page, 'inSizeClass', 'Small');
      await save(a.page);
      const m = await msg(a.page); const kept = await field(a.page, 'Address').inputValue().catch(() => '');
      if (n('//Establishments.Establishment') !== before) return 'an establishment with a blank name was saved';
      return (/name/i.test(m) && kept === '9 Kept Street') || `message "${m}", address kept "${kept}"`;
    });
    await closeAll(a.page);
    const b = await signIn('lead.bjorn', 'establishments');
    const editAddress = async (p, v) => { await fillField(p, 'Address', v); await save(p); };
    await openEstablishment(a.page, 'E-007'); await openEstablishment(b.page, 'E-007');
    await clickBtn(a.page, 'Edit'); await clickBtn(b.page, 'Edit');
    await step('T-202', 'stale', 'bjorn-refused', b.page, async () => {
      await editAddress(a.page, '1 Amara Lane'); await editAddress(b.page, '2 Bjorn Lane');
      const m = await msg(b.page);
      await openEstablishment(a.page, 'E-007'); const t = await text(a.page);
      if (fact(t, 'Address') !== '1 Amara Lane') return 'address is "' + fact(t, 'Address') + '" after both saved';
      return /changed/i.test(m) || 'no message that the record has changed: ' + m;
    });
    await L.logout(a); await L.logout(b);
  };

  T['T-203'] = async () => {
    await fresh();
    const a = await signIn('lead.amara', 'establishments'); const p = a.page;
    const search = async (filter, value) => {
      await L.goto(p, 'establishments'); await p.locator(`.mx-name-establishmentGridFilter${filter} input`).first().fill(value); await L.settle(p, 1800);
      return codes(await gridRows(p, 'establishmentGrid'));
    };
    await step('T-203', 'search', 'name-bak', p, async () => { const r = await search(2, 'bak'); return r === 'E-003' || 'name "bak" gives: ' + r; });
    await step('T-203', 'search', 'name-BAK-upper', p, async () => { const r = await search(2, 'BAK'); return r === 'E-003' || 'name "BAK" gives: ' + r; });
    await step('T-203', 'search', 'code-lower-case', p, async () => { const r = await search(1, 'e-002'); return r === 'E-002' || 'code "e-002" gives: ' + r; });
    await step('T-203', 'search', 'rating-D', p, async () => {
      await L.goto(p, 'establishments'); await p.locator('.mx-name-establishmentGridFilter5').click(); await page400(p);
      await p.locator('[role=option]:visible').filter({ hasText: /^\s*D\s*$/ }).first().click(); await L.settle(p, 1800);
      const r = codes(await gridRows(p, 'establishmentGrid')); return r === 'E-002' || 'rating D gives: ' + r;
    });
    await step('T-203', 'detail', 'E-002', p, async () => {
      await openEstablishment(p, 'E-002'); const t = await text(p);
      const miss = ['Petra Yilmaz', 'I-0001', 'I-0004', 'I-0005'].filter(x => !t.includes(x));
      return !miss.length || 'detail misses ' + miss;
    });
    await L.logout(a);
  };

  T['T-204'] = async () => {
    await fresh();
    const w = await signIn('admin.wanda', 'establishments'); const o = await signIn('contact.oliver', 'my-establishments');
    const mine = async () => { await L.goto(o.page, 'my-establishments'); const t = await text(o.page); return { t, codes: [...new Set(t.match(/E-00\d/g) || [])].sort().join(' ') }; };
    const addOliver = async () => { await clickBtn(w.page, 'Add contact'); await L.pickCombo(w.page, 'pickProfile', 'Oliver'); await save(w.page); };
    await step('T-204', 'link', 'before', o.page, async () => { const m = await mine(); return (m.codes === 'E-001 E-004' && !m.t.includes('I-0009')) || m.t; });
    await openEstablishment(w.page, 'E-005');
    await step('T-204', 'link', 'added-visible-at-once', o.page, async () => {
      await addOliver(); const m = await mine();
      return (m.codes === 'E-001 E-004 E-005' && m.t.includes('I-0009')) || `codes "${m.codes}", I-0009 ${m.t.includes('I-0009')}; ${await msg(w.page)}`;
    });
    await step('T-204', 'link', 'duplicate-refused', w.page, async () => {
      await openEstablishment(w.page, 'E-005'); await addOliver();
      const m = await msg(w.page); const k = n("//Establishments.ContactLink[Establishments.ContactLink_Establishment/Establishments.Establishment/Code='E-005']");
      return (k === 1 && /already/i.test(m)) || `E-005 has ${k} links, message "${m}"`;
    });
    await closeAll(w.page);
    await step('T-204', 'link', 'removed', o.page, async () => {
      await openEstablishment(w.page, 'E-005');
      await w.page.locator('.mx-name-contactAdminGrid [role=row]').filter({ hasText: 'Oliver' }).getByRole('button', { name: 'Remove' }).click();
      await w.page.locator('.modal-dialog .btn-primary').last().click(); await L.settle(w.page, 1500);
      const m = await mine();
      return (m.codes === 'E-001 E-004' && !m.t.includes('I-0009')) || `after removing: ${m.codes}; ${m.t.slice(0, 300)}`;
    });
    await L.logout(o); await L.logout(w);
  };

  T['T-205'] = async () => {
    await fresh();
    const r = await signIn('inspector.ravi', 'conflicts'); const p = r.page;
    await step('T-205', 'declare', 'accepted-inspector-removed', p, async () => {
      if (!inspectorId('I-0006')) return 'precondition: I-0006 has no inspector';
      await declare(p, 'E-001', 'My brother manages it');
      if (conflicts('Ravi Castellan') !== 1) return 'not saved: ' + await msg(p);
      return !inspectorId('I-0006') || 'I-0006 keeps its inspector';
    });
    await step('T-205', 'declare', 'second-refused', p, async () => {
      await closeAll(p); await declare(p, 'E-001', 'Again');
      const m = await msg(p);
      return (conflicts('Ravi Castellan') === 1 && /already/i.test(m)) || `conflicts ${conflicts('Ravi Castellan')}, message "${m}"`;
    });
    await closeAll(p);
    await step('T-205', 'declare', 'sees-name-not-inspection', p, async () => {
      await L.goto(p, 'establishments'); const row = (await gridRows(p, 'establishmentGrid')).find(x => x[0] === 'E-001');
      if (!row || row[1] !== 'Golden Ladle Bistro') return 'E-001 name and code not listed: ' + JSON.stringify(row);
      await L.goto(p, 'inspections'); if ((await text(p)).includes('I-0006')) return 'I-0006 still in his inspections';
      await openEstablishment(p, 'E-001'); return !(await text(p)).includes('I-0006') || 'I-0006 on the E-001 page';
    });
    await L.logout(r);
    await step('T-205', 'audit', 'declared-and-assigned', null, async () => {
      const l = await auditLines(); const has = (no, ev) => l.filter(x => x[3] === no && x[4] === ev).length;
      return (has('E-001', 'Declared') === 1 && has('I-0006', 'Assigned') === 1) || 'audit: ' + JSON.stringify(l.slice(0, 4));
    });
  };

  T['T-206'] = async () => {
    await fresh();
    const t = await signIn('inspector.tomas', 'conflicts');
    await step('T-206', 'refused', 'open-inspection', t.page, async () => {
      const had = inspectorId('I-0008');
      await declare(t.page, 'E-006', 'My cousin works there'); const m = await msg(t.page);
      if (conflicts('Tomas Iriarte') !== 0) return 'the declaration was saved although I-0008 is In progress';
      if (inspectorId('I-0008') !== had) return 'I-0008 changed';
      return /I-0008/.test(m) || 'no message naming the open inspection: ' + m;
    });
    await closeAll(t.page); await L.logout(t);
    const f = await signIn('legal.fenna', 'inspections'); const p = f.page;
    const sees = () => ({ p3: query("//Penalties.Penalty[PenaltyNumber='P-0003']", 'legal.fenna').includes('(row '), i10: query("//Inspections.Inspection[InspectionNumber='I-0010']", 'legal.fenna').includes('(row ') });
    const listed = async () => { await L.goto(p, 'inspections'); return (await text(p)).includes('I-0010'); };
    await step('T-206', 'legal', 'accepted-inspection-hidden', p, async () => {
      const b = sees(); if (!(b.p3 && b.i10 && await listed())) return 'precondition: fenna does not see P-0003/I-0010 before: ' + JSON.stringify(b);
      await declare(p, 'E-006', 'I advised them before');
      if (conflicts('Fenna Oduya') !== 1) return 'not saved: ' + await msg(p);
      if (await listed()) return 'I-0010 is still in her inspections list';
      await openEstablishment(p, 'E-006'); if (/I-0010|P-0003/.test(await text(p))) return 'the E-006 page still shows I-0010 or P-0003';
      const a = sees(); return (!a.p3 && !a.i10) || 'still readable as fenna (BR-04, BR-06): ' + JSON.stringify(a);
    });
    await step('T-206', 'legal', 'penalties-page-without-P-0003', p, async () => {
      await L.goto(p, 'penalties'); const s = await text(p, 'body');
      if (!s.includes('P-0002')) return 'no Penalties list with P-0002 (page not built?)';
      return !s.includes('P-0003') || 'P-0003 still listed';
    });
    await L.logout(f);
  };

  T['T-207'] = async () => {
    await fresh();
    const e = await signIn('inspector.elke', 'establishments'); const w = await signIn('admin.wanda', 'conflicts'); const a = await signIn('lead.amara', 'inspections');
    const assignElke = async () => {
      await L.goto(a.page, 'inspections'); await openRow(a.page, 'inspectionGrid', 'I-0006'); await clickBtn(a.page, 'Assign inspector');
      const offered = await L.pickCombo(a.page, 'pickInspector', 'Elke').then(() => true, () => false);
      if (offered) await save(a.page);
      const m = await msg(a.page); await a.page.keyboard.press('Escape'); await closeAll(a.page); return { offered, m };
    };
    const hint = /You declared a conflict of interest/;
    await step('T-207', 'before', 'elke-shut-out', e.page, async () => {
      await openEstablishment(e.page, 'E-001'); const t = await text(e.page);
      if (!hint.test(t) || /I-0006/.test(t)) return 'E-001 page before ending: ' + t.slice(0, 300);
      const was = inspectorId('I-0006'); await assignElke();
      return inspectorId('I-0006') === was || 'elke could be assigned despite her conflict';
    });
    await step('T-207', 'inspector', 'may-not-end', e.page, async () => {
      await L.goto(e.page, 'conflicts');
      return (await e.page.getByRole('button', { name: 'End', exact: true }).count()) === 0 || 'an inspector is offered End';
    });
    const elkeRow = async () => { await L.goto(w.page, 'conflicts'); return (await gridRows(w.page, 'conflictAdminGrid')).find(x => x[2] === 'Elke Brandvold') || []; };
    const endBtn = async () => { await L.goto(w.page, 'conflicts'); await w.page.locator('.mx-name-conflictAdminGrid [role=row]').filter({ hasText: 'Elke' }).getByRole('button', { name: 'End', exact: true }).click(); await L.settle(w.page, 1200); };
    await step('T-207', 'end', 'without-reason-refused', w.page, async () => {
      await endBtn(); await save(w.page, 'End conflict'); const m = await msg(w.page);
      await closeAll(w.page); const r = await elkeRow();
      return (r[3] === 'Yes' && /reason/i.test(m)) || `message "${m}", row ${JSON.stringify(r)}`;
    });
    await step('T-207', 'end', 'with-reason', w.page, async () => {
      await endBtn(); await fillField(w.page, 'Reason', 'Partner left the company'); await save(w.page, 'End conflict');
      const r = await elkeRow();
      return (r[3] === 'No' && r[5] === show(today()) && r[7] === 'Partner left the company') || JSON.stringify(r) + ' ' + await msg(w.page);
    });
    await step('T-207', 'after', 'elke-sees-E-001', e.page, async () => {
      await openEstablishment(e.page, 'E-001'); const t = await text(e.page);
      if (hint.test(t) || !/Golden Ladle/.test(t) || !/Next due date \| \d\d \w{3} \d{4}/.test(t)) return 'E-001 still hidden: ' + t.slice(0, 300);
      const x = await assignElke(); await L.goto(e.page, 'inspections');
      return (await text(e.page)).includes('I-0006') || 'after ending, elke cannot be assigned to or see I-0006: ' + x.m;
    });
    await L.logout(a); await L.logout(w); await L.logout(e);
  };
};
const page400 = p => p.waitForTimeout(500);
