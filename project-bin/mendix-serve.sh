#!/bin/sh
# bin/mendix-serve.sh start|stop|status|env — this project's Mendix CLI MCP server over HTTP.
#
# One server per project. Clients: on Mendix CLI 11.16.1 several HTTP sessions work at once (a second session
# opened and read while the first was open; probe 09-concurrency-*.txt, 2026-11-26). Definitions are kept per
# client name and agent name, across sessions (skills/mendixcli-lisp-rules.md rule 6). The "ONE client, the second gets HTTP 409" behaviour
# was seen on 11.16.0 and not reproduced on 11.16.1; mcp-call.py and the bridge still close their session and
# still explain a 409. The server holds the .mpr open for writing: `mendix run-lisp` (writable) on this .mpr is refused while it runs;
# `mendix check`, `mendix run-lisp --dry-run`, `mendix create-portable-package` and `mendix run-app` still work (they read the
# SAVED files). Unsaved changes live only in the server: stopping it drops them, so (save!) after every merge.
#
# Port: MENDIX_MCP_PORT, else the port in MENDIX_MCP_URL, else .mendix-port (written by init-project.sh).
# DEFERS to a server it did not start: when something already answers HTTP on the port (a harness serve.sh, e.g.
# arm H on 7363), start is a no-op, status says running (exit 0), stop leaves it alone. Only a server this script
# started (its pid file) is ever stopped. Token: MENDIX_MCP_TOKEN if set, else the
# file ~/.mendix-mcp/<project dir name>.token (0600, made on first start). The token never goes to stdout.
# .mcp.json names bin/mendix-mcp.sh (stdio), which runs `start` and relays to this server, so Claude Code needs no
# variables (issue #30). `env` is for shell tools: eval "$(bin/mendix-serve.sh env)" before bin/mcp-call.py.
#
# Exit codes: start 0 listening (or already), 1 did not start · stop 0 · status 0 running, 3 not running · 2 usage.
# Fixes for earlier runs: status is an exit code, never a word to grep (a grep for "running" matched "not running");
# the server is started as ONE backgrounded simple command with every fd redirected, so no subshell keeps the
# caller's pipe open (a `( cd && nohup … & )` start hung `| tail` for 5 minutes).
root=$(cd "$(dirname "$0")/.." && pwd)
name=$(basename "$root")
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
case "$MENDIX" in *mendix-linux) MENDIX_STUDIO_PRO_ROOT=container ;; esac  # container mode: MxBuild lives in the container
if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
  # newest installed Studio Pro 11.16.x (the glob sorts 11.16.0 before 11.16.1); the CLI 11.16.1 refuses 11.16.0 and says so.
  # MENDIX_TOOLCHAIN (a toolchain folder) wins over this and is never overridden here.
  if [ -z "${MENDIX_TOOLCHAIN:-}" ]; then
    for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done
  fi
fi
[ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || [ "$MENDIX_STUDIO_PRO_ROOT" = container ] || export MENDIX_STUDIO_PRO_ROOT
url_port=$(printf %s "${MENDIX_MCP_URL:-}" | sed -nE 's#^https?://[^/:]+:([0-9]+).*#\1#p')
port=${MENDIX_MCP_PORT:-${url_port:-$(cat "$root/.mendix-port" 2>/dev/null)}}
tokf="$HOME/.mendix-mcp/$name.token"
state="$root/.mendix-serve"; log="$state/server.log"; pidf="$state/server.pid"
mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}
[ -n "$port" ] || { echo "mendix-serve: no port (MENDIX_MCP_PORT or .mendix-port)" >&2; exit 2; }

alive() {
  p=$(cat "$pidf" 2>/dev/null) || return 1
  [ -n "$p" ] && ps -p "$p" -o command= 2>/dev/null | grep -q "run-mcp-server .*--http --port $port" && return 0
  return 1
}
external() {  # something answers on the port and it is not ours
  alive && return 1
  c=$(curl -s -m 3 -o /dev/null -w '%{http_code}' -X POST "http://127.0.0.1:$port/mcp" -H 'Content-Type: application/json' -d '{}' 2>/dev/null)
  [ -n "$c" ] && [ "$c" != 000 ]
}
holder() {  # pid:port of another `mendix run-mcp-server --http` process that serves THIS .mpr (any port), else nothing
  for hp in $(pgrep -f 'run-mcp-server .*--http --port' 2>/dev/null); do
    [ "$hp" = "$(cat "$pidf" 2>/dev/null)" ] && continue
    cmd=$(ps -p "$hp" -o command= 2>/dev/null); arg=$(printf %s "$cmd" | sed -nE 's/.*run-mcp-server ([^ -][^ ]*).*/\1/p')
    hport=$(printf %s "$cmd" | sed -nE 's/.*--port ([0-9]+).*/\1/p')
    case "$arg" in /*) abs=$arg ;; *) cwd=$(lsof -a -p "$hp" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p'); abs="$cwd/$arg" ;; esac
    [ -f "$abs" ] && [ "$(cd "$(dirname "$abs")" && pwd)/$(basename "$abs")" = "$mpr" ] && { echo "$hp:$hport"; return 0; }
  done; return 1
}
token() { if [ -n "${MENDIX_MCP_TOKEN:-}" ]; then printf %s "$MENDIX_MCP_TOKEN"; else cat "$tokf"; fi; }

case "${1:-}" in
  start)
    # One starter at a time (review 2026-11-27): two starters both passed the alive/external checks, and the second
    # truncated the log and overwrote the pid file. mkdir is atomic on every platform; a lock whose pid is gone is
    # taken over; a waiter re-runs the checks below, so it finds the first starter's server and defers to it.
    mkdir -p "$state"; lk="$state/start.lock"; i=0
    while ! mkdir "$lk" 2>/dev/null; do
      op=$(cat "$lk/pid" 2>/dev/null)
      if [ -n "$op" ] && ! kill -0 "$op" 2>/dev/null; then rm -rf "$lk"; continue; fi
      [ $i -ge 90 ] && { echo "mendix-serve: another start (pid ${op:-?}) has held $lk for 90 s; try again, or remove it if no start runs" >&2; exit 1; }
      sleep 1; i=$((i+1))
    done
    echo $$ > "$lk/pid"; trap 'rm -rf "$lk"' EXIT
    alive && { echo "mendix-serve: already running on $port (pid $(cat "$pidf"))"; exit 0; }
    external && { echo "mendix-serve: a server not started by this script already answers on $port; deferring to it"; exit 0; }
    h=$(holder) && { echo "mendix-serve: another server (pid ${h%%:*}) already serves this project on port ${h#*:}; deferring to it. Set MENDIX_MCP_URL=http://127.0.0.1:${h#*:}/mcp"; exit 0; }
    [ -x "$MENDIX" ] || { echo "mendix-serve: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 1; }
    [ -n "$mpr" ] && [ -f "$mpr" ] || { echo "mendix-serve: no .mpr in $root" >&2; exit 1; }
    if [ -z "${MENDIX_MCP_TOKEN:-}" ] && [ ! -s "$tokf" ]; then
      (umask 077; mkdir -p "$HOME/.mendix-mcp"; openssl rand -hex 16 > "$tokf")
    fi
    mkdir -p "$state"; : > "$log"; chmod 600 "$log"
    case "$MENDIX" in *mendix-linux) ;; *) . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 1 ;; esac  # container mode never uses the host JDK
    cd "$root" || exit 1
    MENDIX_MCP_TOKEN=$(token) \
      nohup "$MENDIX" run-mcp-server "$mpr" --http --port "$port" </dev/null >>"$log" 2>&1 &
    echo $! > "$pidf"
    i=0; while [ $i -lt 30 ]; do grep -q "is listening" "$log" && break; alive || break; sleep 1; i=$((i+1)); done
    if grep -q "is listening" "$log"; then
      echo "mendix-serve: listening on http://127.0.0.1:$port/mcp (pid $(cat "$pidf")), toolchain ${MENDIX_STUDIO_PRO_ROOT:-auto}"
      exit 0
    fi
    echo "mendix-serve: did not start; log (token redacted):" >&2
    sed -E 's/[0-9a-f]{32}/<token>/g; s/(Token: ).*/\1<token>/; s/(Bearer )[^"]*/\1<token>/' "$log" >&2
    exit 1 ;;
  stop)
    # Wait for the PROCESS to end, not for `alive` to go false (2026-11-27, real 11.16.1 server: stop printed
    # "stopped" while the JVM still held the .mpr, and an immediate start was refused "already open in another process").
    if alive; then p=$(cat "$pidf"); kill "$p"; i=0; while [ $i -lt 30 ] && kill -0 "$p" 2>/dev/null; do sleep 1; i=$((i+1)); done
      echo "mendix-serve: stopped $p (unsaved model changes are gone)"
    elif external; then echo "mendix-serve: the server on $port was not started here; left running (stop it with its own script)"
    else echo "mendix-serve: not running"; fi
    rm -f "$pidf"; exit 0 ;;
  status)
    if alive; then echo "mendix-serve: running on $port (pid $(cat "$pidf"))"; exit 0; fi
    if external; then echo "mendix-serve: running on $port (external server, not started here)"; exit 0; fi
    if h=$(holder); then echo "mendix-serve: running elsewhere: pid ${h%%:*} serves this project on port ${h#*:} (not started here)"; exit 0; fi
    echo "mendix-serve: not running"; exit 3 ;;
  env)
    # Prints export lines for .mcp.json; the token is read from the file at eval time, not printed literally.
    echo "export MENDIX_MCP_URL=http://127.0.0.1:$port/mcp"
    if [ -n "${MENDIX_MCP_TOKEN:-}" ]; then echo "# MENDIX_MCP_TOKEN is already set in this shell"
    else echo "export MENDIX_MCP_TOKEN=\$(cat '$tokf')"; fi ;;
  *) echo "usage: $0 start|stop|status|env" >&2; exit 2 ;;
esac
