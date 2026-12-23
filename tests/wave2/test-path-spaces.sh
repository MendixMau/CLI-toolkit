#!/usr/bin/env bash
# test-path-spaces.sh — a project path holding a space, or reached through a symlink, reads the same
# as a plain one (the LOOK-report case is in test-obligation-prototype-look.sh T13).
#
# Usage: bash tests/wave2/test-path-spaces.sh [path-to-gate-check.sh]
#
# WHY: macOS home folders and OneDrive put spaces in project paths, and the usual workaround (a
# space-free symlink) hit a second bug: find's default -P does not enter a symlink given as its
# start point, so build-ready reported no wireframes and no design system.
set -uo pipefail
GATE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../bin" && pwd)/gate-check.sh}"
case "$GATE" in /*) ;; *) GATE="$PWD/$GATE" ;; esac
TK="$(cd "$(dirname "$GATE")/.." && pwd)"
export MXTK_LEAKGUARD_DENYFILE="${TMPDIR:-/tmp}/mxtk-fixture-denylist.$$"
export MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1
WORK="$(mktemp -d "${TMPDIR:-/tmp}/pathsp.XXXXXX")" || exit 2
WORK="$(cd "$WORK" && pwd -P)"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK" "$MXTK_LEAKGUARD_DENYFILE"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 — missing '$3' in: $(printf '%s' "$2" | tail -3)" ;; esac; }
echo "== subject: $GATE"

echo "== T1: build-ready through a symlinked project root finds the wireframes and the design system =="
P="$WORK/My Project"; mkdir -p "$P/design/wireframes"
printf '# PROJECT.md\n\nToolkit commit: none\n' > "$P/PROJECT.md"
printf '<html></html>\n' > "$P/design/wireframes/a.html"
printf ':root{}\n' > "$P/design/ds.css"
ln -s "$P" "$WORK/app"
for root in "$P" "$WORK/app"; do
  out="$("$GATE" --no-html "$root" build-ready 2>&1)"
  has "wireframes present via ${root#"$WORK"/}" "$out" "✓ wireframes present"
  has "design system present via ${root#"$WORK"/}" "$out" "✓ design system present"
done

echo "== T2: checkers given a spaced absolute path inspect it (alone and in a mixed pair) =="
S="$WORK/with space"; N="$WORK/nospace"
for d in "$S" "$N"; do mkdir -p "$d/theme/web" "$d/design/wireframes" "$d/sh"
  printf '.probe {\n  font-size: 1.6rem;\n}\n' > "$d/theme/web/_probe.scss"
  printf '#!/usr/bin/env bash\necho ok\n' > "$d/sh/clean.sh"
done
out="$(cd "$S" && bash "$TK/project-bin/check-design-portability.sh" "$S/theme/web/_probe.scss" 2>&1)"; rc=$?
[ "$rc" = 1 ] && ok "check-design-portability: spaced absolute path → exit 1 (the rem violation)" || bad "check-design-portability spaced: exit $rc: $(printf '%s' "$out" | tail -2)"
out="$(cd "$N" && bash "$TK/project-bin/check-design-portability.sh" "$S/theme/web/_probe.scss" "$N/theme/web/_probe.scss" 2>&1)"
has "check-design-portability: mixed pair → both stylesheets inspected" "$out" "across 2 stylesheet(s)"
out="$(cd "$S" && bash "$TK/project-bin/check-design-portability.sh" 2>&1)"
has "check-design-portability: no arguments, run from a spaced root → the default partial is read" "$out" "across 1 stylesheet(s)"
out="$(bash "$TK/bin/check-portability.sh" "$S/sh" "$N/sh" 2>&1)"
has "check-portability: a spaced directory and a plain one → both walked" "$out" "clean — 2 file(s) inspected"

echo "== T3: sync-project.sh names the model of a spaced project in the Wiring block it appends =="
Q="$WORK/sync/My Project"; mkdir -p "$Q"; : > "$Q/Model.mpr"
printf '# PROJECT.md\n\nToolkit commit: none\n' > "$Q/PROJECT.md"
printf '# CLAUDE.local.md\n' > "$Q/CLAUDE.local.md"
out="$(HOME="$WORK/home" bash "$TK/bin/sync-project.sh" "$Q" </dev/null 2>&1)"
row="$(grep '^| Project MPR |' "$Q/CLAUDE.local.md" 2>/dev/null)"
[ "$row" = '| Project MPR | `Model.mpr` | The model file |' ] && ok "| Project MPR | \`Model.mpr\` |" || bad "Project MPR row is: $row"

echo "== T4: mendix-serve.sh start sees the server that already has a spaced model open (.mpr at the root and under app/) =="
printf '#!/bin/sh\nsleep 60; :\n' > "$WORK/mendix"; chmod +x "$WORK/mendix"
for lay in "" app/; do
  A="$WORK/serve${lay:+2}/My App"; mkdir -p "$A/bin" "$A/$lay"; : > "$A/${lay}Kit.mpr"; echo 65531 > "$A/.mendix-port"
  cp "$TK"/project-bin/mendix-serve.sh "$TK"/project-bin/mendix-bin.sh "$TK"/project-bin/_common.sh "$A/bin/"
  sh "$WORK/mendix" mcp serve "$A/${lay}Kit.mpr" --http --port 65532 >/dev/null 2>&1 & srv=$!
  sleep 1
  out="$(HOME="$WORK/home" MENDIX_BIN=/nonexistent sh "$A/bin/mendix-serve.sh" start 2>&1)"
  has "${lay:-root }Kit.mpr: defers, no second server" "$out" "(pid $srv) already serves this project on port 65532"
  pkill -P "$srv" 2>/dev/null; kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
done

echo "== T5: container mode names its container without the space, the same in both scripts =="
mkdir -p "$WORK/stub"; printf '#!/bin/sh\necho "$*" >> "%s"\n' "$WORK/docker.log" > "$WORK/stub/docker"; chmod +x "$WORK/stub/docker"
cp "$TK"/project-bin/mendix-container.sh "$TK"/project-bin/mendix-linux "$A/bin/"
out="$(PATH="$WORK/stub:$PATH" sh "$A/bin/mendix-container.sh" down; PATH="$WORK/stub:$PATH" sh "$A/bin/mendix-linux" x 2>&1)"
has "mendix-container.sh: ham-My-App" "$(cat "$WORK/docker.log")" "rm -f ham-My-App"
has "mendix-linux: ham-My-App" "$out" "container ham-My-App is not running"

echo "== T6: ci-gates.sh counts the build scripts of a spaced project (root and per app) =="
C="$WORK/ci/My Project"; mkdir -p "$C/mdlsource" "$C/apps/Shop/mdlsource"; : > "$C/apps/Shop/Shop.mpr"
echo x > "$C/mdlsource/1.mdl"; echo x > "$C/apps/Shop/mdlsource/2.mdl"; printf '# PROJECT.md\n\nToolkit commit: none\n' > "$C/PROJECT.md"
out="$(HOME="$WORK/home" bash "$TK/bin/ci-gates.sh" "$C" 2>&1 </dev/null)"
has "both scripts seen before Stage 4" "$out" "2 build script(s) in mdlsource/ dirs"

if command -v jq >/dev/null 2>&1; then
  echo "== T7: coverage scripts given a BRD in a spaced folder, as a path and as a glob =="
  V="$WORK/cov/My Project"; mkdir -p "$V/architecture" "$V/analysis/Old App/brd" "$V/bin"
  printf '{"id":"F001"}\n' > "$V/analysis/Old App/brd/F001.brd.json"
  printf '%s\n' '| pointer | type | title | slice | writeMode | acceptance | status |' '|---|---|---|---|---|---|---|' \
    '| /id | leaf | row 2 | 1 | exec | row 2 | not built |' | tee "$V/architecture/F001.md" > "$V/architecture/coverage-ledger.md"
  for a in "$V/analysis/Old App/brd/F001.brd.json" "$V/analysis/Old App/brd/*.brd.json"; do
    out="$(MXTK_ROOT="$TK" bash "$TK/project-bin/coverage-check-all.sh" "$V/architecture" "$a" 2>&1)"
    has "coverage-check-all: ${a##*/}" "$out" "F001: CLEAN"
  done
  out="$(cd "$V" && PROJECT_ROOT="$V" MXTK_ROOT="$TK" bash "$TK/project-bin/coverage-preflight.sh" --summary 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "coverage-preflight: the BRD is found and measured" || bad "coverage-preflight: exit $rc: $(printf '%s' "$out" | tail -2)"
fi

echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
