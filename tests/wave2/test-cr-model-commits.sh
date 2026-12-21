#!/usr/bin/env bash
# Fixture for mxtk_unlogged_model_commits (bin/lib/build-log-read.sh) — the Mendix CLI route's
# change-request bypass check: a .mpr commit that names no CR-NN, plan row, finding/test id,
# fix/polish round or no-cr: reason is listed (warn-only, read by bin/gate-check.sh).
#
# Usage: bash tests/wave2/test-cr-model-commits.sh bin/lib/build-log-read.sh
#
# Golden input is CAPTURED (fixtures/cr-model-commits/SOURCE.txt): the 23 real .mpr commit
# messages and the build plan of the PurchaseRequests lean A/B build. Each test replays them as
# commits in a throwaway git repo (outside the toolkit) and reads the function's output.
#   T1  single-tree layout (.mpr at the project root): exactly the 2 untagged config scrubs
#   T2  two-tree layout (.mpr under app/): same 2
#   T3  the bypass: a run-scheme field committed as "Add urgent flag" is listed as the 3rd
#   T4  positive controls: "CR-04: …", "no-cr: …", "Row 18: …", a `Row: 19` trailer (bin/row.sh trailer) and a
#       non-.mpr commit are not listed
#   T5  scaffolding before the first plan-naming commit is not listed
#   T6  no plan / not a git repo → prints nothing, exit 0
#   T7  "Prefix rounding fix" is listed: fix/polish round needs a word boundary
set -uo pipefail

SUT="${1:?usage: test-cr-model-commits.sh /path/to/bin/lib/build-log-read.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
HERE="$(cd "$(dirname "$0")" && pwd)"
FX="$HERE/fixtures/cr-model-commits"
# shellcheck source=/dev/null
. "$SUT"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
G() { git -C "$1" -c user.email=fixture -c user.name=t -c commit.gpgsign=false "${@:2}"; }

# replay <dir> <mpr-relpath>: one commit per captured message, each touching the .mpr
replay() {
  local d="$1" m="$2" i=0
  mkdir -p "$d/$(dirname "$m")"; G "$d" init -q 2>/dev/null || git init -q "$d"
  mkdir -p "$TMP/msgs-$$"
  awk -v out="$TMP/msgs-$$" 'BEGIN { RS = "\x1e" }
    /[^[:space:]]/ { n++; i = index($0, "\x1f")
      f = sprintf("%s/%03d", out, n)
      printf "%s\n\n%s\n", substr($0, 1, i - 1), substr($0, i + 1) > f; close(f) }' "$FX/mpr-commits.captured"
  for f in "$TMP/msgs-$$"/*; do
    i=$((i+1)); echo "$i" > "$d/$m"; G "$d" add "$m"; G "$d" commit -q -F "$f"
  done
  rm -rf "$TMP/msgs-$$"
}

echo "== T1/T2: replay of the captured history, both layouts =="
for lay in single two; do
  d="$TMP/$lay"; m="App.mpr"; [ "$lay" = two ] && m="app/App.mpr"
  replay "$d" "$m"
  out="$(mxtk_unlogged_model_commits "$d" "$FX/build-plan.md")"
  n="$(printf '%s\n' "$out" | grep -c .)"
  scrub="$(printf '%s\n' "$out" | grep -c 'demo config scrubbed')"
  if [ "$n" = 2 ] && [ "$scrub" = 2 ]; then ok "$lay-tree: 2 of 23 listed, both config scrubs"
  else bad "$lay-tree: expected the 2 config scrubs, got $n" "$out"; fi
done

echo "== T3: the bypass (run-scheme field, no CR row) =="
d="$TMP/two"; echo x >> "$d/app/App.mpr"; G "$d" commit -qam "Add urgent flag"
out="$(mxtk_unlogged_model_commits "$d" "$FX/build-plan.md")"
if printf '%s\n' "$out" | tail -n 1 | grep -q ' Add urgent flag$' && [ "$(printf '%s\n' "$out" | grep -c .)" = 3 ]; then
  ok "listed as the 3rd"
else bad "bypass commit not listed as 3rd" "$out"; fi

echo "== T4: positive controls are not listed =="
for msg in "CR-04: urgent flag on the request" "no-cr: runtime rewrote demo config" "Row 18: approvals export"; do
  echo y >> "$d/app/App.mpr"; G "$d" commit -qam "$msg"
done
echo y >> "$d/app/App.mpr"; G "$d" commit -qam "Tidy captions" -m "$(printf 'Row: 19\nClaims: /pages/3/* (4)')"
echo z > "$d/README.md"; G "$d" add README.md; G "$d" commit -qm "Tweak readme without a tag"
n="$(mxtk_unlogged_model_commits "$d" "$FX/build-plan.md" | grep -c .)"
[ "$n" = 3 ] && ok "still 3 after CR / no-cr / row / Row: trailer / non-.mpr commits" || bad "expected 3, got $n"

echo "== T5: scaffolding before the build starts =="
d="$TMP/early"; mkdir -p "$d"; git init -q "$d"
echo 1 > "$d/App.mpr"; G "$d" add App.mpr; G "$d" commit -qm "Initial blank app"
echo 2 > "$d/App.mpr"; G "$d" commit -qam "Row 00: scaffold"
echo 3 > "$d/App.mpr"; G "$d" commit -qam "Rename thing"
out="$(mxtk_unlogged_model_commits "$d" "$FX/build-plan.md")"
if [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] && printf '%s' "$out" | grep -q 'Rename thing'; then
  ok "pre-build commit skipped, post-build untagged commit listed"
else bad "expected only 'Rename thing'" "$out"; fi

echo "== T7: 'fix round' needs a word boundary (review of PR #70) =="
echo 4 > "$d/App.mpr"; G "$d" commit -qam "Prefix rounding fix on totals"
out="$(mxtk_unlogged_model_commits "$d" "$FX/build-plan.md")"
printf '%s\n' "$out" | grep -q 'Prefix rounding fix' && ok "'Prefix rounding' is not excused as a fix round" || bad "'Prefix rounding fix' was excused" "$out"

echo "== T6: no plan / no git =="
out="$(mxtk_unlogged_model_commits "$d" "$TMP/nope.md")"; rc=$?
[ -z "$out" ] && [ "$rc" = 0 ] && ok "no plan → nothing, exit 0" || bad "no plan printed '$out' rc=$rc"
mkdir -p "$TMP/nogit"
out="$(mxtk_unlogged_model_commits "$TMP/nogit" "$FX/build-plan.md")"; rc=$?
[ -z "$out" ] && [ "$rc" = 0 ] && ok "not a repo → nothing, exit 0" || bad "not a repo printed '$out' rc=$rc"

echo
echo "test-cr-model-commits: $PASS ok, $FAIL FAIL"
[ "$FAIL" = 0 ]
