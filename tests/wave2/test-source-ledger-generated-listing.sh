#!/usr/bin/env bash
# Usage: bash tests/wave2/test-source-ledger-generated-listing.sh /path/to/bin/source-ledger.sh
#
# A listing a toolkit script GENERATED over every file (html-to-md's documents-index.md) names every
# basename by construction, so a '*' mark against it read "77 extracted (77 name-verified)" with no
# image described (field round 2, HAM fork). The ledger refuses it, in `mark` and in `check`, and
# tells it apart from a HAND-WRITTEN documents-index.md (one finding per row: a real artifact, which
# a field build's Stage 2 passes on) by the generator's "Written by `bin/html-to-md.sh`" line.
# Inputs are captured (fixtures/ledger-generated-listing/CAPTURE.md), plus the current generator's
# own output on a two-file HTML input.
set -uo pipefail
LEDGER="${1:?usage: test-source-ledger-generated-listing.sh /path/to/bin/source-ledger.sh}"
BIN="$(cd "$(dirname "$LEDGER")" && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/ledger-generated-listing"
# shellcheck disable=SC1091
. "$BIN/lib/portable.sh"
require_py
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

# project <name> <files...> → scratch project with those (empty) source files, inventoried
project() {
  local d="$WORK/$1" f; shift
  for f in "$@"; do mkdir -p "$d/sources/$(dirname "$f")"; printf 'x\n' > "$d/sources/$f"; done
  bash "$BIN/source-sufficiency.sh" init "$d" >/dev/null 2>&1
  printf '%s' "$d"
}
# force <dir> <artifact> → a '*' disposition written straight into the inventory (as a pre-fix mark would have)
force() {
  "$PY" - "$1/analysis/source-sufficiency.json" "$2" <<'PY'
import json, sys
p, a = sys.argv[1], sys.argv[2]; d = json.load(open(p))
d['dispositions'] = [{'pattern': '*', 'state': 'extracted', 'by': 'fixture', 'date': '2026-12-09',
                      'artifact': a, 'evidence': 'converted once'}]
json.dump(d, open(p, 'w'), indent=1)
PY
}
summary() { bash "$LEDGER" check "$1" 2>&1 | grep -E '^Source ledger'; }

echo "generated listing refused, hand-written index accepted"
# 1. the captured generated index (a field build's, pre-round-2 header wording)
d="$(project gen HANDOFF.md PLAN.md)"; mkdir -p "$d/analysis/app/knowledge-base"
cp "$FX/generated.documents-index.md" "$d/analysis/app/knowledge-base/documents-index.md"
out="$(bash "$LEDGER" mark "$d" '*' --artifact analysis/app/knowledge-base/documents-index.md --evidence "converted once" 2>&1)"; rc=$?
[ "$rc" = 2 ] && case "$out" in *"refused"*"generated over every file"*) true ;; *) false ;; esac \
  && ok "mark against the captured generated index → refused (exit 2)" || bad "mark: rc=$rc $out"
force "$d" analysis/app/knowledge-base/documents-index.md
case "$(summary "$d")" in *"FAIL"*"0 extracted"*"2 fault"*) ok "check: a '*' disposition on it → 2 fault" ;; *) bad "check: $(summary "$d")" ;; esac

# 2. the current generator's own output on a two-file HTML input
d="$(project now Spec.html Spec_files/flow.png)"
printf '<html><body><h1>Orders</h1><p>An order has lines.</p><img src="Spec_files/flow.png" alt="flow"></body></html>\n' > "$d/sources/Spec.html"
bash "$BIN/html-to-md.sh" "$d" >/dev/null 2>&1
[ -f "$d/analysis/knowledge-base/documents-index.md" ] && ok "html-to-md wrote its index" || bad "html-to-md wrote no index"
out="$(bash "$LEDGER" mark "$d" '*' --artifact analysis/knowledge-base/documents-index.md --evidence "x" 2>&1)"; rc=$?
[ "$rc" = 2 ] && ok "mark against the generator's current index → refused" || bad "mark on fresh index: rc=$rc"
grep -q "source-ledger.sh mark <project> '\*' --artifact" "$d/analysis/knowledge-base/documents-index.md" \
  && bad "the generated index still tells users to mark against it" || ok "the generated index no longer advises a mark against itself"
bash "$LEDGER" mark "$d" '*' --artifact analysis/knowledge-base/text --evidence "Orders section → KB" >/dev/null 2>&1
case "$(summary "$d")" in *"PASS"*"2 extracted (2 name-verified)"*) ok "the advised route (pages + images against text/) → PASS" ;; *) bad "advised route: $(summary "$d")" ;; esac

# 3. the captured hand-written index: one finding per row, a real artifact
d="$(project hand app/.dockerignore app/Dockerfile app/azure-pipelines.yml)"; mkdir -p "$d/analysis/app/knowledge-base"
cp "$FX/hand-written.documents-index.md" "$d/analysis/app/knowledge-base/documents-index.md"
bash "$LEDGER" mark "$d" '*' --artifact analysis/app/knowledge-base/documents-index.md --evidence "one finding per row" >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && ok "mark against the hand-written index → accepted" || bad "hand-written refused: rc=$rc"
case "$(summary "$d")" in *"PASS"*"3 extracted (3 name-verified)"*) ok "check: hand-written index → PASS 3/3" ;; *) bad "hand-written check: $(summary "$d")" ;; esac

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
