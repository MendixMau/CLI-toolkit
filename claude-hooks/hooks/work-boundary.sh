#!/usr/bin/env bash
# PostToolUse / Bash — record work-boundary events so owed writes survive being forgotten.
#
# THE POINT: context-watch.sh triggers on token count, which is a proxy for "a lot has
# happened", not for "something finished". The events that actually owe a written record
# are applied rows, passed gates, and commits — and those are observable (Mendix CLI route:
# a PASS line from bin/mendix-gate.sh or bin/row.sh apply in docs/progress/GATE-LOG.tsv). This appends them to
# .claude/.pending-writes, so the obligation lives on disk rather than in working memory.
#
# The ledger is drained by close-task.sh --done, and precompact-guard.sh refuses to
# compact while it is non-empty.
#
# Rationale: __TOOLKIT_ROOT__/skills/close-the-loop.md
#
# Tunables: CLAUDE_BOUNDARY_NUDGE_EVERY (default 4)
# Disable:  CLAUDE_WORK_BOUNDARY=0

set -u

[ "${CLAUDE_WORK_BOUNDARY:-1}" = "0" ] && exit 0
command -v jq >/dev/null 2>&1 || exit 0

input=$(cat)
cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
[ -n "$cmd" ] || exit 0

# Never record the bookkeeping tools themselves — that would be a loop.
case "$cmd" in
  *close-task.sh*|*checkpoint.sh*|*work-boundary.sh*|*precompact-guard.sh*) exit 0 ;;
esac

# Classification is substring matching, so a command that merely *mentions* an exec —
# grepping for one, echoing one into a test harness, writing one into a script — would
# be recorded as if it ran. Caught in testing: piping a JSON payload containing
# "mxcli exec" into this very hook logged a phantom exec. Skip commands that are
# plainly talking about the thing rather than doing it.
case "$cmd" in
  echo*|printf*|cat\ *|grep*|rg\ *|*'| '*grep*|*'<<'*|*--help*|*--dry-run*) exit 0 ;;
esac

# Classify. Each pattern names the write it owes, in the words close-task.sh will print.
what=""
case "$cmd" in
  # Mendix CLI route. A gate run is a boundary only when it PASSED; the evidence is the line
  # bin/mendix-gate.sh appends to docs/progress/GATE-LOG.tsv (time row gate result seconds), read
  # below once the project root is known, never this hook's own record (guard rule 6).
  # `bin/row.sh apply` saves the row and runs the check gate itself, so it is judged the same way.
  # An MCP apply/(save!) is not a Bash call; the gate run that follows it is what is seen here.
  *mendix-gate.sh*|*"row.sh apply"*)
      what="__GATE_LOG__" ;;
  *"mxcli exec"*|*"bin/exec.sh"*|*"mxcli -p"*" -c "*)
      what="mxcli exec ran → owes a docs/BUILD-LOG.md entry (what it did · exec · mxbuild · SP after)" ;;
  *--mcp*)
      what="MCP write session → owes a docs/BUILD-LOG.md entry; note it was MCP, not CLI" ;;
  *gate-check.sh*)
      what="gate-check ran → owes a build-plan position update (and PROJECT.md if it was a gate decision)" ;;
  *"docker check"*|*"/mx check"*|*"modeler/mx"*)
      what="mxbuild/mx check ran → owes the result on the BUILD-LOG entry for the script it validated" ;;
  *"git commit"*)
      what="commit made → work boundary; checkpoint if the task is closed" ;;
  *check-root-clean.sh*)
      what="root-clean check ran → stage may be closable; confirm artifacts are in their folders" ;;
  *verify-module.sh*)
      what="verify-module.sh ran → owes a finding-disposition.md pass (route findings via close-the-loop.md to docs/improvement-register.md, name what didn't run)" ;;
  *review-module.sh*)
      what="review-module.sh ran → owes a finding-disposition.md pass (route findings via close-the-loop.md to docs/improvement-register.md, name what didn't run)" ;;
  *journey-runner.js*)
      what="journey-runner.js ran → owes a finding-disposition.md pass (route findings via close-the-loop.md to docs/improvement-register.md, name what didn't run)" ;;
  *design-audit.js*)
      what="design-audit.js ran → owes a finding-disposition.md pass (route findings via close-the-loop.md to docs/improvement-register.md, name what didn't run)" ;;
esac
[ -n "$what" ] || exit 0

# Resolve the project root the same way close-task.sh does.
cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
[ -n "$cwd" ] && cd "$cwd" 2>/dev/null
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$(pwd)

# Mendix CLI gate: owe a write only for a PASS the gate itself logged just now (the log was
# written in the last 2 minutes and its newest line says PASS). A failed gate, or a command that
# never reached the gate, owes nothing yet: the row is not done.
if [ "$what" = "__GATE_LOG__" ]; then
  glog="$root/docs/progress/GATE-LOG.tsv"
  # mtime in epoch seconds, BSD stat then GNU stat (`find -newermt "-120 seconds"` is GNU only: on macOS it
  # errored, the test was empty and the hook never fired; review 2026-11-27, same order as bin/lib/portable.sh)
  g_mt=$(stat -f%m "$glog" 2>/dev/null || stat -c%Y "$glog" 2>/dev/null) || exit 0
  case "$g_mt" in ''|*[!0-9]*) exit 0 ;; esac
  [ $(( $(date +%s) - g_mt )) -le 120 ] || exit 0
  last=$(tail -1 "$glog" 2>/dev/null | tr -d '\r')
  [ "$(printf '%s' "$last" | cut -f4)" = "PASS" ] || exit 0
  g_row=$(printf '%s' "$last" | cut -f2); g_gate=$(printf '%s' "$last" | cut -f3)
  case "$g_gate" in
    build) what="mendix-gate build PASS (row ${g_row:--}) → module close or release: owes the build-plan rows set to built and the Step commit; a release package path goes in PROJECT.md" ;;
    *)     what="mendix-gate $g_gate PASS (row ${g_row:--}) → owes the row's Step <n> commit and one line in docs/progress/METRICS.md (row · start · end · gate · loops)" ;;
  esac
fi

mkdir -p "$root/.claude" 2>/dev/null || exit 0
ledger="$root/.claude/.pending-writes"

# Don't let a repeated command inflate the ledger past its last entry.
last=$(tail -1 "$ledger" 2>/dev/null | cut -f2-)
[ "$last" = "$what" ] && exit 0

printf '%s\t%s\n' "$(date '+%H:%M')" "$what" >> "$ledger" 2>/dev/null || exit 0

# Nudge the model, not just the user: additionalContext is the half that reaches it.
n=$(grep -c . "$ledger" 2>/dev/null); n=${n:-0}
every=${CLAUDE_BOUNDARY_NUDGE_EVERY:-4}
[ "$n" -eq 1 ] || [ $(( n % every )) -eq 0 ] || exit 0

if [ "$n" -eq 1 ]; then
  msg="Work-boundary ledger opened: 1 write owed."
else
  msg="Work-boundary ledger: $n writes owed. Close the loop at the next boundary."
fi

ctx="A work boundary just occurred and $n write(s) are now owed on disk (.claude/.pending-writes): ${what}. Do NOT interrupt an in-progress edit for this. But at the next natural stopping point — the current step verified, the topic about to change, or before any compaction — run \`__CLAUDE_BIN__/close-task.sh\`, route each owed item using the table it prints (route by lifespan and audience: transferable lesson -> toolkit skill; decision-with-why -> PROJECT.md; applied and gated row -> its Step commit + one docs/progress/METRICS.md line; Mendix CLI trap -> docs/progress/FINDINGS.md + one CHANGELOG-HAM.md line; plan movement -> architecture/build-plan.md; how-we-work -> memory; unclear -> checkpoint Narrative prefixed UNFILED:, never a new folder), then \`checkpoint.sh --write\`, commit, and \`close-task.sh --done\`. File nothing you have not verified."

jq -n --arg m "$msg" --arg c "$ctx" \
  '{systemMessage: $m,
    hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $c}}'
exit 0
