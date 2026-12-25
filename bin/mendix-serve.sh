#!/bin/sh
# bin/mendix-serve.sh start|stop|status|env|mcp — this project's Mendix CLI MCP server over HTTP.
#
# One server per project. On CLI 0.9 several clients work, each on its own branch; before 0.9 ONE client (a second got HTTP 409).
# The server (`mendix mcp serve`; `run-mcp-server` before 0.0.11-beta) holds the .mpr open for writing: `mendix script run`
# (writable) on this .mpr is refused while it runs; `app check`, `script run --dry-run`, `app build` and `app run` still
# work (they read the SAVED files; the 0.0.7 names are in bin/mendix-bin.sh mendix_cmds). Unsaved changes live only in the server: stopping it drops them, so (save!) after every merge.
#
# Port: MENDIX_MCP_PORT, else the port in MENDIX_MCP_URL, else .mendix-port (written by init-project.sh).
# DEFERS to a server it did not start: when something already answers HTTP on the port (a harness serve.sh, e.g.
# arm H on 7363), start is a no-op, status says running (exit 0), stop leaves it alone. Only a server this script
# started (its pid file) is ever stopped. Token: MENDIX_MCP_TOKEN if set, else the
# file ~/.mendix-mcp/<project dir name>.token (0600, made on first start). The token never goes to stdout.
# mcp: the stdio MCP server .mcp.json names (Claude Code starts it; needs sh and Python 3 on PATH). It lists the tools with
# no server up, and the first tool call runs `start` here: no env, no manual step (#30; bin/mcp-call.py stdio).
# env: export lines for a client that speaks HTTP, e.g. a project whose .mcp.json still reads ${MENDIX_MCP_URL}.
#
# Exit codes: start 0 listening (or already), 1 did not start · stop 0 · status 0 running, 3 not running · 2 usage.
# Fixes for earlier runs: status is an exit code, never a word to grep (a grep for "running" matched "not running");
# the server is started as ONE backgrounded simple command with every fd redirected, so no subshell keeps the
# caller's pipe open (a `( cd && nohup … & )` start hung `| tail` for 5 minutes).
root=$(cd "$(dirname "$0")/.." && pwd)
if [ "${1:-}" = mcp ]; then  # before the port check: the bridge gives a fresh clone its .mendix-port
  for py in "${PYTHON:-}" python3 python; do  # portability-ok: interpreter probe
    [ -n "$py" ] && "$py" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1 && exec "$py" "$root/bin/mcp-call.py" stdio
  done
  echo "mendix-serve: no Python 3 for the MCP bridge" >&2; exit 1
fi
name=$(basename "$root")
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
case "$MENDIX" in *mendix-linux) MENDIX_STUDIO_PRO_ROOT=container ;; esac  # container mode: MxBuild lives in the container
if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
  # newest installed Studio Pro 11.16.x (the glob sorts 11.16.0 before 11.16.1); the CLI 11.16.1 refuses 11.16.0 and says so.
  # MENDIX_TOOLCHAIN (a toolchain folder) wins over this and is never overridden here.
  if [ -z "${MENDIX_TOOLCHAIN:-}" ] && [ "$(uname -s)" = Darwin ]; then
    for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done  # portability-ok: macOS Studio Pro lookup, Darwin only; elsewhere set MENDIX_TOOLCHAIN or MENDIX_STUDIO_PRO_ROOT
  fi
fi
[ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || [ "$MENDIX_STUDIO_PRO_ROOT" = container ] || export MENDIX_STUDIO_PRO_ROOT
url_port=$(printf %s "${MENDIX_MCP_URL:-}" | sed -nE 's#^https?://[^/:]+:([0-9]+).*#\1#p')
port=${MENDIX_MCP_PORT:-${url_port:-$(cat "$root/.mendix-port" 2>/dev/null)}}
tokf="$HOME/.mendix-mcp/$name.token"
state="$root/.mendix-serve"; log="$state/server.log"; pidf="$state/server.pid"
if command -v find_project_mpr >/dev/null 2>&1; then mpr=$(find_project_mpr "$root"); else mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}; fi  # an older, project-edited mendix-bin.sh lacks find_project_mpr
[ -n "$port" ] || { echo "mendix-serve: no port (MENDIX_MCP_PORT or .mendix-port)" >&2; exit 2; }

alive() {
  p=$(cat "$pidf" 2>/dev/null) || return 1
  [ -n "$p" ] && ps -p "$p" -o command= 2>/dev/null | grep -qE "(run-mcp-server|mcp serve) .*--http --port $port" && return 0
  return 1
}
answers() {  # something speaks HTTP on the port
  c=$(curl -s -m 3 -o /dev/null -w '%{http_code}' -X POST "http://127.0.0.1:$port/mcp" -H 'Content-Type: application/json' -d '{}' 2>/dev/null)
  [ -n "$c" ] && [ "$c" != 000 ]
}
external() { ! alive && answers; }  # something answers on the port and it is not ours
wait_listening() {  # until this script's server listens; 1 when it is gone or MENDIX_SERVE_WAIT is over
  # A cold first start of 0.0.7-beta (JVM + project load) can take longer than 30 s (field build 2026-12-09).
  # kill -0, not `alive`: right after the fork ps can still show the forking shell, and the wait ended with "did not
  # start" while the server came up (review of #132: 1 fixture run in 9).
  i=0; while [ $i -lt "${MENDIX_SERVE_WAIT:-120}" ]; do
    grep -q "is listening" "$log" 2>/dev/null && return 0
    kill -0 "$(cat "$pidf" 2>/dev/null)" 2>/dev/null || return 1
    sleep 1; i=$((i+1)); done; return 1
}
holder() {  # pid:port of another `mendix mcp serve --http` (or run-mcp-server) process that serves THIS .mpr (any port), else nothing.
  # Called after `alive` said no, so this script's own pid here is a server on another port (.mendix-port changed): it counts.
  for hp in $(ps -eo pid=,args= 2>/dev/null | awk '/([r]un-mcp-server|[m]cp serve) .*--http --port/ {print $1}'); do
    cmd=$(ps -p "$hp" -o command= 2>/dev/null); arg=$(printf %s "$cmd" | sed -nE 's/.*(run-mcp-server|mcp serve) ([^ -].*) --http .*/\2/p')  # up to --http: the path may hold a space
    hport=$(printf %s "$cmd" | sed -nE 's/.*--port ([0-9]+).*/\1/p')
    case "$arg" in /*) abs=$arg ;; *) cwd=$(lsof -a -p "$hp" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p'); abs="$cwd/$arg" ;; esac
    [ -f "$abs" ] && [ "$(cd "$(dirname "$abs")" && pwd)/$(basename "$abs")" = "$mpr" ] && { echo "$hp:$hport"; return 0; }
  done; return 1
}
token() { if [ -n "${MENDIX_MCP_TOKEN:-}" ]; then printf %s "$MENDIX_MCP_TOKEN"; else cat "$tokf"; fi; }

case "${1:-}" in
  start)
    if alive; then  # maybe still loading, started by another call: wait, so the caller can connect
      answers || wait_listening || { echo "mendix-serve: pid $(cat "$pidf") runs but does not answer on $port; see $log" >&2; exit 1; }
      echo "mendix-serve: already running on $port (pid $(cat "$pidf"))"; exit 0
    fi
    rm -f "$state/server.mpr"   # what another tool's server loaded is not known
    external && { echo "mendix-serve: a server not started by this script already answers on $port; deferring to it"; exit 0; }
    h=$(holder) && { echo "mendix-serve: another server (pid ${h%%:*}) already serves this project on port ${h#*:}; deferring to it. Set MENDIX_MCP_URL=http://127.0.0.1:${h#*:}/mcp"; exit 0; }
    [ -x "$MENDIX" ] || { echo "mendix-serve: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 1; }
    [ -n "$mpr" ] && [ -f "$mpr" ] || { echo "mendix-serve: no .mpr in $root" >&2; exit 1; }
    if [ -z "${MENDIX_MCP_TOKEN:-}" ] && [ ! -s "$tokf" ]; then
      (umask 077; mkdir -p "$HOME/.mendix-mcp"; openssl rand -hex 16 > "$tokf")
    fi
    mkdir -p "$state"; : > "$log"; chmod 600 "$log"
    # Which .mpr file this server loads (its inode). The server saves into that file; git replaces it with a new one, and
    # the server goes on with the old model: bin/warm-app.sh check compares the two.
    ls -di "$mpr" | awk '{print $1}' > "$state/server.mpr"
    case "$MENDIX" in *mendix-linux) ;; *) . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 1 ;; esac  # container mode never uses the host JDK
    cd "$root" || exit 1
    mendix_cmds 2>/dev/null || true  # MX_MCP; an edited older mendix-bin.sh lacks it: run-mcp-server
    # setsid (Linux; absent on macOS, then nohup alone): a server started from an agent's tool shell died when that
    # shell exited, nohup or not, and status said "not running" (V 11.16.1, cloud Linux). In this non-interactive script
    # the background child is not a group leader, so setsid does not fork and $! stays the server's pid.
    detach=; command -v setsid >/dev/null 2>&1 && detach=setsid
    MENDIX_MCP_TOKEN=$(token) \
      $detach nohup "$MENDIX" ${MX_MCP:-run-mcp-server} "$mpr" --http --port "$port" </dev/null >>"$log" 2>&1 &
    echo $! > "$pidf"
    if wait_listening; then
      echo "mendix-serve: listening on http://127.0.0.1:$port/mcp (pid $(cat "$pidf")), toolchain ${MENDIX_STUDIO_PRO_ROOT:-auto}"
      exit 0
    fi
    echo "mendix-serve: did not start; log (token redacted):" >&2
    sed -E 's/[0-9a-f]{32}/<token>/g; s/(Token: ).*/\1<token>/; s/(Bearer )[^"]*/\1<token>/' "$log" >&2
    exit 1 ;;
  stop)
    if alive; then p=$(cat "$pidf"); kill "$p"; i=0; while [ $i -lt 10 ] && alive; do sleep 1; i=$((i+1)); done
      echo "mendix-serve: stopped $p (unsaved model changes are gone)"
    elif external; then echo "mendix-serve: the server on $port was not started here; left running (stop it with its own script)"
    else echo "mendix-serve: not running"; fi
    rm -f "$pidf" "$state/server.mpr"; exit 0 ;;
  status)
    if alive; then echo "mendix-serve: running on $port (pid $(cat "$pidf"))"; exit 0; fi
    if external; then echo "mendix-serve: running on $port (external server, not started here)"; exit 0; fi
    if h=$(holder); then echo "mendix-serve: running elsewhere: pid ${h%%:*} serves this project on port ${h#*:} (not started here)"; exit 0; fi
    echo "mendix-serve: not running"; exit 3 ;;
  env)
    # Prints export lines for .mcp.json; the token is read from the file at eval time, not printed literally.
    echo "export MENDIX_MCP_URL=http://127.0.0.1:$port/mcp"
    if [ -n "${MENDIX_MCP_TOKEN:-}" ]; then echo "# MENDIX_MCP_TOKEN is already set in this shell"
    else
      # env before the first start used to export an empty token (no file yet: "cat: ... No such file"), and every
      # later client got 401 (field smoke 2026-12-09). Make the token here; start reuses it.
      [ -s "$tokf" ] || (umask 077; mkdir -p "$HOME/.mendix-mcp"; openssl rand -hex 16 > "$tokf")
      echo "export MENDIX_MCP_TOKEN=\$(cat '$tokf')"; fi ;;
  *) echo "usage: $0 start|stop|status|env|mcp" >&2; exit 2 ;;
esac
