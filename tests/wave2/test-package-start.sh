#!/usr/bin/env bash
# Usage: bash tests/wave2/test-package-start.sh [path-to-project-bin/mendix-gate.sh]
#
# mendix-gate.sh `build release`, the part after the build: unzip, start, probe, stop, clean up. Built for the first
# cross-platform run (ham/CI-CROSS-PLATFORM.md, run 51009411675): on Windows the gate said "package start NOT RUN: no
# unzip", and nothing after it had ever run there. This runs it on every OS without a 370 MB package or MxBuild (which
# the CDN does not have for macOS). The package is a stand-in: etc/ is the captured release package of
# fixtures/release-strip/pr-1117-raw, bin/start and bin/start.bat start a small Python server the way the real ones
# start java (`exec` in the shell script, a child of cmd.exe in the .bat), zipped with the modes of a real package
# (bin/start -rwxr-xr-x, bin/start.bat none; `unzip -Z`, 2026-12-22). The CLI is a stand-in that answers with CR LF, as
# mendix.exe does.
#   P1  the package starts, every probe PASSes, the runtime is stopped, no temp dir stays
#   P2  the same with no `unzip` on PATH (Git for Windows ships none): unzipped by Python, bin/start still executable
#   P3  the gate is told to stop (TERM) while the package is starting: runtime and temp dir gone
#   P4  JAVA_HOME as C:\...: its bin is one PATH entry, not two (bin/start.bat runs PATH's java)
#   P6  the built package does not unzip: the gate FAILs (it said NOT RUN and exited 0)
#   P5  another program took the runtime's port and the runtime exited: the gate FAILs, that program survives
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUT="${1:-$HERE/../../project-bin/mendix-gate.sh}"; SUT="$(cd "$(dirname "$SUT")" && pwd)/$(basename "$SUT")"
FX="$HERE/fixtures/release-strip/pr-1117-raw"
. "$HERE/../../bin/lib/portable.sh"; PY="$(resolve_py)" || { echo "NOT RUN: needs Python 3"; exit 1; }
command -v curl >/dev/null || { echo "NOT RUN: needs curl"; exit 1; }
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | tail -20 | sed 's/^/         | /'; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/package-start.XXXXXX")" && pwd)"; trap 'foreign_stop; rm -rf "$WORK"' EXIT
foreign_stop() {  # P5's other program, also when this test is interrupted
  [ ! -s "$WORK/foreign.pid" ] || "$PY" -c 'import os,sys; os.kill(int(sys.argv[1]), 15)' "$(cat "$WORK/foreign.pid")" 2>/dev/null; rm -f "$WORK/foreign.pid"; }
trap 'exit 130' INT; trap 'exit 143' TERM
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) WIN=1; npath() { cygpath -m "$1"; } ;; *) WIN=0; npath() { printf '%s\n' "$1"; } ;; esac

mkdir -p "$WORK/pkg/bin" "$WORK/stub" "$WORK/jdk/bin" "$WORK/p/bin" "$WORK/p/app/mprcontents" "$WORK/tmp"
cp -R "$FX/etc" "$WORK/pkg/"
cat > "$WORK/pkg/server.py" <<'PYEOF'
import http.server, json, os, re, sys, time
conf = open(os.path.join('etc', 'configurations', 'Default.conf')).read()
port = int(re.findall(r'^runtime\.http\.port = (\d+)\r?$', conf, re.M)[-1])
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def say(self, code): self.send_response(code); self.send_header('Content-Length', '0'); self.end_headers()
    def do_GET(self): self.say(404 if self.path.startswith('/debugger') else 200)
    def do_POST(self):
        p = json.loads(self.rfile.read(int(self.headers['Content-Length'])))['params']
        self.say(200 if (p['username'], p['password']) == ('app_admin', os.environ['RUNTIME_ADMINUSER_PASSWORD']) else 401)
class S(http.server.HTTPServer):
    def server_bind(self):  # HTTPServer's own looks up the host name, which takes seconds on macOS
        self.socket.bind(self.server_address); self.server_name, self.server_port = 'localhost', port
if os.environ.get('PS_FOREIGN'):  # P5: another program takes the port, then the runtime exits
    import socket, subprocess
    # TCPServer, not `-m http.server`: see S above; the lookup outlasted the gate's 30 s wait on macOS (run 51144197657)
    n = subprocess.DEVNULL; work = os.environ['PS_WORK']
    f = subprocess.Popen([sys.executable, '-c', 'import http.server as h, socketserver, sys; socketserver.TCPServer(("127.0.0.1", int(sys.argv[1])), h.SimpleHTTPRequestHandler).serve_forever()', str(port)], cwd=work + '/foreign', stdin=n, stdout=n, stderr=n)
    with open(work + '/foreign.pid', 'w') as fh: fh.write('%d' % f.pid)
    for _ in range(60):
        try: socket.create_connection(('127.0.0.1', port), 1).close(); break
        except OSError: time.sleep(0.5)
    with open(work + '/ports', 'a') as fh: fh.write('%d\n' % port)
    os._exit(1)
s = S(('127.0.0.1', port), H)
with open(os.environ['PS_WORK'] + '/ports', 'a') as fh: fh.write('%d\n' % port)
print('starting' if os.environ.get('PS_MUTE') else 'Core: Mendix Runtime successfully started, the application is now available.', flush=True)
s.serve_forever()
PYEOF
pyx="$("$PY" -c 'import sys; print(sys.executable, end="")')"
printf '#!/bin/sh\ncd "$(dirname "$0")/.." || exit\nexec "%s" server.py\n' "$pyx" > "$WORK/pkg/bin/start"
printf '@echo off\r\ncd /d "%%~dp0.."\r\n"%s" server.py\r\nexit /b %%errorlevel%%\r\n' "$pyx" > "$WORK/pkg/bin/start.bat"
"$PY" - "$(npath "$WORK/pkg")" "$(npath "$WORK/fake.zip")" <<'PYEOF'
import os, sys, zipfile
root, out = sys.argv[1:]
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for dp, _, fs in os.walk(root):
        for f in fs:
            full = os.path.join(dp, f); rel = os.path.relpath(full, root).replace(os.sep, '/')
            i = zipfile.ZipInfo(rel, (2026, 12, 22, 0, 0, 0)); unix = rel == 'bin/start'
            i.create_system = 3 if unix else 0; i.external_attr = (0o100755 << 16) if unix else 0
            z.writestr(i, open(full, 'rb').read())
PYEOF
cat > "$WORK/stub/mendix-linux" <<STUB
#!/bin/sh
case "\$*" in *adminUserName*) printf '"app_admin"\r\n'; exit 0 ;; esac
case "\$1" in create-portable-package) while [ \$# -gt 0 ]; do [ "\$1" = -o ] && { cp "$WORK/fake.zip" "\$2"; exit; }; shift; done ;; esac
echo "stand-in: \$1 not known" >&2; exit 2
STUB
printf '#!/bin/sh\necho "openjdk version \\"25.0.1\\"" >&2\n' > "$WORK/jdk/bin/java"; chmod +x "$WORK/stub/mendix-linux" "$WORK/jdk/bin/java"
cp "$SUT" "$(dirname "$SUT")/mendix-bin.sh" "$(dirname "$SUT")/mendix-java.sh" "$WORK/p/bin/"; : > "$WORK/p/app/App.mpr"
export PS_WORK; PS_WORK="$(npath "$WORK")"
G() { ${EX:-} env -u MENDIX_ENGINE -u MENDIX_METAMODEL -u MXTK_PKG_ENV -u MXTK_ADMIN_USER TMPDIR="$WORK/tmp" JAVA_HOME="$WORK/jdk" MXTK_JAVA_MAJOR=25 MXTK_PKG_WAIT=30 \
        MENDIX_BIN="$WORK/stub/mendix-linux" "$@"; }
left() { while read -r q; do curl -s -m 3 -o /dev/null "http://127.0.0.1:${q%$'\r'}/" && echo "port $q still answers"; done < "$WORK/ports"; ls -A "$WORK/tmp"; }

run() {  # run <id> <what>
  : > "$WORK/ports"; out="$(G sh "$WORK/p/bin/mendix-gate.sh" build release 2>&1)"; rc=$?
  [ "$rc" = 0 ] && has "$out" "GATE package start PASS" && has "$out" "PASS dev admin password refused for app_admin (401)" \
    && ok "$1 $2: started, probed, GATE package start PASS" || bad "$1 $2 (rc $rc)" "$out
$(cat "$WORK"/tmp/mendix-gate.*/package-start.log 2>/dev/null)"
  l="$(left)"; [ -s "$WORK/ports" ] && [ -z "$l" ] && ! has "$out" WARN && ok "$1 $2: runtime stopped, temp dir deleted" || bad "$1 $2: left behind" "$l
$out"; rm -rf "$WORK/tmp"/*
}
run P1 "as this machine is"
has "$out" "model-checks: app-rule 9: BLIND no bin/model-checks.scm" && ok "P1 the model checks ran after it; BLIND left the gate at exit 0" || bad "P1 model checks" "$out"
has "$out" "risk-checks: outside roles: BLIND no bin/risk-checks.scm" && ok "P1 the risk checks ran after it too; BLIND left the gate at exit 0" || bad "P1 risk checks" "$out"
if command -v unzip >/dev/null 2>&1; then  # the same PATH, but each folder that holds an unzip is a copy (links) without it
  save=$PATH; np=""; n=0
  while IFS= read -r dir; do
    if [ -x "$dir/unzip" ]; then n=$((n+1)); mkdir -p "$WORK/farm$n"; ln -s "$dir"/* "$WORK/farm$n/" 2>/dev/null; rm -f "$WORK/farm$n/unzip"; dir="$WORK/farm$n"; fi
    np="$np:$dir"
  done <<<"${PATH//:/$'\n'}"
  PATH="${np#:}"; hash -r
  command -v unzip >/dev/null 2>&1 && bad "P2 unzip is still on PATH" || run P2 "no unzip on PATH"
  PATH=$save; hash -r
else run P2 "no unzip on this machine"; fi

: > "$WORK/ports"; ( export PS_MUTE=1; EX=exec; G sh "$WORK/p/bin/mendix-gate.sh" build release ) > "$WORK/p3.out" 2>&1 & gp=$!  # exec: gp is the gate itself
i=0; while [ ! -s "$WORK/ports" ] && [ $i -lt 30 ]; do sleep 1; i=$((i+1)); done
kill -TERM "$gp" 2>/dev/null; wait "$gp" 2>/dev/null; rc=$?
l="$(left)"; [ -s "$WORK/ports" ] && [ -z "$l" ] && ok "P3 interrupted while starting (rc $rc): runtime stopped, temp dir deleted" || bad "P3 interrupted (rc $rc): left behind" "$l
$(cat "$WORK/p3.out")"

mkdir -p "$WORK/foreign"; : > "$WORK/ports"
out="$(export PS_FOREIGN=1; G sh "$WORK/p/bin/mendix-gate.sh" build release 2>&1)"; rc=$?; q="$(tr -d '\r' < "$WORK/ports")"
[ "$rc" != 0 ] && [ -n "$q" ] && curl -s -m 5 -o /dev/null "http://127.0.0.1:$q/" && ok "P5 another program on the port: gate rc $rc, that program survives" \
  || bad "P5 another program on port ${q:-?} (rc $rc): killed, or never started" "$out"
foreign_stop

if command -v unzip >/dev/null 2>&1; then
  mkdir -p "$WORK/nounzip"; printf '#!/bin/sh\nexit 1\n' > "$WORK/nounzip/unzip"; chmod +x "$WORK/nounzip/unzip"; : > "$WORK/ports"
  out="$(G PATH="$WORK/nounzip:$PATH" sh "$WORK/p/bin/mendix-gate.sh" build release 2>&1)"; rc=$?
  [ "$rc" = 1 ] && has "$out" "GATE package start FAIL" && [ ! -s "$WORK/ports" ] && ok "P6 the package does not unzip: gate rc 1" || bad "P6 the package does not unzip (rc $rc)" "$out"
  rm -rf "$WORK/tmp"/*
else echo "  skip - P6 no unzip"; fi

if [ $WIN = 1 ]; then jw="$(cygpath -w "$WORK/jdk")"; want="$(cygpath -u "$jw")/bin"; cd "$WORK"
else  # the same with a stand-in cygpath and a folder that is literally called C:
  mkdir -p "$WORK/c/C:"; cp -R "$WORK/jdk" "$WORK/c/C:/jdk"; jw='C:/jdk'; want="/c/jdk/bin"; cd "$WORK/c"
  printf '#!/bin/sh\necho /c/jdk\n' > "$WORK/stub/cygpath"; chmod +x "$WORK/stub/cygpath"; fi
got="$(env -u MENDIX_JAVA_HOME JAVA_HOME="$jw" PATH="$WORK/stub:$PATH" bash -c '. "$1"; resolve_java 25 && printf "%s\n" "${PATH%%:*}" "$JAVA_HOME"' _ "$(dirname "$SUT")/mendix-java.sh" 2>&1)"
[ "$got" = "$want
$jw" ] && ok "P4 JAVA_HOME=$jw: first PATH entry is $want, JAVA_HOME kept" || bad "P4 first PATH entry, JAVA_HOME" "$got"

echo "PASS=$P FAIL=$F"
[ "$F" = 0 ]
