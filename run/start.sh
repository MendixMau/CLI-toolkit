#!/usr/bin/env bash
# run/start.sh [--keep-data]   Builds the app, starts it on http://localhost:8080 and prints READY.
# Without --keep-data the database is emptied and the demo data is loaded. DEMO_PW: the password of the demo users.
set -u
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; work="$root/run/work"; log="$work/logs"; app="$work/app"; data="$work/data"
fail() { echo "run/start.sh: $*" >&2; exit 1; }
[ -n "$root" ] && [ -f "$root/run/start.sh" ] || fail "cannot find the folder of the app"
keep=0
for a in "$@"; do case "$a" in --keep-data) keep=1 ;; *) fail "unknown option $a; use run/start.sh or run/start.sh --keep-data" ;; esac; done
[ -n "${DEMO_PW:-}" ] || fail "DEMO_PW is not set. Set it to the password for the demo users, then start again."
mkdir -p "$work" "$log" "$work/tmp" || fail "cannot write in $work"

# --- tools
export PATH="$HOME/.local/bin:$PATH"
command -v mendix >/dev/null 2>&1 || fail "the Mendix CLI (mendix) is not on the PATH"
is25() { [ -x "$1/bin/java" ] && "$1/bin/java" -version 2>&1 | grep -qE 'version "25[."]'; }
jdk=""
for j in "${JAVA_HOME:-}" "${JAVA_HOME_25_X64:-}" "$HOME"/.local/share/jdk25 "$HOME"/.local/share/jdk-25* /usr/lib/jvm/*25* /opt/*jdk*25* "$(dirname "$(dirname "$(readlink -f "$(command -v java 2>/dev/null || echo /none/none/none)")")")"; do [ -n "$j" ] && is25 "$j" && { jdk="$j"; break; }; done
[ -n "$jdk" ] || fail "JDK 25 was not found (looked at JAVA_HOME, JAVA_HOME_25_X64, ~/.local/share, /usr/lib/jvm and the PATH)"
export JAVA_HOME="$jdk" JAVA_HOME_25_X64="$jdk"; export PATH="$jdk/bin:$PATH"
py="$(command -v python3 || true)"
unpack() { if command -v unzip >/dev/null 2>&1; then unzip -q "$1" -d "$2"; elif [ -n "$py" ]; then "$py" -m zipfile -e "$1" "$2"; else (cd "$2" && "$jdk/bin/jar" xf "$1"); fi; }
answers() { "$jdk/bin/java" -version >/dev/null 2>&1; (exec 3<>/dev/tcp/127.0.0.1/8080) 2>/dev/null; }
ok200() { exec 3<>/dev/tcp/127.0.0.1/8080 || return 1; printf 'GET %s HTTP/1.0\r\nHost: localhost\r\n\r\n' "$1" >&3; IFS= read -r l <&3; exec 3>&-; case "$l" in *" 200"*) return 0 ;; *) return 1 ;; esac; }

# --- build first, so that a failed build leaves a running app alone; an unchanged model is not built again
mpr="$(ls "$root"/app/*.mpr 2>/dev/null | head -1)"; [ -n "$mpr" ] || fail "no .mpr file in app/"
fingerprint() { cd "$root/app" && find . \( -path ./deployment -o -path ./.mendix-cache -o -path ./theme-cache -o -path ./vendorlib -o -path ./.gradle -o -path '*/proxies' -o -name '*.lock' -o -name '*.bak' -o -name '*.log' \) -prune -o -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1; }
sum="$(fingerprint)"
if [ ! -x "$app/bin/start" ] || [ "$(cat "$work/built" 2>/dev/null)" != "$sum" ]; then
  echo "Building the app (one to three minutes)..."
  rm -rf "${work:?}/new" "$work/new.zip"; rm -f "$work/built"
  built=0
  for try in 1 2; do
    rm -rf "$work/new.zip"
    if (cd "$work" && mendix app build "$mpr" -o "$work/new.zip") >"$log/build.log" 2>&1 && [ -s "$work/new.zip" ]; then built=1; break; fi
  done
  [ "$built" = 1 ] || { tail -15 "$log/build.log" >&2; fail "the build failed; see run/work/logs/build.log"; }
  mkdir -p "${work:?}/new" && unpack "$work/new.zip" "${work:?}/new" || fail "the package could not be unpacked"
  # The development settings of the model do not belong in a started package: the constants line hides the package's own
  # constants (the runtime then stops with "Missing microflow constant definitions"), and D is development mode.
  sed -i -e '/^ *MicroflowConstants = "/d' -e 's/^\( *DTAPMode *= *\)"\{0,1\}D"\{0,1\} *$/\1P/' "$work/new/etc/configurations/Default.conf" "$work/new/etc/StudioPro.conf" || fail "could not prepare the package settings"
  chmod +x "$work/new/bin/start"; rm -f "$work/new.zip"
  "$root/run/stop.sh" >/dev/null
  rm -rf "${app:?}" && mv "${work:?}/new" "$app" || fail "could not put the new build in place"
  (fingerprint) >"$work/built"
else
  "$root/run/stop.sh" >/dev/null
fi
answers && fail "port 8080 is in use by another program; stop it and start again"

# --- data: lives outside the build, in run/work/data
if [ "$keep" = 0 ]; then rm -rf "${data:?}" || fail "could not empty $data"; fi
[ -s "$data/complete" ] || { rm -rf "${data:?}"; keep=0; }
mkdir -p "$data/database" "$data/files" "$data/tmp"
rm -rf "$app/app/data" && ln -s "$data" "$app/app/data" || fail "could not link the data folder"

# --- start
rnd() { head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
adm="Aa1!$(rnd)"
( cd "$app" && export TMPDIR="$work/tmp" TZ=UTC M2EE_ADMIN_PASS="$adm" RUNTIME_ADMINUSER_PASSWORD="$adm" RUNTIME_DEBUGGER_PASSWORD=""
  detach=""; command -v setsid >/dev/null 2>&1 && detach=setsid
  # shellcheck disable=SC2086
  exec $detach nohup "$app/bin/start" </dev/null >"$log/app.log" 2>&1 ) &
pid=$!; echo "$pid" >"$work/app.pid"
for _ in $(seq 1 240); do
  kill -0 "$pid" 2>/dev/null || { tail -20 "$log/app.log" >&2; rm -f "$work/app.pid"; fail "the app stopped while starting; see run/work/logs/app.log"; }
  if grep -q "Mendix Runtime successfully started" "$log/app.log" && ok200 / 2>/dev/null; then
    [ "$keep" = 1 ] || grep -q "Demo data loaded" "$log/app.log" || { "$root/run/stop.sh" >/dev/null; fail "the demo data was not loaded; see run/work/logs/app.log"; }
    date -u +%FT%TZ >"$data/complete"; echo "The app runs on http://localhost:8080"; echo READY; exit 0
  fi
  sleep 0.5
done
tail -20 "$log/app.log" >&2; "$root/run/stop.sh" >/dev/null; fail "the app did not answer within two minutes; see run/work/logs/app.log"
