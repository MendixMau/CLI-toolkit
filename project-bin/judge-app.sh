#!/bin/sh
# bin/judge-app.sh — the build judge's OWN runtime of the release package (skills/build-judge.md, "Own runtime").
#
#   judge-app.sh start <app.zip> <run-dir> [--env <file>]   unzip FRESH into <run-dir> (new built-in database), free
#                                                          ports, random admin and MxAdmin passwords, start, wait
#   judge-app.sh stop <run-dir>                            stop a runtime this script started
#   judge-app.sh status <run-dir>                          print its state file
#   judge-app.sh conf <Default.conf> <http> <admin> <pw>   (internal, tested) write the port/password block once
#
# start again on the same <run-dir> = a second fresh start (empty database), for journeys that need an unseeded app.
# <app.zip>: the package `bin/mendix-gate.sh build release --keep` printed for the commit being judged.
# --env: a file of CONSTANTS_<MODULE>_<NAME>=value lines (the project's documented demo or test settings); sourced,
#   never printed. Java: JAVA_HOME, else bin/mendix-java.sh beside this script (the project's major).
# Refuses a <run-dir> that holds anything it did not start (no .judge-app file): a judge never reuses or writes to a
# shared or preview runtime (calibration 2026-12-11: a judged preview had been rebuilt with demo users and a
# seed-on-start constant, so the verdict was about another app).
# State file <run-dir>/.judge-app: BASE, HTTP_PORT, ADMIN_PORT, PID, ZIP, ZIP_SHA256, STARTED. MxAdmin password:
# <run-dir>/.mxadmin-pw (0600). Log: <run-dir>/judge-app.log.
# Exit: 0 started / stopped · 1 the runtime did not start (log tail printed) · 2 usage or refused.
# Producer of <app.zip>: mendix-gate.sh build release --keep (mandatory Stage 7 step; the judge re-runs it).
set -u
die() { echo "judge-app: $*" >&2; exit 2; }
WAIT="${JUDGE_APP_WAIT:-300}"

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

stop() {
  d=$1; [ -f "$d/.judge-app" ] || die "$d was not started by judge-app.sh: not stopping it"
  pid=$(state "$d" PID)
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    kill "$pid" 2>/dev/null; i=0
    while kill -0 "$pid" 2>/dev/null && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
    kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null
    # bin/start forks the JVM: stop any java still running from this directory
    for j in $(ps -eo pid=,args= 2>/dev/null | awk -v d="$d" 'index($0, d) && /java/ {print $1}'); do kill "$j" 2>/dev/null; done
    echo "judge-app: stopped $pid"
  else echo "judge-app: not running"; fi
}

start() {
  zip=$1; d=$2; envf=$3
  [ -f "$zip" ] || die "no package $zip"
  case "$d" in ""|/) die "bad run-dir" ;; esac
  if [ -e "$d" ] && [ -n "$(ls -A "$d" 2>/dev/null)" ]; then
    [ -f "$d/.judge-app" ] || die "$d holds files this script did not write: refusing (never reuse a shared or preview runtime; pick a new folder)"
    stop "$d" >/dev/null 2>&1; rm -rf "$d"
  fi
  py=$(find_py) || die "no Python 3 (free ports)"
  command -v unzip >/dev/null 2>&1 || die "no unzip"
  if [ -z "${JAVA_HOME:-}" ] || [ ! -x "$JAVA_HOME/bin/java" ]; then
    [ -f "$(dirname "$0")/mendix-java.sh" ] && . "$(dirname "$0")/mendix-java.sh"
    [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ] || die "no JAVA_HOME (bin/mendix-java.sh found none)"
  fi
  mkdir -p "$d" && : > "$d/.judge-app" && unzip -q "$zip" -d "$d" || die "unzip failed"
  # the dev-only MicroflowConstants string blanks every constant in a package (mendix-gate.sh strips it on --keep too)
  sed -i.bak '/^  MicroflowConstants = "/d' "$d/etc/configurations/Default.conf" && rm -f "$d/etc/configurations/Default.conf.bak"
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
  (
    cd "$d" || exit 2
    if [ -n "$envf" ]; then set -a; . "$envf"; set +a; fi
    M2EE_ADMIN_PASS="$pw" RUNTIME_ADMINUSER_PASSWORD="$mx" nohup bin/start </dev/null >>"$log" 2>&1 &
    echo $! > "$d/.pid"
  )
  pid=$(cat "$d/.pid"); rm -f "$d/.pid"
  printf 'BASE=http://localhost:%s\nHTTP_PORT=%s\nADMIN_PORT=%s\nPID=%s\nZIP=%s\nZIP_SHA256=%s\nSTARTED=%s\n' \
    "$hp" "$hp" "$ap" "$pid" "$zip" "$sha" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$d/.judge-app"
  i=0; verdict=""
  while [ $i -lt "$WAIT" ]; do
    grep -q "successfully started" "$log" && { verdict=started; break; }
    kill -0 "$pid" 2>/dev/null || { verdict=exited; break; }
    sleep 2; i=$((i+2))
  done
  code=000; [ "$verdict" = started ] && { sleep 2; code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$hp/" 2>/dev/null); }
  if [ "$verdict" = started ] && [ "$code" = 200 ]; then
    echo "judge-app: started http://localhost:$hp (pid $pid, package sha256 $sha); state $d/.judge-app"; return 0
  fi
  echo "judge-app: did not start (${verdict:-no start line in ${WAIT}s}, / HTTP $code); log $log" >&2
  grep -E "CRITICAL|ERROR|Could not find value" "$log" | head -5 | cut -c1-240 >&2
  stop "$d" >/dev/null 2>&1; return 1
}

cmd=${1:-}; [ $# -gt 0 ] && shift
case "$cmd" in
  start)
    [ $# -ge 2 ] || die "usage: judge-app.sh start <app.zip> <run-dir> [--env <file>]"
    z=$1; r=$2; shift 2; e=""
    while [ $# -gt 0 ]; do case "$1" in --env) e=${2:-}; [ -f "$e" ] || die "no env file $e"; shift 2 ;; *) die "unknown option $1" ;; esac; done
    start "$z" "$r" "$e"; exit $? ;;
  stop)   [ $# -eq 1 ] || die "usage: judge-app.sh stop <run-dir>"; stop "$1" ;;
  status) [ $# -eq 1 ] || die "usage: judge-app.sh status <run-dir>"; [ -f "$1/.judge-app" ] || die "no judge runtime in $1"; cat "$1/.judge-app"
          p=$(state "$1" PID); kill -0 "$p" 2>/dev/null && echo "RUNNING=yes" || echo "RUNNING=no" ;;
  conf)   [ $# -eq 4 ] || die "usage: judge-app.sh conf <Default.conf> <http> <admin> <pw>"; conf "$@" ;;
  *) die "usage: judge-app.sh start|stop|status|conf ... (see the header)" ;;
esac
