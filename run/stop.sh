#!/usr/bin/env bash
# Stops the app. Data stays. Exits 0, also when nothing is running.
. "$(cd "$(dirname "$0")" && pwd)/common.sh"
if app_pid >/dev/null; then stop_app; echo "Stopped."; else rm -f "$PID_FILE"; echo "Nothing is running."; fi
exit 0
