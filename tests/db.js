// Reads and writes the running development database through the CLI: q(OQL) gives rows of text values, app(form) applies.
const { execFileSync } = require('child_process'), path = require('path');
const root = path.resolve(__dirname, '..');
const run = (how, form) => execFileSync('python3', ['bin/mcp-call.py', how, form], { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 1e8 });
const app = form => { const o = run('apply', form); if (/\(errors|\(error /.test(o)) throw new Error(o.slice(0, 600)); return o; };
const q = sql => { const o = run('read', `(app-query ${JSON.stringify(sql)} '(limit 500))`); if (/\(errors|\(error /.test(o)) throw new Error(o.slice(0, 600));
  return [...o.matchAll(/\(row((?: \("(?:[^"\\]|\\.)*" (?:"(?:[^"\\]|\\.)*"|[^()"]*)\))*)\)/g)].map(m => Object.fromEntries([...m[1].matchAll(/\("((?:[^"\\]|\\.)*)" (?:"((?:[^"\\]|\\.)*)"|([^()"]*))\)/g)].map(x => [x[1], x[2] !== undefined ? x[2] : x[3]]))); };
const seed = () => app('(restore-app-data! "seed")');
module.exports = { q, app, seed };
