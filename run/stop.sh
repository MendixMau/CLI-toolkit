#!/usr/bin/env bash
# Stops the app and always ends with 0; deletes no data.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
stop_app
echo "stopped"
exit 0
