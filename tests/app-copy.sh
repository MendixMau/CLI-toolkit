#!/usr/bin/env bash
# tests/app-copy.sh <dir> <n> : a stripped copy of the app (app, bin, run, RUN.md) in <dir>, set to port 808<n> (run configuration "Copy").
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; C="$1"; N="$2"; export PATH="$HOME/.local/bin:$PATH"
[ -x "$C/run/stop.sh" ] && "$C/run/stop.sh"
rm -rf "$C"; mkdir -p "$C"; cd "$ROOT"
tar c --exclude=app/.mendix-cache --exclude=app/deployment --exclude=.mendix-serve --exclude='*.lock' --exclude=.mendix-port --exclude=app.pid --exclude=run/.data-ready app bin run RUN.md | tar x -C "$C"
cd "$C"
mendix script run app/SafePlate.mpr --value -e "(add-configuration! \"Copy\" '(applicationRootUrl \"http://localhost:808$N/\") '(runtimePortNumber 808$N) '(adminPortNumber 809$N)) (save!)" >copy.log 2>&1
