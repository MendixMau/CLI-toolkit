#!/bin/sh
# bin/app-run.sh start|stop|status|log — `mendix run-app` in the background, for when the MCP route is not there.
#
# The normal way to run the app in a session is the MCP server: (start-app! 'keep-data) through mcp__mendix__apply
# after a save (MxBuild stays warm, a later call reloads in seconds and keeps the data). Use THIS script only when
# no MCP server is running or (start-app!) failed twice: it builds the saved project into a temporary package
# (~90 s or more each start), starts it with Java 25 and runs until stopped. Its database starts empty each time.
# Never run both: they take the same runtime port. Stop one before starting the other.
#
#   start   start in the background, wait (up to 600 s) for the local URL, print it. The log is
#           .mendix-serve/app-run.log (0600); it is never printed whole (it can hold demo sign-in passwords).
#   stop    stop the run this script started (never another process)
#   status  exit 0 running (prints URL), 3 not running
#   log     the last 60 lines, password-like values redacted
# Before the first start of a new project: run project-bin/run-settings.scm once (see the gotchas skill), or the
# runtime exits 104 / 101.
root=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
  # newest installed Studio Pro 11.16.x (the glob sorts 11.16.0 before 11.16.1); the CLI 11.16.1 refuses 11.16.0 and says so.
  # MENDIX_TOOLCHAIN (a toolchain folder) wins over this and is never overridden here.
  if [ -z "${MENDIX_TOOLCHAIN:-}" ] && [ "$(uname -s)" = Darwin ]; then
    for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done  # portability-ok: macOS Studio Pro lookup, Darwin only; elsewhere set MENDIX_TOOLCHAIN or MENDIX_STUDIO_PRO_ROOT
  fi
fi
[ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || export MENDIX_STUDIO_PRO_ROOT
if command -v find_project_mpr >/dev/null 2>&1; then mpr=$(find_project_mpr "$root"); else mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}; fi  # an older, project-edited mendix-bin.sh lacks find_project_mpr
state="$root/.mendix-serve"; log="$state/app-run.log"; pidf="$state/app-run.pid"
alive() { p=$(cat "$pidf" 2>/dev/null) && [ -n "$p" ] && ps -p "$p" -o command= 2>/dev/null | grep -q "run-app "; }
redact() { sed -E 's/((assword|PASSWORD|Token|token)[^A-Za-z0-9]{1,4})[^ ,)"]+/\1<redacted>/g'; }
url() { grep -oE 'https?://(localhost|127\.0\.0\.1):[0-9]+/?' "$log" 2>/dev/null | grep -v ':543[0-9][0-9]' | tail -1; }

case "${1:-}" in
  start)
    alive && { echo "app-run: already running: $(url)"; exit 0; }
    case "$MENDIX" in *mendix-linux) ;; *) . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 2 ;; esac  # container mode never uses the host JDK
    [ -x "$MENDIX" ] || { echo "app-run: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
    mkdir -p "$state"; : > "$log"; chmod 600 "$log"; cd "$root" || exit 2
    nohup "$MENDIX" run-app "$mpr" </dev/null >>"$log" 2>&1 &
    echo $! > "$pidf"
    i=0; while [ $i -lt 600 ]; do
      alive || { echo "app-run: the run ended before it was ready:" >&2; grep -E 'ERROR|CRITICAL|mendix:' "$log" | head -12 | redact >&2; exit 1; }
      grep -qE 'Mendix Runtime successfully started|is running at|running at http' "$log" && break
      sleep 2; i=$((i+2)); done
    echo "app-run: running at $(url) (log .mendix-serve/app-run.log)"; exit 0 ;;
  stop)
    if alive; then p=$(cat "$pidf"); kill -INT "$p"; i=0; while [ $i -lt 30 ] && alive; do sleep 1; i=$((i+1)); done
      alive && kill "$p"; echo "app-run: stopped $p"; else echo "app-run: not running"; fi; rm -f "$pidf"; exit 0 ;;
  status) if alive; then echo "app-run: running at $(url)"; exit 0; fi; echo "app-run: not running"; exit 3 ;;
  log) grep -v WebExtensionsRunner "$log" 2>/dev/null | tail -60 | redact ;;
  *) echo "usage: $0 start|stop|status|log" >&2; exit 2 ;;
esac
