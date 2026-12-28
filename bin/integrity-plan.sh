#!/bin/bash
# integrity-plan.sh — the denominator of the Stage 6 integrity pack (skills/data-integrity-pack.md).
#
#   bin/integrity-plan.sh <project-dir> [--package <app.zip|deployment-dir>] [--out PATH]
#   bin/integrity-plan.sh <project-dir> --brd-only        Stage 2: invariants + conflicting rules only
#
# Reads every BRD (bin/lib/discover-brds.sh — never re-derived) for `businessInvariants`
# (skills/brd-generation.md), and the built app's client operations (model/operations.json and the
# page bundles of a deployment dir or release package) for the write actions: every microflow a
# page can call, with its parameter entities, roles and the button that calls it. Downstream of
# the BRD only: it works the same for extracted, hand-written and interview BRDs, any app.
#
# Writes <project>/docs/integrity/plan.json (default): write actions found, each with the cases it
# owes (replay = Back/stale tab/after the final state, open = opening writes nothing,
# race = two sessions, owner = another user of the same role), the app's pages to open per role, invariants listed, open decisions.
# project-bin/integrity-lib.js reads it and writes docs/progress/integrity.txt, whose first line is
# the denominator the `integrity` obligation (bin/lib/obligations.tsv) reads at Stage 6.
#
# Package default: <project>/app/deployment, then <project>/deployment (a local `mendix-gate.sh
# build` leaves model/operations.json there). Producer of the package: mendix-gate.sh build release
# --keep, the mandatory Stage 6/7 step.
#
# Exit: 0 plan written, invariants clean · 1 plan written, but a BRD needs a fix or a conflicting
# rule needs a decision (BRD: / DECISION NEEDED: lines) · 2 usage, no package, no BRDs.
# Bash 3.2 + any Python 3 (lib/portable.sh).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/lib/discover-brds.sh"
# shellcheck disable=SC1091
. "$HERE/lib/portable.sh"

usage() { sed -n '3,5p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
PROJECT_DIR="${1:-}"; shift 2>/dev/null || true
case "$PROJECT_DIR" in -h|--help|'') usage ;; esac
[ -d "$PROJECT_DIR" ] || { echo "integrity-plan: not a directory: $PROJECT_DIR" >&2; exit 2; }
PKG=""; OUT=""; BRD_ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --package) PKG="${2:-}"; shift 2 ;;
    --out) OUT="${2:-}"; shift 2 ;;
    --brd-only) BRD_ONLY=--brd-only; shift ;;
    -h|--help) usage ;;
    *) echo "integrity-plan: unknown option $1" >&2; usage ;;
  esac
done
require_py
PROJECT_DIR="$(native_path "$PROJECT_DIR")"
BRD_FILES=$(discover_brds "$PROJECT_DIR")
if [ -z "$BRD_FILES" ]; then
  echo "integrity-plan: no BRDs under $PROJECT_DIR (bin/lib/discover-brds.sh) — the invariants live in the BRDs; nothing planned." >&2
  exit 2
fi
if [ -z "$BRD_ONLY" ] && [ -z "$PKG" ]; then
  for _c in "$PROJECT_DIR/app/deployment" "$PROJECT_DIR/deployment"; do
    [ -f "$_c/model/operations.json" ] && { PKG="$_c"; break; }
  done
  [ -n "$PKG" ] || { echo "integrity-plan: no package — pass --package <app.zip> (mendix-gate.sh build release --keep) or build the app once" >&2; exit 2; }
fi
[ -n "$BRD_ONLY" ] || [ -n "$OUT" ] || OUT="$PROJECT_DIR/docs/integrity/plan.json"
set -- --root "$PROJECT_DIR"
[ -n "$PKG" ] && set -- "$@" --package "$(native_path "$PKG")"
[ -n "$OUT" ] && set -- "$@" --out "$(native_path "$OUT")"
[ -n "$BRD_ONLY" ] && set -- "$@" --brd-only
# shellcheck disable=SC2086
IFS='
'
# shellcheck disable=SC2046
"$PY" "$HERE/lib/integrity-plan.py" "$@" $BRD_FILES
