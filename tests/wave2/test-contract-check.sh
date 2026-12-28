#!/usr/bin/env bash
# Pins bin/contract-check.sh against the verbatim answers of two real models (Mendix CLI 0.9.0-beta, Mendix 11.18): an
# order app that publishes one REST operation and a stock app that reads it. fixtures/contract-check/ok = both keep to
# the contract; renamed = the publisher renamed "customer" to "customerName" under the same version, which
# `mendix app check` passes in both apps. nested/ = a second pair, same CLI: objects in objects, lists of objects and of
# plain values, a list at the top; skipped/ = its reader with one value taken out of the mapping. No CLI needed: MXTK_CONTRACT_REPLAY.
# Usage: bash tests/wave2/test-contract-check.sh [path-to-contract-check.sh]
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; T="${1:-$HERE/../../bin/contract-check.sh}"; F="$HERE/fixtures/contract-check"
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
. "$HERE/../../bin/lib/portable.sh"; require_py
n=0; bad=0
fresh() { rm -rf "$W/sys"; cp -R "$F/${1:-system}" "$W/sys"; }
commit() { git -C "$W/sys" init -q 2>/dev/null; git -C "$W/sys" add -A; git -C "$W/sys" -c user.name=t -c user.email=t@example.com -c core.hooksPath=/dev/null commit -qm x; }
edit() { "$PY" - "$W/sys/contracts/$1" "$2" <<'P'
import json, sys
p, code = sys.argv[1:]
d = json.load(open(p, encoding="utf-8"))
op = [o["get"] for k, o in d["paths"].items() if k.endswith("{Number}")][0]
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
# --- nothing compared is never a pass
fresh; edit orders-v1.openapi.json 'j = op["responses"]["200"]["content"]["application/json"]; del j["example"]; j["schema"] = {"type": "object"}'; commit
want "a 200 with a schema only" 3 ok "NOT CHECKED orders-v1.openapi.json getOrder: answer 200:"
want "and no side is counted as good" 3 ok "0 of 2 app sides"
fresh; edit orders-v1.openapi.json 'j = op["responses"]["200"]["content"]["application/json"]; j["examples"] = {"a": {"value": j.pop("example")}}'; commit
want "a 200 with examples" 3 ok "answer 200:"
fresh; edit orders-v1.openapi.json 'op["responses"]["201"] = op["responses"].pop("200")'; commit
want "a 201 only" 3 ok "answer 201:"
fresh; edit orders-v1.openapi.json 'op["responses"]["default"] = {"description": "error", "content": {"application/json": {"example": {"code": "x"}}}}'; commit
want "a default error answer is no gap" 0 ok "2 of 2 app sides"
fresh; commit; edit orders-v1.openapi.json 'del op["responses"]["200"]["content"]["application/json"]["example"]'
want "the example taken out" 1 ok "VIOLATION   orders-v1.openapi.json getOrder: the 200 example was taken out"
BODY='op["requestBody"] = {"required": True, "content": {"application/json": {"schema": {"type": "object", "required": ["a"], "properties": {"a": {"type": "string"}, "kind": {"type": "string", "enum": ["x", "y"]}}}}}}; sc = op["requestBody"]["content"]["application/json"]["schema"]'
fresh; edit orders-v1.openapi.json "$BODY"; commit
want "a request body is not compared with the apps" 3 ok "NOT CHECKED orders-v1.openapi.json getOrder: its request body"
edit orders-v1.openapi.json "$BODY; sc['properties']['note'] = {'type': 'string'}"; want "optional field in the body" 3 ok "ADDITIVE    orders-v1.openapi.json getOrder: request body: note added"
edit orders-v1.openapi.json "$BODY; sc['required'].append('kind')"; want "a body field became required" 1 ok "request body: kind became required"
edit orders-v1.openapi.json "$BODY; sc['properties']['kind']['enum'].pop()"; want "a body value taken out" 1 ok "value y no longer allowed"
edit orders-v1.openapi.json "$BODY; sc['properties']['a']['nullable'] = True"; want "a body field that may now be null" 3 ok "ADDITIVE    orders-v1.openapi.json getOrder: request body: a may now be null"
edit orders-v1.openapi.json "$BODY; sc['properties']['a']['type'] = ['string', 'null']"; want "the same in OpenAPI 3.1" 3 ok "ADDITIVE    orders-v1.openapi.json getOrder: request body: a: type null added"
edit orders-v1.openapi.json "$BODY; sc['properties']['a']['type'] = 'integer'"; want "another type in the body" 1 ok "request body: a: type string no longer allowed"
edit orders-v1.openapi.json "$BODY; op['requestBody']['content']['application/xml'] = {'schema': {'type': 'object'}}"; want "a second media type for the body" 3 ok "ADDITIVE    orders-v1.openapi.json getOrder: request body: application/xml added"
commit; edit orders-v1.openapi.json "$BODY"; want "a media type taken away" 1 ok "VIOLATION   orders-v1.openapi.json getOrder: request body: application/xml removed"
fresh; edit orders-v1.openapi.json "$BODY; sc['properties']['a']['nullable'] = True"; commit; edit orders-v1.openapi.json "$BODY"; want "null taken away" 1 ok "request body: a may no longer be null"
# allowing more under `not` forbids more: any difference there breaks
NOT="$BODY; sc['properties']['a']['not'] = {'type': ['integer']}"
fresh; edit orders-v1.openapi.json "$NOT"; commit; want "the same not" 3 ok "compared with HEAD"
edit orders-v1.openapi.json "$NOT; sc['properties']['a']['not']['type'] = ['integer', 'null']"; want "a wider type under not" 1 ok "VIOLATION   orders-v1.openapi.json getOrder: request body: a: the part under \`not\` changed"
edit orders-v1.openapi.json "$NOT; sc['properties']['a']['not'] = {'type': []}"; want "a narrower type under not" 1 ok "the part under \`not\` changed"
# fourteen schemas that all refer to each other: following every way through them never ends. The body uses them; a change
# far in is still found, and so is a change behind an unchanged \$ref
RING="$BODY; N = range(14); d['components'] = {'schemas': {'S%d' % i: {'type': 'object', 'properties': dict([('p%d' % j, {'\$ref': '#/components/schemas/S%d' % j}) for j in N] + [('v', {'type': 'string'})])} for i in N}}; sc['properties']['s'] = {'\$ref': '#/components/schemas/S0'}"
fresh; edit orders-v1.openapi.json "$RING"; commit
n=$((n+1)); MXTK_CONTRACT_REPLAY="$F/ok" bash "$T" check --registry "$W/sys/system.tsv" > "$W/ring" 2>&1 & RP=$!
i=0; while kill -0 $RP 2>/dev/null && [ $i -lt 100 ]; do i=$((i+1)); sleep 0.2; done
if kill -0 $RP 2>/dev/null; then pkill -P $RP 2>/dev/null; kill $RP; bad=$((bad+1)); echo "FAIL schemas in a ring: not done after 20 s"; RING=
else wait $RP; got=$?; if [ $got = 3 ] && ! grep -q VIOLATION "$W/ring"; then echo "ok   schemas in a ring"; else bad=$((bad+1)); echo "FAIL schemas in a ring: exit $got"; cat "$W/ring"; fi; fi
if [ -n "$RING" ]; then
edit orders-v1.openapi.json "$RING; d['components']['schemas']['S13']['properties']['v']['type'] = 'integer'"; want "a change deep in the ring" 1 ok "v: type string no longer allowed"
fi
fresh; edit orders-v1.openapi.json "$BODY; d['components'] = {'schemas': {'S': {'type': 'string'}, 'T': {'type': 'integer'}}}; sc['properties'].update(x={'type': 'string'}, y={'type': 'string'})"; commit
edit orders-v1.openapi.json "sc = op['requestBody']['content']['application/json']['schema']['properties']; sc['x'] = {'\$ref': '#/components/schemas/S'}; sc['y'] = {'\$ref': '#/components/schemas/T'}"
want "a plain field replaced by a ref to another type" 1 ok "request body: y: type string no longer allowed"
fresh; edit orders-v1.openapi.json 'd["components"] = {"schemas": {"X": {"$ref": "#/components/schemas/Gone"}}}'; want "a ref that leads nowhere, in a part nothing uses" 2 ok "leads nowhere"
fresh; commit; edit orders-v1.openapi.json "$BODY"; want "a new required body" 1 ok "VIOLATION   orders-v1.openapi.json getOrder: request body became required"
fresh; commit; edit orders-v1.openapi.json 'd["components"] = {"parameters": {"P": {"name": "site", "in": "query", "required": True}}}; op["parameters"].append({"$ref": "#/components/parameters/P"})'
want "a required parameter behind a ref" 1 ok "parameter site became required"
fresh; edit orders-v1.openapi.json 'op["parameters"].append({"$ref": "common.json#/P"})'; commit
want "a ref to another file" 3 ok "points to another file: common.json#/P"
fresh; mv "$W/sys/contracts" "$W/c"; commit; mv "$W/c" "$W/sys/contracts"
want "a contract that was never committed" 3 ok "NOT CHECKED orders-v1.openapi.json is not in HEAD"
fresh; commit; two JSON_Order_v2; want "a new v2 is told apart" 3 ok "ADDITIVE    orders-v2.openapi.json is a new major version (2.0.0) beside orders-v1.openapi.json"
n=$((n+1)); if MXTK_CONTRACT_REPLAY="$F/ok" bash "$T" check --registry "$W/sys/system.tsv" 2>&1 | grep -q "is not in HEAD"; then bad=$((bad+1)); echo "FAIL the new v2 is also called uncommitted"; else echo "ok   and not called uncommitted"; fi
# --- malformed files: exit 2 with a message, never a traceback (exit 1 would read as "broken")
fresh; edit orders-v1.openapi.json 'd["info"]["x-consumers"] = "stock-app"'; want "x-consumers as a text" 2 ok "x-consumers must be a list"
fresh; echo '[]' > "$W/sys/contracts/orders-v1.openapi.json"; want "a contract that is a list" 2 ok "an OpenAPI file is a JSON object, this is a list"
fresh; edit orders-v1.openapi.json 'd["servers"] = ["x"]'; want "servers of another form" 2 ok "servers a list of objects"
fresh; edit orders-v1.openapi.json 'd["paths"] = []'; want "paths as a list" 2 ok "paths must be an object"
fresh; edit orders-v1.openapi.json 'ex["lines"] = []'; want "an empty list in the example" 2 ok "lines (empty)"
# --- objects in objects, lists, a list at the top
fresh nested-system; commit
want "nested contract, both apps keep to it" 0 nested "2 of 2 app sides"
want "a reader that skips a value" 0 skipped "UNREAD      shipments-v1.openapi.json: Desk.IMM_Shipment of desk-app does not take over lines.qty"
edit shipments-v1.openapi.json 'ex["sizes"] = ["S"]'; want "another type in a list of plain values" 1 nested "sizes[] is Integer, contract says String"
# --- live, against a server of our own
mkdir "$W/www"; printf '%s' '{"number":"S","weight":12,"address":{"city":"D","position":{"lat":1}},"lines":[],"tags":["a"],"sizes":[1]}' > "$W/www/a"
printf '%s' '{"number":"S","weight":"12","address":{"city":"D","position":{"lat":1}},"lines":[],"tags":["a"],"sizes":[1]}' > "$W/www/b"; printf '[]' > "$W/www/c"
cat > "$W/serve.py" <<'S'
import http.server, os, sys
w = sys.argv[1]
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
    def translate_path(self, path): return os.path.join(w, "www", path.strip("/"))
s = http.server.HTTPServer(("127.0.0.1", 0), H)
with open(os.path.join(w, "port.new"), "w") as f: f.write(str(s.server_port))
os.rename(os.path.join(w, "port.new"), os.path.join(w, "port"))
s.serve_forever()
S
"$PY" "$W/serve.py" "$W" & SRV=$!; trap 'kill $SRV 2>/dev/null; rm -rf "$W"' EXIT
i=0; while [ ! -s "$W/port" ] && [ $i -lt 50 ]; do i=$((i+1)); sleep 0.2; done
live() { # <case> <exit> <text> <operation> <file>
  local out got; n=$((n+1))
  out="$(NO_PROXY=127.0.0.1 no_proxy=127.0.0.1 bash "$T" live "$F/nested-system/contracts/shipments-v1.openapi.json" "$4" "http://127.0.0.1:$(cat "$W/port")/$5" 2>&1)"; got=$?
  if [ $got = "$2" ] && printf '%s\n' "$out" | grep -qF -- "$3"; then echo "ok   $1"; else bad=$((bad+1)); echo "FAIL $1: exit $got (want $2): $out"; fi; }
live "live: 12 for a decimal, and an empty list" 3 "NOT CHECKED lines has no item in this answer" getShipment a
live "live: only the compared fields are counted" 3 "live: 11 of 17 fields" getShipment a
live "live: a text for a decimal" 1 "weight is String, contract says Decimal" getShipment b
live "live: an empty list at the top" 3 "NOT CHECKED the list has no item" listShipments c
# the form is made from the file, for each app the same text but the module
n=$((n+1)); a="$(bash "$T" form "$F/system/contracts/orders-v1.openapi.json" getOrder Ordering)"; b="$(bash "$T" form "$F/system/contracts/orders-v1.openapi.json" getOrder Stock)"
if [ -n "$a" ] && [ "${a#*Ordering}" = "${b#*Stock}" ] && case "$a" in *"(create-json-structure! 'Ordering 'JSON_Order "*) true ;; *) false ;; esac; then echo "ok   one form for both apps"; else bad=$((bad+1)); echo "FAIL form: $a"; fi
n=$((n+1)); h="$(bash "$T" --help)"; case "$h" in *"Exit: 0"*"MXTK_CONTRACT_REPLAY"*) case "$h" in *"set -u"*) bad=$((bad+1)); echo "FAIL --help prints code" ;; *) echo "ok   --help is the header" ;; esac ;; *) bad=$((bad+1)); echo "FAIL --help is cut" ;; esac
echo "contract-check: $((n-bad)) of $n"
[ "$bad" = 0 ]
