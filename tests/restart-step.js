const H = require('./helpers.js'); const n = 'Kept over a restart';
(async () => { await H.start(); try {
  if (process.argv[2] === 'change') { await H.addEstablishment('lead.amara', n); await H.as('lead.amara', p => H.plan(p, n, H.today())); }
  else await H.as('lead.amara', async p => { await H.list(p, 'Establishments', 'searchFilter', n); const r = (await H.rowText(p)).join(); if (r.includes(n) !== (process.argv[2] === 'kept')) throw new Error(process.argv[2] + ': ' + r); });
} catch (e) { console.error(e.message.split('\n')[0]); await H.stop(); process.exit(1); } await H.stop(); process.exit(0); })();
