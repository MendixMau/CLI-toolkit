// Opens every list a filter or a new record can empty and prints the sentence it shows. Exit 0 when each has one.
const H = require('./helpers.js');
(async () => { await H.start(); let bad = 0, n = 0;
  const say = async (p, what) => { const t = (await p.locator('.widget-datagrid .empty-placeholder:visible, .widget-datagrid-empty:visible, .widget-datagrid [class*="GridEmpty"]:visible').allInnerTexts()).map(x => x.trim()).filter(Boolean); n++; if (!t.length) bad++; console.log((t.length ? 'OK   ' : 'BLANK') + ' ' + what + ': ' + [...new Set(t)].join(' | ')); };
  const none = async (p, menu, f) => { await H.menu(p, menu); await H.quiet(p); await H.W(p, f).locator('input').first().fill('zzzz'); await p.waitForTimeout(900); await H.quiet(p); await say(p, menu); };
  await H.as('auditor.selma', async p => { for (const [m, f] of [['Inspections', 'searchFilter'], ['Establishments', 'searchFilter'], ['Corrective actions', 'searchFilter'], ['Penalties', 'searchFilter'], ['Laboratory log', 'sampleFilter'], ['Audit trail', 'numberFilter']]) await none(p, m, f); });
  await H.as('contact.oliver', p => none(p, 'Corrective actions', 'contactSearch'));
  await H.as('inspector.tomas', async p => { await H.menu(p, 'Conflicts of interest'); await H.quiet(p); await say(p, 'Conflicts of interest'); });
  await H.stop(); console.log(`${n - bad} of ${n} lists say why they are empty`); process.exit(bad ? 1 : 0);
})().catch(async e => { console.error(e.message); await H.stop(); process.exit(2); });
