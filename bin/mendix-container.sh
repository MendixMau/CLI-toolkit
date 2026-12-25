#!/bin/sh
# bin/mendix-container.sh up|down|status — container mode: the Linux Mendix CLI with its MxBuild in Docker.
#
# WHY. download-toolchain has no macOS build of MxBuild 11.16.1 (the CDN serves Linux and Windows only), so on a Mac
# without Studio Pro 11.16.1 the CLI can model but cannot build or start. Container mode runs the Linux CLI and its
# MxBuild in one long-lived container; bin/mendix (the wrapper) sends every `mendix ...` call into it, so
# mendix-serve.sh, mendix-gate.sh and the Makefile work unchanged with MENDIX_BIN=$root/bin/mendix.
#
# Paths: ~/Mendix is mounted at the SAME path, so every path the session uses means the same file inside.
# Ports (bridge network, relays by socat inside the container):
#   in   Mac 127.0.0.1:<MCP port> and :<APP port>  -> container 127.0.0.1 (the CLI's MCP server binds loopback only)
#   out  container 127.0.0.1:<p> for p in MENDIX_CONTAINER_OUT -> the host (MENDIX_HOST_ADDR): Postgres, Keycloak, the Hub
#        stub and its sink, so `localhost:<p>` in app settings means the same as on the host.
#        Linux: default host.docker.internal, made to resolve by `--add-host host.docker.internal:host-gateway` (added on
#        Linux only); the host side must listen on the docker bridge, not only 127.0.0.1 (a `docker run -p 5433:5432`
#        Postgres does). macOS (colima): default 192.168.5.2, the VM's host loopback; host-gateway there is the VM bridge,
#        not the Mac, so it is not used.
# Native CLI: on a LINUX host, with MENDIX_BIN pointing at a real Linux CLI (not bin/mendix-linux) there is nothing to
#   contain: `up` says so and exits 0, `status` exits 0. Needs the CLI and JDK 25 on the host. On macOS the flag is ignored
#   (a Mac cannot run the Linux CLI natively, so a container is still started).
# Env: MENDIX_HOST_ADDR, MENDIX_ENGINE_DIR (default ~/Mendix/engine: holds mendix-cli-linux-<arch> and mx-home-linux), MENDIX_CONTAINER (name, default ham-<project dir>), MENDIX_APP_PORT (default 8080), MENDIX_MCP_PORT or
#      .mendix-port, MENDIX_CONTAINER_OUT (default "5433 8185 8081 8091"), MENDIX_LINUX_CLI, MENDIX_LINUX_HOME.
# Exit: up 0 running · down 0 · status 0 running, 3 not · 2 usage.
root=$(cd "$(dirname "$0")/.." && pwd)
name=$(basename "$root" | LC_ALL=C tr -c 'A-Za-z0-9_.\n-' '-')  # Docker refuses a name with a space ("My App" -> ham-My-App); same rule in mendix-linux
c=${MENDIX_CONTAINER:-ham-$name}
os=$(uname -s)
E=${MENDIX_ENGINE_DIR:-$HOME/Mendix/engine}
case "$(uname -m)" in x86_64|amd64) arch=amd64 ;; aarch64|arm64) arch=arm64 ;; *) echo "mendix-container: unsupported architecture $(uname -m)" >&2; exit 2 ;; esac
cli=${MENDIX_LINUX_CLI:-$E/mendix-cli-linux-$arch}  # a folder holding the `mendix` binary of THIS architecture
if [ "$os" = Darwin ]; then hostaddr=${MENDIX_HOST_ADDR:-192.168.5.2}; hostflag=; else hostaddr=${MENDIX_HOST_ADDR:-host.docker.internal}; hostflag=--add-host=host.docker.internal:host-gateway; fi
native() { [ "$os" = Linux ] || return 1; case "${MENDIX_BIN:-}" in ""|*mendix-linux) return 1 ;; *) [ -x "$MENDIX_BIN" ] ;; esac; }
mxhome=${MENDIX_LINUX_HOME:-$E/mx-home-linux}
image=${MENDIX_IMAGE:-ham-linux:11.16.1}
mcp=${MENDIX_MCP_PORT:-$(cat "$root/.mendix-port" 2>/dev/null)}
app=${MENDIX_APP_PORT:-8080}
out=${MENDIX_CONTAINER_OUT:-5433 8185 8081 8091}
running() { [ "$(docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" = true ]; }

case "${1:-}" in
  up|status) if native; then echo "mendix-container: MENDIX_BIN=$MENDIX_BIN is a native CLI; no container needed"; exit 0; fi ;;
esac
case "${1:-}" in
  up)
    running && { echo "mendix-container: $c already running"; exit 0; }
    [ -n "$mcp" ] || { echo "mendix-container: no MCP port (MENDIX_MCP_PORT or .mendix-port)" >&2; exit 2; }
    [ -x "$cli/mendix" ] || { echo "mendix-container: no Linux CLI at $cli/mendix. Put the mendix-cli-linux-$arch folder under MENDIX_ENGINE_DIR (now $E), or set MENDIX_LINUX_CLI=<folder holding mendix>" >&2; exit 2; }
    docker rm -f "$c" >/dev/null 2>&1
    relays="socat TCP-LISTEN:40001,fork,reuseaddr TCP:127.0.0.1:$mcp & socat TCP-LISTEN:40002,fork,reuseaddr TCP:127.0.0.1:$app &"
    for p in $out; do relays="$relays socat TCP-LISTEN:$p,bind=127.0.0.1,fork,reuseaddr TCP:$hostaddr:$p &"; done
    mkdir -p "$HOME/Mendix" "$mxhome"
    # arguments are built as a list ("$@"), so a HOME or project path with a space survives
    set -- -d --name "$c" --init
    [ -z "$hostflag" ] || set -- "$@" "$hostflag"
    set -- "$@" -p "127.0.0.1:$mcp:40001" -p "127.0.0.1:$app:40002" -v "$mxhome:/mxhome" -v "$cli:/cli:ro" -v "$HOME/Mendix:$HOME/Mendix"
    case "$root/" in "$HOME/Mendix/"*) ;; *) set -- "$@" -v "$root:$root" ;; esac
    docker run "$@" -w "$root" "$image" sh -c "$relays exec sleep infinity" >/dev/null || exit 1
    running && echo "mendix-container: $c up (MCP $mcp, app $app, out: $out)" && exit 0
    echo "mendix-container: $c did not start" >&2; docker logs "$c" >&2; exit 1 ;;
  down) docker rm -f "$c" >/dev/null 2>&1; echo "mendix-container: $c removed"; exit 0 ;;
  status) running && { echo "mendix-container: $c running"; exit 0; }; echo "mendix-container: $c not running"; exit 3 ;;
  *) echo "usage: $0 up|down|status" >&2; exit 2 ;;
esac
