#!/usr/bin/env bash
# Usage: bash tests/wave2/test-ask-check-wiring.sh /path/to/project-bin/ask-check.sh
#
# The ask-check hook gets into a project and works from there: init, sync on an older project, opt-out, uninstall. What the
# hook itself decides: test-ask-check.sh. A file of its own because init and four syncs are slow on Windows, where the
# cross-platform smoke runs that one.
set -uo pipefail
CHECK="${1:?usage: test-ask-check-wiring.sh /path/to/project-bin/ask-check.sh}"
TK="$(cd "$(dirname "$CHECK")/.." && pwd)"; FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/ask-check"
. "$TK/bin/lib/portable.sh"; require_py
WORK="$(mktemp -d "${TMPDIR:-/tmp}/ask-check.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home" MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_NODE=/bin/false MENDIX_MCP_PORT=1 MENDIX_BIN=/bin/false
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1; mkdir -p "$HOME"
unset CLAUDE_CODE_ENTRYPOINT MXTK_ASK_CHECK
PASS=0; FAIL=0
is() { if [ "$2" = "$3" ]; then PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; else FAIL=$((FAIL+1)); printf '  FAIL %s\n       want: %s\n       got:  %s\n' "$1" "$3" "$2"; fi; }
# pay <fixture.json> [key=json ...]: the captured payload, its transcript pointed at the fixture, keys replaced
pay() { local f="$1"; shift; "$PY" - "$FX/$f" "$@" <<'P'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
for a in sys.argv[2:]:
    k, v = a.split("=", 1); d[k] = json.loads(v)
print(json.dumps(d))
P
}
tr_() { printf 'transcript_path="%s"' "$(native_path "$1")"; }
head -2 "$FX/claude-prose.jsonl" > "$WORK/first-stop.jsonl"; T1="$(tr_ "$WORK/first-stop.jsonl")"
real="last_assistant_message=$(sed -n 2p "$FX/claude-prose.jsonl" | "$PY" -c 'import json,sys; print(json.dumps(json.loads(sys.stdin.read())["message"]["content"][0]["text"]))' | tr -d '\r')"

echo "== wiring, .mpr under app/, a space in the path =="
d="$WORK/my proj"; mkdir -p "$d/app"; : > "$d/app/Demo.mpr"
bash "$TK/bin/init-project.sh" "$d" > "$WORK/init.log" 2>&1; is "init tells the person it will wait" "$(grep -c 'nothing is broken when it waits' "$WORK/init.log")" 1
cmds() { "$PY" - "$d" "$1" "$2" <<'P'
import json, os, sys
p = os.path.join(sys.argv[1], sys.argv[2])
g = json.load(open(p, encoding="utf-8")).get("hooks", {}).get(sys.argv[3], []) if os.path.exists(p) else []
print("\n".join(h["command"] for x in g for h in x["hooks"] if "ask-check" in h["command"]))
P
}
n() { cmds "$1" "$2" | grep -c ask-check; }
is "one hook each: Claude Stop, Notification, Codex, Gemini" "$(n .claude/settings.json Stop) $(n .claude/settings.json Notification) $(n .codex/hooks.json Stop) $(n .gemini/settings.json AfterAgent)" "1 1 1 1"
c="$(cmds .claude/settings.json Stop | tr -d '\r')"
is "the installed command holds a prose question, from another cwd" "$(cd "$WORK" && pay claude-stop.json "$T1" "$real" | CLAUDE_PROJECT_DIR="$d" sh -c "$c" | grep -c '"block"')" 1
c="$(cmds .codex/hooks.json Stop | tr -d '\r')"
is "the Codex command, from the project root and from a folder below it" "$(cd "$d" && pay codex-first.json | sh -c "$c" | grep -c '"block"') $(cd "$d/app" && pay codex-first.json | sh -c "$c" | grep -c '"block"')" "1 1"
is "the Codex command where no project is above it: passes" "$(cd "$WORK" && pay codex-first.json | sh -c "$c"; echo "rc $?")" "rc 0"
# an older project: scaffolded before the hooks existed
"$PY" - "$d" <<'P'
import json, os, sys
for rel, ev in ((".claude/settings.json", ("Stop", "Notification")), (".gemini/settings.json", ("AfterAgent",))):
    p = os.path.join(sys.argv[1], rel); s = json.load(open(p, encoding="utf-8"))
    for e in ev: del s["hooks"][e]
    json.dump(s, open(p, "w", encoding="utf-8"), indent=2)
P
rm "$d/.codex/hooks.json" "$d/bin/ask-check.sh" "$d/bin/ask-check.py"
bash "$TK/bin/sync-project.sh" "$d" > "$WORK/sync.log" 2>&1
is "sync brings an older project all of it" "$(ls "$d/bin" | grep -c '^ask-check') $(n .claude/settings.json Stop) $(n .claude/settings.json Notification) $(n .codex/hooks.json Stop) $(n .gemini/settings.json AfterAgent)" "2 1 1 1 1"
bash "$TK/bin/sync-project.sh" "$d" > "$WORK/sync2.log" 2>&1; is "a second sync adds nothing" "$(grep -cE '(Added|Created|Updated|Installed|Missing).*ask-check' "$WORK/sync2.log") $(n .codex/hooks.json Stop)" "0 1"
bash "$TK/bin/install-harness-permissions.sh" "$d" --uninstall >/dev/null 2>&1; is "--uninstall takes the Claude Code hooks out" "$(n .claude/settings.json Stop) $(n .claude/settings.json Notification)" "0 0"
rm "$d/.codex/hooks.json"; mkdir -p "$d/.mxtk"; : > "$d/.mxtk/no-hook-repair"
bash "$TK/bin/sync-project.sh" "$d" >/dev/null 2>&1; is ".mxtk/no-hook-repair keeps them out" "$(n .claude/settings.json Stop) $(n .codex/hooks.json Stop)" "0 0"

echo; echo "test-ask-check-wiring: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
