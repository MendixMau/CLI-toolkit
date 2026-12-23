#!/usr/bin/env bash
# Fixture for upstream #995 (PR #1000, part 3): gate-check Stage 4 NOTES (never fails) a build plan with BUILD rows but no
# scaffold, roles/demo users or navigation row; `Waived artifact build-plan-shell: <reason>` excuses it.
# NOTE not FAIL on purpose: a FAIL would flip already-approved plans from PASS after sync-project.sh.
# usage: tests/wave2/test-stage4-shell-rows.sh /path/to/gate-check.sh
set -uo pipefail
GATE="${1:?usage: test-stage4-shell-rows.sh /path/to/gate-check.sh}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/s4shell.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
HDR='| # | Kind | Step | Produces | Depends on | Skills | State |\n|---|---|---|---|---|---|---|\n'
TAIL="| 90 | HARNESS | bin/mendix-gate.sh build Orders, then LOOK + CONFIRM | | 1 | none | |\n| 91 | HARNESS | process-coherence-pass.md on Orders | | | none | |\n| 92 | RUN | \`gate-check.sh <project> 5\` | | | none | |\n"
# plan <name> <extra BUILD rows, \n-joined> [extra PROJECT.md line] -> Stage 4 verdict line
plan() {
  local d="$WORK/$1"; mkdir -p "$d/knowledge-base/brd" "$d/architecture/modules/Orders"
  printf 'Toolkit commit: none\n%s\n\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n| 4 | Build plan approved | CONFIRMED | |\n' "${3:-}" > "$d/PROJECT.md"
  printf '{"id":"F001","modules":["Core"],"useCases":[]}\n' > "$d/knowledge-base/brd/F001.brd.json"
  printf "# Plan\n\n$HDR| 1 | BUILD | scripts/10-orders.scm | Order entity | | none | |\n$2$TAIL" > "$d/architecture/build-plan.md"
  printf '# Orders brief\n' > "$d/architecture/modules/Orders/module-brief.md"
  "$GATE" --no-html "$d" 2>&1 | grep '^Stage 4 ' | head -1
}
NOTE='no BUILD row for:'
V="$(plan none '')"
case "$V" in *PASS*"$NOTE scaffold, roles and demo users, navigation"*) ok "S1 no shell rows: PASS, noting all three" ;; *) bad "S1: $V" ;; esac
V="$(plan scaf '| 2 | BUILD | 00 project scaffold | | | none | |\n')"
case "$V" in *PASS*"$NOTE roles and demo users, navigation"*) ok "S2 scaffold present: noted roles and navigation only" ;; *) bad "S2: $V" ;; esac
V="$(plan all '| 2 | BUILD | 00 project scaffold | | | none | |\n| 3 | BUILD | user roles and demo users | | | none | |\n| 4 | BUILD | navigation shell | | | none | |\n')"
case "$V" in *PASS*) case "$V" in *"$NOTE"*) bad "S3 false note: $V" ;; *) ok "S3 all three rows: no note" ;; esac ;; *) bad "S3: $V" ;; esac
V="$(plan waived '' 'Waived artifact build-plan-shell: scaffold, security and navigation are built by the marketplace starter')"
case "$V" in *PASS*"build-plan-shell finding waived"*) case "$V" in *"$NOTE"*) bad "S4 waived but still noted: $V" ;; *) ok "S4 waiver excuses it and says so" ;; esac ;; *) bad "S4: $V" ;; esac
V="$(plan notfail '')"; case "$V" in *PASS*) ok "S5 the note never turns Stage 4 into a FAIL" ;; *) bad "S5: $V" ;; esac
V="$(plan grants '| 2 | BUILD | scripts/11-orders-access.scm with its grants | | | none | |\n')"
case "$V" in *"$NOTE scaffold, roles and demo users, navigation"*) ok "S6 a module row with grants does not stand in for the roles row" ;; *) bad "S6: $V" ;; esac
V="$(plan skills '| 2 | BUILD | 00 project scaffold | | | none | |\n| 3 | BUILD | scripts/12-orders-pages.scm | Orders_Overview | 1 | security-is-not-a-later-script.md, learned-popup-navigation.md | |\n')"
case "$V" in *PASS*"$NOTE roles and demo users, navigation"*) ok "S8 a skill name in the Skills cell does not stand in for a row" ;; *) bad "S8: $V" ;; esac
# Captured plans of real Mendix CLI builds: each has the three rows under its own names (nav item, demo admin, ...).
FX="$(cd "$(dirname "$0")" && pwd)/fixtures"; n=0
for f in "$FX"/cr-model-commits/build-plan.md "$FX"/merged-brief/build-plan.md "$FX"/plan-render/*/architecture/build-plan.md; do
  n=$((n+1)); d="$WORK/real$n"; plan "real$n" '' >/dev/null; cp "$f" "$d/architecture/build-plan.md"
  V="$("$GATE" --no-html "$d" 2>&1 | grep '^Stage 4 ' | head -1)"
  case "$V" in "") bad "S7 no Stage 4 line for $f" ;; *"$NOTE"*) bad "S7 false note on a captured plan ${f#"$FX"/}: $V" ;; *) ok "S7 no note on ${f#"$FX"/}" ;; esac
done
[ "$n" = 5 ] || bad "S7 read $n of 5 captured plans"
echo "passed $PASS, failed $FAIL"; [ "$FAIL" = 0 ]
