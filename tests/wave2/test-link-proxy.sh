#!/usr/bin/env bash
# Usage: bash tests/wave2/test-link-proxy.sh
# project-bin/link-proxy.js (faults on the line between two systems) and project-bin/exactly-once.js (did each request
# arrive once), on random free ports, no app. Field run 2026-12-28: between a Mendix 11.18 app and a small API, a
# `reply-lost` on a flow with one retry left the booking twice at the receiver, and exactly-once named it.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
command -v node >/dev/null 2>&1 || { echo "  SKIP no node"; exit 0; }
node "$HERE/fixtures/link-proxy/selftest.js"; rc=$?
( . "$HERE/../../bin/lib/install-manifest.sh"
  for f in link-proxy.js exactly-once.js; do case " $MXTK_PROJECT_BIN " in *" $f "*) echo "PASS $f is installed into projects" ;; *) echo "FAIL $f not in MXTK_PROJECT_BIN"; exit 1 ;; esac; done ) || rc=1
exit $rc
