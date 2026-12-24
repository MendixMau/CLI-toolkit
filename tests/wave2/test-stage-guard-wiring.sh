#!/usr/bin/env bash
# Usage: bash tests/wave2/test-stage-guard-wiring.sh /path/to/bin/install-claude-permissions.sh
#
# How the stage guard gets into a project, .mpr at the root and under app/: init writes the hook once and it refuses from a
# folder below; sync adds it to an older project that installed the permission profile, and only warns in one that did not;
# --uninstall removes it; the PROJECT.md line takes the refuse rules out of the other tools' files again.
# What the hook itself decides: test-stage-guard.sh.
set -uo pipefail
INST="${1:?usage: test-stage-guard-wiring.sh /path/to/bin/install-claude-permissions.sh}"
TK="$(cd "$(dirname "$INST")/.." && pwd)"
. "$TK/bin/lib/portable.sh"; require_py
WORK="$(mktemp -d "${TMPDIR:-/tmp}/stage-wiring.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home" MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_NODE=/bin/false MENDIX_MCP_PORT=1 MENDIX_BIN=/bin/false MXTK_LEAKGUARD_DENYFILE="$WORK/deny"
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1; mkdir -p "$HOME"
git config --global user.name t; git config --global user.email t@t
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -10 | sed 's/^/       /'; }
is()  { [ "$2" = "$3" ] && ok "$1" || bad "$1" "want: $3
got:  $2"; }
# hooks <project>: how many PreToolUse hooks on Bash run the guard
hooks() { "$PY" -c 'import json,sys
d=json.load(open(sys.argv[1],encoding="utf-8"))
print(sum("stage-guard.sh" in h["command"] for g in d.get("hooks",{}).get("PreToolUse",[]) if g.get("matcher")=="Bash" for h in g["hooks"]))' "$1/.claude/settings.json" | tr -d '\r'; }
drop() { "$PY" - "$1/.claude/settings.json" <<'E'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8")); del d["hooks"]["PreToolUse"]
open(sys.argv[1], "w", encoding="utf-8", newline="\n").write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
E
}
rules() { echo "$(grep -c '"git", "add"' "$1/.codex/rules/ham.rules") $(grep -c 'git (add' "$1/.gemini/policies/ham.toml") $(grep -c '"git add -A"' "$1/opencode.json") $(grep -c 'sadd' "$1/.vscode/settings.json")"; }

for layout in . app; do
  echo "== .mpr in $layout =="
  d="$WORK/p $layout"; mkdir -p "$d/$layout"; : > "$d/$layout/Demo.mpr"; git init -q "$d"
  out="$(bash "$TK/bin/init-project.sh" --no-toolchain "$d" 2>&1)" || bad "init" "$out"
  is "init: one hook" "$(hooks "$d")" 1
  bash "$TK/bin/init-project.sh" --no-toolchain "$d" >/dev/null 2>&1; is "a second init: still one" "$(hooks "$d")" 1
  is "Codex, Gemini, OpenCode and VS Code have a rule for git add -A" "$(rules "$d")" "1 1 1 1"
  grep -q 'stage-guard' "$d/.codex/rules/ham.rules" && bad "the hook script is on an allow-list" || ok "no allow rule for the hook script: no agent runs it"
  git -C "$d" add AGENTS.md; git -C "$d" commit -qm base --no-verify
  cmd="$("$PY" -c 'import json,sys
print([h["command"] for g in json.load(open(sys.argv[1],encoding="utf-8"))["hooks"]["PreToolUse"] for h in g["hooks"]][0])' "$d/.claude/settings.json" | tr -d '\r')"
  out="$(cd "$d/docs" && printf '{"cwd":"%s","tool_input":{"command":"git add -A"}}' "$(native_path "$d/docs")" | CLAUDE_PROJECT_DIR="$d" bash -c "$cmd" 2>&1)"
  is "the installed command refuses, from a folder below" "$? ${out%%,*}" "2 stage-guard: refused"
done

echo "== sync on an older project =="
drop "$d"; rm "$d/bin/stage-guard.sh" "$d/bin/stage-guard.py"
out="$(bash "$TK/bin/sync-project.sh" "$d" 2>&1)"
is "profile installed: script pair and hook are added" "$(hooks "$d") $(ls "$d/bin" | grep -c '^stage-guard')" "1 2"
case "$out" in *"Added: Claude Code hooks"*"Stage guard: off, <reason>"*) ok "it says so, and how to switch it off" ;; *) bad "no line about it" "$out" ;; esac
out="$(bash "$TK/bin/sync-project.sh" "$d" 2>&1)"; case "$out" in *", stage-guard, "*) bad "a second sync still talks about it" "$out" ;; *) ok "a second sync is silent about it" ;; esac
n="$WORK/no-consent"; cp -R "$d" "$n"; drop "$n"; rm -f "$n/.claude/".mxtk-permissions-added*.json "$n/.mxtk/permission-profile"
out="$(bash "$TK/bin/sync-project.sh" "$n" 2>&1)"
is "no profile: sync writes no hook" "$(hooks "$n")" 0
case "$out" in *", stage-guard, "*"--hooks-only"*) ok "it warns, with the command" ;; *) bad "no warning" "$out" ;; esac
mkdir -p "$n/.mxtk"; touch "$n/.mxtk/no-hook-repair"; out="$(bash "$TK/bin/sync-project.sh" "$n" 2>&1)"
case "$out" in *", stage-guard, "*) bad ".mxtk/no-hook-repair is ignored" "$out" ;; *) is ".mxtk/no-hook-repair: silent, nothing written" "$(hooks "$n")" 0 ;; esac

echo "== off, and out =="
C="$TK/bin/install-claude-permissions.sh"; rm "$n/.mxtk/no-hook-repair"; bash "$C" "$n" --hooks-only >/dev/null 2>&1; drop "$n"
bash "$C" "$n" --hooks-only --check >/dev/null 2>&1; is "only this hook is missing: the check says so" "$?" 1
printf '\n- **Stage guard:** off, one person works here\n' >> "$n/PROJECT.md"
bash "$C" "$n" --hooks-only --check >/dev/null 2>&1; is "with the PROJECT.md line it is not missing" "$?" 0
out="$(bash "$TK/bin/sync-project.sh" "$n" 2>&1)"
case "$out" in *"one of the toolkit's hooks"*|*"stage-guard refuses"*) bad "sync still warns" "$out" ;; *) is "and sync neither warns nor adds it" "$(hooks "$n")" 0 ;; esac
"$PY" - "$n/.claude/settings.json" <<'E'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8")); del d["hooks"]
open(sys.argv[1], "w", encoding="utf-8", newline="\n").write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
E
out="$(bash "$TK/bin/sync-project.sh" "$n" 2>&1)"
case "$out" in *", stage-guard"*|*"git add -A' or a commit"*) bad "the warning about the other hooks names it" "$out" ;; *"(session-check, look-ledger seen, ask-check)"*) ok "the other hooks missing: the warning leaves this one out" ;; *) bad "no warning about the other hooks" "$out" ;; esac
printf '\nStage guard: off, one person works here\n' >> "$d/PROJECT.md"
H="$TK/bin/install-harness-permissions.sh"
bash "$H" "$d" --check >/dev/null 2>&1; is "--check sees rules that should be gone" "$?" 1
bash "$H" "$d" >/dev/null 2>&1; is "the PROJECT.md line takes the rules out" "$(rules "$d")" "0 0 0 0"
bash "$H" "$d" --check >/dev/null 2>&1; is "then --check passes" "$?" 0
bash "$H" "$d" --uninstall >/dev/null 2>&1; is "--uninstall removes the hook" "$(hooks "$d")" 0

echo; echo "test-stage-guard-wiring: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
