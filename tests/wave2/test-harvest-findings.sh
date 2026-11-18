#!/usr/bin/env bash
# Usage: bash tests/wave2/test-harvest-findings.sh [path-to-harvest-learnings.sh]   (default: bin/ beside tests/)
#
# harvest-learnings.sh section 6 (issue #5, review of PR #20): FINDINGS.md entries become draft gotcha
# lines. Asserts, on a FINDINGS.md of 17 '##' entries in the two real heading shapes ("YYYY-MM-DD — row N: ..."
# and "F-n: ...", bullet bodies):
#   1. every entry is seen: 16 drafted + 1 suppressed = 17;
#   2. a dated heading is matched on its text, not its date: the one entry that repeats a known gotcha is suppressed;
#   3. the draft lines carry no project name (only the relative FINDINGS path);
#   4. neither the inbox file name nor the From: line carries the folder name;
#   5. the draft opens with the SCRUB BEFORE COMMIT banner.
# The input is hand-written (no captured real file is available) and uses neutral names only.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
H="${1:-$HERE/../../bin/harvest-learnings.sh}"
[ -r "$H" ] || { echo "test-harvest-findings: no script at $H"; exit 2; }
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
PROJ="$W/fixture-proj-7q"; INBOX="$W/inbox"; mkdir -p "$PROJ/docs/progress" "$INBOX"
{
  echo "# Findings"
  for i in 1 2 3 4 5 6 7 8 9 10; do
    printf '\n## 2026-10-%02d — row %d: sample trap number %d\n- symptom: example symptom %d\n- route: example workaround %d\n' "$((i+10))" "$((600+i))" "$i" "$i" "$i"
  done
  for i in 11 12 13 14 15 16; do
    printf '\n## F-%d: sample widget behaviour %d\n- example detail %d\n' "$i" "$i" "$i"
  done
  printf '\n## 2026-10-30 — row 9: Use the CLI by full path\n- already in the ledger\n'
} > "$PROJ/docs/progress/FINDINGS.md"
checks=0; fail=0
ok()  { checks=$((checks+1)); echo "  ok   $1"; }
bad() { checks=$((checks+1)); fail=$((fail+1)); echo "  FAIL $1"; }
bash "$H" "$PROJ" --to "$INBOX" >/dev/null 2>&1
D="$(ls "$INBOX"/*-gotchas.md 2>/dev/null | head -1)"
[ -n "$D" ] || { echo "  FAIL no -gotchas.md draft written"; echo "pass=0 fail=1"; exit 1; }
n="$(grep -c '^- \*\*' "$D")"
[ "$n" = 16 ] && ok "16 drafted + 1 known suppressed = 17 entries" || bad "drafted $n lines, expected 16"
grep -q 'Use the CLI by full path' "$D" && bad "dated duplicate of a known gotcha was drafted" || ok "dated heading matched on its text (known entry suppressed)"
grep -q 'sample trap number 1\*\*' "$D" && ok "date prefix stripped from the drafted heading" || bad "date prefix not stripped"
grep '^- \*\*' "$D" | grep -q 'fixture-proj-7q' && bad "project name in a draft line" || ok "no project name in draft lines"
grep '^- \*\*' "$D" | grep -q 'docs/progress/FINDINGS.md' && ok "relative file kept in draft lines" || bad "relative file missing"
ls "$INBOX" | grep -q 'fixture-proj-7q' && bad "folder name in an inbox file name" || ok "no folder name in inbox file names"
grep -m1 '^\*\*From:\*\*' "$D" | grep -q 'fixture-proj-7q' && bad "folder name in the From: line" || ok "no folder name in the From: line"
grep -q '^> SCRUB BEFORE COMMIT' "$D" && ok "SCRUB banner present" || bad "SCRUB banner missing"
echo "pass=$((checks-fail)) fail=$fail"; [ "$fail" = 0 ]
