#!/usr/bin/env bash
# Builds and starts SafePlate on http://localhost:8080 and prints READY.
#   run/start.sh              empty database with the demo data
#   run/start.sh --keep-data  the data of the last time
# DEMO_PW holds the password of the demo users. Logs: run/logs/build.log and run/logs/app.log.
set -u
. "$(dirname "$0")/common.sh"
keep=no
case "${1:-}" in '') ;; --keep-data) keep=yes ;; *) fail "unknown option $1. Use run/start.sh or run/start.sh --keep-data" ;; esac

[ -n "${DEMO_PW:-}" ] || fail "the environment variable DEMO_PW is missing. It holds the password of the demo users"
[ ${#DEMO_PW} -ge 12 ] || fail "DEMO_PW needs at least 12 characters"
[[ "$DEMO_PW" =~ [[:upper:]] && "$DEMO_PW" =~ [[:lower:]] && "$DEMO_PW" =~ [[:digit:]] && "$DEMO_PW" =~ [^[:alnum:]] ]] || fail "DEMO_PW needs an upper-case letter, a lower-case letter, a digit and a symbol"
command -v mendix >/dev/null 2>&1 || PATH="$PATH:$HOME/.local/bin"
command -v mendix >/dev/null 2>&1 || fail "Mendix CLI (mendix) is not on the PATH"
. "$root/bin/mendix-java.sh"; mpr="$root/app/SafePlate.mpr"
resolve_java 25 || fail "JDK 25 was not found. Set JAVA_HOME"
[ -x "$JAVA_HOME/bin/jar" ] || fail "JAVA_HOME ($JAVA_HOME) is not a JDK"

mkdir -p "$work" "$logs" || fail "cannot write in run/"
stop_app
port_open && fail "port $PORT is in use by another program"

# 1. build, outside the project, so that no package is left beside the model
tmp="$(mktemp -d)" || fail "no temporary folder"; trap 'rm -rf "$tmp"' EXIT
echo "Building the app (about one minute)..."
mendix app build "$mpr" -o "$tmp/app.zip" > "$logs/build.log" 2>&1 || { tail -15 "$logs/build.log" >&2; fail "the build failed, see run/logs/build.log"; }
mkdir "$tmp/new" && (cd "$tmp/new" && "$JAVA_HOME/bin/jar" xf "$tmp/app.zip") || fail "the package could not be unpacked"
chmod +x "$tmp/new/bin/"*

# 2. the runtime folder: a new one, with the data of the old one when that was asked for
if [ "$keep" = yes ] && [ -d "$runtime/app/data" ]; then
  rm -rf "$tmp/new/app/data"; mv "$runtime/app/data" "$tmp/new/app/data" || fail "the data of the last time could not be read"
fi
rm -rf "$runtime" && mv "$tmp/new" "$runtime" || fail "cannot write $runtime"

# 3. settings of this run: production mode, no developer overrides, a seat of a closed browser is free after 3 minutes
conf="$runtime/etc/configurations/Default.conf"
sed -i -e '/^[[:space:]]*MicroflowConstants[[:space:]]*=/d' -e '/^[[:space:]]*\(DTAPMode\|SessionTimeout\|ClusterManagerActionInterval\)[[:space:]]*=/d' "$conf"
sed -i -e 's/^\([[:space:]]*"\{0,1\}DTAPMode"\{0,1\}[[:space:]]*[=:][[:space:]]*\)"\{0,1\}D"\{0,1\}/\1P/' -e '/^[[:space:]]*\(runtime\.\)\{0,1\}\(adminUser\|debugger\)\.password[[:space:]]*=/d' "$runtime/etc/StudioPro.conf"
cat >> "$conf" <<CONF
runtime.params {
  DTAPMode = P
  SessionTimeout = "180000"
  ClusterManagerActionInterval = "10000"
}
CONF
secret() { printf 'Aa1-%s' "$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')"; }

# 4. start in the background; the passwords go through the environment only
: > "$logs/app.log"
cd "$runtime" || fail "cannot open $runtime"
detach=nohup; command -v setsid >/dev/null 2>&1 && detach=setsid
M2EE_ADMIN_PASS="$(secret)" RUNTIME_ADMINUSER_PASSWORD="$(secret)" CONSTANTS_FOODSAFETY_DEMOMODE=true CONSTANTS_FOODSAFETY_DEMOPASSWORD="$DEMO_PW" \
  $detach bin/start >> "$logs/app.log" 2>&1 < /dev/null &
echo $! > "$pidfile"
cd "$root" || exit 1

answers() { local line; exec 3<>"/dev/tcp/127.0.0.1/$PORT" || return 1; printf 'GET /login.html HTTP/1.0\r\nHost: localhost\r\n\r\n' >&3; IFS= read -r -t 10 line <&3; exec 3>&-; [[ "$line" == *" 200"* ]]; }
for _ in $(seq 1 300); do
  if grep -q "successfully started" "$logs/app.log" && answers 2>/dev/null; then echo "SafePlate runs on http://localhost:$PORT"; echo READY; exit 0; fi
  app_pid >/dev/null || { tail -15 "$logs/app.log" >&2; rm -f "$pidfile"; fail "the app stopped while starting, see run/logs/app.log"; }
  sleep 1
done
stop_app; fail "no answer within 5 minutes, see run/logs/app.log"
