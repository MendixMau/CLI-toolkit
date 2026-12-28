#!/usr/bin/env bash
# bin/commit-guard.sh pre-commit | pre-push — the checks git itself runs, so they hold in any coding tool and for a person.
#
# WHY. "Check after every row, never push a broken build" was a rule in a text file plus Claude Code settings. Codex,
# Cursor, Studio Pro or a terminal commits past both. .git/hooks/ calls this script (installed by the toolkit's
# init-project.sh and sync-project.sh; bin/lib/mendix-project-files.sh, mxtk_hooks_ensure).
#
# pre-commit  1. bin/check-staged-secrets.sh, on every commit.
#             2. A commit with model files (*.mpr, mprcontents/) needs a passing `bin/mendix-gate.sh check`: the newest check
#                row of docs/progress/GATE-LOG.tsv is PASS and no staged model file, nor the .mpr, changed after it. No such
#                row: the hook runs the check itself (seconds) and goes by that. FAIL, or the check cannot run: refused.
#                Several apps under apps/: a log row does not name its app, so each staged app is checked.
#                In small-app mode the commit of docs/trace.md also prints what the hand-over still owes (a note, no refusal).
#             3. Warns, never refuses, when tests/ still names a text that the commit removes from the model (bin/copy-check.js).
# pre-push    A push with model files is refused while the newest `build` row is FAIL. No build row yet, or a build older
#             than the model: allowed, because a session must be able to push its branch (#28); the full build is owed at
#             module close. bin/gate-check.sh judges that, not this hook.
#
# MODEL_UNVERIFIED_OK=1 git commit ... (or git push) lets one through and says so. Say it in the chat too.
# Reads: docs/progress/GATE-LOG.tsv (written by bin/mendix-gate.sh on every gate run). Exit: 0 go on, 1 refused.
set -u
mode="${1:-}"
root="$(cd "$(dirname "$0")/.." && pwd)"
top="$(cd "$(git rev-parse --show-toplevel)" && pwd)" || exit 1
glog="$root/docs/progress/GATE-LOG.tsv"
say() { echo "$mode: $*" >&2; }
rel=""; [ "$top" = "$root" ] || rel="${root#"$top"/}/"
model_files() { grep -E '\.mpr$|(^|/)mprcontents/' | grep "^$rel" || true; }  # top-relative paths on stdin
newest() { [ -f "$glog" ] && tr -d '\r' < "$glog" | awk -F'\t' -v g="$1" '$3 == g { r = $0 } END { if (r != "") print r }'; }
override() {
  [ "${MODEL_UNVERIFIED_OK:-0}" = 1 ] || return 1
  say "MODEL_UNVERIFIED_OK=1: going on with a model that $1."
}

case "$mode" in
pre-commit)
  [ ! -f "$root/bin/check-staged-secrets.sh" ] || bash "$root/bin/check-staged-secrets.sh" || exit 1
  files="$(git -c core.quotePath=false diff --cached --name-only --no-renames | model_files)"
  # Small-app mode: the commit that brings docs/trace.md (the last hand-over document) says what is still owed. Never refused.
  if [ -f "$root/bin/judge-state.py" ] && git diff --cached --name-only --relative="$rel" | grep -qx 'docs/trace.md' \
     && grep -q '^handover_note()' "$root/bin/mendix-gate.sh" 2>/dev/null; then
    (unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE; sh "$root/bin/mendix-gate.sh" handover) >&2 </dev/null || true
  fi
  [ -n "$files" ] || exit 0
  # Tests that still assert a text this commit removes from the model: named, never refused (bin/copy-check.js).
  if [ -f "$root/bin/copy-check.js" ] && command -v node >/dev/null 2>&1; then node "$root/bin/copy-check.js" 2>&1 | grep -vE 'none asserted in|no commit yet' >&2 || true; fi
  override "has no passing check" && exit 0
  gate="$root/bin/mendix-gate.sh"
  [ -f "$gate" ] || { say "no bin/mendix-gate.sh here, so the model is not checked (the toolkit's bin/sync-project.sh installs it)"; exit 0; }
  if [ -n "$(cd "$top" && git -c core.quotePath=false diff --name-only | model_files | head -1)" ]; then
    say "warning: more model changes are on disk than in this commit. The check covers the files on disk."
  fi
  apps="$(printf '%s\n' "$files" | sed -E 's#(^|/)mprcontents/.*#\1#; s#[^/]*\.mpr$##; s#/$##' | sort -u)"
  many=0; for m in "$root"/*.mpr "$root"/app/*.mpr "$root"/apps/*/*.mpr; do [ ! -f "$m" ] || many=$((many+1)); done

  row="$(newest check)"
  if [ "$many" -le 1 ] && [ "$(printf '%s' "$row" | cut -f4)" = PASS ]; then
    t="$(printf '%s' "$row" | cut -f1)"; ref="$(mktemp "${TMPDIR:-/tmp}/commit-guard.XXXXXX")"
    stamp="$(printf '%s' "$t" | tr -d ':-' | tr -d ' ')"   # 20261223131500 -> touch -t 202612231315.00
    if touch -t "${stamp%??}.${stamp#????????????}" "$ref" 2>/dev/null; then
      new=""
      while IFS= read -r f; do [ ! "$top/$f" -nt "$ref" ] || { new="$f"; break; }; done <<< "$files"
      for m in "$root"/*.mpr "$root"/app/*.mpr "$root"/apps/*/*.mpr; do [ ! "$m" -nt "$ref" ] || new="$m"; done
      rm -f "$ref"
      [ -n "$new" ] || exit 0
    fi
    rm -f "$ref"
  fi

  while IFS= read -r a; do
    mpr=""; for m in "$top${a:+/$a}"/*.mpr; do [ ! -f "$m" ] || { mpr="$m"; break; }; done
    [ -n "$mpr" ] || continue  # the whole app is being removed
    say "no passing check since ${mpr#"$root"/} changed, running bin/mendix-gate.sh check"
    out="$(unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE; MENDIX_PROJECT="$mpr" sh "$gate" check commit 2>&1 </dev/null)"; rc=$?
    [ "$rc" = 0 ] && continue
    printf '%s\n' "$out" | tail -30 >&2
    if [ "$rc" = 1 ]; then say "commit refused: the model has errors. Fix them, save, commit again."
    else say "commit refused: the check could not run here (above). Fix that, then commit again."; fi
    say "Only if the person says so for this commit: MODEL_UNVERIFIED_OK=1 git commit ..."
    exit 1
  done <<< "$apps"
  exit 0 ;;

pre-push)
  row="$(newest build)"
  case "$(printf '%s' "$row" | cut -f4)" in FAIL|PROJECT-LOST) ;; *) exit 0 ;; esac
  z='^0+$'; hit=""
  while read -r _ lsha _ rsha; do
    [ -n "${lsha:-}" ] && ! [[ "$lsha" =~ $z ]] || continue
    if ! [[ "$rsha" =~ $z ]] && git cat-file -e "$rsha^{commit}" 2>/dev/null; then f="$(git -c core.quotePath=false diff --name-only "$rsha" "$lsha")"
    else f="$(git -c core.quotePath=false log --name-only --format= "$lsha" --not --remotes)"; fi
    [ -z "$(printf '%s\n' "$f" | model_files | head -1)" ] || { hit=1; break; }
  done
  [ -n "$hit" ] || exit 0
  override "failed its last full build" && exit 0
  say "push refused: the newest full build failed ($(printf '%s' "$row" | cut -f1), row $(printf '%s' "$row" | cut -f2))."
  say "Fix it and run: bin/mendix-gate.sh build <row>. To save unfinished work on a branch, if the person agrees: MODEL_UNVERIFIED_OK=1 git push ..."
  exit 1 ;;

*) echo "usage: bin/commit-guard.sh pre-commit | pre-push   (called by .git/hooks)" >&2; exit 2 ;;
esac
