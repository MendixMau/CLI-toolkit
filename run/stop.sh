#!/usr/bin/env bash
# Stops the app that run/start.sh started. Keeps the data. Exit 0 also when nothing runs.
set -u
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; work="$root/run/work"; pidfile="$work/app.pid"
ours() { # a process of this copy: its working directory is run/work/app
  [ -n "${1:-}" ] && kill -0 "$1" 2>/dev/null && [ "$(readlink "/proc/$1/cwd" 2>/dev/null)" = "$work/app" ]
}
pids=""
[ -f "$pidfile" ] && { p="$(cat "$pidfile")"; ours "$p" && pids="$p"; }
if [ -z "$pids" ]; then for d in /proc/[0-9]*; do p="${d#/proc/}"; [ "$p" != "$$" ] && ours "$p" && pids="$pids $p"; done; fi
if [ -z "${pids// /}" ]; then rm -f "$pidfile"; echo "Nothing is running."; exit 0; fi
# shellcheck disable=SC2086
kill $pids 2>/dev/null
for _ in $(seq 1 120); do alive=""; for p in $pids; do ours "$p" && alive=1; done; [ -z "$alive" ] && break; sleep 0.5; done
# shellcheck disable=SC2086
[ -n "$alive" ] && { kill -9 $pids 2>/dev/null; sleep 1; }
rm -f "$pidfile"; echo "Stopped."; exit 0
