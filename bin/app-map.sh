#!/usr/bin/env bash
# app-map.sh — the map of an existing Mendix app, read from its saved model: per module the entities, flows and pages, and
#              which module depends on which. One page for people, three data files for the scripts and the next agent.
#
# WHY. Before a change, an audit or a split, somebody has to know what is in the app and what hangs together. By hand that is
# a dozen forms and a copied table that is old a week later. It came back from the upstream toolkit (app-facts.sh) rewritten:
# there it read mxcli's catalog; here it asks the Mendix CLI. It counts and lists; what is good or bad, and what to do, is
# skills/module-dependencies.md.
#
# INPUT: only the .mpr as it is saved (no chain step makes anything for it). Reads with `script run --dry-run`, so a running
#   MCP server is no problem and the model is never written; unsaved work in a server is not in the map.
#
# Usage:
#   bin/app-map.sh [project-dir]                   the map -> <project>/analysis/
#   bin/app-map.sh [project-dir] --not-ours A,B    modules that came from elsewhere without saying so: counted, not judged
#   bin/app-map.sh [project-dir] --ours A,B        the reverse: a module with a Marketplace mark that is yours now
#   bin/app-map.sh --freshness [project-dir]       one line: is the map still the saved model? (bin/status.sh; no CLI, no
#                                                  output without a map)
# Model: the project folder, its app/, the one app under apps/, or MENDIX_PROJECT=<.mpr>.
#
# Output, under analysis/ (commit it with the project, or make it again; it holds no path of this machine):
#   app-map.html                      the page: modules with counts, dependencies, tangles, and what could NOT be read
#   app-map.html links app-layer-map.html, the order the modules stack in (bin/app-layer-map.sh, run from here)
#   app-facts/inventory.json          every module: ours or not, entities, flows, pages, excluded and unused documents
#   app-facts/dependencies.json       edges with their kinds, pairs both ways, tangles, cohesion, and `not_read`
#   app-facts/manifest.json           CLI, Mendix version, per part pass | partial | fault, and the units the map was made from
#
# What a number means:
#   entities, flows, pages   documents in the module, the excluded ones included and named apart
#   an edge A -> B, weight n  n references stored in A's documents to something in B. One call with five parameters is six
#                            references: weight says how much is written, not how often it runs
#   kind `expression`        A names B only inside expressions or XPath. The CLI's own (module-edges) leaves these out, so
#                            without it a module could look free that is not. Asked only for modules of ours
# It cannot see: Java and JavaScript code, a name built at run time, OQL text, a page opened by its URL, another app that
#   calls a service. "Unused" therefore means: nothing in the model uses it.
# System is counted as the platform has it; it is not in the .mpr.
#
# Anything that could not be read is null in the data, "not read" on the page and a line on stderr, never 0. One CLI run has
# a memory limit (64 MiB, 0.9.0-beta): what a run did not reach is asked again in the next one, module by module; after
# three modules in a row that give nothing, the rest of that part is not tried and the map says so.
# The whole reading stops asking after 30 minutes (MXTK_APPMAP_MINUTES): what is left is then "not read".
# An answer in a form this script does not know is exit 2; one that contradicts itself is a failed check, exit 3.
# It cannot notice a counted type that the CLI renamed to something unrelated (`Page` to `Screen`): run the count again after a CLI upgrade.
# Exit: 0 the whole map · 3 the map is written and says which parts could not be read · 2 no map (no model, no CLI, no answer)
#
# Field runs (2026-12-28, CLI 0.9.0-beta, Mendix 11.18): an inspection app (16 modules, 8 own) and a weblog app (14 modules,
# 6 own), both built with this kit, one CLI run each. Entities, microflows, nanoflows, workflows, pages and snippets of the 28
# modules in the .mpr files (System is not in one) equal a direct read of the units on disk that shares no code with this script. tests/wave2/fixtures/app-map/ holds the
# CLI's answers. MXTK_APPMAP_REPLAY=<dir> reads <dir>/<n>.out for the n-th CLI run (tests).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/lib/portable.sh"
ROOT=""; NOT_OURS=""; OURS=""; FRESH=0
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//'; exit 0 ;;
    --freshness) FRESH=1; shift ;;
    --not-ours) [ $# -ge 2 ] || { echo "app-map: --not-ours needs module names" >&2; exit 2; }; NOT_OURS="$2"; shift 2 ;;
    --ours) [ $# -ge 2 ] || { echo "app-map: --ours needs module names" >&2; exit 2; }; OURS="$2"; shift 2 ;;
    -*) echo "app-map: unknown option $1 (--help)" >&2; exit 2 ;;
    *) ROOT="$1"; shift ;;
  esac
done
ROOT="$(cd "${ROOT:-.}" 2>/dev/null && pwd)" || { echo "app-map: no such folder" >&2; exit 2; }
OUT="$ROOT/analysis"
[ "$FRESH" = 0 ] || [ -f "$OUT/app-facts/manifest.json" ] || exit 0
require_py
. "$HERE/../project-bin/mendix-bin.sh"
PY_LIB="$(native_path "$HERE/lib/app-map.py")"
MPR="$(find_project_mpr "$ROOT")" && [ -f "$MPR" ] || MPR=""
if [ "$FRESH" = 1 ]; then
  [ -n "$MPR" ] || { echo "app map: no model found, so its age is not known"; exit 0; }
  exec "$PY" "$PY_LIB" freshness "$(native_path "$MPR")" "$(native_path "$OUT/app-facts")"
fi
[ -n "$MPR" ] || { echo "app-map: no .mpr in $ROOT, its app/ or one app under apps/ (or set MENDIX_PROJECT)" >&2; exit 2; }
if [ -z "${MXTK_APPMAP_REPLAY:-}" ]; then
  resolve_mendix_bin || { echo "app-map: no Mendix CLI found (ham/INSTALL-CLI.md)" >&2; exit 2; }
  mendix_cmds
  MXTK_APPMAP_CLI=$(native_path "$MENDIX"); MXTK_APPMAP_RUN=$MX_RUN; export MXTK_APPMAP_CLI MXTK_APPMAP_RUN
fi
mkdir -p "$OUT/app-facts" || exit 2
"$PY" "$PY_LIB" map "$(native_path "$MPR")" "$(native_path "$OUT/app-facts")" "$(native_path "$OUT/app-map.html")" "$NOT_OURS" "$OURS"; rc=$?
case $rc in 0|3) ;; 2) exit 2 ;; *) echo "app-map: it stopped on an error of its own (exit $rc); no map made" >&2; exit 2 ;; esac
if grep -q '"own_modules": \[\]' "$OUT/app-facts/dependencies.json"; then  # nothing to put in an order
  rm -f "$OUT/app-layer-map.html" "$OUT/app-layer-map.json"; echo "layers: none, no module is ours"
elif bash "$HERE/app-layer-map.sh" "$ROOT" >/dev/null; then echo "layers: $OUT/app-layer-map.html"
else rm -f "$OUT/app-layer-map.html" "$OUT/app-layer-map.json"; echo "app-map: the layer page was not made" >&2; [ $rc = 0 ] && rc=3; fi
echo "map:    $OUT/app-map.html"
exit $rc
