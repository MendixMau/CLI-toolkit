#!/bin/sh
# bin/mendix-container.sh up|down|status — container mode: the Linux Mendix CLI with its MxBuild in Docker.
#
# WHY. download-toolchain has no macOS build of MxBuild 11.16.1 (the CDN serves Linux and Windows only), so on a Mac
# without Studio Pro 11.16.1 the CLI can model but cannot build or start. Container mode runs the Linux CLI and its
# MxBuild in one long-lived container; bin/mendix (the wrapper) sends every `mendix ...` call into it, so
# mendix-serve.sh, mendix-gate.sh, app-run.sh and the Makefile work unchanged with MENDIX_BIN=$root/bin/mendix.
#
# Paths: ~/Mendix is mounted at the SAME path, so every path the session uses means the same file inside.
# Ports (bridge network, relays by socat inside the container):
#   in   Mac 127.0.0.1:<MCP port> and :<APP port>  -> container 127.0.0.1 (the CLI's MCP server binds loopback only)
#   out  container 127.0.0.1:<p> for p in MENDIX_CONTAINER_OUT -> the Mac (192.168.5.2, colima's host loopback):
#        Postgres, Keycloak, the Hub stub and its sink, so `localhost:<p>` in app settings means the same as on the Mac.
# Env: MENDIX_CONTAINER (name, default ham-<project dir>), MENDIX_APP_PORT (default 8080), MENDIX_MCP_PORT or
#      .mendix-port, MENDIX_CONTAINER_OUT (default "5433 8185 8081 8091"), MENDIX_LINUX_CLI, MENDIX_LINUX_HOME.
# Exit: up 0 running · down 0 · status 0 running, 3 not · 2 usage.
root=$(cd "$(dirname "$0")/.." && pwd)
name=$(basename "$root")
c=${MENDIX_CONTAINER:-ham-$name}
E=$HOME/Mendix/roostercommissie-runs/engine
cli=${MENDIX_LINUX_CLI:-$E/mendix-cli-linux-arm64-11.16-2026-11-13}
mxhome=${MENDIX_LINUX_HOME:-$E/mx-home-linux}
image=${MENDIX_IMAGE:-ham-linux:11.16.1}
mcp=${MENDIX_MCP_PORT:-$(cat "$root/.mendix-port" 2>/dev/null)}
app=${MENDIX_APP_PORT:-8080}
out=${MENDIX_CONTAINER_OUT:-5433 8185 8081 8091}
running() { [ "$(docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" = true ]; }

case "${1:-}" in
  up)
    running && { echo "mendix-container: $c already running"; exit 0; }
    [ -n "$mcp" ] || { echo "mendix-container: no MCP port (MENDIX_MCP_PORT or .mendix-port)" >&2; exit 2; }
    docker rm -f "$c" >/dev/null 2>&1
    relays="socat TCP-LISTEN:40001,fork,reuseaddr TCP:127.0.0.1:$mcp & socat TCP-LISTEN:40002,fork,reuseaddr TCP:127.0.0.1:$app &"
    for p in $out; do relays="$relays socat TCP-LISTEN:$p,bind=127.0.0.1,fork,reuseaddr TCP:192.168.5.2:$p &"; done
    docker run -d --name "$c" --init \
      -p "127.0.0.1:$mcp:40001" -p "127.0.0.1:$app:40002" \
      -v "$mxhome:/mxhome" -v "$cli:/cli:ro" -v "$HOME/Mendix:$HOME/Mendix" -w "$root" \
      "$image" sh -c "$relays exec sleep infinity" >/dev/null || exit 1
    running && echo "mendix-container: $c up (MCP $mcp, app $app, out: $out)" && exit 0
    echo "mendix-container: $c did not start" >&2; docker logs "$c" >&2; exit 1 ;;
  down) docker rm -f "$c" >/dev/null 2>&1; echo "mendix-container: $c removed"; exit 0 ;;
  status) running && { echo "mendix-container: $c running"; exit 0; }; echo "mendix-container: $c not running"; exit 3 ;;
  *) echo "usage: $0 up|down|status" >&2; exit 2 ;;
esac
