#!/usr/bin/env bash
# Fixture for bin/plan-render.sh — the generator for ledger Table 1, TEST-PLAN stubs and per-row briefs.
#
# Usage: bash tests/wave2/test-plan-render.sh bin/plan-render.sh
#
# Golden input is CAPTURED (fixtures/plan-render/CAPTURE.md): three real builds' plans, BRDs, ledgers, TEST-PLANs.
#   T1  single BRD: without --adopt a hand Table 1 is left alone and named; nothing else in the ledger changes
#   T2  single BRD --adopt: the generated (pointer, row) pairs equal the hand ledger's 50 of 50; Table 2 kept byte for
#       byte; coverage-check.sh UNCLAIMED 0; wildcard leaves counted apart (0 exact, 579 wildcard-only)
#   T3  test stubs: exactly UC-08 has no test -> stub T-UC-08; existing test rows untouched
#   T4  idempotent: a second run writes nothing, --check exits 0; a plan edit makes --check exit 1
#   T5  a test row naming UC-08 retires the stub; hand text outside a brief's markers survives a re-run
#   T6  briefs: one per BUILD/FIX row, each <= 2,000 words, row 09 carries its access cell and its tests
#   T7  five BRDs, per-BRD ledger files, BRD-prefixed claims between one-row tables: 72 of 72 pairs; UC102/202/304 untested
#   T8  a plan with no claims: --adopt refuses ("not comparable") and leaves the 9-row hand ledger untouched; its tests
#       cite BRDs, never a use-case id: no stubs (plain run included), the BRD no test names (F009) is reported
#   T9  two-tree layout (app/ holds the .mpr): identical output — the instrument reads only architecture/, docs/, analysis/
set -uo pipefail

SUT="${1:?usage: test-plan-render.sh /path/to/bin/plan-render.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
HERE="$(cd "$(dirname "$0")" && pwd)"
FX="$HERE/fixtures/plan-render"
ENGINE="$(dirname "$SUT")/coverage-check.sh"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

mk() {  # mk <case> <dest>: the captured case laid out as a project
  mkdir -p "$2/analysis/idea/knowledge-base/brd"
  (cd "$FX/$1" && tar cf - architecture docs) | (cd "$2" && tar xf -)
  cp "$FX/$1"/brd/*.brd.json "$2/analysis/idea/knowledge-base/brd/"
}
# pairs <file> <gen 0|1>: "pointer row" per Table 1 line, sorted (pointer without BRD prefix/count; row without zeros)
pairs() {
  awk -v gen="$2" '
    function t(s) { gsub(/^[ \t`]+|[ \t`]+$/, "", s); return s }
    /plan-render:ledger BEGIN/ { inb = 1; next } /plan-render:ledger END/ { inb = 0; next }
    gen == 1 && !inb { next }
    gen == 0 && inb { next }
    !/^[ \t]*\|/ { on = 0; next }
    { n = split($0, c, "|"); if (tolower(t(c[2])) == "pointer") { on = (n == 9); next } }
    !on || c[2] ~ /^[ :|-]+$/ { next }
    { p = c[2]; gsub(/[` ]/, "", p); sub(/\([0-9]+\)$/, "", p); sub(/^F[0-9]+\//, "/", p)
      x = c[3] " " c[4] " " c[5] " " c[6]; r = "?"
      if (match(x, /[Rr]ows? +(CR-)?[0-9]+[a-z]?/)) { r = substr(x, RSTART, RLENGTH); sub(/^[Rr]ows? +/, "", r) }
      else if (match(x, /CR-[0-9]+/)) r = substr(x, RSTART, RLENGTH)
      if (r ~ /^[0-9]+$/) r = r + 0
      print p " " r }' "$1" | sort
}
outside() { awk '/plan-render:[a-z-]+ BEGIN/ { s = 1; next } /plan-render:[a-z-]+ END/ { s = 0; next } !s' "$1"; }

echo "== T1: single BRD, hand Table 1 left alone without --adopt =="
d="$TMP/one"; mk single-brd "$d"
out="$(bash "$SUT" "$d" 2>&1)"; rc=$?
if [ "$rc" = 0 ] && cmp -s "$d/architecture/coverage-ledger.md" "$FX/single-brd/architecture/coverage-ledger.md" \
   && printf '%s' "$out" | grep -q 'hand-written Table 1 (line 7)'; then ok "ledger untouched, named on stdout"
else bad "rc=$rc or ledger changed or no note" "$out"; fi

echo "== T2: --adopt reproduces the hand Table 1 =="
out="$(bash "$SUT" "$d" --adopt 2>&1)"
h="$(pairs "$FX/single-brd/architecture/coverage-ledger.md" 0)"; g="$(pairs "$d/architecture/coverage-ledger.md" 1)"
nh="$(printf '%s\n' "$h" | grep -c .)"
[ "$h" = "$g" ] && [ "$nh" = 50 ] && ok "50 of 50 (pointer, row) pairs equal" || bad "pairs differ ($nh hand)" "$(diff <(echo "$h") <(echo "$g") | head)"
t2a="$(sed -n '/^## NON-BUILDABLE/,$p' "$FX/single-brd/architecture/coverage-ledger.md")"
t2b="$(sed -n '/^## NON-BUILDABLE/,$p' "$d/architecture/coverage-ledger.md")"
[ -n "$t2a" ] && [ "$t2a" = "$t2b" ] && ok "Table 2 kept byte for byte" || bad "Table 2 changed"
head -3 "$d/architecture/coverage-ledger.md" | cmp -s - <(head -3 "$FX/single-brd/architecture/coverage-ledger.md") && ok "hand header kept" || bad "hand header changed"
e="$(bash "$ENGINE" --summary "$d"/analysis/idea/knowledge-base/brd/F001-*.brd.json "$d/architecture/coverage-ledger.md")"
printf '%s' "$e" | grep -q 'UNCLAIMED:     0' && printf '%s' "$e" | grep -q 'CLAIMED:       579' && ok "engine: 579 claimed, 0 unclaimed" || bad "engine verdict" "$e"
grep -q '\*\*0 by an exact pointer, 579 only through 50 wildcard(s)\*\*' "$d/architecture/coverage-ledger.md" && ok "wildcard leaves counted apart" || bad "no wildcard count line"
[ "$(grep -c '| WILDCARD ' "$d/architecture/coverage-ledger.md")" = 50 ] && ok "each wildcard claim flagged" || bad "WILDCARD flag count"

echo "== T3: requirement -> test gap =="
printf '%s' "$out" | grep -q 'use cases with no test: 1 of 20' && printf '%s' "$out" | grep -q 'T-UC-08  UC-08' && ok "UC-08 is the only use case with no test" || bad "gap report" "$out"
grep -q '^| T-UC-08 | - | UC-08 View request with approval history (F001) |' "$d/docs/progress/TEST-PLAN.md" && ok "stub row in TEST-PLAN.md" || bad "stub row"
diff <(outside "$d/docs/progress/TEST-PLAN.md" | grep -v '^$') <(grep -v '^$' "$FX/single-brd/docs/progress/TEST-PLAN.md") >/dev/null && ok "existing TEST-PLAN text unchanged" || bad "hand TEST-PLAN text changed"
grep -q '| `/useCases/7/\* (17)` | WILDCARD 17 leaves | UC-08 View request with approval history | row 10 |.*| NO TEST |' "$d/architecture/coverage-ledger.md" && ok "ledger acceptance cell = NO TEST for UC-08" || bad "acceptance join"

echo "== T4: idempotent =="
before="$(cd "$d" && find . -type f -exec cksum {} + | sort)"
out2="$(bash "$SUT" "$d" 2>&1)"; after="$(cd "$d" && find . -type f -exec cksum {} + | sort)"
[ "$before" = "$after" ] && printf '%s' "$out2" | grep -q 'written: nothing' && ok "second run writes nothing" || bad "second run changed files" "$out2"
bash "$SUT" "$d" --check >/dev/null 2>&1 && ok "--check exit 0" || bad "--check not clean"
sed 's#^  /pages/6/\* (4)$#  /pages/6/* (4)\n  /pages/7/* (4)#' "$d/architecture/build-plan.md" > "$TMP/p" && cp "$TMP/p" "$d/architecture/build-plan.md"
bash "$SUT" "$d" --check >/dev/null 2>&1; [ $? = 1 ] && ok "--check exit 1 after a claim is added" || bad "--check missed the plan edit"

echo "== T5: retiring a stub; hand text kept =="
d="$TMP/one-b"; mk single-brd "$d"; bash "$SUT" "$d" >/dev/null 2>&1
awk '{ print } /^\| T-12 /{ print "| T-13 | PurchaseRequests | UC-08 history | Requester | open detail | history shown | expect no row -> FAIL |" }' \
  "$d/docs/progress/TEST-PLAN.md" > "$TMP/tp" && cp "$TMP/tp" "$d/docs/progress/TEST-PLAN.md"
echo "hand note kept" >> "$d/docs/briefs/09.md"
out="$(bash "$SUT" "$d" 2>&1)"
printf '%s' "$out" | grep -q 'use cases with no test: 0 of 20' && ! grep -q 'T-UC-08' "$d/docs/progress/TEST-PLAN.md" && ok "stub retired by T-13" || bad "stub not retired" "$out"
grep -q 'All 20 BRD use cases are named by a test row' "$d/docs/progress/TEST-PLAN.md" && ok "block says 20 of 20" || bad "block text"
tail -n 1 "$d/docs/briefs/09.md" | grep -q 'hand note kept' && ok "hand line in a brief survives" || bad "brief hand text lost"

echo "== T6: briefs =="
n="$(ls "$d/docs/briefs" | grep -c .)"
[ "$n" = 20 ] && ok "20 briefs (BUILD/FIX rows and rows with claims)" || bad "expected 20 briefs, got $n"
mx=0; for f in "$d"/docs/briefs/*.md; do w="$(wc -w < "$f" | tr -d ' ')"; [ "$w" -gt "$mx" ] && mx="$w"; done
[ "$mx" -le 2000 ] && ok "largest brief $mx words (<= 2,000)" || bad "brief over budget: $mx"
grep -q 'with `--row 09`; never the whole set' "$d/docs/briefs/09.md" && ok "brief 09 carries its test scope" || bad "brief 09 has no test scope line"
grep -q '^| ACT_Step_Approve/Reject | — | Approver | Director |' "$d/docs/briefs/09.md" && grep -q '^- UC-03 Submit request: T-02, T-03' "$d/docs/briefs/09.md" \
  && ok "row 09: access cell and tests" || bad "row 09 brief content"

echo "== T7: five BRDs, per-BRD ledger files =="
d="$TMP/five"; mk per-brd-dirs "$d"
out="$(bash "$SUT" "$d" --adopt 2>&1)"
all=0; same=1
for f in "$FX"/per-brd-dirs/architecture/modules/*/coverage-ledger/*.md; do
  r="${f#$FX/per-brd-dirs/}"; h="$(pairs "$f" 0)"; g="$(pairs "$d/$r" 1)"
  all=$((all + $(printf '%s\n' "$h" | grep -c .))); [ "$h" = "$g" ] || { same=0; bad "pairs differ in $r" "$(diff <(echo "$h") <(echo "$g") | head -5)"; }
done
[ "$same" = 1 ] && [ "$all" = 72 ] && ok "72 of 72 pairs over 5 files" || bad "expected 72 equal pairs, got $all"
[ "$(printf '%s\n' "$out" | grep -c 'UNCLAIMED 0')" = 5 ] && ok "engine UNCLAIMED 0 for each BRD" || bad "engine" "$out"
printf '%s' "$out" | grep -q 'ledger F001: 62 leaves · 57 claimed · 1 exact · 56 wildcard-only' && ok "exact and wildcard-only counted apart" || bad "F001 counts" "$out"
for u in T-UC102 T-UC202 T-UC304; do printf '%s' "$out" | grep -q "^    $u " || bad "$u not reported"; done
printf '%s' "$out" | grep -q 'use cases with no test: 3 of 14' && ok "untested: UC102, UC202, UC304" || bad "untested count" "$out"

echo "== T8: a plan with no claims; tests that cite BRDs, not use cases =="
d="$TMP/none"; mk no-claims "$d"
L=architecture/modules/Packing/coverage-ledger/F009-exports.md
out0="$(bash "$SUT" "$d" 2>&1)"
cmp -s "$d/docs/progress/TEST-PLAN.md" "$FX/no-claims/docs/progress/TEST-PLAN.md" && ok "plain run writes no stubs into TEST-PLAN.md" || bad "plain run changed TEST-PLAN.md" "$out0"
out="$(bash "$SUT" "$d" --adopt 2>&1)"
cmp -s "$d/$L" "$FX/no-claims/$L" && ok "--adopt leaves the 9-row hand ledger untouched" || bad "--adopt changed the hand ledger" "$(diff "$FX/no-claims/$L" "$d/$L" | head -5)"
printf '%s' "$out" | grep -q 'not comparable: hand Table 1 maps rows, the plan has no claims:' && ok "says not comparable" || bad "no not-comparable note" "$out"
printf '%s' "$out" | grep -q 'BUILD rows with no claims: 15 of 15' && ok "15 of 15 BUILD rows named" || bad "no-claims rows" "$out"
printf '%s' "$out" | grep -q 'use cases: not comparable' && printf '%s' "$out" | grep -q 'BRDs no test names: 1 of 1 (F009)' \
  && ok "use cases not comparable; F009 is the BRD no test names" || bad "BRD-level gap" "$out"
cmp -s "$d/docs/progress/TEST-PLAN.md" "$FX/no-claims/docs/progress/TEST-PLAN.md" && ! printf '%s' "$out" | grep -q '^    T-UC' && ok "no stubs written or listed" || bad "stubs written"

echo "== T9: two-tree layout =="
d1="$TMP/l1"; d2="$TMP/l2"; mk single-brd "$d1"; mk single-brd "$d2"; mkdir -p "$d2/app"; : > "$d2/app/App.mpr"
bash "$SUT" "$d1" --adopt >/dev/null 2>&1; bash "$SUT" "$d2" --adopt >/dev/null 2>&1; rm -rf "${d2:?}/app"
diff -r "$d1" "$d2" >/dev/null && ok "same output with the .mpr under app/" || bad "layouts differ"

echo
echo "plan-render: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
