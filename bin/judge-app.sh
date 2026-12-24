#!/bin/sh
# bin/judge-app.sh — the build judge's OWN runtime of the release package (skills/build-judge.md, "Before you start").
#
#   judge-app.sh start <app.zip> <run-dir> [--env <file>]   unzip FRESH into <run-dir> (new built-in database), free
#                                                          ports, random admin and MxAdmin passwords, start, wait
#   judge-app.sh stop <run-dir>                            stop a runtime this script started
#   judge-app.sh status <run-dir>                          print its state file
#   judge-app.sh conf <Default.conf> <http> <admin> <pw>   (internal, tested) write the port/password block once
#
# start again on the same <run-dir> = a second fresh start (empty database), for journeys that need an unseeded app.
# <app.zip>: the package `bin/mendix-gate.sh build release --keep` (or `build <App>:release --keep`) printed for the
#   commit being judged; that build already made it production-clean (mendix-gate.sh "RELEASE STRIP": DTAPMode P, no dev
#   constant overrides, no model admin or debugger password), so the MxAdmin password below is the only one.
# --env: a file of CONSTANTS_<MODULE>_<NAME>=value lines (the project's documented demo or test settings); sourced,
#   never printed. Java: bin/mendix-java.sh resolve_java (the project's major, ./app/ and apps/*/ layouts).
# Refuses a <run-dir> that holds anything it did not start (no .judge-app file): a judge never reuses or writes to a
# shared or preview runtime (calibration 2026-12-11: a judged preview had been rebuilt with demo users and a
# seed-on-start constant, so the verdict was about another app).
# Process control: bin/start runs in its own process group (Python start_new_session); stop signals only that group,
# and only after checking the recorded PID still belongs to this run-dir (/proc/<pid>/cwd, else `ps -o pgid=`).
# Neither check possible (no /proc and no `ps -o`, e.g. Git Bash): it refuses to signal and says so. Tested on Linux;
# macOS and Git Bash are NOT field-run.
# State file <run-dir>/.judge-app: BASE, HTTP_PORT, ADMIN_PORT, PID (= process group), ZIP, ZIP_SHA256, STARTED.
# MxAdmin password: <run-dir>/.mxadmin-pw (0600). Log: <run-dir>/judge-app.log.
# Exit: 0 started / stopped · 1 the runtime did not start (log tail printed) · 2 usage or refused.
# Producer of <app.zip>: mendix-gate.sh build release --keep (mandatory Stage 7 step; the judge re-runs it).
set -u
die() { echo "judge-app: $*" >&2; exit 2; }
WAIT="${JUDGE_APP_WAIT:-300}"
root=$(cd "$(dirname "$0")/.." && pwd)

find_py() {
  for _c in "${PYTHON:-}" python3 python; do  # portability-ok: interpreter probe
    [ -n "$_c" ] && command -v "$_c" >/dev/null 2>&1 && "$_c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { echo "$_c"; return 0; }
  done; return 1
}

# conf <file> <http> <admin> <pw>: replace any earlier judge block, then append one (inline: an include is ignored).
conf() {
  f=$1; [ -f "$f" ] || die "no $f"
  tmp="$f.judge-tmp"
  awk '/^# >>> judge-app/{skip=1} !skip{print} /^# <<< judge-app/{skip=0}' "$f" > "$tmp" && mv "$tmp" "$f"
  printf '# >>> judge-app\nruntime.http.port = %s\nadmin.port = %s\nadmin.adminPassword = "%s"\nruntime.params.ApplicationRootUrl = "http://localhost:%s/"\n# <<< judge-app\n' \
    "$2" "$3" "$4" "$2" >> "$f"
}

state() { sed -n "s/^$2=//p" "$1/.judge-app" 2>/dev/null | head -1; }
absdir() { (cd "$1" 2>/dev/null && pwd -P); }

# owned <pid> <abs-run-dir>: 0 when the process group leader <pid> is still this run-dir's runtime.
owned() {
  _p=$1; _d=$2
  case "$_p" in ''|*[!0-9]*) return 1 ;; esac
  kill -0 "$_p" 2>/dev/null || return 1
  if [ -d "/proc/$_p" ]; then
    [ "$(readlink "/proc/$_p/cwd" 2>/dev/null)" = "$_d" ]; return
  fi
  _g=$(ps -o pgid= -p "$_p" 2>/dev/null | tr -d ' ')
  [ -n "$_g" ] || { echo "judge-app: cannot verify pid $_p (no /proc, no 'ps -o pgid'): not signalling it; stop it by hand" >&2; return 2; }
  [ "$_g" = "$_p" ]
}

# stop_group <abs-run-dir>: TERM the recorded process group, KILL after 30 s. Only an owned group is signalled.
stop_group() {
  _d=$1; _p=$(state "$_d" PID)
  owned "$_p" "$_d"; _o=$?
  if [ $_o -eq 2 ]; then return 2; fi
  if [ $_o -ne 0 ]; then echo "judge-app: not running"; return 0; fi
  kill -TERM "-$_p" 2>/dev/null; i=0
  while kill -0 "-$_p" 2>/dev/null && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
  kill -0 "-$_p" 2>/dev/null && kill -KILL "-$_p" 2>/dev/null
  echo "judge-app: stopped process group $_p"
}

stop() {
  d=$(absdir "$1") || die "no run-dir $1"
  [ -f "$d/.judge-app" ] || die "$d was not started by judge-app.sh: not stopping it"
  stop_group "$d"
}

start() {
  zip=$1; rd=$2; envf=$3
  [ -f "$zip" ] || die "no package $zip"
  zip=$(cd "$(dirname "$zip")" && pwd -P)/$(basename "$zip")
  case "$rd" in "") die "bad run-dir" ;; esac
  if [ -e "$rd" ] && [ -n "$(ls -A "$rd" 2>/dev/null)" ]; then
    [ -f "$rd/.judge-app" ] || die "$rd holds files this script did not write: refusing (never reuse a shared or preview runtime; pick a new folder)"
    d=$(absdir "$rd") || die "bad run-dir $rd"
    stop_group "$d" >/dev/null || die "could not stop the runtime in $d"
    rm -rf "$d"
  fi
  mkdir -p "$rd" && d=$(absdir "$rd") || die "cannot make $rd"
  case "$d" in /|"$HOME"|"$root"|"$root"/*) die "run-dir $d is / , HOME or inside the project: use a folder of its own" ;; esac
  py=$(find_py) || die "no Python 3 (free ports, process group)"
  command -v unzip >/dev/null 2>&1 || die "no unzip"
  . "$(dirname "$0")/mendix-bin.sh" 2>/dev/null && resolve_mendix_bin >/dev/null 2>&1
  . "$(dirname "$0")/mendix-java.sh" && resolve_java || die "no JDK for this project (bin/mendix-java.sh above)"
  : > "$d/.judge-app" && unzip -q "$zip" -d "$d" || die "unzip failed"
  ports=$("$py" -c 'import socket
ss=[socket.socket() for _ in range(2)]
[s.bind(("127.0.0.1",0)) for s in ss]
print(" ".join(str(s.getsockname()[1]) for s in ss))') || die "no free port"
  hp=${ports% *}; ap=${ports#* }
  pw="Judge-$("$py" -c 'import secrets; print(secrets.token_urlsafe(18))')"
  mx="Mx-$("$py" -c 'import secrets; print(secrets.token_urlsafe(15))')-1a"
  conf "$d/etc/configurations/Default.conf" "$hp" "$ap" "$pw"
  (umask 077; printf '%s\n' "$mx" > "$d/.mxadmin-pw")
  sha=$("$py" -c 'import hashlib,sys; h=hashlib.sha256(); f=open(sys.argv[1],"rb")
for b in iter(lambda: f.read(1<<20), b""): h.update(b)
print(h.hexdigest())' "$zip")
  log="$d/judge-app.log"; : > "$log"
  # bin/start in its own session = its own process group, so stop can signal exactly this runtime.
  pid=$(
    if [ -n "$envf" ]; then set -a; . "$envf"; set +a; fi
    M2EE_ADMIN_PASS="$pw" RUNTIME_ADMINUSER_PASSWORD="$mx" "$py" -c 'import os, subprocess, sys
d, log = sys.argv[1], sys.argv[2]
p = subprocess.Popen([os.path.join(d, "bin", "start")], cwd=d, stdin=subprocess.DEVNULL,
                     stdout=open(log, "ab"), stderr=subprocess.STDOUT, start_new_session=True)
print(p.pid)' "$d" "$log"
  ) || die "could not start bin/start"
  printf 'BASE=http://localhost:%s\nHTTP_PORT=%s\nADMIN_PORT=%s\nPID=%s\nZIP=%s\nZIP_SHA256=%s\nSTARTED=%s\n' \
    "$hp" "$hp" "$ap" "$pid" "$zip" "$sha" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$d/.judge-app"
  trap 'stop_group "$d" >/dev/null 2>&1; trap - EXIT; exit 130' INT
  trap 'stop_group "$d" >/dev/null 2>&1; trap - EXIT; exit 143' TERM
  i=0; verdict=""
  while [ $i -lt "$WAIT" ]; do
    grep -q "successfully started" "$log" && { verdict=started; break; }
    kill -0 "$pid" 2>/dev/null || { verdict=exited; break; }
    sleep 2; i=$((i+2))
  done
  code=000; [ "$verdict" = started ] && { sleep 2; code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$hp/" 2>/dev/null); }
  trap - INT TERM
  if [ "$verdict" = started ] && [ "$code" = 200 ]; then
    echo "judge-app: started http://localhost:$hp (process group $pid, package sha256 $sha); state $d/.judge-app"; return 0
  fi
  echo "judge-app: did not start (${verdict:-no start line in ${WAIT}s}, / HTTP $code); log $log" >&2
  grep -E "CRITICAL|ERROR|Could not find value" "$log" | head -5 | cut -c1-240 >&2
  stop_group "$d" >/dev/null 2>&1; return 1
}

cmd=${1:-}; [ $# -gt 0 ] && shift
case "$cmd" in
  start)
    [ $# -ge 2 ] || die "usage: judge-app.sh start <app.zip> <run-dir> [--env <file>]"
    z=$1; r=$2; shift 2; e=""
    while [ $# -gt 0 ]; do case "$1" in --env) e=${2:-}; [ -f "$e" ] || die "no env file $e"; e=$(cd "$(dirname "$e")" && pwd -P)/$(basename "$e"); shift 2 ;; *) die "unknown option $1" ;; esac; done
    start "$z" "$r" "$e"; exit $? ;;
  stop)   [ $# -eq 1 ] || die "usage: judge-app.sh stop <run-dir>"; stop "$1"; exit $? ;;
  status) [ $# -eq 1 ] || die "usage: judge-app.sh status <run-dir>"; [ -f "$1/.judge-app" ] || die "no judge runtime in $1"; cat "$1/.judge-app"
          d=$(absdir "$1"); owned "$(state "$d" PID)" "$d" && echo "RUNNING=yes" || echo "RUNNING=no" ;;
  conf)   [ $# -eq 4 ] || die "usage: judge-app.sh conf <Default.conf> <http> <admin> <pw>"; conf "$@" ;;
  *) die "usage: judge-app.sh start|stop|status|conf ... (see the header)" ;;
esac
