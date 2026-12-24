#!/bin/bash
# tests/fresh.sh <T-id>... : restores the demo data as loaded, then runs these journeys on it, one after the other
cd "$(dirname "$0")/.."; python3 bin/mcp-call.py apply '(restore-app-data! "seed2")' --app SafePlate >/dev/null 2>&1 || { echo "the seed snapshot could not be restored"; exit 2; }
curl -s -X POST localhost:9090/control/reset >/dev/null || { echo "the laboratory mock does not run"; exit 2; }
FRESH=1 exec node bin/journeys-run.js --no-restore --lanes 1 "$@"
