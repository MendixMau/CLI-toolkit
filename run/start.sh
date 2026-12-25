#!/usr/bin/env bash
# run/start.sh              builds the app, starts it on an empty database and loads the demo data
# run/start.sh --keep-data  the same on the data of the last run; without data it does what start.sh does
# Needs DEMO_PW, Mendix CLI 0.9.0-beta, MxBuild 11.18 and JDK 25. Prints READY when the app answers.
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
keep=0
case "${1:-}" in "") ;; --keep-data) keep=1 ;; *) fail "unknown option '$1' (only --keep-data)" ;; esac
[ -n "${DEMO_PW:-}" ] || fail "DEMO_PW is not set. It holds the password of the demo users."
[ "${#DEMO_PW}" -ge 12 ] || fail "DEMO_PW is too short: at least 12 characters."
export DEMO_PW
mkdir -p "$WORK" || fail "cannot write to $WORK"
stop_app
in_use 8080 && fail "port 8080 is used by another program"

root="$ROOT"; mpr="$ROOT/app/FernwaterBlogs.mpr"
MENDIX=$(command -v mendix || true); [ -n "$MENDIX" ] || MENDIX="$HOME/.local/bin/mendix"
[ -x "$MENDIX" ] || fail "the Mendix CLI (mendix) is not on the PATH"
export MENDIX DENO_NO_UPDATE_CHECK=1
MXTK_JAVA_MAJOR=25; . "$ROOT/bin/mendix-java.sh"; resolve_java 25 || fail "no JDK 25 found; set JAVA_HOME"
export JAVA_HOME PATH="$JAVA_HOME/bin:$PATH"

# build, unless the package is newer than everything in app/
zip="$WORK/fernwater.zip"
if [ ! -f "$zip" ] || [ -n "$(find "$ROOT/app" \( -name deployment -o -name .mendix-cache -o -name releases \) -prune -o -type f -newer "$zip" -print 2>/dev/null | head -1)" ]; then
  echo "building the app (one to three minutes)"
  rm -rf "$zip" "$WORK/build.zip" "$WORK/build"
  "$MENDIX" app build "$mpr" -o "$WORK/build.zip" > "$WORK/build.log" 2>&1 || { tail -15 "$WORK/build.log" >&2; fail "the build failed; the whole log is in run/work/build.log"; }
  mv "$WORK/build.zip" "$zip"
fi
# unpack a new package beside the old one, so that the data survives
if [ ! -d "$PKG" ] || [ "$zip" -nt "$PKG/.unpacked" ]; then
  rm -rf "$WORK/new"; mkdir -p "$WORK/new"
  (cd "$WORK/new" && "$JAVA_HOME/bin/jar" xf "$zip") || fail "the package could not be unpacked"
  chmod +x "$WORK/new/bin/"* 2>/dev/null
  if [ -d "$PKG/app/data" ]; then rm -rf "$WORK/new/app/data"; mv "$PKG/app/data" "$WORK/new/app/data"; fi
  rm -rf "$PKG"; mv "$WORK/new" "$PKG"; touch "$PKG/.unpacked"
fi
[ $keep = 1 ] && [ -f "$WORK/data-loaded" ] || { rm -rf "$PKG/app/data" "$WORK/data-loaded"; mkdir -p "$PKG/app/data"; }
mkdir -p "$PKG/app/data/files" "$PKG/app/data/database" "$PKG/app/data/model-upload" "$PKG/app/data/tmp" "$PKG/app/tmp"

reasons() { grep -vE '^[[:space:]]+at |^Picked up' "$LOG" | tail -15 | cut -c1-300 >&2; }
# settings of this run; the two passwords of the runtime itself are random and never shown
secret() { head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
( umask 077; cat > "$WORK/fernwater.conf" ) <<C
include file("$PKG/etc/StudioPro.conf")
include file("$PKG/etc/constants/defaults.conf")
include file("$PKG/etc/configurations/Default.conf")
admin { addresses = [ localhost ], port = 8090, adminPassword = "Aa1!$(secret)", monitoringPassword = "Aa1!$(secret)" }
runtime {
  http { port = 8080, addresses = [ "*" ] }
  adminUser.password = "Aa1!$(secret)"
  debugger.password = "Aa1!$(secret)"
  params {
    DTAPMode = P
    ApplicationRootUrl = "$URL/"
    ScheduledEventExecution = ALL
    SessionTimeout = "1200000"
    ClusterManagerActionInterval = "300000"
  }
}
C
[ -f "$LOG" ] && mv -f "$LOG" "$LOG.1"; : > "$LOG"
nohup bash "$ROOT/run/supervise.sh" "$WORK" > /dev/null 2>&1 < /dev/null &
super=$!; { echo "supervisor $super"; } > "$PIDS"
for i in $(seq 1 180); do
  if answers; then
    grep -q "Demo data: ready" "$LOG" || { reasons; stop_app; fail "the demo data was not loaded; see run/work/app.log"; }
    touch "$WORK/data-loaded"; echo READY; exit 0
  fi
  kill -0 "$super" 2>/dev/null || { reasons; rm -f "$PIDS"; fail "the app ended while starting; see run/work/app.log"; }
  sleep 1
done
reasons; stop_app; fail "the app did not answer within three minutes; see run/work/app.log"
