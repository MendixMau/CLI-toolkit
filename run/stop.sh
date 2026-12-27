#!/usr/bin/env bash
# Stops SafePlate. Data stays. Exit code 0, also when nothing runs.
. "$(dirname "$0")/common.sh"
if app_pid >/dev/null; then stop_app; echo "SafePlate is stopped. The data is kept."; else rm -f "$pidfile"; echo "SafePlate was not running."; fi
exit 0
