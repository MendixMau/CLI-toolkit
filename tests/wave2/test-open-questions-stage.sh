#!/usr/bin/env bash
# test-open-questions-stage.sh: a `Stage` column in analysis/sme-questions.md (skills/screen-brief.md) ties a
# question to its stage. Without it a screen question of Stage 3 blocked the Stage 1 gate.
# Ported from upstream's test-open-questions.sh, case 12a (the full upstream fixture was cut from this fork).
#
# Usage: bash tests/wave2/test-open-questions-stage.sh [path-to-open-questions.sh]
set -uo pipefail
SUT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/open-questions.sh}"
command -v jq >/dev/null 2>&1 || { echo "test-open-questions-stage: jq not available, skipping"; exit 0; }
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL $1"; [ -n "${2:-}" ] && echo "       got: $2"; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/oqstage.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
mkproj() { mkdir -p "$TMP/$1/analysis"; printf '# Test project\n## Decisions\n' > "$TMP/$1/PROJECT.md"; echo "$TMP/$1"; }

P="$(mkproj screen-brief)"
cat > "$P/analysis/sme-questions.md" <<'EOF'
| ID | Question | Recommended | Status | Stage |
|----|----------|-------------|--------|-------|
| SB-1 | May an owner withdraw an approved request? | yes, until arrival | Unraised | Stage 3 |
| SB-2 | Who reads the queue? | the harbourmaster | Answered: the harbourmaster and the deputy | Stage 3 |
| SB-3 | Is the stage 1 approval shown on the screen? | yes | Raised | Stage 3 |
EOF
[ "$("$SUT" "$P" --stage 2 --json | jq -r '"\(.counts.total) \(.blocking)"')" = "0 0" ] && ok "--stage 2 does not see screen-brief rows" || bad "screen-brief rows leak into --stage 2" "$("$SUT" "$P" --stage 2 --json | jq -c '[.questions[].id]')"
[ "$("$SUT" "$P" --stage 3 --json | jq -r '[.questions[].stage]|unique|join(",")')" = "3" ] && ok "screen-brief rows report stage 3" || bad "screen-brief rows are not stage 3"
[ "$("$SUT" "$P" --stage 3 --json | jq -r '"\(.counts.ANSWERED) \(.blocking)"')" = "1 1" ] && ok "an answered chat row is kept and never blocks" || bad "answered SB row wrong" "$("$SUT" "$P" --stage 3 --json | jq -c .counts)"
P="$(mkproj own-sb-ids)"
cat > "$P/analysis/sme-questions.md" <<'EOF'
| ID | Question | Decision |
|----|----------|----------|
| SB-1 | Which billing system is the source of truth? | |
EOF
[ "$("$SUT" "$P" --stage 1 --json | jq -r .blocking)" = "1" ] && ok "a project's own SB id without the Stage column still blocks Stage 1" || bad "plain SB row no longer blocks Stage 1"

# A Stage cell only moves a question later when it reads "Stage N": anything else stays Stage 1 and still blocks it.
for cell in "" "Stgae 3" "3" "Stage three"; do
  P="$(mkproj bad-stage)"
  printf '| ID | Question | Recommended | Status | Stage |\n|---|---|---|---|---|\n| SB-1 | Who reads the queue? | the lead | Unraised | %s |\n' "$cell" > "$P/analysis/sme-questions.md"
  [ "$("$SUT" "$P" --stage 1 --json | jq -r .blocking)" = "1" ] && ok "Stage cell '$cell' still blocks Stage 1" || bad "Stage cell '$cell' does not block Stage 1"
done

printf '\ntest-open-questions-stage: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
