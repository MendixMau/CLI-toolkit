// All journeys of docs/progress/TEST-PLAN.md, one file per module in tests/j/. Run: node bin/journeys-run.js [ids]
const fs = require('fs'), path = require('path'); const T = {}, TAGS = {};
for (const f of fs.readdirSync(path.join(__dirname, 'j')).sort()) if (f.endsWith('.js')) { const m = require('./j/' + f); Object.assign(T, m.T); Object.assign(TAGS, m.TAGS); }
module.exports = { T, TAGS };
if (require.main === module) { const L = require('./lib.js'); (async () => { await L.start(); const ids = process.argv.slice(2); for (const id of ids.length ? ids : Object.keys(T)) await L.step(id, 'journey', 'ends without a crash', null, async () => { await T[id](); return true; }); await L.stop(); })().catch(async e => { console.error(e); await L.stop(); process.exit(1); }); }
