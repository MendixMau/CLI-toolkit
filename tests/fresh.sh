#!/usr/bin/env bash
# tests/fresh.sh <journey id>...: restore the demo data, run these journeys alone, for proofs that count the whole database.
# Exit 0 all steps PASS, 1 a step FAILed, 2 could not run.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"; cd "$root" || exit 2
[ -n "${DEMO_PW:-}" ] || { echo "fresh.sh: set DEMO_PW"; exit 2; }
python3 bin/mcp-call.py apply '(restore-app-data! "seed")' >/dev/null 2>&1 || { echo "fresh.sh: could not restore the seed snapshot"; exit 2; }
curl -s -o /dev/null -X POST "${LAB:-http://localhost:9090}/control/reset" -d '{}' || true
rc=0
for id in "$@"; do
  out="$(node tests/journeys.js "$id" 2>&1)"; pass=$(grep -c '"result":"PASS"' <<<"$out"); fail=$(grep -c '"result":"\(FAIL\|SKIPPED\)"' <<<"$out")
  grep '"result":"FAIL"' <<<"$out" | cut -c1-1500
  echo "$id: $pass PASS, $fail not passed"
  [ "$fail" -eq 0 ] && [ "$pass" -gt 0 ] || rc=1
done
exit $rc
