#!/usr/bin/env bash
# Pins bin/contract-check.sh against the verbatim answers of two real models (Mendix CLI 0.9.0-beta, Mendix 11.18): an
# order app that publishes one REST operation and a stock app that reads it. fixtures/contract-check/ok = both keep to
# the contract; renamed = the publisher renamed "customer" to "customerName" under the same version, which
# `mendix app check` passes in both apps. No CLI needed: MXTK_CONTRACT_REPLAY.
# Usage: bash tests/wave2/test-contract-check.sh [path-to-contract-check.sh]
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; T="${1:-$HERE/../../bin/contract-check.sh}"; F="$HERE/fixtures/contract-check"
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
. "$HERE/../../bin/lib/portable.sh"; require_py
n=0; bad=0
fresh() { rm -rf "$W/sys"; cp -R "$F/system" "$W/sys"; }
commit() { git -C "$W/sys" init -q 2>/dev/null; git -C "$W/sys" add -A; git -C "$W/sys" -c user.name=t -c user.email=t@example.com -c core.hooksPath=/dev/null commit -qm x; }
edit() { "$PY" - "$W/sys/contracts/$1" "$2" <<'P'
import json, sys
p, code = sys.argv[1:]
d = json.load(open(p, encoding="utf-8"))
op = d["paths"]["/orders/{Number}"]["get"]
ex = op["responses"]["200"]["content"]["application/json"]["example"]
exec(code)
json.dump(d, open(p, "w", encoding="utf-8"), indent=2)
P
}
# want <case> <exit> <replay dir> <text the answer must hold, "" = none> [args]
want() {
  local name="$1" rc="$2" rep="$3" text="$4" out got; shift 4
  n=$((n+1))
  out="$(MXTK_CONTRACT_REPLAY="$F/$rep" bash "$T" check --registry "$W/sys/system.tsv" "$@" 2>&1)"; got=$?
  if [ "$got" = "$rc" ] && { [ -z "$text" ] || printf '%s\n' "$out" | grep -qF -- "$text"; }; then echo "ok   $name"
  else bad=$((bad+1)); echo "FAIL $name: exit $got (want $rc), looking for: $text"; printf '%s\n' "$out" | sed 's/^/     /'; fi
}

fresh; want "no git baseline is said, not passed" 3 ok "breaking changes: no git baseline"
commit;  want "both apps keep to it" 0 ok "2 of 2 app sides keep to 1 contract(s); 1 contract(s) compared"
want "publisher renamed a field" 1 renamed "Ordering.JSON_Order lacks customer"
want "the reader that did not change is still OK" 1 renamed "Stock.JSON_Order is read by Stock.SUB_Order_Fetch"
fresh; commit; edit orders-v1.openapi.json 'ex["customerName"] = ex.pop("customer")'
want "rename inside a version" 1 ok "VIOLATION   orders-v1.openapi.json getOrder: customer removed, still version 1.0.0"
fresh; commit; edit orders-v1.openapi.json 'ex["quantity"] = "12"'
want "another type inside a version" 1 ok "VIOLATION"
fresh; commit; edit orders-v1.openapi.json 'ex["carrier"] = "Road"'
want "added field: the reader is only stale" 1 ok "STALE       orders-v1.openapi.json: Stock.JSON_Order does not know carrier yet"
fresh; commit; rm "$W/sys/contracts/orders-v1.openapi.json"; echo '{}' > "$W/sys/contracts/x.json"
want "no contract left is not a pass" 2 ok "nothing to check"
# a second version beside the first
two() { cp "$W/sys/contracts/orders-v1.openapi.json" "$W/sys/contracts/orders-v2.openapi.json"
  edit orders-v2.openapi.json 'd["info"]["version"] = "2.0.0"; d["servers"][0]["url"] = "/rest/orders/v2"; ex["customerName"] = ex.pop("customer"); op["x-json-structure"] = "'"$1"'"'; }
fresh; commit; two JSON_Order; want "one structure name, two shapes" 2 ok "give the new one its own x-json-structure"
fresh; commit; two JSON_Order_v2; want "v2 written, not built" 3 ok "NOT BUILT   orders-v2.openapi.json: order-app serves nothing at rest/orders/v2"
commit; rm "$W/sys/contracts/orders-v1.openapi.json"
want "contract removed while it names a reader" 1 ok "orders-v1.openapi.json removed; it still named consumer(s) stock-app"
# who reads it
fresh; edit orders-v1.openapi.json 'd["info"]["x-consumers"] = []'; commit
want "a reader the contract does not name" 3 ok "stock-app holds the address rest/orders/v1 and is not named"
fresh; edit orders-v1.openapi.json 'del d["info"]["x-consumers"]'; commit
want "no word about readers" 3 ok "does not say who reads it"
fresh; edit orders-v1.openapi.json 'd["info"]["x-consumers"] = ["stock-app", "customer-app"]'; commit
want "an app outside the registry" 1 ok "names app customer-app, which the registry does not list"
fresh; printf 'stock\n' > "$W/sys/system.tsv"; want "malformed registry" 2 ok ""
fresh; mkdir "$W/cut"; head -c 900 "$F/ok/order-app.out" > "$W/cut/order-app.out"; cp "$F/ok/stock-app.out" "$W/cut/"
n=$((n+1)); out="$(MXTK_CONTRACT_REPLAY="$W/cut" bash "$T" check --registry "$W/sys/system.tsv" 2>&1)"; got=$?
[ $got = 2 ] && case "$out" in *"answer not understood"*) true ;; *) false ;; esac && echo "ok   a cut answer is refused" || { bad=$((bad+1)); echo "FAIL a cut answer: exit $got: $out"; }
# the form is made from the file, for each app the same text but the module
n=$((n+1)); a="$(bash "$T" form "$F/system/contracts/orders-v1.openapi.json" getOrder Ordering)"; b="$(bash "$T" form "$F/system/contracts/orders-v1.openapi.json" getOrder Stock)"
if [ -n "$a" ] && [ "${a#*Ordering}" = "${b#*Stock}" ] && case "$a" in *"(create-json-structure! 'Ordering 'JSON_Order "*) true ;; *) false ;; esac; then echo "ok   one form for both apps"; else bad=$((bad+1)); echo "FAIL form: $a"; fi
n=$((n+1)); h="$(bash "$T" --help)"; case "$h" in *"Exit: 0"*"MXTK_CONTRACT_REPLAY"*) case "$h" in *"set -u"*) bad=$((bad+1)); echo "FAIL --help prints code" ;; *) echo "ok   --help is the header" ;; esac ;; *) bad=$((bad+1)); echo "FAIL --help is cut" ;; esac
echo "contract-check: $((n-bad)) of $n"
[ "$bad" = 0 ]
