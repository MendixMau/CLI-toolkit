#!/usr/bin/env bash
# check-requirements.sh — can this project run the verification loop?
#
# Answers one question per requirement and, with --fix, installs the ones that can be
# installed. Run it before the first journeys run.
#
# WHY MOST THINGS DO NOT NEED INSTALLING
# Skills are read in place from $MXTK_ROOT and never copied. Shell helpers resolve through
# _common.sh tier 3 (walk up from $PWD for the .mpr, stopping at the project folder) plus the search order
# (project bin -> script dir -> toolkit), so the shared copy works from inside any wired
# project. That leaves exactly one thing that must physically exist in the repo: tests/lib.js,
# because node resolves require() paths relative to the file.
#
# So this script mostly REPORTS WHERE EACH REQUIREMENT RESOLVES FROM rather than copying.
# A requirement satisfied by pointing is not a lesser pass — it is the better one, because
# there is then only one copy to keep correct. Silent divergence between a project's stale
# copy and the toolkit's current one is the failure this avoids.
#
# Exit: 0 all present · 1 something missing (fixable) · 2 cannot even tell (no project)
set -uo pipefail

FIX=0
for a in "$@"; do case "$a" in
  --fix) FIX=1 ;;
  -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
esac; done

# --- where are we, and where is the toolkit? ------------------------------------------
# The same walk _common.sh tier 3 makes (mxtk_walk_root): a model at the root, under app/ or
# under apps/<X>/, and never past the project's own folder. This loop used to be a private copy
# that probed the root only, so on a two-tree or multi-app project it climbed to the first
# ancestor holding any .mpr, and --fix installed into that folder (#420).
. "$(cd "$(dirname "$0")/.." && pwd)/project-bin/_common.sh" || { echo "cannot load _common.sh" >&2; exit 2; }
ROOT="$(mxtk_walk_root "$(pwd)")" || ROOT=""
if [ -z "$ROOT" ] || ! _mxtk_has_model "$ROOT"; then
  echo "✗ no .mpr found walking up from $(pwd)${ROOT:+ (stopped at the project folder $ROOT)} — not inside a Mendix project" >&2
  exit 2
fi

if [ -z "${MXTK_ROOT:-}" ] && [ -f "$ROOT/CLAUDE.local.md" ]; then
  MXTK_ROOT=$(sed -n 's/^|[[:space:]]*Toolkit root[[:space:]]*|[[:space:]]*`\([^`]*\)`.*/\1/p' \
              "$ROOT/CLAUDE.local.md" | head -1)
fi
[ -z "${MXTK_ROOT:-}" ] && MXTK_ROOT=$(cd "$(dirname "$0")/.." && pwd)

miss=0; fixed=0
ok()   { printf "  \033[32m✓\033[0m %-26s %s\n" "$1" "$2"; }
gone() { printf "  \033[31m✗\033[0m %-26s %s\n" "$1" "$2"; miss=$((miss+1)); }
note() { printf "    %s\n" "$1"; }

echo "── requirements: $(basename "$ROOT") ──"
ok "project root" "$ROOT"
if [ -d "$MXTK_ROOT/skills" ]; then
  # find, not `ls skills/*.md`: skills/ is no longer flat (skills/build/mdl/… since 2026-08-20)
  # and a shell glob does not cross "/", so the count silently under-reported every grouped skill.
  ok "toolkit" "$(find "$MXTK_ROOT/skills" -name '*.md' 2>/dev/null | wc -l | tr -d ' ') skills, read in place — $MXTK_ROOT"
else
  gone "toolkit" "not found at $MXTK_ROOT — set MXTK_ROOT or fix CLAUDE.local.md's Wiring block"
  echo; echo "Cannot check anything else without the toolkit."; exit 1
fi

# --- shell helpers: resolved, not necessarily installed --------------------------------
. "$MXTK_ROOT/bin/lib/install-manifest.sh" 2>/dev/null || true
local_n=0; point_n=0; missing_scripts=""
for f in ${MXTK_PROJECT_BIN:-}; do
  if [ -x "$ROOT/bin/$f" ]; then local_n=$((local_n+1))
  elif [ -x "$MXTK_ROOT/project-bin/$f" ]; then point_n=$((point_n+1))
  else missing_scripts="$missing_scripts $f"; fi
done
if [ -n "$missing_scripts" ]; then
  gone "shell helpers" "missing:$missing_scripts"
else
  ok "shell helpers" "$local_n local, $point_n via toolkit — all resolvable"
fi

# --- the journeys helper: the one thing that must be in the repo -------------------------
if [ -f "$ROOT/tests/lib.js" ]; then
  ok "tests/lib.js" "present"
elif [ "$FIX" -eq 1 ] && mkdir -p "$ROOT/tests" && cp "$MXTK_ROOT/project-bin/journeys-lib.js" "$ROOT/tests/lib.js"; then
  ok "tests/lib.js" "INSTALLED from project-bin/journeys-lib.js"; fixed=$((fixed+1))
else
  gone "tests/lib.js" "absent — journeys require it"
  note "fix: $0 --fix   (copies the toolkit's project-bin/journeys-lib.js)"
fi

# --- runtime deps -----------------------------------------------------------------------
command -v node >/dev/null 2>&1 && ok "node" "$(node --version)" || gone "node" "not on PATH"
if node -e "require('playwright')" >/dev/null 2>&1 || [ -d "$ROOT/node_modules/playwright" ]; then
  ok "playwright" "resolvable"
else
  gone "playwright" "not installed — every browser rung will fault (rc 2)"
  note "fix: (cd $ROOT && npm i -D playwright && npx playwright install chromium)"
fi
# The app needs a runtime, not a container: `mxcli run --local` serves it with none, so a missing
# container runtime is a note, never a missing requirement. Same CLI choice as mxcli
# (MXCLI_CONTAINER_CLI, else docker — Docker Desktop, colima, OrbStack — else podman).
_ctr="${MXCLI_CONTAINER_CLI:-}"; [ -n "$_ctr" ] || { command -v docker >/dev/null 2>&1 && _ctr=docker; } || { command -v podman >/dev/null 2>&1 && _ctr=podman; }
if [ -n "$_ctr" ] && "$_ctr" info >/dev/null 2>&1; then
  ok "container runtime" "$_ctr responding (optional: Jaeger)"
else
  ok "container runtime" "${_ctr:-none} not responding — fine: the app runs without one: bin/warm-app.sh up"
  note "only Jaeger trace assertions need one"
fi

# --- the work itself ---------------------------------------------------------------------
# The file bin/journeys-run.js walks. Counted as the test ids it names; a project from the old toolkit has journeys/*.journey.json.
jn=$(LC_ALL=C grep -oE "['\"]T-[0-9]+" "$ROOT/tests/journeys.js" 2>/dev/null | cut -c2- | sort -u | wc -l | tr -d ' ')
old=$(ls "$ROOT"/journeys/*.journey.json 2>/dev/null | wc -l | tr -d ' ')
if [ "$jn" -gt 0 ]; then ok "journeys" "$jn test id(s) in tests/journeys.js"
elif [ "$old" -gt 0 ]; then ok "journeys" "$old in journeys/ (the old toolkit's form)"
else gone "journeys" "no T-<nn> in tests/journeys.js — nothing for the runtime rungs to walk"; fi

echo
if [ "$miss" -eq 0 ]; then
  echo "READY — $fixed fixed. Run: node bin/journeys-run.js --module <Module>"
  exit 0
fi
echo "NOT READY — $miss requirement(s) missing${FIX:+ after --fix}."
echo "Missing requirements are ABSENT, not degraded: an instrument that cannot run"
echo "reports fault, and a report full of faults is not a report about your app."
exit 1
