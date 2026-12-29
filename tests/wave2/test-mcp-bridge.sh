#!/usr/bin/env bash
# Usage: bash tests/wave2/test-mcp-bridge.sh [path-to-bin/init-project.sh]
#
# First-run blockers #28, #30 and #34 in a project that init-project.sh writes:
#   #28 settings.json denies force pushes and no plain push; an earlier init's plain-push deny is dropped.
#   #30 .mcp.json's `mendix` entry, run exactly as written with no MENDIX_MCP_* set and no .mendix-port (a fresh cloud
#       clone), answers initialize and tools/list without starting the project's server, starts it on the first
#       tools/call, and closes its server session after every call (one client seat). An earlier init's http entry is
#       replaced, a hand-written one kept.
#   A server that has another project's model open is refused by bin/mcp-call.py and by the bridge: a judge in its own copy
#       with an inherited MENDIX_MCP_URL read the lead's live model.
#   #34 on Linux init downloads the MxBuild `toolchain list` names, says so first; --no-toolchain, MENDIX_TOOLCHAIN and a
#       present MxBuild skip it; a failed download is a warning and init still exits 0.
# The CLI is a stand-in. Its `toolchain list` lines and its initialize / tools/list answers follow the real 0.9.0-beta
# (captured 2026-12-23, tool descriptions shortened); its HTTP server refuses a second session with 409, stricter
# than 0.9.0-beta (which accepts it) and as earlier versions did, so a session left open fails here.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT="${1:-$HERE/../../bin/init-project.sh}"
[ -f "$INIT" ] || { echo "SKIP: subject not found at $INIT"; exit 0; }
PY="$(command -v python3 || command -v python)" || { echo "SKIP: no Python 3"; exit 0; }  # portability-ok: test host probe
WORK="$(mktemp -d "${TMPDIR:-/tmp}/mcp bridge.XXXXXX")"   # a space, as in "My Project" (test-path-spaces.sh)
trap '[ ! -x "$WORK/p/bin/mendix-serve.sh" ] || run_env sh "$WORK/p/bin/mendix-serve.sh" stop >/dev/null 2>&1; rm -rf "$WORK"' EXIT
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
mkdir -p "$WORK/cli" "$WORK/home" "$WORK/jdk/bin"
printf '#!/bin/sh\necho "openjdk version \\"25.0.1\\" 2025-10-21" >&2\n' > "$WORK/jdk/bin/java"; cp "$WORK/jdk/bin/java" "$WORK/jdk/bin/javac"; chmod +x "$WORK/jdk/bin/"*

cat > "$WORK/cli/server.py" <<'STUB'
import http.server, json, os, sys
TOOLS = {"tools": [{"name": n, "inputSchema": {"type": "object", "properties": {"script": {"type": "string"}, "app": {"type": "string"}}}} for n in ("read", "apply")]}
def answer(m, where):
    if m["method"] == "initialize":
        r = {"protocolVersion": "2025-06-18", "capabilities": {"tools": {}}, "serverInfo": {"name": "mendix", "version": "0.9.0-beta"}}
    elif m["method"] == "tools/list": r = TOOLS
    elif FX and jobs.pop(m["params"]["arguments"].get("agent", ""), None):
        r = {"content": [{"type": "text", "text": open(FX + "/check-slow-finished.txt").read().strip()}]}
    elif FX and m["params"]["arguments"]["script"] == "(check-build!)":
        jobs[m["params"]["arguments"].get("agent", "")] = True
        r = {"content": [{"type": "text", "text": open(FX + "/check-slow.txt").read().strip()}]}
    elif m["params"]["arguments"]["script"] == "(apps)" and os.environ.get("STUB_PATH"):  # the line of 0.9.0-beta, captured 2026-12-28
        mpr = os.environ["STUB_PATH"] if os.environ["STUB_PATH"] != "served" else sys.argv[sys.argv.index("--http") - 1]
        r = {"content": [{"type": "text", "text": '(read (dry-run) (revisions 0 0) (value ((app Kit (current) (path "%s") (workspace default) (engine "11.18") (version "11.18.0") (branch main) (unsaved #f)))))' % mpr.replace("\\", "\\\\")}]}
    else: r = {"content": [{"type": "text", "text": "%s ran %s" % (where, m["params"]["arguments"]["script"])}]}
    return json.dumps({"jsonrpc": "2.0", "id": m["id"], "result": r})
if "--http" not in sys.argv:
    for l in sys.stdin:
        m = json.loads(l)
        if "id" in m: print(answer(m, "appless"), flush=True)
    sys.exit()
seat = []
jobs = {}  # per agent, as the real server: a call past its limit goes on, and that agent's next call gets the result
FX = os.environ.get("STUB_FX", "")
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, code, body="", sid=None):
        self.send_response(code); b = body.encode()
        if sid: self.send_header("Mcp-Session-Id", sid)
        self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_DELETE(self): seat.clear(); self.out(200)
    def do_POST(self):
        m = json.loads(self.rfile.read(int(self.headers["Content-Length"])) or b"{}")
        if self.headers.get("Authorization") != "Bearer " + os.environ["MENDIX_MCP_TOKEN"]: return self.out(401, "no")
        if m.get("method") == "initialize":
            if seat: return self.out(409, "already has an agent connected")
            seat.append(1); return self.out(200, answer(m, "app"), "s1")
        if "id" not in m: return self.out(202)
        note = json.dumps({"jsonrpc": "2.0", "method": "notifications/progress", "params": {"progress": 1}})
        self.out(200, "data: %s\n\ndata: %s\n\n" % (note, answer(m, "app")))
s = http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[sys.argv.index("--port") + 1])), H)
print("Mendix MCP server is listening", flush=True); s.serve_forever()
STUB
cat > "$WORK/cli/mendix" <<STUB
#!/bin/sh
out=\$(printf '%s\n' "\$@" | awk 'p{print;exit} /^--output-dir\$/{p=1}'); name=\$(printf '%s\n' "\$@" | awk 'p{print;exit} /^--app-name\$/{p=1}')
case "\$1 \${2:-}" in
  "--help "*) printf '  app create           Create a new Mendix project\n  script run           Run a Scheme script against an app as one run\n  update               Update Mendix CLI to the latest release on its channel\n' ;;
  "--version "*) echo "Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf)" ;;
  "app create") mkdir -p "\$out"; "$PY" -c 'import sqlite3,sys; c=sqlite3.connect(sys.argv[1]); c.execute("create table _MetaData(_ProductVersion text)"); c.execute("insert into _MetaData values(\"11.18.0\")"); c.commit()' "\$out/\$name.mpr" ;;
  "script run") case " \$* " in *" - "*) cat >/dev/null ;; esac; echo "()" ;;
  "legacy "*) echo 25 ;;
  "toolchain list")
    echo "warning 11.17  none             Studio Pro doesn't run on this system; run mendix toolchain find, mendix toolchain download 11.17.1 or mendix toolchain set <path>."
    if [ -e "$WORK/have-tc" ]; then echo "ok      11.18  Mendix 11.18.0   at $WORK/toolchain/11.18.0, from $WORK/toolchains.txt"
    else echo "warning 11.18  none             Studio Pro doesn't run on this system; run mendix toolchain find, mendix toolchain download 11.18.0 or mendix toolchain set <path>."; fi ;;
  "toolchain download") echo "\$3" >> "$WORK/downloads"; exit \${STUB_DL_RC:-0} ;;
  "mcp serve") echo "\$*" >> "$WORK/serves"; [ -z "\${STUB_DIE:-}" ] || { echo "error: stub died"; exit 1; }; [ -z "\${STUB_SLOW:-}" ] || sleep "\$STUB_SLOW"; exec "$PY" "$WORK/cli/server.py" "\$@" ;;
  *) echo "error: unknown command \$1" >&2; exit 2 ;;
esac
STUB
chmod +x "$WORK/cli/mendix"
run_env() { env -u MENDIX_MCP_URL -u MENDIX_MCP_PORT -u MENDIX_MCP_TOKEN -u MENDIX_ENGINE -u MENDIX_METAMODEL -u MENDIX_TOOLCHAIN -u MENDIX_STUDIO_PRO_ROOT \
  -u MENDIX_PROJECT HOME="$WORK/home" MENDIX_JAVA_HOME="$WORK/jdk" MENDIX_BIN="$WORK/cli/mendix" "$@"; }
init() { run_env "$@" </dev/null 2>&1; }
fresh() { rm -rf "$WORK/$1" "$WORK/downloads"; mkdir -p "$WORK/$1"; }

echo "#34 MxBuild"
if [ "$(uname -s)" = Linux ]; then
  fresh p; out="$(init bash "$INIT" "$WORK/p" --blank Kit)"; rc=$?
  [ "$rc" = 0 ] && [ "$(cat "$WORK/downloads" 2>/dev/null)" = 11.18.0 ] && ok "no MxBuild: init downloads the app's 11.18.0, once" || bad "download" "rc=$rc $(cat "$WORK/downloads" 2>/dev/null) $out"
  case "$out" in *"downloading MxBuild 11.18.0"*"820 MB"*"--no-toolchain"*"is ready"*) ok "the size and the opt-out are said first" ;; *) bad "announcement" "$out" ;; esac
  rm -f "$WORK/downloads"; out="$(init bash "$INIT" "$WORK/p" --no-toolchain)"
  [ ! -e "$WORK/downloads" ] && case "$out" in *"toolchain download 11.18.0"*) true ;; *) false ;; esac && ok "--no-toolchain: nothing downloaded, the command is named" || bad "--no-toolchain" "$out"
  init MENDIX_TOOLCHAIN=/x bash "$INIT" "$WORK/p" >/dev/null; [ ! -e "$WORK/downloads" ] && ok "MENDIX_TOOLCHAIN set: skipped" || bad "MENDIX_TOOLCHAIN"
  touch "$WORK/have-tc"; init bash "$INIT" "$WORK/p" >/dev/null; [ ! -e "$WORK/downloads" ] && ok "MxBuild present: skipped" || bad "present"
  rm "$WORK/have-tc"; out="$(init STUB_DL_RC=13 bash "$INIT" "$WORK/p")"; rc=$?
  [ "$rc" = 0 ] && case "$out" in *"WARNING: the MxBuild download failed (exit 13"*"init: done."*) true ;; *) false ;; esac && ok "failed download: a warning, init finishes with 0" || bad "failed download" "rc=$rc $out"
else
  fresh p; init bash "$INIT" "$WORK/p" --blank Kit >/dev/null; [ ! -e "$WORK/downloads" ] && ok "not Linux: no download" || bad "not Linux"
fi

echo "#28 pushes"
denies() { "$PY" -c 'import json,sys; print("\n".join(d for d in json.load(open(sys.argv[1]))["permissions"]["deny"] if "push" in d))' "$1/.claude/settings.json" | tr -d '\r'; }
want='Bash(git push*--force*)
Bash(git push* -f*)'
[ "$(denies "$WORK/p")" = "$want" ] && ok "only force pushes are denied" || bad "denies" "$(denies "$WORK/p")"
fresh q; mkdir "$WORK/q/.claude"; echo '{"permissions":{"deny":["Bash(git push:*)"]}}' > "$WORK/q/.claude/settings.json"
echo '{"mcpServers":{"mendix":{"type":"http","url":"${MENDIX_MCP_URL}","headers":{"Authorization":"Bearer ${MENDIX_MCP_TOKEN}"}}}}' > "$WORK/q/.mcp.json"
cp "$WORK/q/.mcp.json" "$WORK/old-mcp"; mkdir -p "$WORK/q/bin"; : > "$WORK/q/CLAUDE.local.md"; : > "$WORK/q/bin/mendix-serve.sh"
sync_note() { init bash "$(dirname "$INIT")/sync-project.sh" "$WORK/q" 2>&1 | grep "old mendix entry"; }
n="$(sync_note)"
case "$n" in *'/init-project.sh" "'*'/q" --no-toolchain') ok "sync names the command that replaces the old http entry" ;; *) bad "sync says nothing about the old entry" "$n" ;; esac
cmp -s "$WORK/old-mcp" "$WORK/q/.mcp.json" && ok "sync leaves .mcp.json as it is" || bad "sync changed .mcp.json"
rm -f "$WORK/q/CLAUDE.local.md" "$WORK/q/bin/mendix-serve.sh"
init bash "$INIT" "$WORK/q" >/dev/null
[ "$(denies "$WORK/q")" = "$want" ] && ok "an earlier init's plain-push deny is dropped" || bad "old deny" "$(denies "$WORK/q")"
grep -q 'Never\*\*: `git push`' "$WORK/p/CLAUDE.local.md" && bad "CLAUDE.local.md still forbids every push" || ok "the agent rule forbids force pushes, not every push"

echo "#30 .mcp.json"
grep -q MENDIX_MCP_URL "$WORK/q/.mcp.json" && bad "an earlier init's http entry stayed" || ok "an earlier init's http entry is replaced"
[ -z "$(sync_note)" ] && ok "sync says nothing about the new entry" || bad "sync still complains after init" "$(sync_note)"
fresh r; echo '{"mcpServers":{"mendix":{"type":"http","url":"http://127.0.0.1:9/mcp"}}}' > "$WORK/r/.mcp.json"
init bash "$INIT" "$WORK/r" >/dev/null; grep -q '127.0.0.1:9' "$WORK/r/.mcp.json" && ok "a hand-written entry is kept" || bad "hand-written entry"
rm -f "$WORK/p/.mendix-port" "$WORK/serves"
cat > "$WORK/client.py" <<'CLIENT'
import json, os, re, subprocess, sys
p, serves = sys.argv[1:]
e = json.load(open(p + "/.mcp.json"))["mcpServers"]["mendix"]
exp = lambda s: re.sub(r"\$\{(\w+):-([^}]*)\}", lambda m: os.environ.get(m[1]) or m[2], s)
c = subprocess.Popen([exp(e["command"])] + [exp(a) for a in e["args"]], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, cwd=p)
def ask(i, method, params={}):
    c.stdin.write((json.dumps({"jsonrpc": "2.0", "id": i, "method": method, "params": params}) + "\n").encode()); c.stdin.flush()
    notes = 0
    while True:
        m = json.loads(c.stdout.readline())
        if m.get("id") == i: return m, notes
        notes += 1
http = lambda: open(serves).read().count("--http") if os.path.exists(serves) else 0
print("discover", ask("probe", "server/discover", {"_meta": {"io.modelcontextprotocol/protocolVersion": "2026-07-28"}})[0].get("error", {}).get("code"))
print("init", ask(0, "initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "t", "version": "1"}})[0]["result"]["serverInfo"]["name"])
c.stdin.write(b'{"jsonrpc":"2.0","method":"notifications/initialized"}\n')
print("tools", ",".join(t["name"] for t in ask(1, "tools/list")[0]["result"]["tools"]), "servers", http())
for i in (2, 3):
    m, n = ask(i, "tools/call", {"name": "read", "arguments": {"script": "(apps)"}})
    print("call", m["result"]["content"][0]["text"], "notes", n, "servers", http())
r = subprocess.run([sys.executable, p + "/bin/mcp-call.py", "read", "(x)"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
print("script", r.returncode, r.stdout.decode().strip())
c.stdin.close(); print("exit", c.wait(20))
CLIENT
out="$(run_env CLAUDE_PROJECT_DIR="$WORK/p" "$PY" "$WORK/client.py" "$WORK/p" "$WORK/serves" 2>&1 | tr -d '\r')"
has() { case "$out" in *"$1"*) ok "$2" ;; *) bad "$2" "$out" ;; esac; }
has "discover -32601" "Claude Code's session-less probe is refused, so it falls back to initialize"
has "init mendix" "no env, no port, no server: the entry answers initialize"
has "tools read,apply servers 0" "read and apply are listed before any project server runs (no .mpr lock)"
has "call app ran (apps) notes 1 servers 1" "the first call starts the server and runs there; progress is passed on"
[ "$(printf '%s\n' "$out" | grep -c 'servers 1')" = 2 ] && ok "the second call reuses that server" || bad "reuse" "$out"
has "script 0 app ran (x)" "bin/mcp-call.py works beside the open bridge (no 409)"
has "exit 0" "the bridge ends when the client closes stdin"
[ -s "$WORK/p/.mendix-port" ] && ok "a fresh clone gets its .mendix-port" || bad ".mendix-port"
port="$(cat "$WORK/p/.mendix-port")"; echo 1 > "$WORK/p/.mendix-port"
out="$(printf '%s\n' '{"jsonrpc":"2.0","id":8,"method":"tools/call","params":{"name":"read","arguments":{"script":"(y)"}}}' | run_env sh "$WORK/p/bin/mendix-serve.sh" mcp 2>/dev/null)"
case "$out" in *"app ran (y)"*) [ "$(grep -c -- --http "$WORK/serves")" = 1 ] && ok "a server that has this app on another port is used, none is started" || bad "second server" "$(cat "$WORK/serves")" ;; *) bad "server on another port" "$out" ;; esac
echo "$port" > "$WORK/p/.mendix-port"
serve() { run_env sh "$WORK/p/bin/mendix-serve.sh" "$@" 2>&1; }
serve stop >/dev/null
# Right after the fork `ps` can still name the forking shell, not the CLI: this ps says so for the first two looks.
mkdir -p "$WORK/shim"; printf '#!/bin/sh\ncase " $* " in *" -p "*) if [ -s "%s" ]; then sed -i.bak 1d "%s"; echo "sh bin/mendix-serve.sh start"; exit 0; fi ;; esac\nexec "%s" "$@"\n' "$WORK/looks" "$WORK/looks" "$(command -v ps)" > "$WORK/shim/ps"; chmod +x "$WORK/shim/ps"
printf '1\n2\n' > "$WORK/looks"; out="$(PATH="$WORK/shim:$PATH" STUB_SLOW=1 serve start)"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"listening on"*) true ;; *) false ;; esac && ok "start waits while ps still shows the forking shell" || bad "start right after the fork" "rc=$rc $out"
rm -f "$WORK/looks"; serve stop >/dev/null
STUB_SLOW=3 serve start >/dev/null & sleep 1; out="$(serve start)"; code="$(curl -s -m 3 -o /dev/null -w '%{http_code}' -X POST "http://127.0.0.1:$port/mcp" -d '{}')"; wait
case "$out:$code" in *"already running"*:401) ok "a second start returns when the server answers, not before" ;; *) bad "second start" "$out / HTTP $code" ;; esac
serve stop >/dev/null; t=$(date +%s); out="$(STUB_DIE=1 serve start)"; rc=$?; t=$(( $(date +%s) - t ))
[ "$rc" = 1 ] && [ "$t" -lt 15 ] && ok "a server that dies is reported at once, not after the full wait" || bad "dead server" "rc=$rc after ${t}s $out"
mv "$WORK/p/app/Kit.mpr" "$WORK/Kit.away"
out="$(printf '%s\n' '{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"read","arguments":{"script":"(x)"}}}' '{"jsonrpc":"2.0","id":9,"method":"tools/list"}' | run_env sh "$WORK/p/bin/mendix-serve.sh" mcp 2>/dev/null)"
case "$out" in *'"isError": true'*"no .mpr in"*'"id": 9'*'"tools"'*) ok "no app: the call answers with the reason, the bridge stays up" ;; *) bad "no app" "$out" ;; esac
mv "$WORK/Kit.away" "$WORK/p/Kit.mpr"
out="$(printf '%s\n' '{"jsonrpc":"2.0","id":7,"method":"tools/call","params":{"name":"read","arguments":{"script":"(z)"}}}' | run_env sh "$WORK/p/bin/mendix-serve.sh" mcp 2>/dev/null)"
case "$out" in *"app ran (z)"*) ok "an .mpr in the project root is served too" ;; *) bad "root .mpr" "$out" ;; esac

echo "#41 a raw apply before build-ready"
call() { printf '{"jsonrpc":"2.0","id":%s,"method":"tools/call","params":{"name":"%s","arguments":{"script":"%s"}}}\n' "$1" "$2" "$3"; }
bridge() { run_env MXTK_NO_FETCH=1 sh "$WORK/p/bin/mendix-serve.sh" mcp 2>"$WORK/bridge.err" | tr -d '\r'; }
script() { out="$(run_env MXTK_NO_FETCH=1 "$PY" "$WORK/p/bin/mcp-call.py" "$@" 2>&1)"; rc=$?; }
ans() { printf '%s\n' "$out" | grep "\"id\": $1,"; }
is() { case "$(ans "$1")" in *"$2"*) ok "$3" ;; *) bad "$3" "$(ans "$1" | cut -c1-600)" ;; esac; }
serve stop >/dev/null; n0="$(grep -c -- --http "$WORK/serves")"
out="$(call 1 apply "(create-module! 'X)" | bridge)"
is 1 '"isError": true' "refused as a tool error"; is 1 "row: REFUSED: no applied row found" "in the words of row.sh"; is 1 "build-ready" "naming the way out"
[ "$(grep -c -- --http "$WORK/serves")" = "$n0" ] && ok "no server was started for it" || bad "a server was started"
out="$( { call 2 read "(create-module! 'X)"; call 3 apply "(start-app!)"; call 4 apply "(note \\\"(create-module! 'X)\\\") (save!)"; call 5 apply "(define f add-entity!) (f 'X)"
  call 8 apply "(merge! 'h-x)"; call 9 apply "(branch! 'h-x)"; call 10 apply "(remove-app-data! 'seed)"; call 11 apply "(export-package! 'out)"; } | bridge)"
is 2 "app ran (create-module!" "a dry run goes"; is 3 "app ran (start-app!)" "starting the app goes"; is 4 "app ran (note" "saving goes, a name inside a string is no change"; is 5 "row: REFUSED" "a change under another name is refused"
is 8 "app ran (merge! 'h-x)" "merging goes, under its name before CLI 0.0.11 too"; is 9 "app ran (branch!" "so does branching"
is 10 "app ran (remove-app-data!" "removing a data snapshot goes"; is 11 "app ran (export-package!" "exporting a package goes"
serve start >/dev/null
script apply "(create-module! 'X)"; [ "$rc" = 2 ] && case "$out" in "row: REFUSED"*"Nothing was applied."*) true ;; *) false ;; esac && ok "bin/mcp-call.py apply: refused, exit 2" || bad "script apply (rc $rc)" "$out"
mv "$WORK/p/bin/row.sh" "$WORK/row.away"; script apply "(create-module! 'X)"
[ "$rc" = 0 ] && case "$out" in *"warning: plan not checked"*"app ran"*) true ;; *) false ;; esac && ok "no bin/row.sh: a warning, it goes" || bad "no row.sh (rc $rc)" "$out"
printf '#!/bin/sh\necho "usage: row.sh lint|dry|apply|body <row>" >&2; exit 2\n' > "$WORK/p/bin/row.sh"; script apply "(create-module! 'X)"
[ "$rc" = 0 ] && ok "a row.sh without the plan check: it goes" || bad "older row.sh (rc $rc)" "$out"
mv "$WORK/row.away" "$WORK/p/bin/row.sh"
: > "$WORK/live"; { call 6 apply "(create-module! 'X)"; i=0; until grep -q '"id": 6' "$WORK/live" || [ $i -ge 120 ]; do sleep 1; i=$((i+1)); done; bash "$(dirname "$INIT")/gate-check.sh" "$WORK/p" --waive 4 --reason trial >/dev/null 2>&1; call 7 apply "(create-module! 'X)"; } | run_env MXTK_NO_FETCH=1 sh "$WORK/p/bin/mendix-serve.sh" mcp > "$WORK/live" 2>/dev/null; out="$(tr -d '\r' < "$WORK/live")"  # no pipe after it: tr would hold the answer back
is 6 "row: REFUSED" "refused before the waiver"; is 7 "app ran (create-module! 'X)" "and allowed after it, in the same session"
serve stop >/dev/null

echo "the right model: a copy of the project that inherits the first one's server"
j="$WORK/judge copy"; rm -rf "$j"; cp -R "$WORK/p" "$j"; rm -rf "$j/.mendix-serve"; port="$(cat "$WORK/p/.mendix-port")"; tok="$(cat "$WORK/home/.mendix-mcp/p.token")"
STUB_PATH=served serve start >/dev/null
inh() { out="$(run_env MXTK_NO_FETCH=1 env MENDIX_MCP_URL="http://127.0.0.1:$port/mcp" MENDIX_MCP_TOKEN="$tok" "$@" 2>&1)"; rc=$?; }
inh "$PY" "$j/bin/mcp-call.py" read "(entity-view 'M.E)"
[ "$rc" = 2 ] && case "$out" in *"app ran"*) false ;; *"mcp-call: REFUSED"*"/p/"*"judge copy"*"unset MENDIX_MCP_URL"*) true ;; *) false ;; esac && ok "an inherited MENDIX_MCP_URL: refused, both models and the way out named" || bad "inherited URL (rc $rc)" "$out"
inh "$PY" "$WORK/p/bin/mcp-call.py" read "(entity-view 'M.E)"; [ "$rc" = 0 ] && [ "$out" = "app ran (entity-view 'M.E)" ] && ok "the project itself reads as before" || bad "own project (rc $rc)" "$out"
out="$(run_env MENDIX_MCP_TOKEN="$tok" "$PY" "$j/bin/mcp-call.py" read "(x)" 2>&1)"; rc=$?; [ "$rc" = 2 ] && case "$out" in *"mcp-call: REFUSED"*) true ;; *) false ;; esac && ok "a copied .mendix-port: refused too" || bad "copied port (rc $rc)" "$out"
inh MENDIX_MCP_ANY_APP=1 "$PY" "$j/bin/mcp-call.py" read "(x)"; [ "$rc" = 0 ] && ok "MENDIX_MCP_ANY_APP=1: on purpose, it goes" || bad "any app (rc $rc)" "$out"
out="$(call 1 read "(x)" | run_env env MENDIX_MCP_URL="http://127.0.0.1:$port/mcp" MENDIX_MCP_TOKEN="$tok" sh "$j/bin/mendix-serve.sh" mcp 2>/dev/null)"
is 1 "mcp-call: REFUSED" "the bridge refuses it too"; is 1 '"isError": true' "as a tool error"
inh MENDIX_PROJECT="$WORK/p/Kit.mpr" "$PY" "$j/bin/mcp-call.py" read "(x)"; [ "$rc" = 0 ] && ok "MENDIX_PROJECT names the model the server has: it goes" || bad "MENDIX_PROJECT (rc $rc)" "$out"
mv "$j/Kit.mpr" "$j/Kit.away"; inh "$PY" "$j/bin/mcp-call.py" read "(x)"; [ "$rc" = 0 ] && ok "no model in the copy: nothing to compare, it goes" || bad "no model (rc $rc)" "$out"; mv "$j/Kit.away" "$j/Kit.mpr"
serve stop >/dev/null; STUB_PATH="/elsewhere/Kit.mpr" serve start >/dev/null
inh "$PY" "$j/bin/mcp-call.py" read "(x)"; [ "$rc" = 0 ] && case "$out" in *"warning: "*"/elsewhere/Kit.mpr"*"app ran (x)"*) true ;; *) false ;; esac && ok "a path this machine does not have: a warning, it goes" || bad "unknown path (rc $rc)" "$out"
serve stop >/dev/null
# a build check past its time limit: the next call must bring its result, not lose it to the guard's own question
STUB_PATH=served STUB_FX="$HERE/fixtures/warm-testflows" serve start >/dev/null
inh "$PY" "$WORK/p/bin/mcp-call.py" apply "(check-build!)"; case "$out" in *"(in-progress"*) ok "a long job answers in-progress" ;; *) bad "long job (rc $rc)" "$out" ;; esac
inh "$PY" "$WORK/p/bin/mcp-call.py" read "(app-status)"; case "$out" in "(job-finished "*"build-checked (passed #t)"*) ok "the next call returns the job's result" ;; *) bad "job-finished lost (rc $rc)" "$out" ;; esac
out="$( { call 1 apply "(check-build!)"; call 2 read "(app-status)"; } | bridge)"
is 1 "(in-progress" "through the bridge: in-progress"; is 2 "(job-finished " "and the next call returns the job's result there too"
serve stop >/dev/null

echo "test-mcp-bridge: $P passed, $F failed"
[ "$F" -eq 0 ]
