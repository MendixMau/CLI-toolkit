#!/usr/bin/env bash
# The canary's restart proof: the parcels in the database survive a stop and a start of the app. Exit 0 PASS, 1 FAIL, 2 could not run.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"; cd "$root" || exit 2
PY=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' 2>/dev/null && { PY=$c; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "restart: no Python 3"; exit 2; }
mcp() { "$PY" bin/mcp-call.py "$@" --app Canary; }
count() { mcp read '(app-query "SELECT COUNT(*) AS N FROM Desk.Parcel")' | sed -nE 's/.*\("N" "([0-9]+)"\).*/\1/p'; }
b="$(count)"; [ -n "$b" ] || { echo "restart: could not count parcels before"; exit 2; }
[ "$b" -ge 1 ] || { echo "restart: no parcel to survive the restart: run the journeys first"; exit 2; }
mcp apply '(stop-app!)' >/dev/null || { echo "restart: (stop-app!) failed"; exit 2; }
bash bin/warm-app.sh up || { echo "restart: the app did not start again"; exit 2; }
a="$(count)"; echo "restart: $b parcels before, ${a:-none} after"
[ "$a" = "$b" ]
