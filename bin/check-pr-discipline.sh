#!/usr/bin/env bash
# check-pr-discipline.sh — does this pull request bring its line in CHANGELOG-HAM.md?
#
#   bin/check-pr-discipline.sh [<base-ref>]     # default origin/main
#
# WHY. CLAUDE.md "Changelog and contributions": every user-visible change appends its line in the same commit. In the old
# toolkit that was on trust, until three of five open pull requests had no line (2026-09-01).
#
# It reads the commits from the merge base to HEAD, committed work only.
#   FAIL  a file a project uses was added or changed (agents/ bin/ pipelines/ project-bin/ skills/ templates/) and no dated
#         line was added to CHANGELOG-HAM.md (added minus removed). Deleting files owes nothing here. Nor do the lists of bin/lib/ that only
#         this repository's own checks read. No user can see the change (a comment, a typo)? Say so in a commit message,
#         on a line of its own:  No-changelog: <reason>
#   WARN  a new line that is not at the bottom of the file, or has no fourth part: the reason and the project that
#         found it. Never a failure: whether a credit is right is for the reviewer.
# Not taken over from the old toolkit: its check on BUG numbers. This repository has no numbered bug log.
#
# Field run 2026-12-28: the last 15 merged pull requests here: 0 FAIL, 0 WARN. The 136 commits on main before them: 0 FAIL,
# 52 with a WARN, 51 of them because the line went in above the bottom.
# Exit: 0 fine, warnings included · 1 the line is missing · 2 could not compare, which is not a pass
set -uo pipefail
BASE="${1:-origin/main}"; LOG=CHANGELOG-HAM.md
cd "$(git rev-parse --show-toplevel 2>/dev/null || echo .)" || exit 2
MB="$(git merge-base "$BASE" HEAD 2>/dev/null)" || {
  echo "check-pr-discipline: no merge base with '$BASE', nothing compared. Fix: git fetch origin main (in CI: fetch-depth: 0)" >&2; exit 2; }
gitd() { git -c core.quotePath=false diff --no-color --no-ext-diff --no-renames "$@"; }
CHANGED="$(gitd --name-status "$MB" HEAD)" || { echo "check-pr-discipline: git diff failed, nothing compared" >&2; exit 2; }
[ -n "$CHANGED" ] || { echo "check-pr-discipline: no commits with changes since $BASE, nothing compared (uncommitted work does not count)" >&2; exit 2; }

OWES="$(printf '%s\n' "$CHANGED" | awk -F'\t' '
  $1 == "D" || $2 ~ /^bin\/lib\/(parity\.tsv|cut-names\.txt|dead-link-regions\.txt)$/ { next }
  $2 ~ /^(agents|bin|pipelines|project-bin|skills|templates)\// { print $2 }')"
ADDED="$(gitd -U0 "$MB" HEAD -- "$LOG" | grep -E '^\+20[0-9][0-9]-[0-9][0-9]-[0-9][0-9].* \| ' | cut -c2-)"
# An edited or moved old line is one line out and one in: no new entry.
OLD="$(gitd -U0 "$MB" HEAD -- "$LOG" | grep -cE '^-20[0-9][0-9]-[0-9][0-9]-[0-9][0-9].* \| ')"
NEW=$(( $(printf '%s' "$ADDED" | grep -c .) - OLD )); [ "$NEW" -gt 0 ] || NEW=0
WHY="$(git log --no-merges --format=%B "$MB..HEAD" | sed -nE 's/^No-changelog:[[:space:]]*([^[:space:]].*)$/\1/p' | head -1)"

FAIL=0; WARN=0
warn() { WARN=$((WARN+1)); echo "WARN  $1"; [ -z "${GITHUB_ACTIONS:-}" ] || echo "::warning file=$LOG::$1"; }
if [ -n "$OWES" ] && [ "$NEW" = 0 ]; then
  if [ -n "$WHY" ]; then echo "  no changelog line, on purpose: $WHY"
  else
    FAIL=1
    echo "FAIL  files a project uses changed, and $LOG has no new line:"
    awk 'NR <= 20 { print "        " $0 } END { if (NR > 20) print "        ... " NR - 20 " more" }' <<<"$OWES"
    echo "      Fix: append a line at the bottom of $LOG:  YYYY-MM-DD | file | what changed | why, and the project that found it"
    echo "      Nothing a user can see? Put this in a commit message, on a line of its own:  No-changelog: <reason>"
  fi
fi
if [ -n "$ADDED" ]; then
  # A pure insertion (old count 0) before the last line of the old file. An edit of an old line is not a new entry.
  N="$(git show "$MB:$LOG" 2>/dev/null | awk 'END { print NR }')"
  MID="$(gitd -U0 "$MB" HEAD -- "$LOG" | awk -v n="${N:-0}" '
    /^@@ / { split($2, a, ","); mid = (a[2] == "0" && -a[1] < n); next }
    mid && /^\+20[0-9][0-9]-/ { c++ } END { print c + 0 }')"
  [ "$MID" = 0 ] || warn "$MID new changelog line(s) are not at the bottom of $LOG; new lines go at the bottom"
  SHORT="$(printf '%s\n' "$ADDED" | awk -F' [|] ' 'NF < 4 || $NF ~ /^[ \t]*$/ { c++ } END { print c + 0 }')"
  [ "$SHORT" = 0 ] || warn "$SHORT new changelog line(s) have no fourth part: why, and the project that found it"
fi
[ "$FAIL" = 0 ] || exit 1
echo "check-pr-discipline: $(printf '%s' "$OWES" | grep -c .) changed file(s) that owe a line, $NEW new line(s) in $LOG, $WARN warning(s)"
