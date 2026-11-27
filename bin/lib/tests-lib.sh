# bin/lib/tests-lib.sh — refresh a project's tests/lib.js (its copy of project-bin/journeys-lib.js), sourced by
# bin/init-project.sh and bin/sync-project.sh.
#
# WHY (third field build F4-1): init's re-run said "skip tests/lib.js (exists)" for a lib.js byte-identical to the
# previously shipped journeys-lib.js, so plan(), CONTROL, nav() and loginRefused arrived only by a hand copy, and
# Stage 6's step-count rule depends on plan(). A tests/lib.js whose SHA-256 (CR stripped) is one of the shipped
# versions listed in bin/lib/journeys-lib-shipped.txt was never edited, so it is replaced and the run says so.
# Anything else was edited in the project: left alone, with one warning naming the diff to read.
# Not the bin/ "clean tracked copy" rule: a project commits its own edits to tests/lib.js, and a committed edit
# is clean in git, so that rule would overwrite it.
# Keeping the list: every commit that changes project-bin/journeys-lib.js appends the OLD version's hash
# (tests/wave2/test-tests-lib-refresh.sh fails when a version in git history is missing from the list).
#
# mxtk_refresh_tests_lib <toolkit-root> <project-dir> [dry-run 0|1] [prefix]
#   prints one line when it did or would do something; returns 0 (refreshed, created or current), 3 (left alone).
_mxtk_tl_sha() { tr -d '\r' < "$1" | { sha256sum 2>/dev/null || shasum -a 256 2>/dev/null; } | awk '{print $1; exit}'; }
mxtk_refresh_tests_lib() {
  local tk="$1" pd="$2" dry="${3:-0}" pre="${4:-}" src dst h
  src="$tk/project-bin/journeys-lib.js"; dst="$pd/tests/lib.js"
  if [ ! -e "$dst" ]; then
    [ "$dry" = 1 ] && { echo "${pre}would create tests/lib.js"; return 0; }
    mkdir -p "$pd/tests"; cp "$src" "$dst"; echo "${pre}created tests/lib.js"; return 0
  fi
  [ "$(_mxtk_tl_sha "$dst")" = "$(_mxtk_tl_sha "$src")" ] && return 0
  h="$(_mxtk_tl_sha "$dst")"
  if [ -n "$h" ] && grep -qx "$h" "$tk/bin/lib/journeys-lib-shipped.txt" 2>/dev/null; then
    [ "$dry" = 1 ] && { echo "${pre}would refresh tests/lib.js (an earlier shipped journeys-lib.js, never edited)"; return 0; }
    cp "$src" "$dst"; echo "${pre}refreshed tests/lib.js (it was an earlier shipped journeys-lib.js, never edited)"; return 0
  fi
  echo "${pre}skip tests/lib.js: it differs from every shipped journeys-lib.js (edited in the project), left as is. Read: diff $dst $src"
  return 3
}
