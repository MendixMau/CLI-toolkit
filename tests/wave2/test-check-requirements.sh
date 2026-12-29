#!/usr/bin/env bash
# Usage: bash tests/wave2/test-check-requirements.sh [toolkit-root]
# bin/check-requirements.sh counts the journeys where this kit keeps them, tests/journeys.js (it read only the old
# journeys/*.journey.json, so every project here was told it had none). Input: the captured journeys.js of
# fixtures/parallel-journeys. Both layouts. The other requirements depend on the machine and are not judged here.
set -uo pipefail
TK="$(cd "${1:-$(dirname "$0")/../..}" && pwd)"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures/parallel-journeys/journeys.js"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/check req.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
want() { case "$2" in *"$3"*) PASS=$((PASS+1)); echo "  ok   $1" ;; *) FAIL=$((FAIL+1)); echo "  FAIL $1"; echo "         got: $2" ;; esac; }
mkdir -p "$WORK/load"; cp "$TK/project-bin/journeys-lib.js" "$WORK/load/lib.js"; cp "$FX" "$WORK/load/"
n="$(cd "$WORK/load" && node -e 'console.log(Object.keys(require("./journeys.js").T).filter(k => /^T-/.test(k)).length)' 2>/dev/null)" || { echo "SKIP: no node, or the journeys file does not load"; exit 0; }
for lay in . app; do
  P="$WORK/p-${lay#.}"; mkdir -p "$P/$lay" "$P/tests"; echo m > "$P/$lay/App.mpr"; echo '# Project' > "$P/PROJECT.md"
  line() { (cd "$P" && bash "$TK/bin/check-requirements.sh" 2>&1 | grep '[^ ] *journeys  '); }
  want "$lay: no journeys file: missing" "$(line)" "no T-<nn> in tests/journeys.js"
  echo '// none yet' > "$P/tests/journeys.js"; want "$lay: a file without a test: missing" "$(line)" "no T-<nn> in tests/journeys.js"
  cp "$FX" "$P/tests/journeys.js"; want "$lay: the $n journeys the runner loads are counted" "$(line)" "$n test id(s) in tests/journeys.js"
  rm "$P/tests/journeys.js"; mkdir "$P/journeys"; echo '{}' > "$P/journeys/a.journey.json"; want "$lay: an old project's journeys still count" "$(line)" "1 in journeys/"
done
echo "SCORE: $PASS/$((PASS+FAIL))"; [ "$FAIL" = 0 ]
