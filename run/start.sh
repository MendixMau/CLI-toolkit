#!/usr/bin/env bash
# run/start.sh [--keep-data] : builds SafePlate and starts it on http://localhost:8080. Prints READY and leaves it running.
# Default: an empty database with the demo data. --keep-data: the data of the last run stays. See RUN.md.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/run/.work"
LOG="$WORK/log"
APP="$WORK/app"
KEPT="$WORK/data"

fail() {
  echo "start.sh: $*" >&2
  if [ -f "$LOG/app.log" ]; then
    echo "--- last lines of $LOG/app.log" >&2
    tail -n 15 "$LOG/app.log" >&2
  fi
  exit 1
}

KEEP=0
for a in "$@"; do
  case "$a" in
    --keep-data) KEEP=1 ;;
    *) echo "usage: run/start.sh [--keep-data]" >&2; exit 2 ;;
  esac
done

if [ -z "${DEMO_PW:-}" ]; then
  echo "start.sh: DEMO_PW is not set. Set it to the password of the demo users: 12 characters or more, with an upper-case letter, a lower-case letter, a digit and a symbol." >&2
  exit 1
fi

# --- the tools
java_ok() { [ -n "$1" ] && [ -x "$1/bin/java" ] && "$1/bin/java" -version 2>&1 | head -n 1 | grep -q '"25'; }
JDK=""
ON_PATH="$(command -v java 2>/dev/null || true)"
[ -n "$ON_PATH" ] && ON_PATH="$(dirname "$(dirname "$(readlink -f "$ON_PATH")")")"
for d in "${JAVA_HOME:-}" "${JAVA_HOME_25_X64:-}" "$HOME/.local/share/jdk25" "$ON_PATH" /usr/lib/jvm/*25* /opt/*jdk*25*; do
  if java_ok "$d"; then JDK="$d"; break; fi
done
[ -n "$JDK" ] || fail "no JDK 25 found (looked at JAVA_HOME, JAVA_HOME_25_X64, ~/.local/share/jdk25, PATH, /usr/lib/jvm)"
export JAVA_HOME="$JDK" DENO_NO_UPDATE_CHECK=1

MX="${MENDIX_BIN:-}"
[ -n "$MX" ] || MX="$(command -v mendix 2>/dev/null || true)"
for c in "$HOME/.local/bin/mendix" "$HOME/.local/share/mendix-cli/cli/mendix" "$HOME/Mendix/engine/mendix-cli/mendix"; do
  [ -z "$MX" ] && [ -x "$c" ] && MX="$c"
done
[ -n "$MX" ] || fail "the Mendix CLI was not found (PATH, MENDIX_BIN, ~/.local/bin)"

# --- stop the running app, check the ports
"$ROOT/run/stop.sh" >/dev/null
port_busy() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
for port in 8080 8090; do
  for _ in 1 2 3 4 5; do port_busy "$port" || break; sleep 1; done
  port_busy "$port" && fail "port $port is used by another program"
done

mkdir -p "$WORK" "$LOG" || fail "cannot write in $WORK"
chmod 700 "$WORK"
: > "$LOG/app.log"

# --- the data of the last run stands in the unpacked package: put it aside, or drop it
if [ "$KEEP" = 1 ]; then
  if [ -d "$APP/app/data" ]; then
    rm -rf "$KEPT"
    mv "$APP/app/data" "$KEPT" || fail "the data could not be kept"
  fi
  [ -d "$KEPT" ] || echo "No data of an earlier run: starting with the demo data."
else
  rm -rf "$KEPT"
fi

# --- build, on a copy, so nothing is written into app/
echo "Building (one to two minutes) ..."
SRC="$WORK/src"
rm -rf "$SRC" "$APP" "$WORK/SafePlate.zip"
mkdir -p "$SRC" "$APP"
(cd "$ROOT/app" && tar --exclude=./deployment --exclude=./.mendix-cache --exclude=./theme-cache --exclude=./releases --exclude='*.lock' -cf - .) | (cd "$SRC" && tar -xf -) || fail "the app could not be copied"
built=0
for _ in 1 2; do
  rm -f "$WORK/SafePlate.zip"
  if (cd "$SRC" && "$MX" app build "$SRC/SafePlate.mpr" -o "$WORK/SafePlate.zip") > "$LOG/build.log" 2>&1 && [ -s "$WORK/SafePlate.zip" ]; then
    built=1
    break
  fi
  grep -q "failed to start within the expected time" "$LOG/build.log" || break
done
if [ "$built" != 1 ]; then
  tail -n 15 "$LOG/build.log" >&2
  fail "the build failed, see $LOG/build.log"
fi
(cd "$APP" && "$JDK/bin/jar" xf "$WORK/SafePlate.zip") || fail "the package could not be unpacked"
chmod +x "$APP/bin/start"
rm -rf "$SRC" "$WORK/SafePlate.zip"

# --- production settings instead of the development ones of the model
CONF="$APP/etc/configurations/Default.conf"
sed -i -E 's/^([[:space:]]*DTAPMode[[:space:]]*=).*/\1 P/; /^[[:space:]]*(SessionTimeout|ClusterManagerActionInterval|MicroflowConstants)[[:space:]]*=/d' "$CONF"
sed -i -E 's/^([[:space:]]*DTAPMode[[:space:]]*=).*/\1 P/; /adminUser\.password|debugger\.password/d' "$APP/etc/StudioPro.conf"
# a browser closed without signing out gives its seat of the trial licence (6 sessions) back after three minutes
cat >> "$CONF" <<'C'

runtime.params {
  SessionTimeout = 180000
  ClusterManagerActionInterval = 10000
}
C
if [ -d "$KEPT" ]; then
  rm -rf "$APP/app/data"
  mv "$KEPT" "$APP/app/data" || fail "the kept data could not be put back"
fi

# --- start; the runtime's own administrator gets a random password that is written nowhere
ADMIN_SECRET="Mx-$(od -An -N18 -tx1 /dev/urandom | tr -d ' \n')-Q7a"
echo "Starting ..."
(
  cd "$APP" || exit 1
  export RUNTIME_ADMINUSER_PASSWORD="$ADMIN_SECRET" ADMIN_ADMINPASSWORD="$ADMIN_SECRET" TZ=UTC DEMO_PW
  nohup setsid "$APP/bin/start" >> "$LOG/app.log" 2>&1 < /dev/null &
  echo $! > "$WORK/pid"
)
PID="$(cat "$WORK/pid")"
for _ in $(seq 1 240); do
  kill -0 "$PID" 2>/dev/null || { rm -f "$WORK/pid"; fail "the app stopped while it was starting"; }
  if grep -q "Runtime successfully started" "$LOG/app.log" && port_busy 8080; then
    echo READY
    exit 0
  fi
  sleep 1
done
"$ROOT/run/stop.sh" >/dev/null
fail "the app did not answer within 4 minutes"
