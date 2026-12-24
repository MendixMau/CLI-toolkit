#!/bin/bash
# tests/sweep.sh : the wiring sweep for one user of every role, on the demo data; three roles at a time (six seats)
cd "$(dirname "$0")/.."; python3 bin/mcp-call.py apply '(restore-app-data! "seed2")' --app SafePlate >/dev/null 2>&1 || exit 2
node tests/sweep.js tomas,celia,fenna | grep -v '"note"'; python3 bin/mcp-call.py apply '(restore-app-data! "seed2")' --app SafePlate >/dev/null 2>&1; node tests/sweep.js petra,selma,wanda | grep -v '"note"'; echo done
