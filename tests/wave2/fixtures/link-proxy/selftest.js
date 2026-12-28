'use strict';
// Self-test for link-proxy.js and exactly-once.js. Random free ports, no app needed. Run by tests/wave2/test-link-proxy.sh
const http = require('http');
const { makeLink, startControl, client } = require('../../../../project-bin/link-proxy.js');
const { assertExactlyOnce } = require('../../../../project-bin/exactly-once.js');
let fails = 0;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
process.on('uncaughtException', (e) => { console.log('FAIL process died: ' + e.message); process.exit(1); });
process.on('unhandledRejection', (e) => { console.log('FAIL unhandled rejection: ' + (e && e.message)); process.exit(1); });
const check = (n, ok, d = '') => { console.log(`${ok ? 'PASS' : 'FAIL'} ${n}${d ? '  [' + d + ']' : ''}`); if (!ok) fails++; };
const free = () => new Promise((r) => { const s = http.createServer().listen(0, '127.0.0.1', () => { const p = s.address().port; s.close(() => r(p)); }); });
(async () => {
  const received = [];                      // the "receiver": records every request id it actually processed
  const target = http.createServer((req, res) => { received.push(req.headers['idempotency-key']); res.end('ok'); });
  const tp = await free(); await new Promise((r) => target.listen(tp, '127.0.0.1', r));
  const lp = await free(), cp = await free();
  const link = makeLink('t', lp, tp); await link.listen();
  const ctl = await startControl({ t: link }, cp);
  const c = client(cp, 't');
  const send = (id) => fetch(`http://127.0.0.1:${lp}/x`, { method: 'POST', headers: { 'idempotency-key': id, connection: 'close' }, body: 'p' }).then((r) => r.status, () => 'error');

  check('normal passes through', (await send('a')) === 200);
  await c.mode('refuse', 1, 'POST', 429);
  check('refuse answers with status, target not reached', (await send('b')) === 429 && !received.includes('b'));
  await c.mode('request-lost', 1);
  check('request-lost: sender sees an error, target not reached', (await send('c')) === 'error' && !received.includes('c'));
  await c.mode('reply-lost', 1);
  check('reply-lost: sender sees an error, target DID process it', (await send('d')) === 'error' && received.includes('d'));
  check('fault is consumed after count', (await send('e')) === 200);
  await c.profile({ rttMs: 120 }); const t0 = Date.now(); await send('f');
  check('latency profile slows the call', Date.now() - t0 >= 150, `${Date.now() - t0} ms`);
  await c.profile({ rttMs: 0 });
  await c.mode('down'); check('down destroys connections', (await send('g')) === 'error'); await c.mode('normal');
  const log = await c.log();
  check('log records outcomes', ['refused', 'request-lost', 'reply-lost', 'link-down'].every((o) => log.some((r) => r.outcome === o)));

  await send('d');                          // client retry after the lost reply: a receiver without dedup sees d twice
  const r1 = assertExactlyOnce(received, ['a', 'd', 'e', 'f']);
  check('helper flags the redelivery of d', !r1.ok && r1.duplicates.some((x) => x.id === 'd' && x.n === 2), r1.message);
  const r2 = assertExactlyOnce([...new Set(received)], ['a', 'd', 'e', 'f']);
  check('helper passes when deduplicated', r2.ok, r2.message);
  check('helper flags missing', assertExactlyOnce(['a'], ['a', 'z']).missing[0] === 'z');

  check('helper fails on empty expected (no vacuous green)', assertExactlyOnce([], []).ok === false && assertExactlyOnce(['a'], []).ok === false);

  // count 0 (default) = every request: a standing fault, not a silent no-op
  await c.mode('refuse');
  const st1 = await send('s1'), st2 = await send('s2'); await c.mode('normal');
  check('mode() without count refuses every request until reset', st1 === 503 && st2 === 503 && !received.includes('s1') && !received.includes('s2'), `${st1}/${st2}`);
  check('mode normal restores pass-through', (await send('s3')) === 200);

  // client aborts mid-body: the proxy must survive and answer the next request
  await new Promise((resolve) => {
    const net = require('net'); const s = net.connect(lp, '127.0.0.1', () => {
      s.write('POST /x HTTP/1.1\r\nHost: x\r\nContent-Length: 1000\r\n\r\npartial'); setTimeout(() => { s.destroy(); resolve(); }, 50);
    });
    s.on('error', () => {});
  });
  await sleep(100);
  check('proxy survives a client abort mid-body', (await send('after-abort')) === 200 && received.includes('after-abort'));
  check('abort is logged', (await c.log()).some((r) => r.outcome === 'client-abort'));

  // a mistyped fault or link must be loud: it used to pass every request with 200
  const threw = async (f) => { try { await f(); return ''; } catch (e) { return e.message; } };
  const raw = (what, body) => fetch(`http://127.0.0.1:${cp}/ctl/${what}`, { method: 'POST', body: JSON.stringify(body) }).then((r) => r.status);
  await c.mode('refuse', 1);
  check('an unknown mode answers 400', (await raw('t/mode', { mode: 'reply_lost', count: 1 })) === 400 && (await raw('t/mode', {})) === 400);
  check('and leaves the armed fault as it was', (await c.state()).mode === 'refuse' && (await send('m1')) === 503);
  check('the client throws on an unknown mode, naming the right ones', /400 unknown mode "reply_lost": one of normal, .*reply-lost/.test(await threw(() => c.mode('reply_lost', 1))));
  check('a count or profile value that is no number is refused', (await raw('t/mode', { mode: 'refuse', count: 'two' })) === 400 && (await raw('t/profile', { rttMs: 'slow' })) === 400 && (await raw('t/profile', { rtt: 100 })) === 400);
  check('a mistyped HTTP method is refused, a right one in small letters is not', (await raw('t/mode', { mode: 'refuse', count: 1, method: 'PSOT' })) === 400 && (await raw('t/mode', { mode: 'refuse', count: 1, method: 'post' })) === 200);
  check('the client throws on an unknown link', /404 unknown link/.test(await threw(() => client(cp, 'typo').mode('refuse', 1))) && /404/.test(await threw(() => client(cp, 'typo').log())));

  // blank ids are deliveries nobody can account for
  const b1 = assertExactlyOnce(['a', '', null], ['a']);
  check('a delivery without an id fails and is counted', !b1.ok && b1.blank === 2 && /without an id 2/.test(b1.message), b1.message);
  check('an expected id that is blank fails', assertExactlyOnce(['a'], ['a', '  ']).ok === false);

  // the example of e2e-harness-base.md: the verdict AND proof that the fault met a request
  await c.clearLog(); received.length = 0; await c.mode('reply-lost', 1, 'POST'); await send('ex1'); await send('ex1');
  const ex = assertExactlyOnce(received, ['ex1']), hit = (await c.log()).some((r) => r.outcome === 'reply-lost');
  check('example: a blind retry after reply-lost is caught, and the log shows the fault was used', !ex.ok && hit, ex.message);
  await c.clearLog(); check('example: no request, no reply-lost row in the log', !(await c.log()).some((r) => r.outcome === 'reply-lost'));

  ctl.close(); link.srv.close(); target.close(); process.exit(fails ? 1 : 0);
})();
