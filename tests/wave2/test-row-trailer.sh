#!/usr/bin/env bash
# Fixture for `bin/row.sh trailer <row>` (project-bin/row.sh): the Row:/Claims: commit trailers of a build-plan row.
#
# Usage: bash tests/wave2/test-row-trailer.sh project-bin/row.sh
#
# Golden input is CAPTURED: fixtures/row-trailer/build-plan.md (SOURCE.txt), the PurchaseRequests lean A/B build's plan
# (plain `claims:` blocks under `Row NN` lines, rows 00..17 plus CR-01..03 and FIX rows 20a..20e).
#   T1  row 09: `Row: 09` and its 9 claim pointers with counts, in plan order
#   T2  CR-03 and a FIX row with no claims (20a): Row: line, Claims: only where the plan has some
#   T3  `9` finds row 09 (numeric match), the trailer keeps what was asked
#   T4  a row that is not in the plan (99, CR-09): warning on stderr, exit 1, nothing on stdout
#   T5  no build plan: warning, exit 1
#   T6  runs under sh as well as bash (row.sh is #!/bin/sh), two-tree layout (.mpr under app/) changes nothing
set -uo pipefail
SUT="${1:?usage: test-row-trailer.sh /path/to/project-bin/row.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
HERE="$(cd "$(dirname "$0")" && pwd)"; PB="$(dirname "$SUT")"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mk() { mkdir -p "$1/bin" "$1/architecture"; cp "$SUT" "$1/bin/row.sh"; cp "$PB/mendix-bin.sh" "$PB/_claims.sh" "$1/bin/"
       cp "$HERE/fixtures/row-trailer/build-plan.md" "$1/architecture/build-plan.md"; }
d="$TMP/p"; mk "$d"

echo "== T1: row 09 =="
out="$(MENDIX_BIN=/nonexistent bash "$d/bin/row.sh" trailer 09 2>/dev/null)"; rc=$?
exp='Row: 09
Claims: /useCases/2/* (19), /useCases/3/* (12), /useCases/4/* (17), /useCases/5/* (16), /useCases/6/* (15), /microflows/5/* (4), /microflows/6/* (4), /microflows/7/* (4), /microflows/8/* (4)'
[ "$rc" = 0 ] && [ "$out" = "$exp" ] && ok "Row and 9 claims, exit 0" || bad "row 09 (rc=$rc)" "$out"

echo "== T2: CR row, FIX row without claims =="
out="$(bash "$d/bin/row.sh" trailer CR-03 2>/dev/null)"
[ "$out" = "$(printf 'Row: CR-03\nClaims: /useCases/19/* (14), /pages/8/* (4)')" ] && ok "CR-03" || bad "CR-03" "$out"
out="$(bash "$d/bin/row.sh" trailer 20a 2>/dev/null)"; rc=$?
[ "$rc" = 0 ] && [ "$out" = "Row: 20a" ] && ok "20a: Row only" || bad "20a (rc=$rc)" "$out"

echo "== T3: numeric match =="
out="$(bash "$d/bin/row.sh" trailer 9 2>/dev/null | head -1)"
[ "$out" = "Row: 9" ] && [ "$(bash "$d/bin/row.sh" trailer 9 2>/dev/null | grep -c '/useCases/')" = 1 ] && ok "9 -> row 09" || bad "numeric" "$out"

echo "== T4: not a plan row =="
for r in 99 CR-09; do
  out="$(bash "$d/bin/row.sh" trailer "$r" 2>"$TMP/err")"; rc=$?
  [ "$rc" = 1 ] && [ -z "$out" ] && grep -q "not a row of" "$TMP/err" && ok "$r: warns, exit 1, no trailer" || bad "$r (rc=$rc)" "$out$(cat "$TMP/err")"
done

echo "== T5: no plan =="
rm "$d/architecture/build-plan.md"
out="$(bash "$d/bin/row.sh" trailer 09 2>"$TMP/err")"; rc=$?
[ "$rc" = 1 ] && [ -z "$out" ] && grep -q "no .*build-plan.md" "$TMP/err" && ok "warns, exit 1" || bad "no plan (rc=$rc)" "$out"

echo "== T6: sh, two-tree layout =="
d2="$TMP/q"; mk "$d2"; mkdir -p "$d2/app"; : > "$d2/app/App.mpr"
[ "$(sh "$d2/bin/row.sh" trailer 09 2>/dev/null)" = "$exp" ] && ok "same output under sh with app/App.mpr" || bad "sh / two-tree"

echo
echo "row-trailer: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
