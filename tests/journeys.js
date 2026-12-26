// The journeys of docs/progress/TEST-PLAN.md, one file per module in tests/j/. Run: node bin/journeys-run.js [ids]
const fs = require('fs'); const path = require('path');
const T = {}, TAGS = {};
for (const f of fs.readdirSync(path.join(__dirname, 'j')).filter(f => f.endsWith('.js')).sort()) require('./j/' + f)(T, TAGS);
module.exports = { T, TAGS };
if (require.main === module) { console.error('Run them with: node bin/journeys-run.js [ids]'); process.exit(2); }
