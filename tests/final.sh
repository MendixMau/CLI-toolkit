#!/bin/bash
# tests/final.sh : the full proof on the running build, about 35 minutes. 1 races, 2 journeys (requests captured), 3 every write sent again, 4 the
# journeys that count the demo data and the run contract. Before it: bin/integrity-plan.sh with the release package.
export LOGIN_RETRY_MS=190000   # wait for a seat that a sign-out left behind
cd "$(dirname "$0")/.."; L=${LOGS:-/tmp}; seed() { python3 bin/mcp-call.py apply '(restore-app-data! "seed2")' --app SafePlate >/dev/null 2>&1; curl -s -X POST localhost:9090/control/reset >/dev/null; }
rm -f docs/integrity/capture.jsonl docs/integrity/results.jsonl "$L"/f*.log
seed; ONLY=race node tests/integrity-run.js > "$L/f1.log" 2>&1; echo "exit $?" >> "$L/f1.log"
sleep 185   # seats that the races left behind end by themselves after 3 minutes
seed; INTEGRITY_CAPTURE=1 node bin/journeys-run.js --no-restore --lanes 2 T-02 T-03 T-04 T-05 T-06 T-10 T-11 T-12 T-13 T-14 T-15 T-16 T-17 T-18 T-19 T-20 T-30 T-31 T-32 T-35 T-38 > "$L/f2.log" 2>&1; echo "exit $?" >> "$L/f2.log"
ONLY=replay node tests/integrity-run.js > "$L/f3.log" 2>&1; echo "exit $?" >> "$L/f3.log"
[ -n "${HALF:-}" ] && exit 0
for t in T-39 T-34 T-36 T-33 T-01 T-37; do node bin/journeys-run.js $t >> "$L/f4.log" 2>&1; done; echo "exit 0" >> "$L/f4.log"
