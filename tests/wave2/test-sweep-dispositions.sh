#!/usr/bin/env bash
# Usage: bash tests/wave2/test-sweep-dispositions.sh [path-to-toolkit-root]
#
# Per-row dispositions of the sweep obligation (independent review of r6, 2026-11-27: the only remedy for a by-design
# NOTHING HAPPENED row was a whole-module --waive) and the two false NOTHING HAPPENED shapes of wiring-sweep.js.
# Golden input, captured: fixtures/field-build3/sweep-Customers.md, the third field build's real Customers sweep
# (Mendix CLI 11.16.1, Linux x64), and its sweep.json (sweep-Customers.json, the rows the partial is written from):
# 4 NOTHING HAPPENED = 3 Data grid 2 sort-header clicks + "Home" as ShopAdmin on Home.
# The classify()/rejudgeMenu() inputs are page states written here: the sweep's page state comes from a running app,
# which this fixture does not start; their field shapes are the build3 rows named above.
#   S1 the captured sweep: FAULT, 4 NOTHING HAPPENED
#   S2 SWEEP-ACCEPTED.tsv with `*` for the grid header: 1 left, "3 accepted"; S3 + the menu row: PASS
#   S4 a line with no reason accepts nothing; S5 an error row is never accepted
#   S6 a newer sweep-only-Customer_Overview.md with none replaces those 3 rows; an OLDER one does not
#   S7 a deleted list row (line 1 says 4, 3 listed) is still counted
#   S8 classify: aria-sort change and row-order change are "showed feedback"; no change stays NOTHING HAPPENED
#   S10 a newer sweep-only file not in the writer's shape (hand note, another module, N = 0, uncounted listed row,
#       missing table row, a row of another page) replaces nothing and is named IGNORED; the writer's own still counts
#   S9 rejudgeMenu: back on the same title = N/A (by design) "already here"; another title = PASS; nothing = null
set -uo pipefail
TK="$(cd "${1:-$(dirname "$0")/../..}" && pwd)"
CAP="$TK/tests/wave2/fixtures/field-build3/sweep-Customers.md"
OBCHECK="$TK/bin/lib/obligation-check.sh"
[ -r "$CAP" ] && [ -r "$OBCHECK" ] || { echo "missing fixture or subject"; exit 2; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/sweep-disp.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       got: %s\n' "$2"; }

P="$WORK/p"; D="$P/.claude/loop/sweep/Customers"
mkdir -p "$P/architecture/modules/Customers" "$D" "$P/docs/progress"
printf '# Customers\n' > "$P/architecture/modules/Customers/module-brief.md"; printf '# PROJECT\n' > "$P/PROJECT.md"
cp "$CAP" "$D/sweep.md"; touch -d '2026-11-27 19:00' "$D/sweep.md" 2>/dev/null || touch -t 202611271900 "$D/sweep.md"
sw() { bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation sweep '; }
acc() { printf 'module\tstate\telement\treason\n' > "$P/docs/progress/SWEEP-ACCEPTED.tsv"; printf '%b' "$@" >> "$P/docs/progress/SWEEP-ACCEPTED.tsv"; }
GRID='Customers\t*\tcustomerDataGrid > div "Name" "Name"\tData grid 2 sort header: a request, no data change\n'
HOME='Customers\tnavigation menu as ShopAdmin\ta "Home" "Home"\tHome clicked while Home is open\n'

l="$(sw)"; grep -q 'FAULT' <<<"$l" && grep -q 'Customers(4 NOTHING HAPPENED, 0 error)' <<<"$l" && grep -q 'SWEEP-ACCEPTED.tsv' <<<"$l" && grep -q -- '--only M.Page' <<<"$l" \
  && ok "S1 captured build3 sweep: FAULT, 4 NOTHING HAPPENED, the message names both per-row remedies" || bad "S1" "$l"
acc "$GRID"; l="$(sw)"
grep -q 'Customers(1 NOTHING HAPPENED, 0 error, 3 accepted' <<<"$l" && ok "S2 '*' accepts the grid header for all 3 roles: 1 left, 3 accepted" || bad "S2" "$l"
acc "$GRID" "$HOME"; l="$(sw)"
grep -q 'PASS' <<<"$l" && ok "S3 both by-design rows accepted: PASS" || bad "S3" "$l"
acc 'Customers\t*\tcustomerDataGrid > div "Name" "Name"\t\n' "$HOME"; l="$(sw)"
grep -q 'Customers(3 NOTHING HAPPENED' <<<"$l" && ok "S4 a line with an empty reason accepts nothing" || bad "S4" "$l"
acc "$GRID" "$HOME"; cp "$D/sweep.md" "$WORK/keep.md"
{ cat "$WORK/keep.md"; printf -- '- error: Customer_Overview as Manager / newButton "New" — page error: boom\n'; } > "$D/sweep.md"
printf 'Customers\tCustomer_Overview as Manager\tnewButton "New"\twant it gone\n' >> "$P/docs/progress/SWEEP-ACCEPTED.tsv"
l="$(sw)"; grep -q 'Customers(0 NOTHING HAPPENED, 1 error, 4 accepted' <<<"$l" && ok "S5 an error row is never accepted, even with a line for it" || bad "S5" "$l"
cp "$WORK/keep.md" "$D/sweep.md"; touch -t 202611271900 "$D/sweep.md"; acc "$HOME"
# The partial is written by wiring-sweep.js's own write() from the captured build3 rows of that page (its 3 grid-header
# rows re-judged as a fixed sweep would read them), so its shape is the writer's, not imagined here.
partial() {  # partial <out-dir> [node expression mapping each row]
  (cd "$TK" && node -e '
    const fs = require("fs"); const j = JSON.parse(fs.readFileSync(process.argv[1]));
    const w = require("./project-bin/wiring-sweep.js");
    const rows = j.rows.filter(r => r.state.startsWith("Customer_Overview as "))
      .map(r => r.effect === "NOTHING HAPPENED" ? Object.assign({}, r, { verdict: "PASS", effect: "showed feedback", observed: "sorted in place" }) : r);
    w.write("Customers", { pages: ["Customers.Customer_Overview"] }, rows, "none", "", 0, "Customers.Customer_Overview");
  ' "$CAPJ" --root "$1" >/dev/null 2>&1)
}
CAPJ="$TK/tests/wave2/fixtures/field-build3/sweep-Customers.json"
partial "$P"
touch -t 202611271800 "$D/sweep-only-Customer_Overview.md"; l="$(sw)"
grep -q 'Customers(3 NOTHING HAPPENED' <<<"$l" && ok "S6a a partial sweep OLDER than sweep.md replaces nothing" || bad "S6a" "$l"
touch -t 202611272000 "$D/sweep-only-Customer_Overview.md"; l="$(sw)"
grep -q 'PASS' <<<"$l" && ok "S6b a NEWER clean sweep-only-Customer_Overview.md replaces its page's 3 rows (menu row accepted): PASS" || bad "S6b" "$l"
acc ""; l="$(sw)"; grep -q 'Customers(1 NOTHING HAPPENED' <<<"$l" && ok "S6c the menu row is not on any page: only a full re-sweep or a line clears it" || bad "S6c" "$l"

# S10: a partial accepted only in the writer's shape (review of r7: a one-line hand note erased 3 NOTHING HAPPENED rows).
acc ""; cp "$D/sweep-only-Customer_Overview.md" "$WORK/good-partial.md"
forge() {  # forge <label> <content-file>: newer than sweep.md, must replace nothing (4 counted) and be named
  cp "$2" "$D/sweep-only-Customer_Overview.md"; touch -t 202611272000 "$D/sweep-only-Customer_Overview.md"
  local o; o="$(bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation sweep ')"
  grep -q 'Customers(4 NOTHING HAPPENED' <<<"$o" && grep -q 'IGNORED partial sweep(s): Customers: sweep-only-Customer_Overview.md(' <<<"$o" \
    && ok "S10 $1: ignored, named, 4 still counted" || bad "S10 $1" "$o"
}
printf 'hand note: re-checked the grid headers, fine\n' > "$WORK/f1"; forge "a one-line hand note" "$WORK/f1"
sed '1s/--only Customers.Customer_Overview; not the module sweep; module Customers;/--only Orders.Customer_Overview; not the module sweep; module Orders;/' "$WORK/good-partial.md" > "$WORK/f2"; forge "another module named on line 1" "$WORK/f2"
sed -E '1s/^[0-9]+ of [0-9]+ /0 of 0 /' "$WORK/good-partial.md" > "$WORK/f3"; forge "N = 0" "$WORK/f3"
sed -E '0,/^- none$/s//- NOTHING HAPPENED: Customer_Overview as Manager \/ newButton "New" — no URL, dialog, message, page or data change/' "$WORK/good-partial.md" > "$WORK/f4"; forge "a listed row line 1 does not count" "$WORK/f4"
grep -v '^| Customer_Overview as Manager ' "$WORK/good-partial.md" > "$WORK/f5"; forge "fewer table rows than line 1's N" "$WORK/f5"
sed -E '1s/0 NOTHING HAPPENED, 0 error/1 NOTHING HAPPENED, 0 error/; 0,/^- none$/s//- NOTHING HAPPENED: navigation menu as ShopAdmin \/ a "Home" "Home" — no URL/' "$WORK/good-partial.md" > "$WORK/f6"; forge "a listed row of another page" "$WORK/f6"
cp "$WORK/good-partial.md" "$D/sweep-only-Customer_Overview.md"; touch -t 202611272000 "$D/sweep-only-Customer_Overview.md"
l="$(bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation sweep ')"
grep -q 'Customers(1 NOTHING HAPPENED' <<<"$l" && ! grep -q IGNORED <<<"$l" && ok "S10 the writer's own partial still replaces its page's 3 rows, nothing ignored" || bad "S10 writer partial" "$l"

rm -f "$D/sweep-only-Customer_Overview.md"; acc "$GRID" "$HOME"
grep -v 'NOTHING HAPPENED: navigation menu as ShopAdmin' "$WORK/keep.md" > "$D/sweep.md"; l="$(sw)"
grep -q 'Customers(1 NOTHING HAPPENED' <<<"$l" && ok "S7 a deleted list row is still counted from line 1 (4 counted, 3 listed)" || bad "S7" "$l"

if command -v node >/dev/null 2>&1; then
  out="$(cd "$TK" && node -e '
    const w = require("./project-bin/wiring-sweep.js");
    const base = { url: "u", title: "Mendix - Customers", modals: 0, pageWidgets: "a,b", feedback: "", topModalText: "", topModalIsPage: false, expanded: 0, sorts: "none", rowOrder: "Bob|Ann", textLen: 500 };
    const net = [{ action: "runtimeOperation", status: 200, changed: false }];
    const r = x => w.classify(base, Object.assign({}, base, x), net, [])[0];
    console.log([r({ sorts: "ascending" }), r({ rowOrder: "Ann|Bob" }), r({}),
      String(w.rejudgeMenu({ title: "Mendix - Shop" }, Object.assign({}, base, { title: "Mendix - My orders" }), Object.assign({}, base, { title: "Mendix - Shop" }), "My orders")),
      String(w.rejudgeMenu({ title: "Mendix - Shop" }, Object.assign({}, base, { title: "Mendix - My orders" }), Object.assign({}, base, { title: "Mendix - Products" }), "My orders")),
      String(w.rejudgeMenu({ title: "Mendix - Shop" }, base, base, "My orders"))].join("\n"));' 2>&1)"
  l1="$(sed -n 1p <<<"$out")"; l2="$(sed -n 2p <<<"$out")"; l3="$(sed -n 3p <<<"$out")"
  [ "$l1" = "showed feedback" ] && [ "$l2" = "showed feedback" ] && [ "$l3" = "NOTHING HAPPENED" ] \
    && ok "S8 a sort header (aria-sort or row order changed) is showed feedback; no change stays NOTHING HAPPENED" || bad "S8" "$out"
  grep -q '^N/A (by design),already here,' <<<"$(sed -n 4p <<<"$out")" && grep -q '^PASS,navigated,' <<<"$(sed -n 5p <<<"$out")" && [ "$(sed -n 6p <<<"$out")" = "null" ] \
    && ok "S9 a menu item back on its own title is N/A already here; another title PASS; no move stays as it was" || bad "S9" "$out"
else echo "  skip S8-S9: no node"; fi

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
