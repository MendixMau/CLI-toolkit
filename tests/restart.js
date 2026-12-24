// tests/restart.js make|check <name> : one change through the UI before the stop, and whether it is still there after it
const H = require('./h.js');
(async () => {
  const [mode, name] = process.argv.slice(2); await H.L.start(); const p = await H.as('amara'); let ok = false;
  try {
    if (mode === 'make') { const c = await H.newEstablishment(p, name); await H.plan(p, c, H.T); const n = await H.numberOf(p); console.log('made ' + c + ' ' + n); ok = /^E-008$/.test(c) && n === 'I-0011'; }
    else { await H.menu(p, 'Establishments'); const all = (await H.rows(p, /E-0/).allInnerTexts()).length; const mine = await H.rows(p, name).count(); console.log('own ' + mine + ', listed ' + all); ok = mode === 'check' ? mine === 1 && all === 5 : mine === 0 && all === 4; }
  } finally { await H.byeAll(); await H.L.stop(); }
  process.exit(ok ? 0 : 1);
})().catch(e => { console.error(String(e.message).split('\n')[0]); process.exit(1); });
