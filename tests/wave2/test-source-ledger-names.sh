#!/usr/bin/env bash
# Usage: bash tests/wave2/test-source-ledger-names.sh /path/to/bin/source-ledger.sh
#
# How often an artifact names a source file (the "named on N lines" of the ledger): lines are counted once however often
# they name the file, with and without extension or a leading Word_ prefix, in any case, umlauts composed or not, CRLF or
# not. Guards the search that replaced splitting the whole artifact once per source file (56 s of an 84 s gate with 8,936
# source files). Invented file names.
set -uo pipefail
LEDGER="${1:?usage: test-source-ledger-names.sh /path/to/bin/source-ledger.sh}"
BIN="$(cd "$(dirname "$LEDGER")" && pwd)"
# shellcheck disable=SC1091
. "$BIN/lib/portable.sh"
require_py
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
W="$W" "$PY" - <<'PY'
import json, os
w = os.environ['W']; names = ['Form_StockLedger.cls', 'Order.al', 'ab.al', 'Über.txt', 'Missing.al']
os.makedirs(w + '/sources'); os.makedirs(w + '/analysis/kb')
for n in names: open(w + '/sources/' + n, 'w', encoding='utf-8').write('x\n')
open(w + '/analysis/kb/a.md', 'w', encoding='utf-8', newline='').write(
    'Order.al and order.al on one line\r\nthe ORDER screen\r\n\r\nstockledger keeps balances\r\nab.al\r\nab alone\r\nU\u0308ber\r\nlast line: Order')
open(w + '/analysis/kb/b.md', 'w', encoding='utf-8').write('Form_StockLedger.cls: 3 procedures\n')
open(w + '/analysis/kb/empty.md', 'w').close()
json.dump({'sourceRoot': 'sources', 'inventory': [{'rel': n, 'path': n, 'kind': 'code', 'answers': []} for n in names],
           'dispositions': [{'pattern': '*', 'state': 'extracted', 'artifact': 'analysis/kb', 'evidence': 'e'}]},
          open(w + '/analysis/source-sufficiency.json', 'w'))
PY
got="$(bash "$LEDGER" check "$W" --json --quiet | tr -d '\r' | "$PY" -c 'import json, sys
for r in json.load(sys.stdin)["rows"]: print(ascii(r["rel"]), r["verdict"], r.get("nameHits", "-"))' | tr -d '\r')"
want="'Form_StockLedger.cls' EXTRACTED 2
'Order.al' EXTRACTED 3
'ab.al' EXTRACTED 1
'\\xdcber.txt' EXTRACTED 1
'Missing.al' FAULT -"
if [ "$got" = "$want" ]; then echo "PASS=1 FAIL=0"; else printf 'FAIL\n got:\n%s\n want:\n%s\nPASS=0 FAIL=1\n' "$got" "$want"; exit 1; fi
