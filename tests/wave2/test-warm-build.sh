#!/usr/bin/env bash
# Usage: bash tests/wave2/test-warm-build.sh [path-to-project-bin]
#
# bin/warm-build.py behind `mendix-gate.sh build`: a kept MxBuild may only make a green build faster. The stand-in
# MxBuild answers as 11.18.0 does (tests need no toolchain); the stand-in CLI builds "cold". The word in App.word is
# the model: good, bad (a problem in both), warm-lies (the server answers nonsense), warm-dies (it exits mid-build),
# warm-busy, warm-hangs.
#   W1 first build and a second one: both on the kept server, one server started, the second sees the CHANGED model
#   W2 a broken model FAILs, by the cold build; repaired it PASSes on the kept server again
#   W3 nonsense, or a server that dies in the build: cold decides, PASS, and the next build starts a new server
#   W4 a release row stops the server and is built cold        W5 MXTK_WARM_BUILD=0: cold, no server
#   W6 another build holds the server: cold                    W7 idle: the server stops itself
#   W8 no memory for a server: cold                            W9 the keeper is told to stop (TERM): no server stays
#   W10 the server says Busy (a killed gate's build still runs), W11 it hangs: it is gone before the cold build starts,
#       cold decides, and the next build gets a new server   W12 a bad idle time: cold at once
#   W13 it writes a package and says Failure: cold decides    W14 the app moves to another Mendix version, or JAVA_HOME
#       changes: the old server goes, a new one starts with the right MxBuild and Java
set -uo pipefail
PB="$(cd "${1:-$(dirname "$0")/../../project-bin}" && pwd)"
case "$(uname -s)" in Linux|Darwin) ;; *) echo "SKIP: a kept MxBuild is Linux and macOS only (the gate builds cold here)"; exit 0 ;; esac
. "$PB/../bin/lib/portable.sh"; PY="$(resolve_py)" || { echo "NOT RUN: needs Python 3"; exit 1; }
P=0; F=0; ok() { P=$((P+1)); echo "  ok   - $1"; }; bad() { F=$((F+1)); echo "  FAIL - $1"; printf '%s\n' "${2:-}" | tail -15 | sed 's/^/         | /'; }
W="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/warm-build.XXXXXX")" && pwd)"; A="$W/p/app"; S="$A/.mendix-serve"
trap '"$PY" "$W/p/bin/warm-build.py" stop "$A/App.mpr"; rm -rf "$W"' EXIT
mkdir -p "$W/p/bin" "$A/mprcontents" "$W/tc/modeler" "$W/jdk/bin" "$W/tmp" "$W/stub"
cp "$PB"/mendix-gate.sh "$PB"/mendix-bin.sh "$PB"/mendix-java.sh "$PB"/warm-build.py "$W/p/bin/"
"$PY" - "$A/App.mpr" <<'PYEOF'
import sqlite3, sys
c = sqlite3.connect(sys.argv[1]); c.execute('create table _MetaData (_ProductVersion TEXT)'); c.execute("insert into _MetaData values ('11.18.0')"); c.commit()
PYEOF
printf '#!/bin/sh\necho "openjdk version \\"25.0.1\\"" >&2\n' > "$W/jdk/bin/java"
cat > "$W/tc/modeler/mxbuild" <<PYEOF
#!$(command -v "$PY")
import http.server, json, os, sys, time
port = int([a for a in sys.argv if a.startswith('--port=')][0][7:]); W = '$W'
open(W + '/servers', 'a').write('%d %d %s %s\n' % (os.getpid(), port, sys.argv[0], [a for a in sys.argv if a.startswith('--java-home=')][0][12:]))
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_POST(self):
        q = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        word = open(os.path.join(os.path.dirname(q['projectFilePath']), 'App.word')).read().strip()
        if word == 'warm-dies': os._exit(1)
        if word == 'warm-hangs': time.sleep(60)
        if word == 'bad': a = {'problems': [{'severity': 'Error', 'name': 'CE0117'}], 'status': 'Failure'}
        elif not q.get('mdaFilePath'): a = {'status': 'Failure', 'message': "The output should be specified for target 'portable-app-package'."}  # captured
        elif word == 'warm-busy': a = {'status': 'Busy'}
        elif word == 'warm-fails': open(q['mdaFilePath'], 'w').write('warm half'); a = {'status': 'Failure', 'message': 'stopped half way'}
        elif word == 'warm-lies': a = 'Success'
        else: open(q['mdaFilePath'], 'w').write('warm ' + word); a = {'problems': [], 'status': 'Success'}
        b = json.dumps(a).encode(); self.send_response(200); self.send_header('Content-Length', str(len(b))); self.end_headers(); self.wfile.write(b)
http.server.HTTPServer(('127.0.0.1', port), H).serve_forever()
PYEOF
cat > "$W/stub/mendix" <<STUB
#!/bin/sh
case "\$*" in
  --help) echo "  app build   Build a package"; echo "  app check   Check"; exit 0 ;;
  "toolchain list"*) echo "warning 11.17  none  not here"; echo "ok      11.18  Mendix 11.18.0   at $W/tc, from $W/toolchains.txt"; echo "ok      11.19  Mendix 11.19.0   at $W/tc2, from $W/toolchains.txt"; exit 0 ;;
esac
for a do o=\$a; done
case "\$*" in *app.zip*) ;; *) exit 0 ;; esac
"$PY" -c 'import socket,sys; socket.create_connection(("127.0.0.1", int(sys.argv[1])), 2)' "\$(tail -1 "$W/servers" | cut -d' ' -f2)" 2>/dev/null && s=up || s=gone
echo "cold, server \$s" >> "$W/colds"; w=\$(cat "$A/App.word")
[ "\$w" = bad ] && { echo 'error CE0117: broken'; exit 9; }
echo "cold \$w" > "\$o"
STUB
chmod +x "$W/jdk/bin/java" "$W/tc/modeler/mxbuild" "$W/stub/mendix"; cp -Rp "$W/tc" "$W/tc2"; cp -Rp "$W/jdk" "$W/jdk2"
green() { grep -q "^GATE build PASS" <<<"$out"; }  # not rc: the release strip refuses these stand-in packages
gate() {  # gate <word> <row> [VAR=x]...: sets out, rc, pkg (what the package holds), colds, servers
  echo "$1" > "$A/App.word"; row=$2; shift 2; : > "$W/colds"
  out="$(env -u MENDIX_ENGINE -u MENDIX_METAMODEL -u MXTK_WARM_BUILD MXTK_WARM_BUILD_MB=0 TMPDIR="$W/tmp" JAVA_HOME="$W/jdk" MXTK_JAVA_MAJOR=25 MENDIX_BIN="$W/stub/mendix" "$@" \
        sh "$W/p/bin/mendix-gate.sh" build "$row" --keep 2>&1)"; rc=$?
  pkg="$(cat "$(sed -n 's/^package: //p' <<<"$out")" 2>/dev/null)"; colds=$(grep -c . "$W/colds"); servers=$(grep -c . "$W/servers" 2>/dev/null); }
up() { "$PY" -c 'import socket,sys; socket.create_connection(("127.0.0.1", int(sys.argv[1])), 2)' "$(tail -1 "$W/servers" | cut -d' ' -f2)" 2>/dev/null; }
gone() { i=0; while up; do [ $i -lt 75 ] || return 1; sleep 0.2; i=$((i+1)); done; }
t() { if eval "$2"; then ok "$1"; else bad "$1 (rc $rc, package '$pkg', $colds cold, $servers servers)" "$out"; fi; }

gate good1 01; t "W1 first build: kept server" 'green && [ "$pkg" = "warm good1" ] && [ $colds = 0 ] && grep -q "GATE build PASS (.*kept MxBuild)" <<<"$out"'
gate good2 02; t "W1 changed model: same server, new model" 'green && [ "$pkg" = "warm good2" ] && [ $colds = 0 ] && [ $servers = 1 ]'
gate bad 03; t "W2 broken model: FAIL, by the cold build" '[ $rc = 1 ] && [ $colds = 1 ] && grep -q "error CE0117: broken" <<<"$out" && grep -q "building cold: .*CE0117" <<<"$out"'
gate good3 04; t "W2 repaired: PASS on the same server" 'green && [ "$pkg" = "warm good3" ] && [ $servers = 1 ]'
gate warm-lies 05; t "W3 nonsense answer: cold decides" 'green && [ "$pkg" = "cold warm-lies" ]'
gate warm-dies 06; t "W3 server dies in the build: cold decides" 'green && [ "$pkg" = "cold warm-dies" ]'
gate good4 07; t "W3 next build: a new server" 'green && [ "$pkg" = "warm good4" ] && [ $servers = 2 ]'
"$PY" -c 'import fcntl,sys,time; f=open(sys.argv[1],"a"); fcntl.flock(f,2); print("held",flush=True); sys.stdin.read()' "$S/mxbuild.busy" < <(sleep 20) > "$W/held" & h=$!
i=0; while [ ! -s "$W/held" ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i+1)); done
gate good5 08; kill "$h" 2>/dev/null; wait "$h" 2>/dev/null
t "W6 server busy with another build: cold" 'green && [ "$pkg" = "cold good5" ] && [ $servers = 2 ]'
gate good6 release; up && still=1 || still=0
t "W4 release row: server stopped, cold build" '[ "$colds" = 1 ] && [ $still = 0 ] && ! grep -q "kept MxBuild" <<<"$out"'
gate good7 09 MXTK_WARM_BUILD=0; t "W5 MXTK_WARM_BUILD=0: cold, no server" 'green && [ "$pkg" = "cold good7" ] && [ $servers = 2 ]'
if [ -r /proc/meminfo ]; then gate good8 10 MXTK_WARM_BUILD_MB=99999999; t "W8 no memory: cold, no server" 'green && [ "$pkg" = "cold good8" ] && [ $servers = 2 ]'; fi
s0=$SECONDS; gate good11 14 MXTK_WARM_BUILD_IDLE=30m; t "W12 idle time is no number: cold at once, no server" 'green && [ "$pkg" = "cold good11" ] && [ $servers = 2 ] && [ $((SECONDS - s0)) -lt 40 ]'
gate good9 11 MXTK_WARM_BUILD_IDLE=2; t "W7 kept server again" '[ "$pkg" = "warm good9" ] && [ $servers = 3 ]'
gone && ok "W7 idle: the server stopped itself" || bad "W7 idle: still up"
gate good10 12; k="$(ps -eo pid,args | grep "warm-build.py _keep $A/" | grep -v grep | awk '{print $1}')"; kill "$k"
gone && [ "$pkg" = "warm good10" ] && ok "W9 keeper stopped by TERM: no server stays" || bad "W9 server still up, or no keeper ('$k')"
for c in "W10 Busy:warm-busy" "W11 hangs:warm-hangs"; do
  gate good11 13; n=$servers; s0=$(date +%s)
  gate "${c#*:}" 14 MXTK_WARM_BUILD_TIMEOUT=2; s1=$(( $(date +%s) - s0 ))
  t "${c%:*}: server gone, then cold decides" 'green && [ "$pkg" = "cold ${c#*:}" ] && [ "$(cat "$W/colds")" = "cold, server gone" ] && [ $servers = $n ] && [ $s1 -lt 30 ]'
  gate good12 15; t "${c%:*}: next build, a new server" 'green && [ "$pkg" = "warm good12" ] && [ $colds = 0 ] && [ $servers = $((n+1)) ]'
done
gate warm-fails 16; t "W13 package written, but Failure: cold decides" 'green && [ "$pkg" = "cold warm-fails" ] && grep -q "building cold: .*stopped half way" <<<"$out"'
gate good13 17; n=$servers; old="$(tail -1 "$W/servers" | cut -d' ' -f1)"
now() { [ "$(tail -1 "$W/servers" | cut -d' ' -f3-)" = "$1" ] && ! kill -0 "$old" 2>/dev/null; }  # what the newest server runs on, and the one before is gone
"$PY" -c "import sqlite3,sys; c=sqlite3.connect(sys.argv[1]); c.execute(\"update _MetaData set _ProductVersion='11.19.0'\"); c.commit()" "$A/App.mpr"
gate good14 18; t "W14 other Mendix version: a new server, on that MxBuild" 'green && [ "$pkg" = "warm good14" ] && [ $servers = $((n+1)) ] && now "$W/tc2/modeler/mxbuild $W/jdk"'
old="$(tail -1 "$W/servers" | cut -d' ' -f1)"
gate good15 19 JAVA_HOME="$W/jdk2"; t "W14 other JAVA_HOME: a new server, on that Java" 'green && [ "$pkg" = "warm good15" ] && [ $servers = $((n+2)) ] && now "$W/tc2/modeler/mxbuild $W/jdk2"'
echo "PASS=$P FAIL=$F"; [ "$F" = 0 ]
