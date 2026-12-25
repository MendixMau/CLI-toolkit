#!/usr/bin/env bash
# stage-guard.sh — PreToolUse hook on Bash: refuse the git commands that take another session's work along.
#
# WHY. Several agent sessions share one project folder, so one git index. "Name your paths, never `git add -A`" was text
# only, and a commit without paths takes whatever another session has staged (toolkit CLAUDE.md, "Committing in this clone").
#
# REFUSED, in the project's own git index only:
#   git add -A | --all | .       without a narrower path (`.` counts when it is the project folder or the repository root)
#   git commit -a | -am          always; so is a path that is the whole project (`git commit -- .`, `:/`, or only exclusions: `':!x'`)
#   git commit without paths     when files are staged that this same command did not stage. `-i <paths>` counts as none.
# THE WAY OUT: git add -- <your paths> && git commit -m "..." -- <your paths>. It leaves another session's files staged.
# ALSO NEVER REFUSED: git restore --staged, git reset, git stash. They are for your own files: this hook does not check whose
#   they touch, and the rule stays never to unstage or stash another session's work.
# NOT ITS BUSINESS: the first commit of a new repository; a commit that ends a merge, cherry-pick, revert or rebase, where git takes no paths;
#   another repository, a worktree or a GIT_INDEX_FILE (each has an index of its own).
# KNOWN MISSES: `git add -u`, `git add *`, `git commit -- *`, `:(glob)` paths, a command inside `bash -c`, `eval`, `$( )`, `timeout` or a script file, a folder or path it
#   cannot work out. Then it lets the command through: a guard rail, not a lock. It cannot know that files staged in an
#   earlier command are your own; naming the paths is the fix there too.
#
# OFF for a project: one line in PROJECT.md, the register, by a person:   Stage guard: off, <reason>
# Installed by the toolkit's bin/install-claude-permissions.sh (consent: --consent-check). Needs Python 3 and git; without
# them, or on input it cannot read, the command goes through. Exit: 0 go on, 2 refused (the reason is on stderr).
# It takes no proof of its own making: it reads the git index, nothing else.
set -u
IN="$(cat)"
case "$IN" in *git*add*|*git*commit*) ;; *) exit 0 ;; esac  # nearly every command stops here, without starting Python
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; ROOT="$(dirname "$D")"
grep -qsiE '^[-*>[:space:]]*Stage guard\**:[*[:space:]]*off([^[:alnum:]]|$)' "$ROOT/PROJECT.md" && exit 0
[ -f "$D/stage-guard.py" ] || { echo "stage-guard: no stage-guard.py beside $D/stage-guard.sh; run the toolkit's bin/sync-project.sh" >&2; exit 0; }
# The Store alias on Windows is a python3 that opens the Store, so skip it by path; then prove the candidate runs.
for PY in python3 python py; do  # portability-ok: this is the resolver
  case "$(command -v "$PY" 2>/dev/null)" in ""|*[Ww]indows[Aa]pps*) continue ;; esac
  "$PY" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1 || continue
  ERR="$(printf '%s' "$IN" | "$PY" "$D/stage-guard.py" "$ROOT" 2>&1 >/dev/null)"; RC=$?
  [ "$RC" = 2 ] && { printf '%s\n' "$ERR" >&2; exit 2; }
  [ "$RC" = 0 ] || echo "stage-guard: the check itself failed, so nothing was refused" >&2
  exit 0
done
exit 0
