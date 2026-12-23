#!/usr/bin/env bash
# Usage: bash tests/wave2/test-stage-guard.sh /path/to/project-bin/stage-guard.sh
#
# The hook that stops an agent from taking another session's work along: `git add -A` / `.`, `git commit -a`, and a commit
# without paths while something is staged that the command did not stage. The ways out always pass (guard rule 7), and so do
# other repositories, merges and first commits. Commands captured from real sessions are replayed (fixtures/stage-guard).
# How the hook gets into a project: test-stage-guard-wiring.sh.
set -uo pipefail
GUARD="${1:?usage: test-stage-guard.sh /path/to/project-bin/stage-guard.sh}"
TK="$(cd "$(dirname "$GUARD")/.." && pwd)"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures/stage-guard"
. "$TK/bin/lib/portable.sh"; require_py
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/stage-guard.XXXXXX")" && pwd -P)"; trap 'rm -rf "$WORK"' EXIT
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/       /'; }
# hook <command> [cwd]: runs the guard of project $P on the captured payload, with this command and folder in it
hook() {
  err="$("$PY" - "$FX/pretooluse.json" "$1" "$(native_path "${2:-$P}")" <<'E' | bash "$P/bin/stage-guard.sh" 2>&1 >/dev/null
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8")); d["tool_input"]["command"] = sys.argv[2]; d["cwd"] = sys.argv[3]
sys.stdout.write(json.dumps(d))
E
)"; rc=$?
}
no()  { hook "$@"; [ "$rc" = 2 ] && ok "refused: $1" || bad "not refused (exit $rc): $1" "$err"; }
go()  { hook "$@"; [ "$rc" = 0 ] && ok "passes: $1" || bad "refused (exit $rc): $1" "$err"; }
proj() {  # proj <project dir> <app dir under it>
  mkdir -p "$1/bin" "$1/$2/mprcontents" "$1/docs"; cp "$GUARD" "$(dirname "$GUARD")/stage-guard.py" "$1/bin/"; echo a > "$1/$2/App.mpr"; echo a > "$1/a.md"; echo a > "$1/docs/d.md"
}

for layout in . app; do
  P="$WORK/p $layout"; proj "$P" "$layout"; g() { git -C "$P" "$@"; }
  echo "== .mpr in $layout =="
  g init -q; go 'git add -A && git commit -m "first commit"'
  g add -A; g commit -qm base; echo b >> "$P/a.md"
  for c in 'git add -A' 'git add --all' 'git add .' 'git add :/' 'git -C "$PWD/." add -A' 'cd docs && git add -A' 'git status; git add -A; git commit -m x' 'if true; then git add -A; fi' 'git commit -am x' 'git commit -qam "x y"' 'git commit -a --amend --no-edit' 'git commit -m x -- .' 'git commit -m x :/' 'git commit -m x -- a.md ":(top)"' 'git commit -m x -- "$PWD"' 'cd docs && git commit -m x ..' 'git commit -i -m x .' 'git commit -m x -- ":!a.md"' 'cd docs && git commit -m x ":^x"' 'git commit -m x -- ":/!a.md"' 'git commit -m x -- ":(top,exclude)x" ":!a.md"' 'git add -A ":!x"' 'git add ":(exclude)x"'; do no "$c"; done
  for c in 'git add a.md' 'git add -A docs' 'cd docs && git add .' 'git add -n .' 'git commit -m "no git add -A here"' 'git add a.md && git commit -m x' 'cd docs && git commit -m x -- .' 'git commit -m x :/docs' 'git commit -m x -- docs ":!docs/d.md"' 'git commit -m x -- docs ":/!docs/d.md"' 'git commit -m x -- ":/a.md"' 'git add -A docs ":!docs/d.md"' 'git log -3'; do go "$c"; done
  # Another session has staged a file.
  echo t > "$P/theirs.md"; g add theirs.md
  no 'git commit -m x'; case "$err" in *theirs.md*'git commit -m "..." -- <paths>'*) ok "it names the file and the way out" ;; *) bad "message" "$err" ;; esac
  no 'git add a.md && git commit -m x'; no 'git commit --amend --no-edit'; no 'git commit -i -m x -- a.md'; no 'git reset --soft HEAD && git commit -m x'
  for c in 'git stash -k' 'git stash --keep-index' 'git stash push -kq' 'git stash push -- a.md' 'git stash -p' 'git stash list' 'git stash; git stash pop'; do no "$c && git commit -m x"; done
  for c in 'git stash' 'git stash -u' 'git stash push -m "my work"' 'git stash save my work' 'git stash --staged' 'git stash push -- theirs.md'; do go "$c && git commit -m x"; done
  no 'git add $FILES; git commit -m x; git add -A'; case "$err" in *"stages every"*) ok "a path it cannot work out: the commit passes, and it reads on" ;; *) bad "unknown path" "$err" ;; esac
  for c in 'git commit -m x -- a.md' 'git commit -m x a.md' 'git add a.md && git commit -m "x" -- a.md' 'git restore --staged theirs.md' 'git restore --staged .' 'git reset' 'git stash' 'git restore --staged theirs.md; git commit -m x' 'git reset -q; git add a.md; git commit -m x' 'git add theirs.md a.md; git commit -m x' 'git commit --amend --only -m x' 'git commit --dry-run' 'GIT_INDEX_FILE=/tmp/i git commit -m x' 'git add $FILES; git commit -m x'; do go "$c"; done
  # The advice works: the commit takes the named file and leaves the other one staged.
  g commit -qm x -- a.md; [ "$(g show --name-only --format= HEAD)" = a.md ] && [ "$(g diff --cached --name-only)" = theirs.md ] && ok "a commit by path leaves the other session's file staged" || bad "advice" "$(g status --short)"
done

echo "== a merge, other repositories, a project inside a larger repository =="
g rev-parse HEAD > "$P/.git/MERGE_HEAD"; go 'git commit -m "Merge main"'; no 'git commit -am "Merge main"'
case "$err" in *"git add -- <the files you resolved>"*) ok "in a merge the advice is one git accepts" ;; *) bad "merge advice" "$err" ;; esac; rm "$P/.git/MERGE_HEAD"
O="$WORK/other"; git init -q "$O"; echo o > "$O/o"; git -C "$O" add o; git -C "$O" commit -qm o; echo p > "$O/p"; git -C "$O" add p
go "cd \"$O\" && git add -A && git commit -m x"; go "(cd \"$O\"; git add -A)"; no "(cd \"$O\"; ls); git add -A"; go 'git add -A' "$O"; go 'cd "$NOWHERE_SET"; git add -A'
g worktree add -q "$WORK/wt" 2>/dev/null; go 'git add -A && git commit -m x' "$WORK/wt"
L="$WORK/large"; P="$L/apps/one"; proj "$P" app; git init -q "$L"; git -C "$L" add -A; git -C "$L" commit -qm base
no 'git add .'; no 'git add -A'; no 'git add ../..'; go 'git add app'

echo "== the PROJECT.md line, and input it cannot read =="
printf 'Stage guard: on\nWe discussed Stage guard: off\n' > "$P/PROJECT.md"; no 'git add -A'
printf -- '- **Stage guard:** off, one person works here\n' > "$P/PROJECT.md"; go 'git add -A'; rm "$P/PROJECT.md"
go "echo 'no closing quote; git add -A"
out="$(printf 'git add -A, not JSON' | bash "$P/bin/stage-guard.sh" 2>&1)"; rc=$?; [ "$rc" = 0 ] && case "$out" in *"nothing was refused"*) ok "no JSON: passes and says so" ;; *) bad "silent" "$out" ;; esac || bad "no JSON: exit $rc" "$out"

echo "== captured commands =="
P="$WORK/p app"; g reset -q --hard; mkdir -p "$P/scripts" "$P/tests"; n=0
replay() {  # replay <clean|other>
  while IFS="$(printf '\t')" read -r i want; do
    want="${want%$'\r'}"; n=$((n+1)); hook "$("$PY" -c 'import json,sys; sys.stdout.buffer.write(json.loads(open(sys.argv[1],encoding="utf-8").readlines()[int(sys.argv[2])])["command"].replace("@PROJECT@", "\"%s\"" % sys.argv[3]).encode())' "$FX/commands.jsonl" "$i" "$(native_path "$P")")"
    case "$rc:$err" in 0:*) got=- ;; 2:*"git add "*"stages every"*) got=add ;; 2:*"commit -a"*) got=commit ;; 2:*"names no paths"*) got=staged ;; *) got="exit $rc $err" ;; esac
    [ "$got" = "$want" ] && ok "$1 index, command $((i+1)): $got" || bad "$1 index, command $((i+1))" "want $want, got $got"
  done <<EOF
$("$PY" -c 'import json,sys
for i, l in enumerate(open(sys.argv[1], encoding="utf-8")): print(i, json.loads(l)[sys.argv[2]] or "-", sep="\t")' "$FX/commands.jsonl" "$1")
EOF
}
replay clean; echo t > "$P/theirs.md"; g add theirs.md; replay other
[ "$n" = 22 ] && ok "all 11 were replayed twice" || bad "replayed $n of 22"

echo; echo "test-stage-guard: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
