#!/usr/bin/env bash
# Usage: bash tests/wave2/test-ask-check.sh /path/to/project-bin/ask-check.sh
#
# A question left in prose holds the turn once, a second stop always passes, a turn that used the picker is never held, and
# a report is left alone. Payloads and transcripts in fixtures/ask-check/ are captures (2026-12-23) from Claude Code 2.1.357
# (interactive), Codex 0.180.0, Gemini CLI 0.74.1 and Copilot CLI 1.0.129 (the last three against a local mock model); the
# transcripts keep the user/assistant lines only, each as written.
# How the hook gets into a project: test-ask-check-wiring.sh.
set -uo pipefail
CHECK="${1:?usage: test-ask-check.sh /path/to/project-bin/ask-check.sh}"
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
# verdict <mode>: block / deny / say / title / quiet, from the hook's own output
verdict() { bash "$CHECK" "$1" 2>/dev/null | "$PY" -c '
import json, sys
d = json.load(sys.stdin)
print(d.get("decision") or ("say" if "systemMessage" in d else "title" if "terminalSequence" in d else "quiet" if d == {} else "?"))' | tr -d '\r'; }
tr_() { printf 'transcript_path="%s"' "$(native_path "$1")"; }
PROSE='last_assistant_message="Two options.\n\nWhich database should we use?"'

echo "== Claude Code =="
head -2 "$FX/claude-prose.jsonl" > "$WORK/first-stop.jsonl"; T1="$(tr_ "$WORK/first-stop.jsonl")"
real="last_assistant_message=$(sed -n 2p "$FX/claude-prose.jsonl" | "$PY" -c 'import json,sys; print(json.dumps(json.loads(sys.stdin.read())["message"]["content"][0]["text"]))' | tr -d '\r')"
is "the captured prose question is held" "$(pay claude-stop.json "$T1" "$real" | verdict stop)" block
is "the reason names the tool and the rule" "$(pay claude-stop.json "$T1" "$real" | bash "$CHECK" stop | grep -c 'AskUserQuestion (skills/interview-protocol.md')" 1
is "the second stop passes, with the banner" "$(pay claude-stop.json "$T1" "$real" stop_hook_active=true | verdict stop)" say
is "a turn that used AskUserQuestion is not held, prose question or not" "$(pay claude-stop.json "$(tr_ "$FX/claude-picker.jsonl")" "$PROSE" | verdict stop)" quiet
is "hook feedback does not start a turn: the picker used after it counts" "$(pay claude-stop.json "$(tr_ "$FX/claude-prose.jsonl")" "$PROSE" | verdict stop)" quiet
cat "$FX/claude-picker.jsonl" "$WORK/first-stop.jsonl" > "$WORK/two.jsonl"
is "a picker used in an EARLIER turn does not count" "$(pay claude-stop.json "$(tr_ "$WORK/two.jsonl")" "$PROSE" | verdict stop)" block
is "the captured closing message is left alone" "$(pay claude-stop.json "$(tr_ "$FX/claude-picker.jsonl")" | verdict stop)" quiet
is "claude -p has no picker: not held" "$(pay claude-stop.json "$T1" "$real" | CLAUDE_CODE_ENTRYPOINT=sdk-cli verdict stop)" quiet
is "MXTK_ASK_CHECK=0" "$(pay claude-stop.json "$T1" "$real" | MXTK_ASK_CHECK=0 bash "$CHECK" stop)" ""
is "idle after a prose question: the title says so" "$(pay claude-idle.json "$T1" | verdict notify)" title
is "idle after a finished job: nothing" "$(pay claude-idle.json "$(tr_ "$FX/claude-picker.jsonl")" | verdict notify)" quiet
is "a picker or approval on screen: the title says so" "$(pay claude-permission.json | verdict notify)" title

echo "== Codex, Gemini CLI, Copilot CLI =="
is "Codex: prose held" "$(pay codex-first.json | verdict stop)" block
is "Codex: numbered options with the waiting line pass" "$(pay codex-second.json | verdict stop) $(pay codex-second.json stop_hook_active=false | verdict stop)" "quiet quiet"
is "Codex: prose again on the second stop: passes, with the banner" "$(pay codex-first.json stop_hook_active=true | verdict stop)" say
is "Gemini: prose denied, its spelling of block" "$(pay gemini-first.json | verdict stop)" deny
is "Gemini: prose again on the second stop: passes, with the banner" "$(pay gemini-first.json stop_hook_active=true | verdict stop)" say
is "Gemini: the second stop passes" "$(pay gemini-second.json | verdict stop)" quiet
EV="$(tr_ "$FX/copilot-events.jsonl")"
is "Copilot: prose again on the second stop: passes, with the banner" "$(pay copilot-first.json "$EV" stop_hook_active=true | verdict stop)" say
is "Copilot: the text comes from events.jsonl" "$(pay copilot-first.json "$EV" | verdict stop)" block
is "Copilot: the second stop reads the second message" "$(pay copilot-second.json "$EV" | verdict stop)" quiet
is "Copilot: this stop is not in the file yet, so an older message is not used" "$(pay copilot-first.json "$EV" 'timestamp="2027-01-01T00:00:00.000Z"' | verdict stop)" quiet

echo "== what counts as asking =="
asks() { printf '%b' "$1" | "$PY" "${CHECK%.sh}.py" asks | grep -q . && echo yes || echo no; }
yes() { is "asks: $1" "$(asks "$2")" yes; }; no() { is "does not ask: $1" "$(asks "$2")" no; }
yes "ends in a question" 'All green.\n\nShall I merge it?'
yes "bold question, a remark after it" 'I prefer A.\n\n**Which would you like, A or B?** A mix is fine too.'
yes "question above the options" 'Which one?\n\n1. A\n2. B\n3. Something else'
yes "options without a question mark" 'Pick one:\n\n1. A\n2. B'
yes "the waiting line" 'Which?\n\n1. A\n2. B\n\n⏸ Waiting for you — which one?'
no "a rhetorical question the text answers" 'Why did it fail? The cache was stale.\n\nIt is fixed now.'
no "one the text answers at length" 'Would you enjoy that? Nobody would.\nSo we batch.\nThen we stop.\nAnd wait.'
no "a question in a code block" 'Added the prompt:\n\n```\nWhich one do you want?\n```'
no "a question in a quote or in quotation marks" 'The skill says "should I go on?".\n\n> Which one do you want?'
no "a heading" '## What changed for you?\n\nThe hook.'
no "numbered next steps" 'Next steps:\n\n1. Merge\n2. Tag'
no "the waiting line, quoted in backticks" 'An ask ends with `⏸ Waiting for you — <the question>` now.'
no "the waiting line, quoted at the start of a line" '`⏸ Waiting for you — <the question>`\n\nis the new last line.'
no "the waiting line inside a sentence" 'The title shows ⏸ Waiting for you — <question> when idle.'
yes "the waiting line in bold" '1. A\n2. B\n\n**⏸ Waiting for you — which one?**'
no "an offer" 'Done. If you want it shorter, tell me which part to cut.'
no "a table" 'Done.\n\n| Do you use it? | yes |\n|---|---|'

echo "== fails open =="
for bad in '' 'not json' '[]' '{"hook_event_name":"Stop"}' '{"hook_event_name":"Stop","last_assistant_message":null}'; do
  out="$(printf '%s' "$bad" | bash "$CHECK" stop 2>/dev/null)"; rc=$?
  case "$out" in *decision*) out=held ;; *) out=passed ;; esac; is "input '$bad'" "$rc $out" "0 passed"
done
mkdir -p "$WORK/nopy"; cp "$CHECK" "$WORK/nopy/"; echo '{}' | bash "$WORK/nopy/ask-check.sh" stop 2>/dev/null; is "no ask-check.py beside it" "$?" 0

echo; echo "test-ask-check: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
