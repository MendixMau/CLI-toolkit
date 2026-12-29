#!/usr/bin/env bash
# Usage: bash tests/wave2/test-wire-agents.sh /path/to/bin/wire-agents.sh
#
# A project opens in any coding tool: a fresh scaffold has every entry file and MCP config, a re-run changes no byte, text
# a person wrote stays, --check fails on a missing or stale block, sync repairs an older project, and the allow-lists match
# a command WITH arguments (the old VS Code regex never did). Both layouts: .mpr at the root and under app/.
set -uo pipefail
WIRE="${1:?usage: test-wire-agents.sh /path/to/bin/wire-agents.sh}"
TK="$(cd "$(dirname "$WIRE")/.." && pwd)"
. "$TK/bin/lib/portable.sh"; require_py
WORK="$(mktemp -d "${TMPDIR:-/tmp}/wire-agents.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home" MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_NODE=/bin/false MENDIX_MCP_PORT=1 MENDIX_BIN=/bin/false
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1; mkdir -p "$HOME"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -12 | sed 's/^/       /'; }
is()  { [ "$2" = "$3" ] && ok "$1" || bad "$1" "want: $3
got:  $2"; }
js()  { "$PY" -c 'import json,sys; d=json.load(open(sys.argv[1],encoding="utf-8")); print(json.dumps(eval(sys.argv[2])))' "$1" "$2" | tr -d '\r'; }
sums() { (cd "$1" && find . -type f ! -path './.git/*' ! -name '*.bak-*' -exec cksum {} + | sort -k3); }
FILES="AGENTS.md CLAUDE.md .github/copilot-instructions.md .cursor/rules/ham.mdc .windsurf/rules/ham.md .aider.conf.yml .gemini/settings.json .vscode/mcp.json .cursor/mcp.json .codex/config.toml .clinerules/ham.md .roo/mcp.json opencode.json"
PERMS=".codex/rules/ham.rules .gemini/policies/ham.toml .vscode/settings.json .claude/settings.json"

for layout in root app; do
  echo "== fresh scaffold, .mpr in $layout =="
  d="$WORK/$layout proj"; m="$d"; [ "$layout" = root ] || m="$d/app"
  mkdir -p "$m"; : > "$m/Demo.mpr"
  out="$(bash "$TK/bin/init-project.sh" "$d" 2>&1)" && ok "init exits 0" || bad "init" "$(printf '%s\n' "$out" | tail -6)"
  miss=""; for f in $FILES $PERMS; do [ -s "$d/$f" ] || miss="$miss $f"; done
  is "every file is there" "$miss" ""
  leak="$(cd "$d" && grep -lF -e "$TK" -e "$d" $FILES .codex/rules/ham.rules .gemini/policies/ham.toml .vscode/settings.json)"
  is "no machine path in a committed file" "$leak" ""
  grep -qx '@AGENTS.md' "$d/CLAUDE.md" && ok "CLAUDE.md imports AGENTS.md" || bad "import line"
  is "the frontmatter is the first line of ham.mdc" "$(sed -n '1p;3p' "$d/.cursor/rules/ham.mdc" | tr '\n' ' ')" "--- alwaysApply: true "
  bash "$d/bin/check-root-clean.sh" >/dev/null 2>&1 && ok "check-root-clean accepts the root" || bad "check-root-clean" "$(bash "$d/bin/check-root-clean.sh" 2>&1)"
  before="$(sums "$d")"
  bash "$WIRE" "$d" --check >/dev/null && ok "--check exits 0" || bad "--check on a fresh project" "$(bash "$WIRE" "$d" --check)"
  bash "$TK/bin/init-project.sh" "$d" >/dev/null 2>&1
  sums "$d" > "$WORK/after"; printf '%s\n' "$before" > "$WORK/before"
  is "a second init changes no byte" "$(diff "$WORK/before" "$WORK/after")" ""
done
d="$WORK/app proj"

echo "== one MCP definition =="
STDIO='{"mcpServers":{"mendix":{"type":"stdio","command":"sh","args":["${CLAUDE_PROJECT_DIR:-.}/bin/mendix-serve.sh","mcp"]}}}'
HTTP='{"mcpServers":{"mendix":{"type":"http","url":"${MENDIX_MCP_URL}","headers":{"Authorization":"Bearer ${MENDIX_MCP_TOKEN}"}}}}'
p="$WORK/mcp"; mkdir -p "$p"; printf '%s' "$HTTP" > "$p/.mcp.json"; bash "$WIRE" "$p" >/dev/null
is "http: VS Code spelling" "$(js "$p/.vscode/mcp.json" 'd["servers"]["mendix"]["url"]')" '"${env:MENDIX_MCP_URL}"'
is "http: Gemini spelling" "$(js "$p/.gemini/settings.json" 'd["mcpServers"]["mendix"]["httpUrl"]')" '"${MENDIX_MCP_URL}"'
is "http: OpenCode and Kilo spelling" "$(js "$p/opencode.json" '[d["mcp"]["mendix"][k] for k in ("type","url")]+[d["mcp"]["mendix"]["headers"]["Authorization"]]')" '["remote", "{env:MENDIX_MCP_URL}", "Bearer {env:MENDIX_MCP_TOKEN}"]'
is "http: Roo spelling" "$(js "$p/.roo/mcp.json" '[d["mcpServers"]["mendix"][k] for k in ("type","url")]')" '["streamable-http", "${env:MENDIX_MCP_URL}"]'
grep -q '^\[mcp_servers' "$p/.codex/config.toml" && bad "http: Codex got a URL it cannot expand" || ok "http: Codex gets the instruction, not a broken server"
printf '%s' "$STDIO" > "$p/.mcp.json"
bash "$WIRE" "$p" --check >/dev/null; is "a changed .mcp.json makes --check exit 1" "$?" 1
bash "$WIRE" "$p" >/dev/null
is "stdio: VS Code" "$(js "$p/.vscode/mcp.json" 'd["servers"]["mendix"]["args"]')" '["${workspaceFolder}/bin/mendix-serve.sh", "mcp"]'
is "stdio: Cursor" "$(js "$p/.cursor/mcp.json" 'd["mcpServers"]["mendix"]["args"][0]')" '"${workspaceFolder}/bin/mendix-serve.sh"'
is "stdio: Gemini" "$(js "$p/.gemini/settings.json" 'd["mcpServers"]["mendix"]')" '{"command": "sh", "args": ["bin/mendix-serve.sh", "mcp"]}'
is "stdio: OpenCode and Kilo" "$(js "$p/opencode.json" 'd["mcp"]["mendix"]')" '{"type": "local", "command": ["sh", "bin/mendix-serve.sh", "mcp"], "enabled": true, "timeout": 600000}'
is "stdio: Roo" "$(js "$p/.roo/mcp.json" 'd["mcpServers"]["mendix"]')" '{"type": "stdio", "command": "sh", "args": ["bin/mendix-serve.sh", "mcp"], "timeout": 600}'
grep -qx 'args = \["bin/mendix-serve.sh", "mcp"\]' "$p/.codex/config.toml" && ok "stdio: Codex" || bad "stdio: Codex" "$(cat "$p/.codex/config.toml")"

echo "== what a person wrote stays =="
h="$WORK/hand"; mkdir -p "$h/.cursor" "$h/.gemini" "$h/.codex" "$h/.vscode"; printf '%s' "$STDIO" > "$h/.mcp.json"
printf '# Our rules\r\n\r\nUse tabs.\r\n' > "$h/AGENTS.md"
printf '{"mcpServers":{"mendix":{"url":"http://mine"},"other":{"command":"x"}}}' > "$h/.cursor/mcp.json"
printf '{"ui":{"theme":"x"},"context":{"fileName":"TEAM.md"}}' > "$h/.gemini/settings.json"
printf 'model = "m"\n\n[mcp_servers.mendix]\nurl = "http://mine"\n' > "$h/.codex/config.toml"
printf '{ // a comment\n "servers": {} }' > "$h/.vscode/mcp.json"
printf 'read: [OWN.md]\n' > "$h/.aider.conf.yml"
printf 'old\n<!-- mxtk:wiring:start — upstream.\n     more -->\nrun ./mxcli\n<!-- mxtk:wiring:end -->\nmine\n' > "$h/.cursorrules"
c1="$(cksum < "$h/.cursor/mcp.json")$(cksum < "$h/.codex/config.toml")$(cksum < "$h/.vscode/mcp.json")$(cksum < "$h/.aider.conf.yml")"
out="$(bash "$WIRE" "$h")"
is "own MCP entry, commented JSON, own read list: untouched" "$(cksum < "$h/.cursor/mcp.json")$(cksum < "$h/.codex/config.toml")$(cksum < "$h/.vscode/mcp.json")$(cksum < "$h/.aider.conf.yml")" "$c1"
is "each of the four is named in a NOTE" "$(printf '%s\n' "$out" | grep '^NOTE' | grep -cE '\.cursor/mcp|\.codex/config|\.vscode/mcp|\.aider')" 4
is "Gemini settings merged" "$(js "$h/.gemini/settings.json" '[d["ui"]["theme"],d["context"]["fileName"]]')" '["x", ["AGENTS.md", "TEAM.md"]]'
is "hand text above the block kept" "$(head -3 "$h/AGENTS.md" | tr -d '\r' | tr '\n' '|')" "# Our rules||Use tabs.|"
is "a CRLF file stays CRLF" "$(grep -vc $'\r$' "$h/AGENTS.md")" 0
grep -q mxcli "$h/.cursorrules" && bad "an upstream stamp still names mxcli" || ok "an upstream stamp is replaced"
is "text round the upstream stamp kept" "$(sed -n '1p;$p' "$h/.cursorrules" | tr '\n' ' ')" "old mine "
bash "$WIRE" "$h" --check >/dev/null && ok "a NOTE alone does not fail --check" || bad "--check after a NOTE" "$(bash "$WIRE" "$h" --check)"

o="$WORK/own"; mkdir -p "$o"; printf '%s' "$STDIO" > "$o/.mcp.json"; printf 'Our Cline rule.\n' > "$o/.clinerules"; printf '{ // ours\n}\n' > "$o/opencode.jsonc"
out="$(bash "$WIRE" "$o")"; bash "$TK/bin/install-harness-permissions.sh" "$o" >/dev/null 2>&1
is "a plain-file .clinerules gets the block, its text stays" "$(head -1 "$o/.clinerules") $(grep -c 'Read `AGENTS.md`' "$o/.clinerules")" "Our Cline rule. 1"
is "opencode.jsonc: left alone, named, no second config beside it" "$(tr '\n' ' ' < "$o/opencode.jsonc")$(printf '%s\n' "$out" | grep -c '^NOTE.*opencode.jsonc') $(ls "$o/opencode.json" 2>/dev/null)" "{ // ours } 1 "

l="$WORK/link"; mkdir -p "$l"; printf '%s' "$STDIO" > "$l/.mcp.json"; printf 'Ours.\n' > "$l/CLAUDE.md"
if ln -s CLAUDE.md "$l/AGENTS.md" 2>/dev/null && [ -L "$l/AGENTS.md" ]; then
  out="$(bash "$WIRE" "$l")"; bash "$WIRE" "$l" --check >/dev/null
  is "AGENTS.md linked to CLAUDE.md: one block, no self-import, named" "$? $(grep -c 'Start here' "$l/CLAUDE.md") $(grep -c '^@AGENTS.md' "$l/CLAUDE.md") $(printf '%s\n' "$out" | grep -c 'is a symlink')" "0 1 0 1"
fi

echo "== --check and repair =="
sed 's/One server per app/ten clients/' "$d/AGENTS.md" > "$WORK/x"; { cat "$WORK/x"; echo "Below the block."; } > "$d/AGENTS.md"
out="$(bash "$WIRE" "$d" --check)"; rc=$?; is "a changed block: exit 1, named" "$rc $(printf '%s\n' "$out" | grep -c '^stale: AGENTS.md')" "1 1"
bash "$WIRE" "$d" --dry-run >/dev/null; grep -q 'ten clients' "$d/AGENTS.md" && ok "--dry-run writes nothing" || bad "--dry-run wrote"
bash "$WIRE" "$d" >/dev/null; is "only the block is replaced" "$(grep -c 'One server per app' "$d/AGENTS.md") $(tail -1 "$d/AGENTS.md")" "1 Below the block."
rm "$d/.cursor/rules/ham.mdc" "$d/.codex/config.toml"
bash "$WIRE" "$d" --check >/dev/null; is "missing files: exit 1" "$?" 1
out="$(bash "$TK/bin/sync-project.sh" "$d" 2>&1)"; [ -s "$d/.cursor/rules/ham.mdc" ] && [ -s "$d/.codex/config.toml" ] && ok "sync restores them" || bad "sync" "$(printf '%s\n' "$out" | tail -8)"
out="$(bash "$TK/bin/sync-project.sh" "$d" 2>&1)"; case "$out" in *"wiring block"*) bad "a second sync writes again" "$out" ;; *) ok "a second sync is silent about it" ;; esac

echo "== allow-lists =="
VS="$d/.vscode/settings.json"; K='d["chat.tools.terminal.autoApprove"]'
is "VS Code: a script is allowed by prefix, no regex allows" "$(js "$VS" "[$K['bin/mendix-gate.sh'], $K['python3 bin/mcp-call.py'], [k for k in $K if k[0]=='/' and $K[k]]]")" '[true, true, []]'  # portability-ok: a settings key
# asks <command>: does a false regex key match it?
asks() { "$PY" - "$VS" "$1" <<'E'
import json, re, sys
d = json.load(open(sys.argv[1]))["chat.tools.terminal.autoApprove"]
print(any(re.search(k[1:-1], sys.argv[2]) for k, v in d.items() if k[0] == "/" and v is False))
E
}
for c in "git push --force" "git push -f origin main" "git push origin main --force-with-lease" "git commit --no-verify -m x" "git commit -m x -n" "pkill node" "killall java"; do is "VS Code asks: $c" "$(asks "$c")" True; done
for c in "git push -u origin main" "git push --follow-tags" "git commit -m x" "bin/mendix-gate.sh check 3"; do is "VS Code leaves alone: $c" "$(asks "$c")" False; done
is "VS Code: the sidecar records the false keys, so --uninstall removes them" "$(js "$d/.vscode/.mxtk-autoapprove-added.json" 'len([k for k in d if k[0]=="/"])')" 5
R="$d/.codex/rules/ham.rules"
is "Codex: forbidden rules" "$(grep -c 'decision = "forbidden")$' "$R") $(grep -c '"git", "push", \["--force"' "$R") $(grep -c '"git", "commit", \["--no-verify"' "$R") $(grep -c '"pkill", "killall"' "$R")" "4 1 1 1"
G="$d/.gemini/policies/ham.toml"
is "Gemini: deny outranks allow" "$(grep -E '^(decision|priority)' "$G" | tr '\n' ' ')" 'decision = "allow" priority = 100 decision = "deny" priority = 200 decision = "deny" priority = 200 decision = "deny" priority = 200 '
for c in 'git push --force' 'git push -f' 'git commit --no-verify' pkill killall; do grep '^commandPrefix = \["git' "$G" | grep -qF "\"$c\"" && ok "Gemini denies: $c" || bad "Gemini denies: $c"; done
# Gemini CLI's own test: a "(" with a quantifier inside, then a repeated ")". It drops such a rule without a word.
rx="$(grep '^commandRegex' "$G" | sed -n 1p | sed "s/^[^']*'''//; s/'''[^']*$//")"
pre="$(grep '^commandPrefix = \["git' "$G" | sed 's/^commandPrefix = //')"
gem() { "$PY" - "$rx" "$1" "$pre" <<'E'
import json, re, sys
rx, cmd, pre = sys.argv[1:]
if len(rx) > 2048 or re.search(r"\([^)]*[*+?{][^\n\r]*\)[*+?{]", rx): print("rule dropped"); sys.exit()
arg = json.dumps({"command": cmd}, separators=(",", ":"))
print(any(re.search('"command":"' + p, arg) for p in ["(?:%s)" % rx] + [re.escape(x) + r'(?:[\s"]|\\")' for x in json.loads(pre)]))
E
}
# The verdicts are captured from Gemini CLI's own policy engine, for exactly this rule: a changed rule needs a new capture.
V="$TK/tests/wave2/fixtures/gemini-policy/engine-verdicts.tsv"
is "Gemini: the captured verdicts are for the rule we ship" "$(grep -cxF "# $(grep '^commandRegex' "$G" | sed -n 1p)" "$V")" 1
n=0
while IFS="$(printf '\t')" read -r _ verdict cmd; do
  n=$((n+1)); [ "$verdict" = deny ] && w=True || w=False
  is "Gemini, as the engine judged: $cmd" "$(gem "$("$PY" -c 'import json,sys; sys.stdout.write(json.loads(sys.argv[1]))' "$cmd")")" "$w"
done <<EOF
$(grep -v '^#' "$V")
EOF
is "Gemini: every captured command was replayed" "$n" 20
O="$d/opencode.json"; B='d["permission"]["bash*"]'
# oc <command>: the last matching pattern wins, as in OpenCode; " *" at the end also matches no argument.
oc() { "$PY" - "$O" "$1" <<'E'
import json, re, sys
hit = "none"
for k, v in json.load(open(sys.argv[1], encoding="utf-8"))["permission"]["bash*"].items():
    r = re.escape(k).replace(r"\*", ".*")
    if r.endswith(r"\ .*"): r = r[:-4] + "( .*)?"
    if re.fullmatch(r, sys.argv[2], re.S): hit = v
print(hit)
E
}
# The second rule, git add -A and git commit -a: the same check against its own capture.
V="$TK/tests/wave2/fixtures/gemini-policy/engine-verdicts-stage.tsv"; pre='[]'; n=0
rx="$(grep '^commandRegex' "$G" | sed -n 2p | sed "s/^[^']*'''//; s/'''[^']*$//")"
is "Gemini: that capture is for the rule we ship" "$(grep -cxF "# $(grep '^commandRegex' "$G" | sed -n 2p)" "$V")" 1
while IFS="$(printf '\t')" read -r _ verdict cmd; do
  n=$((n+1)); [ "$verdict" = deny ] && w=True || w=False; cmd="$("$PY" -c 'import json,sys; sys.stdout.write(json.loads(sys.argv[1]))' "$cmd")"
  # Each engine judges the parts of a chain on their own; here they are cut apart by hand.
  parts="$(printf '%s\n' "$cmd" | awk '{ gsub(/ && |; /, "\n"); print }')"; got=False; denies=0
  while IFS= read -r part; do [ "$(gem "$part")" = True ] && got=True; [ "$(oc "$part")" = deny ] && denies=1; done <<P
$parts
P
  is "Gemini, as the engine judged: $cmd" "$got" "$w"; is "OpenCode, as its CLI judged: $cmd" "$denies" "$([ "$w" = True ] && echo 1 || echo 0)"
done <<EOF
$(grep -v '^#' "$V")
EOF
is "every captured command was replayed" "$n" 18

for c in 'git push --force' 'git push origin main --force-with-lease' 'git push -f' 'git push origin -f' 'git commit --no-verify -m x' 'git commit -n -m x' 'git commit -m "x" -n' 'pkill node' killall; do is "OpenCode denies: $c" "$(oc "$c")" deny; done
for c in 'bin/mendix-gate.sh check 3' 'bash bin/row.sh' 'python3 bin/mcp-call.py read x'; do is "OpenCode allows: $c" "$(oc "$c")" allow; done  # portability-ok: a command string under test
for c in 'git push -u origin main' 'git commit -m x' 'python3 other.py'; do is "OpenCode has no rule for: $c" "$(oc "$c")" none; done  # portability-ok: a command string under test
is "OpenCode: our key is bash*, so a person's own bash is never replaced" "$(js "$O" 'sorted(d["permission"])')" '["bash*"]'
if command -v opencode >/dev/null 2>&1; then
  (cd "$d" && opencode debug config < /dev/null > "$WORK/oc.json" 2>/dev/null)
  is "the opencode CLI loads both" "$(js "$WORK/oc.json" '[list(d["mcp"]), d["permission"]["bash*"]["git push -f *"]]')" '[["mendix"], "deny"]'
else echo "  skip OpenCode load check (no opencode CLI here)"; fi
is "Claude Code: the MCP tools" "$(js "$d/.claude/settings.json" 'sorted(r for r in d["permissions"]["allow"] if r.startswith("mcp__"))')" '["mcp__mendix__apply", "mcp__mendix__read"]'
printf '{"chat.tools.terminal.autoApprove":{"OLD":true,"bin/row.sh":false}}' > "$VS"; printf '["OLD"]' > "$d/.vscode/.mxtk-autoapprove-added.json"
bash "$TK/bin/install-harness-permissions.sh" "$d" --check >/dev/null 2>&1; is "--check sees an outdated key" "$?" 1
"$PY" - "$O" <<'E'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8")); p = d["permission"]; p["bash"] = {"bin/row.sh": "ask"}
p["bash*"] = {"bin/gone.sh *": "allow", "make *": "allow"}; d["theme"] = "x"; json.dump(d, open(sys.argv[1], "w", encoding="utf-8"))
E
out="$(bash "$TK/bin/install-harness-permissions.sh" "$d" --check 2>&1)"
is "--check sums up the OpenCode entries in one line" "$(printf '%s\n' "$out" | grep 'opencode.json' | sed 's/: [0-9]* rules/: N rules/')" "opencode.json: N rules missing (17 of them refuse rules), 1 outdated"
bash "$TK/bin/install-harness-permissions.sh" "$d" >/dev/null 2>&1
is "our old key goes, a person's false stays" "$(js "$VS" "['OLD' in $K, $K['bin/row.sh'], $K['./bin/row.sh']]")" '[false, false, true]'
bash "$TK/bin/install-harness-permissions.sh" "$d" --check >/dev/null 2>&1; is "then --check passes" "$?" 0
is "OpenCode: a person's rules stay and ours give way" "$(js "$O" "[d['permission']['bash'], $B['make *'], 'bin/gone.sh *' in $B, 'bin/row.sh *' in $B, './bin/row.sh *' in $B, d['theme']]")" '[{"bin/row.sh": "ask"}, "allow", false, false, true, "x"]'
grep -q yes-always "$d/.aider.conf.yml" && bad "yes-always makes Aider refuse shell commands" || ok "Aider gets no yes-always"
if command -v codex >/dev/null 2>&1; then
  v="$(codex execpolicy check --rules "$d/.codex/rules/ham.rules" bin/mendix-gate.sh check 3 2>/dev/null)$(codex execpolicy check --rules "$d/.codex/rules/ham.rules" python3 other.py 2>/dev/null)"  # portability-ok: a command string under test
  case "$v" in *'"decision":"allow"}{"matchedRules":[]}') ok "Codex: the gate with arguments is allowed, other Python is not" ;; *) bad "Codex rules" "$v" ;; esac
  dec() { codex execpolicy check --rules "$R" "$@" 2>/dev/null | js /dev/stdin 'd.get("decision")'; }
  is "Codex: git push --force origin main" "$(dec git push --force origin main)" '"forbidden"'
  is "Codex: git push origin -f" "$(dec git push origin -f)" '"forbidden"'
  is "Codex: git commit --no-verify" "$(dec git commit --no-verify -m x)" '"forbidden"'
  is "Codex: pkill" "$(dec pkill node)" '"forbidden"'
  is "Codex: a plain push still asks" "$(dec git push origin main)" null
else echo "  skip Codex rule check (no codex CLI here)"; fi
bash "$TK/bin/install-harness-permissions.sh" "$d" --uninstall >/dev/null 2>&1
is "--uninstall removes the false keys and both rule files" "$(js "$VS" "[k for k in $K if k[0]=='/']") $(ls "$R" "$G" 2>/dev/null | wc -l | tr -d ' ')" "[] 0"
is "--uninstall leaves the person's OpenCode rules and the MCP server" "$(js "$O" '[d["permission"] == {"bash": {"bin/row.sh": "ask"}, "bash*": {"make *": "allow"}}, list(d["mcp"])]')" '[true, ["mendix"]]'
printf '{"permission":"ask"}' > "$O"; bash "$TK/bin/install-harness-permissions.sh" "$d" >/dev/null 2>&1
is "OpenCode: a blanket ask stays first, so ours are read after it" "$(js "$O" '[list(d["permission"]), d["permission"]["*"]]')" '[["*", "bash*"], "ask"]'

echo "== a Python that passes the probe and then does not start =="
mkdir -p "$WORK/halfpy"; printf '#!/bin/sh\ncase "$1" in -c) exec "%s" "$@" ;; esac\nexit 1\n' "$(command -v "$PY")" > "$WORK/halfpy/python3"; chmod +x "$WORK/halfpy/python3"  # portability-ok: writes a failing stand-in
for m in "" --check; do
  out="$(PATH="$WORK/halfpy:$PATH" bash "$WIRE" "$d" $m 2>&1)"; rc=$?
  case "$rc $out" in "2 "*"did not start"*) ok "said, exit 2 ${m:-(write)}" ;; *) bad "silent ${m:-(write)}: exit $rc" "$out" ;; esac
done

echo; echo "test-wire-agents: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
