#!/usr/bin/env bash
# run/start.sh              build (when the app changed) and start SafePlate with an empty database and the demo data
# run/start.sh --keep-data  the same on the existing data
# Prints READY on its own line when http://localhost:8080 answers. Logs: .run/app.log and .run/build.log
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"
fail() { echo "start: $*" >&2; exit 1; }
KEEP=0
case "${1:-}" in "") ;; --keep-data) KEEP=1 ;; *) fail "unknown option $1 (only --keep-data)" ;; esac
[ -n "${DEMO_PW:-}" ] || fail "DEMO_PW is not set. Set it to the password for the demo users, at least 12 characters."
[ "${#DEMO_PW}" -ge 12 ] || fail "DEMO_PW is too short: at least 12 characters."
mkdir -p "$RUN"
export DEMO_PW TZ=UTC
# --- tools
. "$ROOT/bin/mendix-bin.sh"; resolve_mendix_bin || fail "no Mendix CLI found (PATH, ~/.local/bin, MENDIX_BIN)"
. "$ROOT/bin/mendix-java.sh"; resolve_java25 > /dev/null || fail "no JDK 25 found (JAVA_HOME, JAVA_HOME_25_X64, ~/.local/share/jdk25)"
[ -x "${JAVA_HOME:-}/bin/java" ] || fail "no JDK 25 found"
export JAVA_HOME PATH="$JAVA_HOME/bin:$PATH"
# --- stop what runs
stop_app
port_open "$PORT" && fail "port $PORT is in use by another program"
# --- build, only when a file of the app changed since the last build
sum="$(cd "$ROOT/app" && find . \( -name deployment -o -name .mendix-cache -o -name theme-cache -o -name releases -o -name proxies -o -name vendorlib \) -prune -o -type f ! -name '*.lock' ! -name '*.bak' -print0 | LC_ALL=C sort -z | xargs -0 sha1sum | sha1sum | cut -d' ' -f1)"
if [ ! -x "$PKG/bin/start" ] || [ "$(cat "$RUN/built" 2>/dev/null || true)" != "$sum" ]; then
  echo "start: building the app, about two minutes (log: .run/build.log)"
  rm -rf "$PKG" "$RUN/build" "$RUN/built"; mkdir -p "$RUN/build"
  ok=0
  for try in 1 2; do   # the first MxBuild on a cold machine can miss its own start-up time limit
    rm -f "$RUN/build/SafePlate-package.zip"
    if "$MENDIX" app build "$ROOT/app/SafePlate.mpr" -o "$RUN/build/SafePlate-package.zip" > "$BUILD_LOG" 2>&1; then ok=1; break; fi
  done
  [ $ok = 1 ] || { tail -20 "$BUILD_LOG" >&2; fail "the build failed, see .run/build.log"; }
  mkdir -p "$PKG"; (cd "$PKG" && "$JAVA_HOME/bin/jar" xf "$RUN/build/SafePlate-package.zip") || fail "the package could not be unpacked"
  rm -rf "$RUN/build"; chmod +x "$PKG/bin/start"
  # The built files in app/ change nothing in git, but they may touch the sum: take it again.
  (cd "$ROOT/app" && find . \( -name deployment -o -name .mendix-cache -o -name theme-cache -o -name releases -o -name proxies -o -name vendorlib \) -prune -o -type f ! -name '*.lock' ! -name '*.bak' -print0 | LC_ALL=C sort -z | xargs -0 sha1sum | sha1sum | cut -d' ' -f1) > "$RUN/built"
fi
# The development setting MicroflowConstants would replace the constants of the package, and pages would not open.
conf="$PKG/etc/configurations/Default.conf"; grep -v '^ *MicroflowConstants *= *"' "$conf" > "$conf.new"; mv "$conf.new" "$conf"
# --- data
[ $KEEP = 1 ] && [ ! -f "$RUN/data-complete" ] && KEEP=0
[ $KEEP = 1 ] || { rm -rf "$DATA" "$RUN/data-complete"; }
mkdir -p "$DATA/files" "$DATA/database" "$DATA/tmp"; rm -rf "$PKG/app/data"; ln -s "$DATA" "$PKG/app/data"
# --- start. No password in a file: the technical accounts get a random one for this run only.
rnd() { od -An -N18 -tx1 /dev/urandom | tr -d ' \n'; }
export RUNTIME_ADMINUSER_PASSWORD="Aa1!$(rnd)" ADMIN_ADMINPASSWORD="Aa1!$(rnd)" RUNTIME_DEBUGGER_PASSWORD="Aa1!$(rnd)"
export JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Duser.timezone=UTC"
# A closed browser gives its place back after 2.5 minutes (trial licence: 6 sessions); a tab in the background stays signed in.
export RUNTIME_PARAMS_SESSIONTIMEOUT=150000
mkdir -p "$RUN/tmp"; export TMPDIR="$RUN/tmp"
: > "$LOG"
if command -v setsid > /dev/null 2>&1; then setsid nohup bash "$PKG/bin/start" < /dev/null >> "$LOG" 2>&1 & else nohup bash "$PKG/bin/start" < /dev/null >> "$LOG" 2>&1 & fi
echo $! > "$PID_FILE"; pid=$!
for i in $(seq 1 360); do
  kill -0 "$pid" 2>/dev/null || { tail -25 "$LOG" >&2; rm -f "$PID_FILE"; fail "the app stopped while starting, see .run/app.log"; }
  if grep -qE 'Demo data loaded\.|Existing data found' "$LOG" && grep -q 'successfully started' "$LOG" && page_ok; then
    touch "$RUN/data-complete"; echo "start: SafePlate runs on http://localhost:$PORT"; echo READY; exit 0
  fi
  if grep -qE 'DEMO_PW is not set|after-startup.*(failed|returned false)|Demo data .* failed' "$LOG"; then break; fi
  sleep 0.5
done
tail -25 "$LOG" >&2; stop_app; fail "the app did not start, see .run/app.log"
