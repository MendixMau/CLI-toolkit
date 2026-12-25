#!/usr/bin/env bash
# Builds and starts SafePlate on http://localhost:8080. See RUN.md.
#   run/start.sh              empty database, demo data loaded
#   run/start.sh --keep-data  same app on the existing data
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
STATE="$ROOT/run/.state"; PKG="$STATE/package"; LOG="$STATE/app.log"; BUILDLOG="$STATE/build.log"
PORT=8080
fail() { echo "start.sh: $*" >&2; exit 1; }

KEEP=0
case "${1:-}" in
  '') ;;
  --keep-data) KEEP=1 ;;
  *) fail "unknown option '$1' (only --keep-data)" ;;
esac
[ -n "${DEMO_PW:-}" ] || fail "DEMO_PW is not set: give the password of the demo users in this environment variable"
[ "${#DEMO_PW}" -ge 12 ] || fail "DEMO_PW needs at least 12 characters"

mkdir -p "$STATE" || fail "cannot write in $STATE"
"$ROOT/run/stop.sh" || fail "the running app could not be stopped"
open_port() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
open_port "$PORT" && fail "port $PORT is in use by another program"

. "$ROOT/bin/mendix-bin.sh"; . "$ROOT/bin/mendix-java.sh"
resolve_mendix_bin || fail "Mendix CLI not found (set MENDIX_BIN)"
cd "$ROOT" || fail "cannot enter $ROOT"
resolve_java 25 >/dev/null 2>&1
[ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ] || fail "JDK 25 not found (set JAVA_HOME)"
export JAVA_HOME

# 1. Build, unless the package of exactly these sources is there already.
sources() { (cd "$ROOT/app" && find . -type d \( -name deployment -o -name .mendix-cache -o -name theme-cache -o -name proxies \) -prune -o -type f ! -name '*.lock' ! -name '*.bak' -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) | sha256sum | cut -d' ' -f1; }
SUM=$(sources)
if [ ! -f "$PKG/bin/start" ] || [ "$(cat "$STATE/sources.sha256" 2>/dev/null)" != "$SUM" ]; then
  echo "start.sh: building the app, this takes about two minutes"
  # MxBuild may clear a project folder below the system's temporary folder, so it works on a copy elsewhere.
  WORK=$(mktemp -d "${XDG_CACHE_HOME:-$HOME}/safeplate-build.XXXXXX") || fail "no folder to build in"
  trap 'rm -rf "$WORK"' EXIT
  mkdir "$WORK/src" "$WORK/package"
  tar -C "$ROOT/app" --exclude=./deployment --exclude=./.mendix-cache --exclude=./theme-cache --exclude='*.lock' -cf - . | tar -C "$WORK/src" -xf - || fail "the sources could not be copied"
  built=0
  for try in 1 2; do   # the first build on a machine can time out while MxBuild unpacks
    rm -f "$WORK/app.zip"
    if (cd "$WORK" && "$MENDIX" app build src/SafePlate.mpr -o app.zip) >"$BUILDLOG" 2>&1 && [ -f "$WORK/app.zip" ]; then built=1; break; fi
  done
  [ "$built" = 1 ] || { tail -20 "$BUILDLOG" >&2; fail "the build failed, see $BUILDLOG"; }
  (cd "$WORK/package" && "$JAVA_HOME/bin/jar" xf ../app.zip) >>"$BUILDLOG" 2>&1 || fail "the package could not be unpacked"
  if [ -d "$PKG/app/data" ]; then rm -rf "$WORK/package/app/data"; mv "$PKG/app/data" "$WORK/package/app/data"; fi
  rm -rf "$PKG"; mv "$WORK/package" "$PKG" || fail "the package could not be put in place"
  printf '%s\n' "$SUM" > "$STATE/sources.sha256"
fi

# 2. Data: empty, unless it is kept.
if [ "$KEEP" = 0 ]; then rm -rf "$PKG/app/data"; fi
mkdir -p "$PKG/app/data/database" "$PKG/app/data/files" "$PKG/app/data/tmp" "$STATE/tmp"

# 3. Start.
ADMIN=8090; while open_port "$ADMIN"; do ADMIN=$((ADMIN + 1)); done
random() { head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
[ -f "$LOG" ] && mv -f "$LOG" "$LOG.previous"
export CONSTANTS_OVERSIGHT_DEMOMODE=true CONSTANTS_OVERSIGHT_DEMOPASSWORD="$DEMO_PW"
export RUNTIME_PARAMS_DTAPMODE=P RUNTIME_DEBUGGER_PASSWORD= RUNTIME_HTTP_PORT=$PORT ADMIN_PORT=$ADMIN
export RUNTIME_ADMINUSER_PASSWORD="Aa1!$(random)" M2EE_ADMIN_PASS="$(random)"
export RUNTIME_PARAMS_SESSIONTIMEOUT=60000 RUNTIME_PARAMS_CLUSTERMANAGERACTIONINTERVAL=10000
export TMPDIR="$STATE/tmp" TZ=UTC
detach=nohup; command -v setsid >/dev/null 2>&1 && detach="setsid nohup"
(cd "$PKG" && exec $detach sh bin/start) >"$LOG" 2>&1 </dev/null &
PID=$!; echo "$PID" > "$STATE/app.pid"; disown "$PID" 2>/dev/null

# 4. Wait until it answers.
answers() {
  exec 3<>"/dev/tcp/127.0.0.1/$PORT" || return 1
  printf 'GET /login.html HTTP/1.0\r\nHost: localhost:%s\r\n\r\n' "$PORT" >&3
  local line; IFS= read -r -t 10 line <&3; exec 3>&-
  case "$line" in *' 200 '*) return 0 ;; esac; return 1
}
for _ in $(seq 1 180); do
  if answers 2>/dev/null; then echo READY; exit 0; fi
  if ! kill -0 "$PID" 2>/dev/null; then break; fi
  sleep 1
done
tail -30 "$LOG" >&2
"$ROOT/run/stop.sh" >/dev/null 2>&1
fail "the app did not start, see $LOG"
