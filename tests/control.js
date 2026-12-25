// Negative control of the harness: T-01's first check with a wrong menu name and a wrong name in the list must both FAIL. Exit 0 when they do.
const H = require('./helpers.js');
(async () => { await H.start(); let red = 0;
  const wrong = async (what, fn) => { try { await fn(); console.log('GREEN, so the harness cannot fail: ' + what); } catch (e) { red++; console.log('RED as it must be: ' + what + ': ' + e.message.split('\n')[0]); } };
  await H.as('lead.amara', async p => {
    await H.list(p, 'Establishments', 'searchFilter', 'E-001'); const r = (await H.rowText(p)).join(); H.like(r, /Golden Ladle Bistro/, 'the right name'); console.log('GREEN: the right name');
    await p.screenshot({ path: 'docs/looks/00-skeleton.png' });
    await wrong('a name that is not there', async () => H.like(r, /Silver Spoon/, 'name'));
    await wrong('a menu item that does not exist', async () => H.menu(p, 'Establishment register')); });
  await H.stop(); process.exit(red === 2 ? 0 : 1); })().catch(async e => { console.error(e.message); await H.stop(); process.exit(1); });
