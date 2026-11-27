#!/bin/sh
# bin/mendix-container.sh up|down|status — container mode: the Linux Mendix CLI with its MxBuild in Docker.
#
# WHY. download-toolchain has no macOS build of MxBuild 11.16.1 (the CDN serves Linux and Windows only), so on a Mac
# without Studio Pro 11.16.1 the CLI can model but cannot build or start. Container mode runs the Linux CLI and its
# MxBuild in one long-lived container; bin/mendix-linux (the wrapper) sends every `mendix ...` call into it, so
# mendix-serve.sh, mendix-gate.sh, app-run.sh and the Makefile work unchanged with MENDIX_BIN=$root/bin/mendix-linux.
#
# Order (field-run on Linux x86_64, 2026-11-27): build the image (header of project-bin/ham-linux.Dockerfile), then
#   bin/init-project.sh <root>  ->  bin/mendix-container.sh up  ->  MENDIX_BIN=<root>/bin/mendix-linux for everything
#   else (init-project.sh <root> --blank <App> again for a blank app; it is idempotent).
# Paths: ~/Mendix is mounted at the SAME path, so every path the session uses means the same file inside; the project
#   too when it lives elsewhere; and the host temp dir (${TMPDIR:-/tmp}), because mendix-gate.sh writes the package to
#   a host mktemp dir (without it the zip stayed in the container and `GATE build FAIL (exit 0)`). macOS + colima:
#   colima shares only ~ by default, so set TMPDIR under ~ (e.g. ~/Mendix/.tmp) or add the temp dir as a colima mount.
# Toolchain (~1.6 GB) lives in MENDIX_HOME = $MENDIX_ENGINE_DIR/mx-home-linux on the host, so it survives `down`/`up`
#   and image rebuilds. Fill it once inside (`bin/mendix-linux download-toolchain`), or seed it from a Linux toolchain
#   folder (`cp -al <folder> <mx-home-linux>/toolchain/11.16.1`): `up` then registers it (`set-toolchain`), because a
#   folder without a toolchains.txt entry is refused (MML2005 "No MxBuild toolchain is configured").
# Ports (bridge network, relays by socat inside the container):
#   in   host 127.0.0.1:<MCP port>        -> container 127.0.0.1:<MCP port> (the CLI's MCP server binds loopback only)
#        host 127.0.0.1:MENDIX_APP_PORT   -> container 127.0.0.1:MENDIX_APP_INNER_PORT (the runtime's own port, 8080 unless
#        the app's configuration says otherwise). The host side may differ, so a host whose 8080 is taken uses another.
#   out  container 127.0.0.1:<p> for p in MENDIX_CONTAINER_OUT -> the host (MENDIX_HOST_ADDR): Postgres, Keycloak, the Hub
#        stub and its sink, so `localhost:<p>` in app settings means the same as on the host.
#        Linux: default host.docker.internal, made to resolve by `--add-host host.docker.internal:host-gateway` (added on
#        Linux only); the host side must listen on the docker bridge, not only 127.0.0.1 (a `docker run -p 5433:5432`
#        Postgres does). Field-run 2026-11-27: a host listener on 0.0.0.0:8091 answered 200 through the relay.
#        macOS (colima): default 192.168.5.2, the VM's host loopback; host-gateway there is the VM bridge, not the Mac.
#        macOS with Docker Desktop: set MENDIX_HOST_ADDR=host.docker.internal (unverified).
# User: on Linux the container runs as the calling user (`--user $(id -u):$(id -g)`, override MENDIX_CONTAINER_USER),
#   so files it writes in the project are not root-owned. Docker Desktop and colima map ownership themselves.
# Native CLI: on a LINUX host, with MENDIX_BIN pointing at a real Linux CLI (not bin/mendix-linux) there is nothing to
#   contain: `up` says so and exits 0, `status` exits 0. Needs the CLI and JDK 25 on the host. On macOS the flag is ignored
#   (a Mac cannot run the Linux CLI natively, so a container is still started).
# `up` is safe to re-run: a running container with the same settings is kept; one with other ports, paths or image is
#   replaced. A healthcheck reports `unhealthy` when a relay died.
# Env: MENDIX_HOST_ADDR, MENDIX_ENGINE_DIR (default ~/Mendix/engine: holds mendix-cli-linux-<arch> and mx-home-linux),
#      MENDIX_CONTAINER (name, default ham-<project dir>), MENDIX_APP_PORT (host, default 8080), MENDIX_APP_INNER_PORT
#      (default 8080), MENDIX_MCP_PORT or .mendix-port, MENDIX_CONTAINER_OUT (default "5433 8185 8081 8091"),
#      MENDIX_LINUX_CLI, MENDIX_LINUX_HOME, MENDIX_IMAGE (default ham-linux:11.16.1), MENDIX_CONTAINER_USER.
# Exit: up 0 running · down 0 · status 0 running, 3 not · 2 usage or a missing piece (docker, daemon, image, CLI) · 1 failed.
root=$(cd "$(dirname "$0")/.." && pwd)
name=$(basename "$root")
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
inner=${MENDIX_APP_INNER_PORT:-8080}
out=${MENDIX_CONTAINER_OUT:-5433 8185 8081 8091}
tmp=${TMPDIR:-/tmp}; tmp=${tmp%/}; [ -n "$tmp" ] || tmp=/tmp
user=${MENDIX_CONTAINER_USER:-}
[ -n "$user" ] || [ "$os" != Linux ] || [ "$(id -u)" = 0 ] || user="$(id -u):$(id -g)"
running() { [ "$(docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" = true ]; }
need_docker() {
  command -v docker >/dev/null 2>&1 || { echo "mendix-container: no docker CLI on PATH (install Docker Desktop, colima + docker, or docker-ce)" >&2; exit 2; }
  docker info >/dev/null 2>&1 || { echo "mendix-container: the docker daemon does not answer (\`docker info\` failed): start Docker Desktop / \`colima start\` / dockerd" >&2; exit 2; }
}

case "${1:-}" in
  up|status) if native; then echo "mendix-container: MENDIX_BIN=$MENDIX_BIN is a native CLI; no container needed"; exit 0; fi ;;
esac
case "${1:-}" in
  up)
    need_docker
    [ -n "$mcp" ] || { echo "mendix-container: no MCP port (MENDIX_MCP_PORT or .mendix-port)" >&2; exit 2; }
    [ -x "$cli/mendix" ] || { echo "mendix-container: no Linux CLI at $cli/mendix. Put the mendix-cli-linux-$arch folder under MENDIX_ENGINE_DIR (now $E), or set MENDIX_LINUX_CLI=<folder holding mendix>" >&2; exit 2; }
    rev=$(docker image inspect -f '{{index .Config.Labels "ham.image-rev"}}' "$image" 2>/dev/null) || {
      echo "mendix-container: no image $image. Build it: docker build --platform linux/$arch -t $image -f <toolkit>/project-bin/ham-linux.Dockerfile <toolkit>/project-bin" >&2; exit 2; }
    [ "${rev:-0}" -ge 2 ] 2>/dev/null || { echo "mendix-container: image $image is an older recipe (ham.image-rev ${rev:-none}, need 2); rebuild it (header of project-bin/ham-linux.Dockerfile)" >&2; exit 2; }
    cfg="$image|$cli|$mxhome|$root|$tmp|$user|$mcp>$mcp|$app>$inner|$hostaddr:$out"
    if running; then
      [ "$(docker inspect -f '{{index .Config.Labels "ham.cfg"}}' "$c" 2>/dev/null)" = "$cfg" ] && { echo "mendix-container: $c already running"; exit 0; }
      echo "mendix-container: $c runs with other settings; replacing it"
    fi
    docker rm -f "$c" >/dev/null 2>&1
    relays="socat TCP-LISTEN:40001,fork,reuseaddr TCP:127.0.0.1:$mcp & socat TCP-LISTEN:40002,fork,reuseaddr TCP:127.0.0.1:$inner &"
    for p in $out; do relays="$relays socat TCP-LISTEN:$p,bind=127.0.0.1,fork,reuseaddr TCP:$hostaddr:$p &"; done
    mkdir -p "$HOME/Mendix" "$mxhome" "$tmp"
    # arguments are built as a list ("$@"), so a HOME or project path with a space survives
    set -- -d --name "$c" --init --label "ham.cfg=$cfg"
    [ -z "$hostflag" ] || set -- "$@" "$hostflag"
    [ -z "$user" ] || set -- "$@" --user "$user"
    set -- "$@" --health-cmd "test \$(ps -eo stat=,comm= | grep -v '^Z' | grep -cw socat) -ge 2" --health-interval 30s --health-start-period 5s
    set -- "$@" -p "127.0.0.1:$mcp:40001" -p "127.0.0.1:$app:40002" -v "$mxhome:/mxhome" -v "$cli:/cli:ro" -v "$HOME/Mendix:$HOME/Mendix"
    case "$root/" in "$HOME/Mendix/"*) ;; *) set -- "$@" -v "$root:$root" ;; esac
    case "$tmp/" in "$HOME/Mendix/"*|"$root/"*) ;; *) set -- "$@" -v "$tmp:$tmp" ;; esac
    docker run "$@" -w "$root" "$image" sh -c "$relays exec sleep infinity" >/dev/null || exit 1
    running || { echo "mendix-container: $c did not start" >&2; docker logs "$c" >&2; exit 1; }
    # a toolchain folder seeded into MENDIX_HOME is not used until it is registered (MML2005)
    for t in "$mxhome"/toolchain/11.16.*; do
      [ -x "$t/modeler/mxbuild" ] || continue
      grep -q "=/mxhome/toolchain/${t##*/}\$" "$mxhome/toolchains.txt" 2>/dev/null \
        || docker exec "$c" /cli/mendix set-toolchain "/mxhome/toolchain/${t##*/}"
    done
    echo "mendix-container: $c up (MCP $mcp, app host $app -> $inner, out: $out${user:+, user $user})"; exit 0 ;;
  down) command -v docker >/dev/null 2>&1 && docker rm -f "$c" >/dev/null 2>&1; echo "mendix-container: $c removed"; exit 0 ;;
  status)
    running || { echo "mendix-container: $c not running"; exit 3; }
    echo "mendix-container: $c running ($(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}no healthcheck{{end}}' "$c"))"; exit 0 ;;
  *) echo "usage: $0 up|down|status" >&2; exit 2 ;;
esac
