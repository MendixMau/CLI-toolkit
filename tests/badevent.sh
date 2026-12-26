#!/usr/bin/env bash
# T-35, on the running development app (bin/warm-app.sh up), DEMO_PW set. Restores the demo data first where it needs it.
cd "$(dirname "$0")/.." && exec node tests/more.js badevent
