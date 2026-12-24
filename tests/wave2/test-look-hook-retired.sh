#!/usr/bin/env bash
# Usage: bash tests/wave2/test-look-hook-retired.sh bin/install-claude-permissions.sh
#
# The look hook (PostToolUse Read -> bin/look-ledger.sh seen) is no longer installed: on this route no script writes the
# ledger it feeds. A project that has it keeps it, a check does not miss it, and --uninstall still takes it out. No skill
# tells an agent to run look-ledger.sh. Golden input is CAPTURED (fixtures/look-hook/CAPTURE.md).
set -uo pipefail
SUT="${1:?usage: test-look-hook-retired.sh /path/to/bin/install-claude-permissions.sh}"
TK="$(cd "$(dirname "$SUT")/.." && pwd)"; SUT="$TK/bin/install-claude-permissions.sh"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures/look-hook"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/look-hook.XXXXXX")" || exit 2; trap 'rm -rf "${WORK:?}"' EXIT
PASS=0; FAIL=0
t() { local n="$1"; shift; if "$@"; then PASS=$((PASS+1)); echo "  ok   $n"; else FAIL=$((FAIL+1)); echo "  FAIL $n"; fi; }
mk() { p="$WORK/$1"; S="$p/.claude/settings.json"; mkdir -p "$p/.claude"; echo '# P' > "$p/PROJECT.md"; }
looks() { grep -c 'look-ledger.sh seen' "$S"; }
I() { bash "$SUT" "$p" "$@" >/dev/null 2>&1; }

mk new; I --profile wrappers
t "new project: no look hook, the session hook is there" eval '[ "$(looks)" = 0 ] && grep -q session-check "$S"'
t "and --check is content" I --profile wrappers --check
mk old; cp "$FX/settings.json" "$S"; cp "$FX/sidecar.json" "$p/.claude/.mxtk-permissions-added.json"
t "capture holds the hook" [ "$(looks)" = 1 ]
I --profile wrappers; t "existing project: a re-install keeps it, once" [ "$(looks)" = 1 ]
t "--hooks-only --check, what sync asks, is content" I --hooks-only --check
I --uninstall; t "--uninstall takes both hooks out, after a re-install by this version" eval '[ "$(looks)" = 0 ] && ! grep -q session-check "$S"'
t "no skill or agent file names look-ledger.sh" eval '! grep -rq look-ledger "$TK/skills" "$TK/agents"'
echo "look-hook-retired: $PASS passed, $FAIL failed"; [ "$FAIL" = 0 ]
