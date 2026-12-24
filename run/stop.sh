#!/usr/bin/env bash
# Stops SafePlate. Exit code 0, also when nothing runs. Data stays in .run/data.
. "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"
stop_app
echo "stop: SafePlate is stopped"
exit 0
