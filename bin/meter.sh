#!/usr/bin/env bash
# meter.sh — what a build cost, per stage: the number every lean change is judged by.
#
#   bin/meter.sh <project-dir> [--transcripts <dir|file>...] [--json]
#                [--until <commit>] [--mark start|row|s5|release=<commit>] [--break MIN] [--no-baseline]
#
# THREE SOURCES, each optional, each printed with its denominator or as NOT AVAILABLE:
#   1. WALL CLOCK PER PHASE, from the project's git log. Phases: P-4 (to the first model-row
#      commit), Stage 5, Stage 6 first release, after release (judges, QA, visual, CRs). Boundaries
#      come from commit subjects (the regexes at the top of bin/lib/meter.py, captured from 12
#      field builds; the first GATE-LOG.tsv line stands in for a missing row subject). Every
#      boundary prints the commit it chose; a wrong pick is fixed with --mark, never guessed.
#      Minutes are summed commit gaps; a gap over --break (default 120) is a session break and is
#      counted separately, not as work. Work before a session's first commit is invisible to git,
#      so later rounds are under-counted. --until cuts the history (later commits are not this build).
#   2. TRANSCRIPTS (Claude Code JSONL, streamed line by line; a directory means every *.jsonl
#      under it and every *.output in it): tool calls by tool and Bash class, file-write calls
#      (Write/Edit, or a Bash call whose main job is a heredoc / python writer / sed -i / echo >),
#      output tokens and cache-read tokens summed once per message.id at the max of its records
#      (skills/measured-claims.md §7) and once across files (a tool_use id seen in an earlier file
#      is skipped too, so a copied or resumed transcript is not counted twice), model / idle /
#      wait-poll time, and skill files read (Read, or a skills/*.md argument, quoted or not, of
#      cat/sed/head/tail/less/grep/awk; a path inside a heredoc or an echo is not a read). Each call
#      is also bucketed into the git phase its timestamp falls in.
#      WAIT/POLL = time from tool_use to result of a Bash call matching `sleep N`, `pgrep`, or
#      `while|until ...; do` (not `while read`), or of a TaskOutput/BashOutput/Monitor/TaskStop call,
#      as a % of the transcript span (first to last record).
#   3. BASELINE WORDS loaded, from bin/render-routing.sh --check of this toolkit.
#
# PRODUCER of the transcripts: the Claude Code harness, ~/.claude/projects/<slug>/*.jsonl and
# <session>/subagents/agent-*.jsonl. Other harnesses leave none: that part prints NOT AVAILABLE.
# Field run and method: skills/measured-claims.md "Measuring a build". Reads only; exit 0, or 1 on a usage error.
# Bash 3.2 + Python 3 (stdlib) via lib/portable.sh.
set -u
TOOLKIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib/portable.sh
. "$TOOLKIT_ROOT/bin/lib/portable.sh"
case "${1:-}" in
  ''|-h|--help) sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; [ -n "${1:-}" ]; exit $? ;;
esac
require_py
"$PY" "$TOOLKIT_ROOT/bin/lib/meter.py" --toolkit "$TOOLKIT_ROOT" "$@" || exit 1
