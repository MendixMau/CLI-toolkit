#!/usr/bin/env bash
# Usage: bash test-field-build4-gates.sh [path-to-gate-check.sh]
#
# Findings of field run build4 (greenfield "Room booking", Mendix CLI 11.16.1, 2026-11-28), replayed on the files that
# run captured (fixtures/field-build4/: skeleton-proof.md verbatim; PROJECT.md, the run's register with the two
# local-path lines replaced by <toolkit-path>/<engine-path> and the two hand "Waived obligation" lines removed, since
# finding 5 is that they should not have been needed). bin/init-project.sh is found beside the subject. Cases:
#   B4-1  skeleton: the real "6 of 7 skeleton steps proven" FAULTs (it PASSed); "7 of 7" and "N of N" pass
#   B4-5  greenfield waives Stage 3: workflow-count and design-reaches-app are N/A, not PENDING; owed again when the
#         artifact is on disk
#   B4-3  init-project.sh creates a git repo (look-shots.js needs HEAD for VALID AT), leaves an existing one, commits
#         nothing
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
TK="$(cd "$(dirname "$SUT")/.." && pwd)"
CAP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build4"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/field-build4.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
export MXTK_LEAKGUARD_DENYFILE="$WORK/denylist"   # init-project.sh must not register fixture names in the toolkit

mk() {
  local d="$WORK/$1"
  mkdir -p "$d/docs" "$d/architecture/modules/Rooms" "$d/architecture/modules/Bookings"
  cp "$CAP/PROJECT.md" "$d/PROJECT.md"
  printf 'Waived obligation look: fixture\nWaived obligation sweep: fixture\nWaived obligation journeys: fixture\n' >> "$d/PROJECT.md"
  cp "$CAP/skeleton-proof.md" "$d/docs/skeleton-proof.md"
  printf '# Module brief — Rooms\n' > "$d/architecture/modules/Rooms/module-brief.md"
  printf '# Module brief — Bookings\n' > "$d/architecture/modules/Bookings/module-brief.md"
  echo "$d"
}
ob() { bash "$SUT" --no-html "$1" 5 2>&1 | grep -m1 "^Obligation $2 "; }

echo "== B4-1: skeleton proof must prove every step =="
d="$(mk sk)"
l="$(ob "$d" skeleton)"
case "$l" in *"FAULT"*'"6 of 7": 1 step(s) not proven'*) ok "the captured '6 of 7 skeleton steps proven' FAULTs (was PASS)" ;; *) bad "6 of 7" "$l" ;; esac
sed -i.bak '1s/^6 of 7/7 of 7/' "$d/docs/skeleton-proof.md"
l="$(ob "$d" skeleton)"
case "$l" in *"PASS"*) ok "'7 of 7 skeleton steps proven' passes" ;; *) bad "7 of 7" "$l" ;; esac
sed -i.bak '1s/^7 of 7/9 of 9/' "$d/docs/skeleton-proof.md"
l="$(ob "$d" skeleton)"
case "$l" in *"PASS"*) ok "'N of N' with N = 9 passes (the lead card's form)" ;; *) bad "9 of 9" "$l" ;; esac
sed -i.bak '1s/^9 of 9/0 of 0/' "$d/docs/skeleton-proof.md"
l="$(ob "$d" skeleton)"
case "$l" in *"FAULT"*) ok "'0 of 0' FAULTs" ;; *) bad "0 of 0" "$l" ;; esac

echo "== B4-5: greenfield Stage 3 obligations =="
d="$(mk gf)"
l="$(ob "$d" workflow-count)"
case "$l" in *"N/A — Stage 3 waived (greenfield entry mode)"*) ok "workflow-count N/A in greenfield (was PENDING)" ;; *) bad "workflow-count" "$l" ;; esac
l="$(ob "$d" design-reaches-app)"
case "$l" in *"N/A — Stage 3 waived (greenfield entry mode)"*) ok "design-reaches-app N/A in greenfield with no design system (was PENDING)" ;; *) bad "design-reaches-app" "$l" ;; esac
printf 'Workflows: 1 of 1 counted\n' > "$d/architecture/workflow-count.md"
mkdir -p "$d/design"; printf ':root{--brand:#123456}\n' > "$d/design/ds.css"
l="$(ob "$d" workflow-count)"
case "$l" in *"N/A"*) bad "a written workflow-count.md must be checked" "$l" ;; *) ok "with workflow-count.md on disk it is checked: ${l:0:60}" ;; esac
l="$(ob "$d" design-reaches-app)"
case "$l" in *"N/A"*) bad "a ported design system must still be owed" "$l" ;; *) ok "with design/ds.css on disk design-reaches-app is owed: ${l:0:60}" ;; esac
d="$(mk mig)"; sed -i.bak 's/Entry mode greenfield/Entry mode migration/' "$d/PROJECT.md"
l="$(ob "$d" workflow-count)"
case "$l" in *"N/A"*) bad "migration must still owe workflow-count" "$l" ;; *) ok "migration entry mode still owes workflow-count: ${l:0:60}" ;; esac

echo "== B4-3: init-project.sh creates a git repo =="
INIT="$TK/bin/init-project.sh"
if ! command -v git >/dev/null 2>&1; then
  echo "  skip - git not installed"
elif [ ! -f "$INIT" ]; then
  echo "  skip - $INIT not found"
else
  p="$WORK/fresh"
  bash "$INIT" "$p" > "$WORK/init1.log" 2>&1 </dev/null
  git -C "$p" rev-parse --is-inside-work-tree >/dev/null 2>&1 && [ -d "$p/.git" ] && ok "fresh scaffold is a git work tree" || bad "no repo after init" "$(tail -3 "$WORK/init1.log")"
  [ -z "$(git -C "$p" rev-list --all 2>/dev/null)" ] && ok "init made no commit" || bad "init committed"
  bash "$INIT" "$p" > "$WORK/init2.log" 2>&1 </dev/null
  grep -q 'git init' "$WORK/init2.log" && bad "re-run initialised again" || ok "re-run leaves the repo alone (idempotent)"
  outer="$WORK/mono"; mkdir -p "$outer"; git init -q "$outer"
  bash "$INIT" "$outer/app1" > "$WORK/init3.log" 2>&1 </dev/null
  [ ! -d "$outer/app1/.git" ] && ok "a project inside an existing work tree gets no nested repo" || bad "nested repo created"
fi

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
