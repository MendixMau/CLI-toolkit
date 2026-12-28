#!/usr/bin/env bash
# test-parity-check.sh — bin/parity-check.sh names an old file nobody decided on, and says so when it compared nothing.
# Input: fixtures/parity/old-toolkit-files.txt, `git ls-files` of the old toolkit at 6d62513 on 2026-12-28, without its
# tests/wave2/fixtures/ folder. The files themselves are made here, so their length means nothing except where a case sets it.
# Usage: bash tests/wave2/test-parity-check.sh [path-to-parity-check.sh]
set -u
TOOLKIT="$(cd "$(dirname "$0")/../.." && pwd)"
SUT="${1:-$TOOLKIT/bin/parity-check.sh}"
CAP="$TOOLKIT/tests/wave2/fixtures/parity/old-toolkit-files.txt"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n     %s\n' "$1" "$(printf '%s' "${2:-}" | tail -5)"; }
has() { case "$OUT" in *"$1"*) ok "$2" ;; *) bad "$2" "$OUT" ;; esac; }
hasnt() { case "$OUT" in *"$1"*) bad "$2" "$OUT" ;; *) ok "$2" ;; esac; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/parity.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
O="$TMP/old"; mkdir -p "$O"; T="$TMP/table.tsv"
g() { git -C "$O" -c user.email=t@t -c user.name=t -c core.autocrlf=false "$@"; }
g init -q .
( cd "$O" && sed 's#/[^/]*$##' "$CAP" | grep -v '\.[a-z]*$' | LC_ALL=C sort -u | tr '\n' '\0' | xargs -0 mkdir -p
  while IFS= read -r f; do mkdir -p "$(dirname "$f")" 2>/dev/null; echo x > "$f"; done < "$CAP" )
g add -A -f; g commit -qm old
sed "s/^# upstream: .*/# upstream: $(g rev-parse HEAD)/" "$TOOLKIT/bin/lib/parity.tsv" > "$T"
run() { OUT="$(bash "$SUT" "$O" --table "$T" "$@" 2>&1)"; RC=$?; }

run; base="$(printf '%s\n' "$OUT" | sed -n 's/^  undecided *//p')"
n="$(grep -c . "$CAP")"
[ "$RC" = 0 ] && [ -n "$base" ] && ok "the real list is read, exit 0" || bad "the real list is read" "$OUT"
has "old toolkit $n files" "all $n files of the capture are counted"

# A decision taken away: the file is named.
grep -v '^skills/app-analysis.md' "$T" > "$T.x"; mv "$T.x" "$T"; run
has "UNDECIDED  skills/app-analysis.md" "a file without a row is named"
[ "$RC" = 0 ] && ok "and it does not block (exit 0)" || bad "it does not block" "rc=$RC"
run --list undecided; has "skills/app-analysis.md" "--list undecided prints it"

# A file the old toolkit adds later must not hide under a wide row such as bug-logs/**.
echo x > "$O/bug-logs/brand-new-idea.md"; g add -A -f; g commit -qm later; run
has "UNDECIDED  bug-logs/brand-new-idea.md   (added there after" "a later file is undecided although bug-logs/** matches"
printf 'bug-logs/brand-new-idea.md\tout-mxcli\t-\ttest\n' >> "$T"; run
hasnt "UNDECIDED  bug-logs/brand-new-idea.md" "a row with its own path decides it"

# A guide that is here but lost most of its words.
i=0; while [ $i -lt 400 ]; do echo "ten words of plain text to make this one long"; i=$((i+1)); done > "$O/contrib/README.md"
g commit -qam long; run; has "SHORTER    contrib/README.md" "a file with far fewer words here is named"
printf 'contrib/README.md\tshorter\tcontrib/README.md\ttest\n' >> "$T"; run; hasnt "SHORTER    contrib/README.md" "a row with a reason settles it"

printf 'CHANGELOG-X.md\there\tno/such/file.md\ttest\nREADME.md\tout-other\t-\ttest\n' >> "$T"; run
has "no/such/file.md, which is not here" "a row that points at nothing is LOST"
has "README.md is here again" "a row about a file that is here is RETURNED"
has "STALE" "a row that decides nothing is STALE"

printf 'bug-logs/mxcli-bugs.md\tpartly\tno/such/half.md\ttest\n' | cat - "$T" > "$T.x"; mv "$T.x" "$T"; run
has "no/such/half.md, which is not here" "a partly row that points at nothing is LOST"
run --list partly; has "bug-logs/mxcli-bugs.md" "partly is a state of its own"

# A shallow checkout does not hold the pinned commit: every wide row would match and it would say "0 undecided".
git clone -q --depth 1 "file://$O" "$TMP/shallow" 2>/dev/null || git clone -q --depth 1 "$O" "$TMP/shallow"
FULL="$(g rev-parse HEAD~2)"; sed "s/^# upstream: .*/# upstream: $FULL/" "$T" > "$T.s"
OUT="$(bash "$SUT" "$TMP/shallow" --table "$T.s" 2>&1)"; RC=$?
[ "$RC" = 2 ] && ok "a checkout without the pinned commit: exit 2" || bad "without the pinned commit" "rc=$RC $OUT"
has "nothing compared" "and it says so"; hasnt "0 undecided" "and it does not say 0 undecided"

# Nothing compared is never a pass.
printf 'x\tnonsense\t-\ty\n' >> "$T"; run; [ "$RC" = 2 ] && ok "an unknown state: exit 2" || bad "unknown state" "rc=$RC $OUT"
printf '# empty\n' > "$T"; run; [ "$RC" = 2 ] && ok "an empty table: exit 2" || bad "empty table" "rc=$RC $OUT"
OUT="$(bash "$SUT" "$O/skills" 2>&1)"; RC=$?; [ "$RC" = 2 ] && ok "a folder inside a checkout: exit 2" || bad "folder inside a checkout" "rc=$RC $OUT"
echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
