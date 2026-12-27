#!/usr/bin/env bash
# test-true-reports.sh: the progress report follows the plan by itself, and a page with undrawn diagrams is named.
# The plan rows and the blueprint block below are copied from a finished trial build of this kit.
#
# Usage: bash tests/wave2/test-true-reports.sh [repo-root]   (default: the repo this file is in)
set -uo pipefail
ROOT="$(cd "${1:-$(dirname "$0")/../..}" && pwd)"
. "$ROOT/bin/lib/portable.sh"; require_py
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" CLAUDE_CONFIG_DIR="$T/home/.claude"; mkdir -p "$HOME"
P="$T/a project"; mkdir -p "$P/architecture" "$P/scripts" "$P/bin"
printf '# Project\n\nEntry mode: requirements-driven\nBuild type: full\nToolkit: %s (Mendix CLI fork, branch ham)\n\n## Current stage\n\n**Stage 5**\n' "$ROOT" > "$P/PROJECT.md"
plan() { cat > "$P/architecture/build-plan.md" <<EOF
# Build plan

## Phase 1: Foundation

| # | Kind | Step | Produces | Depends on | Governing | State |
|---|---|---|---|---|---|---|
| 1 | BRIEF | Check the brief covers rows 2 and 3 | module brief | - | \`module-brief.md\` | $1 |
| 2 | BUILD | \`scripts/01-domain.scm\` | module roles, entities | 1 | \`mendixcli-build-loop.md\` | $1 |
| 3 | BUILD | \`scripts/02-shared.scm\` | dates, lock, audit | 2 | \`mendixcli-build-loop.md\` | $2 |
EOF
}
R="$P/architecture/progress-report.html"
refresh() { "$PY" -I "$ROOT/project-bin/progress-report.py" "$(native_path "$P")" --refresh "$@" 2>&1; }
built() { grep -oE '[0-9]+ of [0-9]+ plan rows built' "$R" 2>/dev/null | head -1; }

out="$(refresh)"; [ -z "$out" ] && [ ! -e "$R" ] && ok "no plan: no page, no word" || bad "no plan: $out"
plan built 'not built'; out="$(refresh)"
[ -z "$out" ] && [ "$(built)" = "2 of 3 plan rows built" ] && ok "refresh writes the page (2 of 3), quietly" || bad "first refresh: '$(built)' $out"
touch -t 203001010000 "$R"; cp -p "$R" "$T/was"; refresh >/dev/null
cmp -s "$R" "$T/was" && ok "nothing changed: the page is left alone" || bad "an unchanged page was rewritten"
plan built built; refresh >/dev/null
[ "$(built)" = "3 of 3 plan rows built" ] && ok "a row that closed is counted" || bad "stale: '$(built)'"
cp "$P/PROJECT.md" "$T/reg"; echo 'Progress report: off' >> "$P/PROJECT.md"; plan built 'not built'; refresh >/dev/null
[ "$(built)" = "3 of 3 plan rows built" ] && ok "Progress report: off writes nothing" || bad "off was ignored"
cp "$T/reg" "$P/PROJECT.md"; echo '<p>mine</p>' > "$R"; refresh >/dev/null
[ "$(cat "$R")" = '<p>mine</p>' ] && ok "a page somebody else wrote is not touched" || bad "overwrote a foreign page"
rm -f "$R"; rm -rf "$P/x"; mkdir "$R.d"; out="$(refresh --out "$R.d")"; rc=$?
[ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | grep -c 'page not updated')" = 1 ] && ok "a failure is one line and exit 0" || bad "failure: rc=$rc $out"
rmdir "$R.d" 2>/dev/null
# The project's own copy finds the toolkit through the Toolkit: line: the stage 0 artifacts come from its manifest.
cp "$ROOT/project-bin/progress-report.py" "$P/bin/"; printf 'x\n' > "$P/triage.md"
"$PY" -I "$P/bin/progress-report.py" "$(native_path "$P")" --out "$T/own.html" >/dev/null 2>&1
"$PY" -I "$P/bin/progress-report.py" "$(native_path "$P")" --out "$T/named.html" --toolkit "$(native_path "$ROOT")" >/dev/null 2>&1
if [ -s "$T/own.html" ] && [ "$(grep -v data-stamp "$T/own.html")" = "$(grep -v data-stamp "$T/named.html" | sed 's/named\.html/own.html/g')" ]; then ok "the Toolkit: line in PROJECT.md is read"; else bad "the project copy does not find the toolkit"; fi

# --- gate-check: a full run refreshes the page and names undrawn diagrams; a stage query writes nothing
printf '%s\n' '<h2>Wiring</h2><pre class="mermaid">flowchart LR' '  Start --&gt; Domain --&gt; Shared[Lock, dates, audit]</pre>' "<pre class='mermaid'>erDiagram" '  Profile }o--|| District : Profile_District</pre>' > "$P/architecture/blueprint.html"
plan built built; rm -f "$R"
bash "$ROOT/bin/gate-check.sh" "$P" 4 > "$T/q" 2>&1; [ ! -e "$R" ] && ok "a stage query writes no page" || bad "a stage query wrote the page"
bash "$ROOT/bin/gate-check.sh" "$P" > "$T/g" 2>&1
[ "$(built)" = "3 of 3 plan rows built" ] && ok "a full gate run writes the page" || bad "gate run: '$(built)'"
grep -q 'Diagrams: NOT DRAWN .* architecture/blueprint.html shows 2 diagram' "$T/g" && ok "2 undrawn diagrams are named" || bad "undrawn diagrams are not named"
printf '<pre class="mermaid"><svg></svg></pre>\n' > "$P/architecture/blueprint.html"
printf '<pre class="mermaid">flowchart LR</pre><script>mermaid.initialize({})</script>\n' > "$P/architecture/other.html"
bash "$ROOT/bin/gate-check.sh" "$P" > "$T/g" 2>&1; grep -q 'Diagrams:' "$T/g" && bad "a drawn page is named" || ok "drawn pages are not named"

echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
