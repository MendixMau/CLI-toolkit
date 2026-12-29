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
#   T10 feature-prefixed ids (invented BRDs, written here): F002-UC01 in a BRD and in a test row are one id; it never counts
#       for UC01 of F001; a bare UC01 that both BRDs have is credited to none and named as ambiguous
#   T11 ids that hold their BRD's id (UC-F002-01, the shape of a real nine-BRD build): each is its own BRD's use case,
#       also after another BRD's id in the same cell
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
   && grep -q 'hand-written Table 1 (line 7)' <<<"$out"; then ok "ledger untouched, named on stdout"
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
grep -q 'UNCLAIMED:     0' <<<"$e" && grep -q 'CLAIMED:       579' <<<"$e" && ok "engine: 579 claimed, 0 unclaimed" || bad "engine verdict" "$e"
grep -q '\*\*0 by an exact pointer, 579 only through 50 wildcard(s)\*\*' "$d/architecture/coverage-ledger.md" && ok "wildcard leaves counted apart" || bad "no wildcard count line"
[ "$(grep -c '| WILDCARD ' "$d/architecture/coverage-ledger.md")" = 50 ] && ok "each wildcard claim flagged" || bad "WILDCARD flag count"

echo "== T3: requirement -> test gap =="
grep -q 'use cases with no test: 1 of 20' <<<"$out" && grep -q 'T-UC-08  UC-08' <<<"$out" && ok "UC-08 is the only use case with no test" || bad "gap report" "$out"
grep -q '^| T-UC-08 | - | UC-08 View request with approval history (F001) |' "$d/docs/progress/TEST-PLAN.md" && ok "stub row in TEST-PLAN.md" || bad "stub row"
diff <(outside "$d/docs/progress/TEST-PLAN.md" | grep -v '^$') <(grep -v '^$' "$FX/single-brd/docs/progress/TEST-PLAN.md") >/dev/null && ok "existing TEST-PLAN text unchanged" || bad "hand TEST-PLAN text changed"
grep -q '| `/useCases/7/\* (17)` | WILDCARD 17 leaves | UC-08 View request with approval history | row 10 |.*| NO TEST |' "$d/architecture/coverage-ledger.md" && ok "ledger acceptance cell = NO TEST for UC-08" || bad "acceptance join"

echo "== T4: idempotent =="
before="$(cd "$d" && find . -type f -exec cksum {} + | sort)"
out2="$(bash "$SUT" "$d" 2>&1)"; after="$(cd "$d" && find . -type f -exec cksum {} + | sort)"
[ "$before" = "$after" ] && grep -q 'written: nothing' <<<"$out2" && ok "second run writes nothing" || bad "second run changed files" "$out2"
bash "$SUT" "$d" --check >/dev/null 2>&1 && ok "--check exit 0" || bad "--check not clean"
sed 's#^  /pages/6/\* (4)$#  /pages/6/* (4)\n  /pages/7/* (4)#' "$d/architecture/build-plan.md" > "$TMP/p" && cp "$TMP/p" "$d/architecture/build-plan.md"
bash "$SUT" "$d" --check >/dev/null 2>&1; [ $? = 1 ] && ok "--check exit 1 after a claim is added" || bad "--check missed the plan edit"

echo "== T5: retiring a stub; hand text kept =="
d="$TMP/one-b"; mk single-brd "$d"; bash "$SUT" "$d" >/dev/null 2>&1
awk '{ print } /^\| T-12 /{ print "| T-13 | PurchaseRequests | UC-08 history | Requester | open detail | history shown | expect no row -> FAIL |" }' \
  "$d/docs/progress/TEST-PLAN.md" > "$TMP/tp" && cp "$TMP/tp" "$d/docs/progress/TEST-PLAN.md"
echo "hand note kept" >> "$d/docs/briefs/09.md"
out="$(bash "$SUT" "$d" 2>&1)"
grep -q 'use cases with no test: 0 of 20' <<<"$out" && ! grep -q 'T-UC-08' "$d/docs/progress/TEST-PLAN.md" && ok "stub retired by T-13" || bad "stub not retired" "$out"
grep -q 'All 20 BRD use cases are named by a test row' "$d/docs/progress/TEST-PLAN.md" && ok "block says 20 of 20" || bad "block text"
tail -n 1 "$d/docs/briefs/09.md" | grep -q 'hand note kept' && ok "hand line in a brief survives" || bad "brief hand text lost"

echo "== T6: briefs =="
n="$(ls "$d/docs/briefs" | grep -c .)"
[ "$n" = 20 ] && ok "20 briefs (BUILD/FIX rows and rows with claims)" || bad "expected 20 briefs, got $n"
mx=0; for f in "$d"/docs/briefs/*.md; do w="$(wc -w < "$f" | tr -d ' ')"; [ "$w" -gt "$mx" ] && mx="$w"; done
[ "$mx" -le 2000 ] && ok "largest brief $mx words (<= 2,000)" || bad "brief over budget: $mx"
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
grep -q 'ledger F001: 62 leaves · 57 claimed · 1 exact · 56 wildcard-only' <<<"$out" && ok "exact and wildcard-only counted apart" || bad "F001 counts" "$out"
for u in T-UC102 T-UC202 T-UC304; do grep -q "^    $u " <<<"$out" || bad "$u not reported"; done
grep -q 'use cases with no test: 3 of 14' <<<"$out" && ok "untested: UC102, UC202, UC304" || bad "untested count" "$out"

echo "== T8: a plan with no claims; tests that cite BRDs, not use cases =="
d="$TMP/none"; mk no-claims "$d"
L=architecture/modules/Packing/coverage-ledger/F009-exports.md
out0="$(bash "$SUT" "$d" 2>&1)"
cmp -s "$d/docs/progress/TEST-PLAN.md" "$FX/no-claims/docs/progress/TEST-PLAN.md" && ok "plain run writes no stubs into TEST-PLAN.md" || bad "plain run changed TEST-PLAN.md" "$out0"
out="$(bash "$SUT" "$d" --adopt 2>&1)"
cmp -s "$d/$L" "$FX/no-claims/$L" && ok "--adopt leaves the 9-row hand ledger untouched" || bad "--adopt changed the hand ledger" "$(diff "$FX/no-claims/$L" "$d/$L" | head -5)"
grep -q 'not comparable: hand Table 1 maps rows, the plan has no claims:' <<<"$out" && ok "says not comparable" || bad "no not-comparable note" "$out"
grep -q 'BUILD rows with no claims: 15 of 15' <<<"$out" && ok "15 of 15 BUILD rows named" || bad "no-claims rows" "$out"
grep -q 'use cases: not comparable' <<<"$out" && grep -q 'BRDs no test names: 1 of 1 (F009)' <<<"$out" \
  && ok "use cases not comparable; F009 is the BRD no test names" || bad "BRD-level gap" "$out"
cmp -s "$d/docs/progress/TEST-PLAN.md" "$FX/no-claims/docs/progress/TEST-PLAN.md" && ! grep -q '^    T-UC' <<<"$out" && ok "no stubs written or listed" || bad "stubs written"

echo "== T9: two-tree layout =="
d1="$TMP/l1"; d2="$TMP/l2"; mk single-brd "$d1"; mk single-brd "$d2"; mkdir -p "$d2/app"; : > "$d2/app/App.mpr"
bash "$SUT" "$d1" --adopt >/dev/null 2>&1; bash "$SUT" "$d2" --adopt >/dev/null 2>&1; rm -rf "${d2:?}/app"
diff -r "$d1" "$d2" >/dev/null && ok "same output with the .mpr under app/" || bad "layouts differ"

echo "== T10: feature-prefixed use-case ids =="
d="$TMP/pfx"; mkdir -p "$d/analysis/knowledge-base/brd" "$d/architecture" "$d/docs/progress"
brd() {  # brd <F id> <use-case id>...: an invented BRD with those use cases
  local id="$1" s="" u; shift
  for u in "$@"; do s="$s${s:+,}{\"id\":\"$u\",\"title\":\"Do $u\"}"; done
  printf '{"id":"%s","useCases":[%s]}\n' "$id" "$s" > "$d/analysis/knowledge-base/brd/$id-demo.brd.json"
}
brd F001 UC01 UC02 UC03 UC04
brd F002 F002-UC01 F002-UC02 F002-UC04
printf '| # | Kind | Step | Produces |\n|---|---|---|---|\n| 01 | BUILD | Demo | Demo.ACT_Do |\n\nclaims:\n  F001/useCases/* (8)\n' > "$d/architecture/build-plan.md"
tplan() {  # tplan <requirement cell of T-02>
  printf '| Id | Module | Requirement |\n|---|---|---|\n| T-01 | Demo | F002-UC01, UC02, F002-UC04 |\n| T-02 | Demo | %s |\n| T-03 | Demo | F001-UC03 |\n' "$1" > "$d/docs/progress/TEST-PLAN.md"
}
unt() { printf '%s\n' "$out" | awk '/use cases with no test:/ { on = 1; next } on && /^    T-/ { printf "%s ", $1 }'; }
tplan 'UC01'; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
grep -q '^    T-F002-' <<<"$out" && bad "a prefixed use case reads as untested" "$out" || ok "F002-UC01, UC02, F002-UC04 cover F002's own use cases"
[ "$(unt)" = "T-UC01 T-UC02 T-UC04 " ] && ok "F001's UC01, UC02 and UC04 stay untested (no false green from F002)" || bad "untested: $(unt)" "$out"
grep -q 'ambiguous: T-02 names UC01, a use case of F001 and F002; credited to none' <<<"$out" && ok "a bare UC01 that two BRDs have is named as ambiguous" || bad "no ambiguous line" "$out"
tplan 'F001-UC01'; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
[ "$(unt)" = "T-UC02 T-UC04 " ] && ! grep -q 'ambiguous:' <<<"$out" && ok "F001-UC01 covers UC01 of F001, stub retired" || bad "untested: $(unt)" "$out"
tplan 'rule 4 of F001: UC01'; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
[ "$(unt)" = "T-UC02 T-UC04 " ] && ok "a bare UC01 in a row that names one BRD counts for that BRD" || bad "untested: $(unt)" "$out"
tplan 'F002-UC01, UC03'; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
grep -q 'ambiguous: T-02 names UC03, a use case of F001; credited to none, write F001-UC03' <<<"$out" && ok "UC03 after F002-UC01, which F002 lacks, is not silently F001's" || bad "carried feature without that use case" "$out"
tplan 'F002-UC02; F001 rule 3, UC01'; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
[ "$(unt)" = "T-UC02 T-UC04 " ] && ok "F002-UC02; F001 rule 3, UC01: UC01 is F001's, the BRD named last" || bad "a BRD named between two mentions: $(unt)" "$out"
tplan 'F002-UC02, UC01 Do it (F001)'; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
grep -q 'ambiguous: T-02 names UC01, a use case of F001 and F002' <<<"$out" && ok "F002-UC02, UC01 (F001): ambiguous" || bad "a BRD in brackets behind the mention" "$out"
tplan 'F002 | UC03'; sed '/^| T-03 /d' "$d/docs/progress/TEST-PLAN.md" > "$TMP/tp" && cp "$TMP/tp" "$d/docs/progress/TEST-PLAN.md"; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
[ "$(unt)" = "T-UC01 T-UC02 T-UC03 T-UC04 " ] && grep -q 'ambiguous: T-02 names UC03, a use case of F001; credited to none' <<<"$out" \
  && ok "| F002 | UC03 |, which only F001 has: ambiguous, not F001's" || bad "a row naming only another BRD: $(unt)" "$out"
printf '| Id | Module | Requirement |\n|---|---|---|\n| T-01 | Demo | F009-UC01 |\n' > "$d/docs/progress/TEST-PLAN.md"; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
grep -q 'unknown use cases (no BRD has them): T-01 names F009-UC01' <<<"$out" && ! grep -q 'names a use-case id (tests cite' <<<"$out" \
  && ok "F009-UC01, which no BRD has, is named as unknown" || bad "unknown id" "$out"
d="$TMP/num"; mkdir -p "$d/analysis/knowledge-base/brd" "$d/architecture" "$d/docs/progress"   # files 01-orders, 02-cards: 01 is no feature word
for n in 01-orders 02-cards; do printf '{"useCases":[{"id":"UC01","title":"a"},{"id":"UC02","title":"b"}]}\n' > "$d/analysis/knowledge-base/brd/$n.brd.json"; done
printf '| # | Kind | Step | Produces |\n|---|---|---|---|\n| 01 | BUILD | Demo | Demo.ACT_Do |\n\nclaims:\n  01/useCases/* (4)\n' > "$d/architecture/build-plan.md"
tplan '02-cards: UC-01, UC-02'; sed '/^| T-0[13] /d' "$d/docs/progress/TEST-PLAN.md" > "$TMP/tp" && cp "$TMP/tp" "$d/docs/progress/TEST-PLAN.md"; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
[ "$(unt)" = "T-01-orders-UC01 T-01-orders-UC02 " ] && ! grep -q 'ambiguous:' <<<"$out" && ok "02-cards: UC-01, UC-02 covers those two of 02-cards" || bad "a BRD id that is a number: $(unt)" "$out"

echo "== T11: a use-case id that holds its BRD's id =="
d="$TMP/own"; mkdir -p "$d/analysis/knowledge-base/brd" "$d/architecture" "$d/docs/progress"
brd F001 UC-F001-01 UC-F001-02
brd F002 UC-F002-01 UC-F002-02
printf '| # | Kind | Step | Produces |\n|---|---|---|---|\n| 01 | BUILD | Demo | Demo.ACT_Do |\n\nclaims:\n  F001/useCases/* (4)\n' > "$d/architecture/build-plan.md"
printf '| Id | Module | Requirement |\n|---|---|---|\n| T-01 | Demo | F001 UC-F001-01, UC-F002-01 |\n' > "$d/docs/progress/TEST-PLAN.md"; out="$(bash "$SUT" "$d" --no-briefs 2>&1)"
! grep -q 'ambiguous:' <<<"$out" && ok "UC-F002-01 after F001 is not ambiguous" || bad "called ambiguous" "$out"
[ "$(unt)" = "T-UC-F001-02 T-UC-F002-02 " ] && ok "both named use cases are covered, the two nobody names are not" || bad "untested: $(unt)" "$out"

echo
echo "plan-render: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
