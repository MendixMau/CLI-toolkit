#!/usr/bin/env bash
# Usage: bash tests/wave2/test-lead-card-citations.sh [path-to-skills/mendixcli-lead-card.md]
#
# Keeps the lead card's gate facts pointing at real code. The card (skills/mendixcli-lead-card.md) tells the lead
# what each gate reads and cites the code as `<file>:<line>[-<line>] <word>`, e.g. `gate-check.sh:2287-2428
# stage5_cli_check`. Independent re-review 2026-11-27: every gate-check.sh citation had drifted (one pointed at a blank
# line, one at source-sufficiency code), because nothing re-read them after the code moved.
#
# Asserted, per citation: the file resolves (bin/, bin/lib/, project-bin/), the range is inside the file, its first
# line is not blank, and the range contains the word (case-insensitive). Also: the card has no bare `(:NNNN)` citation
# and no `<file>:NNNN` without a word, and it holds at least one citation. A self-check proves a moved range fails.
set -uo pipefail
TK="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CARD="${1:-$TK/skills/mendixcli-lead-card.md}"
[ -r "$CARD" ] || { echo "SKIP: no card at $CARD"; echo "SCORE: 0/0 nothing to test"; exit 0; }
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; }

resolve() {  # resolve <basename> -> path, or nothing
  local d
  for d in bin bin/lib project-bin; do [ -f "$TK/$d/$1" ] && { echo "$TK/$d/$1"; return; }; done
}
# check_card <card> -> prints "ok|<msg>" / "bad|<msg>" lines, one per citation, plus the shape checks
check_card() {
  local card="$1" n=0 c file from to word path len first
  while IFS= read -r c; do
    [ -n "$c" ] || continue
    n=$((n+1))
    file="${c%%:*}"; c="${c#*:}"
    from="${c%% *}"; word="${c#* }"
    to="${from#*-}"; from="${from%-*}"
    path="$(resolve "$file")"
    if [ -z "$path" ]; then echo "bad|$file:$from-$to: file not found under bin/, bin/lib/, project-bin/"; continue; fi
    len="$(wc -l < "$path" | tr -d ' ')"
    if [ "$from" -gt "$to" ] || [ "$to" -gt "$len" ]; then echo "bad|$file:$from-$to: range outside the file ($len lines)"; continue; fi
    first="$(sed -n "${from}p" "$path")"
    if [ -z "${first//[[:space:]]/}" ]; then echo "bad|$file:$from-$to: first cited line is blank"; continue; fi
    # grep -c, not -q: -q stops reading early, sed then dies of SIGPIPE and pipefail reports a miss
    if sed -n "${from},${to}p" "$path" | grep -ciF -- "$word" >/dev/null; then echo "ok|$file:$from-$to contains '$word'"
    else echo "bad|$file:$from-$to does not contain '$word'"; fi
  done < <(grep -oE '`[A-Za-z0-9_.-]+\.(sh|py|js|tsv):[0-9]+(-[0-9]+)? [^`]+`' "$card" | tr -d '`' \
           | sed -E 's/^([^:]+):([0-9]+) /\1:\2-\2 /')
  [ "$n" -gt 0 ] && echo "ok|$n citation(s) found" || echo "bad|no citation found in the card"
  local bare
  bare="$(grep -noE '\(:[0-9]+|`:[0-9]+' "$card")"
  [ -z "$bare" ] && echo "ok|no bare (:NNNN) citation" || echo "bad|bare citation(s) without a file: $bare"
  bare="$(grep -oE '`[A-Za-z0-9_.-]+\.(sh|py|js|tsv):[0-9]+(-[0-9]+)?`' "$card")"
  [ -z "$bare" ] && echo "ok|every <file>:NNNN citation names a word" || echo "bad|citation(s) with no word: $bare"
}

echo "== the card: $CARD"
while IFS='|' read -r v msg; do
  [ "$v" = ok ] && ok "$msg" || bad "$msg"
done < <(check_card "$CARD")

echo "== self-check: a citation moved off its code fails"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/lead-card.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
printf 'x (`gate-check.sh:1-3 stage5_cli_check`) y (:2484) z `gate-check.sh:2287`\n' > "$WORK/card.md"
out="$(check_card "$WORK/card.md")"
grep -q "^bad|gate-check.sh:1-3 does not contain 'stage5_cli_check'" <<<"$out" && ok "a range without its word is reported" || bad "a moved range passed: $out"
grep -q '^bad|bare citation' <<<"$out" && ok "a bare (:NNNN) is reported" || bad "a bare citation passed"
grep -q '^bad|citation(s) with no word' <<<"$out" && ok "a citation with no word is reported" || bad "a wordless citation passed"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
