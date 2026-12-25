// Records the look needs and the demo data does not have: a planned inspection in the South, a draft penalty, a new sample with log lines.
const H = require('./helpers.js');
(async () => { await H.start(); try {
  await H.as('lead.celia', p => H.plan(p, 'Station Kiosk', H.today(), 'Tomas Iriarte'));
  await H.as('legal.fenna', async p => { await H.open(p, 'Inspections', 'searchFilter', 'I-0004'); await H.click(p, 'penaltyButton'); });
  await H.as('admin.wanda', async p => { await H.menu(p, 'Laboratory log'); await H.click(p, 'syncButton'); });
} catch (e) { console.error(e.message); await H.stop(); process.exit(1); } await H.stop(); process.exit(0); })();
