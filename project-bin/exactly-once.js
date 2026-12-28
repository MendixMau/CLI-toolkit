'use strict';
// Exactly-once assertion keyed on an idempotency id. Node, no dependencies.
// Feed it what the receiving side recorded (rows, mock request log, DB select), one id per delivery.
//   const { countById, assertExactlyOnce } = require('./exactly-once');
//   const r = assertExactlyOnce(ids, expected);   // r.ok, r.missing, r.duplicates, r.unexpected, r.blank, r.message
//   assert(r.ok, r.message);                      // it returns the verdict, it does not throw
// ids      array of idempotency ids as seen by the receiver (repeats = redelivery that was NOT deduplicated)
// expected array of ids the sender is known to have submitted; each must appear exactly once.
//          An EMPTY expected list fails ("0 of 0" would be a vacuous green): the denominator must be real.
// A blank id (null, undefined, '' or spaces) on either side fails and is counted: a delivery without an id cannot be
// told from a second one, so it must not disappear from the count.
const isBlank = (id) => id === null || id === undefined || String(id).trim() === '';
function countById(ids) {
  const m = new Map();
  for (const id of ids) if (!isBlank(id)) m.set(String(id), (m.get(String(id)) || 0) + 1);
  return m;
}
function assertExactlyOnce(ids, expected) {
  const seen = countById(ids), want = new Set(expected.filter((id) => !isBlank(id)).map(String));
  const blank = [...ids].filter(isBlank).length, blankExpected = [...expected].filter(isBlank).length;
  const missing = [...want].filter((id) => !seen.has(id));
  const duplicates = [...seen].filter(([id, n]) => want.has(id) && n > 1).map(([id, n]) => ({ id, n }));
  const unexpected = [...seen.keys()].filter((id) => !want.has(id));
  const empty = want.size === 0;
  const ok = !empty && !blank && !blankExpected && !missing.length && !duplicates.length && !unexpected.length;
  const message = empty ? 'FAIL: expected list is empty, nothing was asserted (0 of 0 is not a pass)' : ok ? `exactly once: ${want.size} of ${want.size}` : `missing ${missing.length}, duplicated ${duplicates.length}, unexpected ${unexpected.length}, without an id ${blank}${blankExpected ? ` (and ${blankExpected} of the expected)` : ''}`;
  return { ok, empty, missing, duplicates, unexpected, blank, blankExpected, message };
}
module.exports = { countById, assertExactlyOnce };
