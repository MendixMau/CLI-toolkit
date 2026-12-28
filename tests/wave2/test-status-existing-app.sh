#!/usr/bin/env bash
# test-status-existing-app.sh — bin/status.sh in existing-app-change mode (#301) and the manual
# Studio Pro step count (#298).
#
# Usage: bash tests/wave2/test-status-existing-app.sh bin/status.sh
#
# GOLDEN INPUT IS THE REAL SCAFFOLD: every PROJECT.md here is written by the real bin/init-project.sh and
# bin/kickoff.sh; the fixture adds only the sections under test. Taken from the upstream toolkit; its byte comparison with
# an older status.sh and its done- cases are left out (that commit and those scripts are not here).
#
#   T1  migration project with a "## Rounds" section: no ROUND line, brief or full
#   T3  existing-app-change, rounds recorded: the ROUND line is the LAST row, with stories and the delivered count
#   T4  existing-app-change: no "agent slots unfilled" in WATCH
#   T5  no Rounds section: the ROUND line says none recorded and names the guide, which exists here
#   T6  no Stories column: no stories part · T6b "## Rounds of review" is not the Rounds table
#   T7  docs/manual-steps.md: unticked Done lines counted, ticked in the total, the fenced example ignored
#   T8  the shipped template copied as it is counts 0 of 0
#   T10 a BUILD-LOG with only waiver lines prints no nameless "last gate FAILED"
#   T9  a new app's marks (skeleton, design-reaches-app, workflow-count, the sign-in page look) are N/A in this mode and still owed in migration

export MXTK_LEAKGUARD_DENYFILE="${TMPDIR:-/tmp}/mxtk-fixture-denylist.$$"
export MXTK_NO_GUIDE=1
export MXTK_SYNC_SKIP_CLONE_CHECK=1
set -uo pipefail

SUT="${1:?usage: test-status-existing-app.sh /path/to/bin/status.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
SRC="$(cd "$(dirname "$SUT")/.." && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/statusea.XXXXXX")" || exit 2
trap 'rm -rf "$W"; rm -f "$MXTK_LEAKGUARD_DENYFILE"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/  FAIL-detail: /'; }

# One toolkit copy, not a git checkout, so the toolkit sha reads "?" for both scripts alike.
mkdir -p "$W/tk"
(cd "$SRC" && tar --exclude=.git --exclude=node_modules -cf - .) | (cd "$W/tk" && tar -xf -)
cp "$SUT" "$W/tk/bin/status.sh"
NEW="$W/tk/bin/status.sh"
# Run from the project root, as a session does: from anywhere else status.sh adds a CWD line
# (#447), which is not what these cases compare.
in_proj() { local sut="$1" p="$2"; shift 2; ( cd "$p" && "$sut" "$p" "$@" ); }

mkproj() {  # mkproj <name> <kickoff mode>
  local d="$W/$1"; mkdir -p "$d"; : > "$d/Fixture.mpr"
  "$W/tk/bin/init-project.sh" "$d" --no-toolchain >/dev/null 2>&1
  "$W/tk/bin/kickoff.sh" "$d" --mode "$2" --build-type full --interview assist > "$d.kickoff" 2>&1
  echo "$d"
}
add_rounds() {  # add_rounds <proj>  (table on stdin) — appended as its own section
  { printf '\n## Rounds\n\n'; cat; } >> "$1/PROJECT.md"
}

echo "== bin/status.sh — existing-app-change rounds (#301) + manual steps (#298) =="

# --- T1: the other modes read no rounds ----------------------------------------------------------
P="$(mkproj pipe migration)"
printf '| Round | Title | Stories | State |\n|---|---|---|---|\n| 1 | Export fixes | S-1 | in test |\n' | add_rounds "$P"
o="$(in_proj "$NEW" "$P" --brief 2>&1; in_proj "$NEW" "$P" 2>&1)"
case "$o" in *ROUND*) bad "T1 a migration project prints a ROUND line" "$o";; *WHERE*) ok "T1 migration: no ROUND line";; *) bad "T1 no status screen" "$o";; esac

# --- T3 / T4: existing-app-change with rounds ------------------------------------------------
E="$(mkproj eac change)"
printf '%s\n' '| Round | Title | Stories | State |' '|---|---|---|---|' \
  '| 1 | Export fixes | S-101, S-102 | delivered |' \
  '| 2 | Approval rework | S-110, S-111 | in test |' | add_rounds "$E"
b="$(in_proj "$NEW" "$E" --brief 2>&1)"
exp='ROUND   Round 2: Approval rework — in test · stories: S-110, S-111 · 1 of 2 round(s) delivered'
printf '%s\n' "$b" | grep -qxF "$exp" && ok "T3 --brief ROUND line is the last row, with stories and delivered count" \
  || bad "T3 --brief ROUND line" "$b"
[ "$(printf '%s\n' "$b" | sed -n 2p | cut -c1-5)" = "ROUND" ] && ok "T3 ROUND sits right under WHERE" || bad "T3 ROUND line position" "$b"
f="$(in_proj "$NEW" "$E" 2>&1)"
printf '%s\n' "$f" | grep -qF 'ROUND     Round 2: Approval rework — in test' && ok "T3 full screen carries the ROUND line" || bad "T3 full screen ROUND line" "$f"
case "$b$f" in *"agent slots unfilled"*) bad "T4 agent-slot noise still printed in existing-app mode" "$b";; *) ok "T4 no agent-slot WATCH item";; esac
grep -q 'not ported' "$E.kickoff" && bad "T4 kickoff still says the mode is not ported" || ok "T4 kickoff takes --mode change without a warning"

# --- T5: no Rounds section -------------------------------------------------------------------
E2="$(mkproj eac-none change)"
b="$(in_proj "$NEW" "$E2" --brief 2>&1)"
printf '%s\n' "$b" | grep -q '^ROUND   none recorded — add a row to PROJECT.md "## Rounds"' && ok "T5 no rounds: says none recorded and where" || bad "T5 no-rounds line" "$b"
g="$(printf '%s\n' "$b" | sed -n 's/^ROUND.*(\(.*\.md\)).*/\1/p')"
[ -n "$g" ] && [ -f "$SRC/$g" ] && ok "T5 the guide it names exists ($g)" || bad "T5 names a missing guide: '$g'"

# --- T6: no Stories column ------------------------------------------------------------------
E3="$(mkproj eac-nostories change)"
printf '%s\n' '| Round | Title | State |' '|---|---|---|' '| 1 | Login tweak | building |' | add_rounds "$E3"
b="$(in_proj "$NEW" "$E3" --brief 2>&1)"
printf '%s\n' "$b" | grep -qxF 'ROUND   Round 1: Login tweak — building · 0 of 1 round(s) delivered' && ok "T6 no Stories column: no stories part" || bad "T6 no-Stories-column ROUND line" "$b"

# --- T6b: a "## Rounds of review" heading is a different section ------------------------------
printf '\n## Rounds of review\n\n| Round | Title | State |\n|---|---|---|\n| 9 | Peer review | done |\n' >> "$E3/PROJECT.md"
b="$(in_proj "$NEW" "$E3" --brief 2>&1)"
printf '%s\n' "$b" | grep -qxF 'ROUND   Round 1: Login tweak — building · 0 of 1 round(s) delivered' && ok "T6b \"## Rounds of review\" is not read as the Rounds table" || bad "T6b a look-alike heading was read" "$b"

# --- T7: manual steps count ----------------------------------------------------------------
cat > "$E/docs/manual-steps.md" <<'EOF'
# Manual Studio Pro steps

```markdown
- [ ] Done — example, fenced, must not count
```

### MS-01 — a
- [x] Done — by hand (commit abc1234)
### MS-02 — b
- [ ] Done — pending
### MS-03 — c
- [ ] **Done** — pending
Not a step: - [ ] Done mid-line
EOF
b="$(in_proj "$NEW" "$E" --brief 2>&1)"
printf '%s\n' "$b" | grep '^STATE' | grep -qF '· manual steps pending 2 of 3' && ok "T7 --brief STATE: manual steps pending 2 of 3" || bad "T7 --brief manual count" "$b"
f="$(in_proj "$NEW" "$E" 2>&1)"
printf '%s\n' "$f" | grep -qF 'manual steps pending 2 of 3 (docs/manual-steps.md)' && ok "T7 full screen: manual count with its file" || bad "T7 full manual count" "$f"

# --- T8: the shipped template counts nothing ------------------------------------------------
cp "$W/tk/templates/manual-steps.md" "$E2/docs/manual-steps.md" 2>/dev/null
b="$(in_proj "$NEW" "$E2" --brief 2>&1)"
printf '%s\n' "$b" | grep -qF 'manual steps pending 0 of 0' && ok "T8 template copied as-is: 0 of 0" || bad "T8 template count" "$b"

# --- T9: marks for a new app --------------------------------------------------------------------
ob() { "$W/tk/bin/gate-check.sh" --no-html "$1" 2>/dev/null | grep -E "^Obligation $2 "; }
for o in skeleton design-reaches-app workflow-count; do
  case "$(ob "$E" $o)" in *"N/A"*"not owed (entry mode"*) ok "T9 $o: not owed when changing an app";; *) bad "T9 $o in change mode" "$(ob "$E" $o)";; esac
  case "$(ob "$P" $o)" in ""|*"not owed (entry mode"*) bad "T9 control: $o no longer owed in migration" "$(ob "$P" $o)";; *) ok "T9 control: $o still owed in migration";; esac
done

mkdir -p "$E/theme/web" "$P/theme/web"; echo '<html></html>' | tee "$E/theme/web/login.html" > "$P/theme/web/login.html"
case "$(ob "$E" look)" in *PENDING*|*PASS*|*OWED*) bad "T9 look when changing an app" "$(ob "$E" look)";; *"N/A"*"edits to existing pages are not counted here"*"CR row and the baseline"*"SIGN-IN PAGE N/A"*theme.login*) ok "T9 look: N/A, says what it cannot see, and names the sign-in page";; *) bad "T9 look line" "$(ob "$E" look)";; esac
case "$(ob "$E" journeys)" in *PASS*) bad "T9 journeys claims PASS" "$(ob "$E" journeys)";; *"N/A"*"edits to existing pages are not counted here"*) ok "T9 journeys: N/A with the same reason";; *) bad "T9 journeys line" "$(ob "$E" journeys)";; esac
case "$(ob "$P" journeys)" in *"PASS — no module has been opened"*) ok "T9 control: the line is unchanged in migration";; *) bad "T9 control: journeys in migration" "$(ob "$P" journeys)";; esac
b="$(in_proj "$NEW" "$E" --brief 2>&1)"; case "$b" in *"modules opened 0"*) ok "T9 status still reads 0 modules opened";; *) bad "T9 modules opened" "$b";; esac
mkdir -p "$E/architecture/modules/Orders"; echo '# Brief' > "$E/architecture/modules/Orders/module-brief.md"
case "$(ob "$E" look)" in *PENDING*Orders*"SIGN-IN PAGE N/A"*) ok "T9 a briefed module is still owed its look, beside the sign-in line";; *) bad "T9 briefed module" "$(ob "$E" look)";; esac

# --- T10: a BUILD-LOG that holds only waiver lines is no failed gate ------------------------------
last() { in_proj "$NEW" "$E" 2>&1 | grep -c 'last gate FAILED'; }
printf '2026-12-27T17:42:25Z  STAGE-WAIVED 1 reason: S change\n' > "$E/docs/BUILD-LOG.md"
[ "$(last)" = 0 ] && ok "T10 waiver lines only: no 'last gate FAILED'" || bad "T10 empty failure printed" "$(in_proj "$NEW" "$E" 2>&1 | grep FAILED)"
printf '| 2026-12-27T10:00:00Z | `010-a.mdl` | fail | x | y |\n' >> "$E/docs/BUILD-LOG.md"
f="$(in_proj "$NEW" "$E" 2>&1)"; case "$f" in *'last gate FAILED: 010-a.mdl'*) ok "T10 control: a failed row is still named";; *) bad "T10 control" "$f";; esac
case "$(ob "$P" look)" in *theme.login*) ok "T9 control: the sign-in page is still owed in migration";; *) bad "T9 control: sign-in page" "$(ob "$P" look)";; esac

echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
