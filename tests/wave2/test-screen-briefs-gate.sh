#!/bin/bash
# test-screen-briefs-gate.sh — build-ready stops when a drawn screen has no brief (#250), and says which.
#
# WHY (2026-12-30): a field build had no design/screen-briefs.md. Stage 3 did not name it, build-ready passed,
# and the main page came out as seven sections with no line on what the user does there.
# Golden input: the four wireframes of fixtures/process-map (upstream's order approval app), and the good
# example in skills/screen-brief.md itself, so the format in the skill and the reader cannot drift apart.
#
# Usage: bash tests/wave2/test-screen-briefs-gate.sh [path-to-gate-check.sh]
# Positive control: against the gate-check.sh before #250 the cases that expect a line all fail.
set -u
TOOLKIT="$(cd "$(dirname "$0")/../.." && pwd)"
GATE="${1:-$TOOLKIT/bin/gate-check.sh}"
FIX="$TOOLKIT/tests/wave2/fixtures/process-map/design/wireframes"
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1 MXTK_GATE_CACHE_TTL_MIN=0
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
ok()  { echo "  ok   $1"; }
bad() { echo "  FAIL $1 :: ${2:-}"; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "missing '$3' in: $(printf '%s' "$2" | head -c 300)" ;; esac; }

# proj <name> <register lines> [base folder inside the project]
proj() { P="$TMP/$1"; B="$P/${3:-.}"; mkdir -p "$B/design" "$P/app"; : > "$P/app/App.mpr"
  cp -R "$FIX" "$B/design/wireframes"; printf '# Register\n\n%s\n' "$2" > "$P/PROJECT.md"; }
brief() { printf '### %s — Manager\nJob:            decide the next order\nPrimary action: Approve\n\n' "$1"; }
briefs() { local w; for w in "$B"/design/wireframes/*.html; do w="${w##*/}"; brief "${w%.html}"; done; }
gate() { OUT="$(bash "$GATE" --no-html "$P" build-ready 2>&1)"; LINE="$(printf '%s\n' "$OUT" | grep -m1 'screen briefs:')"
  FAILS="$(printf '%s\n' "$OUT" | sed -n 's/^BUILD-READY: FAIL — \([0-9]*\) .*/\1/p')"; }
RD="Entry mode: requirements-driven"
FIRST="$(cd "$FIX" && ls ./*.html | sed -n '1s/^\.\///;1s/\.html$//p')"

t_absent() { proj absent "$RD"; gate
  has "no file: stops, with the number of screens" "$LINE" "✗ screen briefs: no design/screen-briefs.md: 0 of 4"
  has "names the way out" "$LINE" "--waive artifact/screen-briefs"; A="$FAILS"
  has "Stage 3 lists the file" "$(printf '%s\n' "$OUT" | grep '^Artifact screen-briefs ')" "PENDING"
  briefs > "$B/design/screen-briefs.md"; gate
  has "all briefed: passes this point" "$LINE" "✓ screen briefs"
  [ "$FAILS" = "$((A-1))" ] && ok "exactly one item fewer fails" || bad "exactly one item fewer fails" "$A then $FAILS"; }
t_one() { proj one "$RD"; briefs | awk -v w="$FIRST" '/^### /{on=($2==w)} !on' > "$B/design/screen-briefs.md"; gate
  has "one missing: 3 of 4" "$LINE" "✗ screen briefs: 3 of 4"; has "and its name" "$LINE" "missing: $FIRST "; }
t_empty() { proj empty "$RD"; briefs | sed 's/^Primary action: .*/Primary action: <one button label>/' > "$B/design/screen-briefs.md"; gate
  has "the template's placeholder is not an answer" "$LINE" "✗ screen briefs: 0 of 4"
  briefs | sed 's/^Job:.*/Job:/' > "$B/design/screen-briefs.md"; gate
  has "an empty Job is not an answer" "$LINE" "✗ screen briefs: 0 of 4"
  briefs | grep '^###' > "$B/design/screen-briefs.md"; gate
  has "headings alone are not briefs" "$LINE" "✗ screen briefs: 0 of 4"; }
t_forms() { proj forms "$RD"; briefs | sed 's/^### \([^ ]*\)/## `\1`/; s/^Job:/- **Job:**/; s/$/\r/' | tr -d '\000' > "$B/design/screen-briefs.md"; gate
  has "backticks, bold, bullets and Windows line ends are read" "$LINE" "✓ screen briefs"
  { briefs | awk -v w="$FIRST" '/^### /{on=($2==w)} !on'; printf '### %s — Manager\nas `Order_Detail`, except: read-only\n' "$FIRST"; } > "$B/design/screen-briefs.md"; gate
  has "a brief that points at another screen counts" "$LINE" "✓ screen briefs"
  briefs | sed "s/^### $FIRST /### ${FIRST}_Old /" > "$B/design/screen-briefs.md"; gate
  has "a longer name is another screen" "$LINE" "missing: $FIRST "; }
t_skill() { proj skill "$RD"; rm "$B/design/wireframes/"*; echo '<html></html>' > "$B/design/wireframes/Request_Inbox.html"
  awk '/^\*\*Good:\*\*/{f=1} f' "$TOOLKIT/skills/screen-brief.md" > "$B/design/screen-briefs.md"; gate
  has "the good example in the skill passes" "$LINE" "✓ screen briefs"; }
t_nested() { proj nested "$RD" analysis/app; mkdir -p "$B/architecture"; gate; has "nested analysis/<name>/ layout: read there too" "$LINE" "0 of 4"
  briefs > "$B/design/screen-briefs.md"; gate; has "and passes there" "$LINE" "✓ screen briefs"; }
t_underway() { proj underway "$RD"; mkdir -p "$B/design/ui-reviews"; echo x > "$B/design/ui-reviews/ui-review-2026-12-01.html"; gate; C="$FAILS"
  has "a build under way is told, not stopped" "$LINE" "⚠ screen briefs"
  rm -r "$B/design/ui-reviews"; gate; [ "$FAILS" = "$((C+1))" ] && ok "control: without a review it counts" || bad "control: without a review it counts" "$C then $FAILS"; }
t_excused() { local r; for r in "Entry mode: existing-app-change" "$RD
Build type: poc" "$RD
Adopted at stage: 5 — build under way" "$RD
Waived artifact screen-briefs: drawn in the client's own workshop"; do
  proj "ex$((N=${N:-0}+1))" "$r"; gate; has "not owed: $(printf '%s' "$r" | tail -1 | cut -c1-40)" "$LINE" "✓ screen briefs"; done
  proj noreason "$RD
Waived artifact screen-briefs:"; gate; has "a waiver without a reason excuses nothing" "$LINE" "✗ screen briefs"; }

for t in absent one empty forms skill nested underway excused; do "t_$t" > "$TMP/out.$t" 2>&1 & done; wait
cat "$TMP"/out.*; PASS="$(cat "$TMP"/out.* | grep -c '^  ok ')"; FAIL="$(cat "$TMP"/out.* | grep -c '^  FAIL ')"
# A section that died early prints fewer lines, never a FAIL: the count is part of the check.
[ $((PASS+FAIL)) -eq 23 ] || { FAIL=$((FAIL+1)); echo "  FAIL ran $((PASS+FAIL-1)) checks, expected 23"; }
printf '\n%s: %d ok, %d FAIL\n' "$(basename "$0")" "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
