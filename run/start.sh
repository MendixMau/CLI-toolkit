#!/usr/bin/env bash
# run/start.sh [--keep-data]   builds and starts the app on http://localhost:8080, prints READY when it answers.
# Without --keep-data: empty database plus the demo data. DEMO_PW is the password of every demo user.
set -u
. "$(cd "$(dirname "$0")" && pwd)/common.sh"

KEEP=no
for arg in "$@"; do
  case "$arg" in
    --keep-data) KEEP=yes ;;
    *) fail "unknown option '$arg'. Use: run/start.sh [--keep-data]" ;;
  esac
done
[ -n "${DEMO_PW:-}" ] || fail "DEMO_PW is not set. Set it to the password for the demo users and run again."

# ---- tools
MENDIX=""
for c in "${MENDIX_BIN:-}" "$(command -v mendix 2>/dev/null)" "$HOME/.local/bin/mendix" "$HOME/.local/share/mendix-cli/cli/mendix" "$HOME/Mendix/engine/mendix-cli/mendix"; do
  [ -n "$c" ] && [ -x "$c" ] && { MENDIX="$c"; break; }
done
[ -n "$MENDIX" ] || fail "Mendix CLI not found (looked at MENDIX_BIN, PATH and ~/.local/bin)."
JDK=""
java_is_25() { [ -x "$1/bin/java" ] && [ -x "$1/bin/jar" ] && "$1/bin/java" -version 2>&1 | grep -qE 'version "25([."]|$)'; }
path_java="$(command -v java 2>/dev/null)"; [ -n "$path_java" ] && path_java="$(dirname "$(dirname "$(readlink -f "$path_java")")")"
for c in "${JAVA_HOME:-}" "${JAVA_HOME_25_X64:-}" "${MENDIX_JAVA_HOME:-}" "$path_java" /usr/lib/jvm/*25* "$HOME"/.local/share/jdk25* /opt/*jdk*25*; do
  [ -n "$c" ] && java_is_25 "$c" && { JDK="$c"; break; }
done
[ -n "$JDK" ] || fail "JDK 25 not found (looked at JAVA_HOME, PATH, /usr/lib/jvm and ~/.local/share/jdk25)."
export JAVA_HOME="$JDK" PATH="$JDK/bin:$PATH" DENO_NO_UPDATE_CHECK=1
[ -f "$ROOT/app/LostFound.mpr" ] || fail "app/LostFound.mpr is missing."

mkdir -p "$WORK/tmp" "$LOGS" || fail "cannot write in $RUN_DIR."
stop_app
if (exec 3<>"/dev/tcp/127.0.0.1/$PORT") 2>/dev/null; then fail "port $PORT is in use by another program. Stop it and run again."; fi

# ---- build, only when the app changed since the last build here
fingerprint() { (cd "$ROOT/app" && find LostFound.mpr mprcontents javasource javascriptsource theme themesource widgets userlib -type f 2>/dev/null | LC_ALL=C sort | tr '\n' '\0' | xargs -0 cksum | cksum); }
PRINT="$(fingerprint)"
if [ ! -s "$WORK/app.zip" ] || [ "$(cat "$WORK/app.print" 2>/dev/null)" != "$PRINT" ]; then
  echo "Building the app (about one to two minutes)..."
  rm -f "$WORK/app.zip" "$WORK/app.print"
  built=no
  for attempt in 1 2; do
    # MxBuild gets a copy: it writes beside the model, and the sources stay as they are
    SRC="$(mktemp -d)" || fail "cannot make a temporary folder."
    mkdir "$SRC/app" "$SRC/out"
    for part in LostFound.mpr mprcontents javasource javascriptsource theme themesource widgets userlib; do
      [ -e "$ROOT/app/$part" ] && cp -r "$ROOT/app/$part" "$SRC/app/"
    done
    if "$MENDIX" app build "$SRC/app/LostFound.mpr" -o "$SRC/out/app.zip" > "$LOGS/build.log" 2>&1 && [ -s "$SRC/out/app.zip" ]; then
      mv "$SRC/out/app.zip" "$WORK/app.zip" && built=yes
    fi
    rm -rf "$SRC"
    [ "$built" = yes ] && break
    echo "The build failed, trying once more..."
  done
  [ "$built" = yes ] || { tail -n 15 "$LOGS/build.log" >&2; fail "the build failed. The full log is $LOGS/build.log."; }
  printf '%s\n' "$PRINT" > "$WORK/app.print"
fi

# ---- unpack; the database lives in run/.work/data
[ "$KEEP" = yes ] || rm -rf "$WORK/data"
mkdir -p "$WORK/data/files" "$WORK/data/database" "$WORK/data/tmp"
rm -rf "$WORK/package" && mkdir "$WORK/package" || fail "cannot unpack the app."
(cd "$WORK/package" && "$JDK/bin/jar" xf "$WORK/app.zip" >/dev/null 2>"$LOGS/unpack.log") || fail "cannot unpack the app, see $LOGS/unpack.log."
rm -rf "$WORK/package/app/data"; ln -s "$WORK/data" "$WORK/package/app/data"

# the development settings of the package go out: constants copy, development mode, the model's own passwords
sed -i -E '/^[[:space:]]*(MicroflowConstants[[:space:]]*=|DTAPMode[[:space:]]*=|SessionTimeout[[:space:]]*=|ClusterManagerActionInterval[[:space:]]*=|adminUser\.password[[:space:]]*=|debugger\.password[[:space:]]*=)/d' \
  "$WORK/package/etc/configurations/Default.conf" "$WORK/package/etc/StudioPro.conf" || fail "cannot write the app settings."

# ---- start
random() { LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom 2>/dev/null | head -c 32; }
LOG="$LOGS/app.log"
[ -f "$LOG" ] && mv -f "$LOG" "$LOGS/app.previous.log"
: > "$LOG"
export DEMO_PW TMPDIR="$WORK/tmp"
export M2EE_ADMIN_PASS="$(random)" RUNTIME_ADMINUSER_PASSWORD="$(random)Aa1!" RUNTIME_DEBUGGER_PASSWORD="$(random)"
export RUNTIME_PARAMS_DTAPMODE=P RUNTIME_PARAMS_SESSIONTIMEOUT=120000 RUNTIME_PARAMS_CLUSTERMANAGERACTIONINTERVAL=30000 RUNTIME_PARAMS_SESSIONKEEPALIVEUPDATESINTERVAL=15000
export JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:-} -Duser.timezone=UTC"
cd "$WORK/package" || fail "cannot open the unpacked app."
nohup bash bin/start etc/Default >> "$LOG" 2>&1 < /dev/null &
PID=$!
echo "$PID" > "$PID_FILE"
cd "$ROOT" || exit 1

answers() {  # true when the sign-in page answers 200
  local line=""
  exec 3<>"/dev/tcp/127.0.0.1/$PORT" 2>/dev/null || return 1
  printf 'GET /login.html HTTP/1.0\r\nHost: localhost\r\n\r\n' >&3
  IFS= read -r -t 5 line <&3; exec 3<&- 3>&-
  case "$line" in *" 200"*) return 0 ;; *) return 1 ;; esac
}
for i in $(seq 1 360); do
  if ! app_pid >/dev/null; then tail -n 15 "$LOG" >&2; rm -f "$PID_FILE"; fail "the app stopped while starting. The full log is $LOG."; fi
  if grep -q "Mendix Runtime successfully started" "$LOG" && (answers) 2>/dev/null; then
    echo "http://localhost:$PORT"
    echo "READY"
    exit 0
  fi
  sleep 0.5
done
stop_app
tail -n 15 "$LOG" >&2
fail "the app did not answer within three minutes. The full log is $LOG."
