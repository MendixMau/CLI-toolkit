#!/usr/bin/env bash
# ask-check.sh stop | notify — end-of-turn hook: a question to the user goes through the tool's picker, not prose.
#
# WHY. The rule "ask with the picker, then stop" (toolkit skills/interview-protocol.md §3) was read and still skipped:
# agents asked gate questions in prose, and people took a session that was waiting for them for a stuck one.
#
#   stop     Claude Code Stop (Copilot CLI reads the same .claude/settings.json), Codex Stop, Gemini CLI AfterAgent.
#            The final message asks the user something and the turn never used the picker: block ONCE, with the reason.
#            The stop after that always passes (stop_hook_active), and shows "⏸ Waiting for you — <question>".
#   notify   Claude Code Notification (idle_prompt, permission_prompt): puts the same line in the terminal title. That is
#            all Claude Code lets this event print; it drops systemMessage here.
#
# Written into a project by the toolkit: bin/install-claude-permissions.sh (Claude Code), bin/wire-agents.sh (Codex, Gemini).
# FAILS OPEN: no Python, unreadable input, an unknown payload or a bug lets the turn end. MXTK_ASK_CHECK=0 switches it off.
# The rules for what counts as asking are in ask-check.py, beside this file.
set -u
[ "${MXTK_ASK_CHECK:-1}" != 0 ] || { cat >/dev/null; exit 0; }
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -f "$D/ask-check.py" ] || { echo "ask-check: no ask-check.py beside $D/ask-check.sh; run the toolkit's bin/sync-project.sh" >&2; exit 0; }
# The Store alias on Windows is a python3 that opens the Store, so skip it by path; then prove the candidate runs.
for PY in python3 python py; do  # portability-ok: this is the resolver
  case "$(command -v "$PY" 2>/dev/null)" in ""|*[Ww]indows[Aa]pps*) continue ;; esac
  "$PY" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1 || continue
  "$PY" "$D/ask-check.py" "${1:-stop}" || echo "ask-check: the check itself failed, so it did not hold the turn" >&2
  exit 0
done
echo "ask-check: no Python 3 here, so questions asked in prose are not caught" >&2
exit 0
