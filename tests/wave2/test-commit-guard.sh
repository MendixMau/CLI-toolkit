#!/usr/bin/env bash
# Usage: bash tests/wave2/test-commit-guard.sh /path/to/project-bin/commit-guard.sh
#
# The git hooks that hold in any coding tool: a commit with model files needs a passing check newer than them, or a check
# that passes now; a push with model files stops while the newest full build is FAIL and in no other case (#28); a hook that
# was there runs first; core.hooksPath is reported, not written. The gate is a stand-in that writes the row the real one
# writes; the log lines are copied from a real run (Mendix CLI 0.9.0-beta, scratch app TryApp, 2026-12-23).
set -uo pipefail
GUARD="${1:?usage: test-commit-guard.sh /path/to/project-bin/commit-guard.sh}"
TK="$(cd "$(dirname "$GUARD")/.." && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/commit-guard.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
. "$TK/bin/lib/mendix-project-files.sh"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/       /'; }
HEAD_ROW="$(printf 'time\trow\tgate\tresult\tseconds')"
LOG=docs/progress/GATE-LOG.tsv
row() { printf '%s\t%s\t%s\t%s\t%s\n' "$2" "$3" "$4" "$5" 9 >> "$1/$LOG"; }
old() { find "$1" \( -name '*.mpr' -o -path '*/mprcontents/*' \) -type f -exec touch -t 202612231327.00 {} +; }
proj() {  # proj <dir> <app dir>: the guard, the stand-in gate (its verdict in .verdict), one committed model
  mkdir -p "$1/bin" "$1/docs/progress" "$1/$2/mprcontents/ab"; cp "$GUARD" "$1/bin/commit-guard.sh"
  cat > "$1/bin/mendix-gate.sh" <<'G'
#!/bin/sh
cd "$(dirname "$0")/.." || exit 2
echo "$1 $2 $MENDIX_PROJECT" >> .calls; rc=$(cat .verdict); r=PASS; [ "$rc" = 0 ] || r=FAIL
printf '%s\t%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$2" "$1" "$r" 8 >> docs/progress/GATE-LOG.tsv
echo "GATE $1 $r"; exit "$rc"
G
  echo 0 > "$1/.verdict"; printf '%s\n' "$HEAD_ROW" > "$1/$LOG"; printf '.calls\n.verdict\n%s\n' "$LOG" > "$1/.gitignore"
  echo a > "$1/$2/App.mpr"; echo a > "$1/$2/mprcontents/ab/u.mxunit"
  git -C "$1" init -q; git -C "$1" add -A; git -C "$1" commit -qm base; mxtk_hooks_ensure "$1" >/dev/null || true
}
calls() { [ -f "$1/.calls" ] && wc -l < "$1/.calls" | tr -d ' ' || echo 0; }
ci() { local d="$1"; shift; git -C "$d" add -A; out="$(git -C "$d" commit -m x "$@" 2>&1)"; }
n=0; change() { n=$((n+1)); echo "$n" > "$1/$2/App.mpr"; echo "$n" > "$1/$2/mprcontents/ab/u.mxunit"; }

for app in . app; do
  d="$WORK/p $app"; proj "$d" "$app"; echo "== pre-commit, .mpr in $app =="
  echo x > "$d/a.md"; ci "$d" && [ "$(calls "$d")" = 0 ] && ok "no model file: no check" || bad "plain commit" "$out"
  change "$d" $app; old "$d"; row "$d" "2026-12-23 13:27:46" 07 check PASS
  ci "$d" && [ "$(calls "$d")" = 0 ] && ok "a PASS row newer than the model is enough" || bad "fresh PASS row" "$out"
  change "$d" $app; ci "$d" && [ "$(calls "$d")" = 1 ] && grep -q "App.mpr$" "$d/.calls" && ok "an older PASS row: the check runs, passes, the commit goes on" || bad "stale row" "$out"
  change "$d" $app; echo 1 > "$d/.verdict"; ci "$d" && bad "errors: committed" "$out" || case "$out" in *"commit refused: the model has errors"*MODEL_UNVERIFIED_OK*) ok "errors: refused, with the way out" ;; *) bad "refusal text" "$out" ;; esac
  old "$d"; row "$d" "2026-12-23 13:27:46" 07 check FAIL; ci "$d" && bad "newest check FAIL: committed" "$out" || ok "newest check FAIL: refused although the row is newer"
  echo 2 > "$d/.verdict"; ci "$d" && bad "check cannot run: committed" "$out" || case "$out" in *"could not run here"*) ok "a check that cannot run is no pass" ;; *) bad "rc 2 text" "$out" ;; esac
  out="$(MODEL_UNVERIFIED_OK=1 git -C "$d" commit -m x 2>&1)" && case "$out" in *"MODEL_UNVERIFIED_OK=1: going on"*) ok "the override commits and says so" ;; *) bad "silent override" "$out" ;; esac || bad "override" "$out"
  echo 1 > "$d/.verdict"; change "$d" $app; echo y > "$d/a.md"; out="$(git -C "$d" commit -m x -- a.md 2>&1)" && ok "a commit by path without the model passes beside a broken model" || bad "path commit" "$out"
done

echo "== two apps =="
d="$WORK/two"; proj "$d" apps/A; mkdir -p "$d/apps/B"; echo b > "$d/apps/B/B.mpr"; change "$d" apps/A; old "$d"; row "$d" "2026-12-23 13:27:46" 07 check PASS
ci "$d" && [ "$(calls "$d")" = 2 ] && ok "a row does not name its app: both staged apps are checked" || bad "two apps: $(calls "$d") checks" "$out"

echo "== pre-push =="
d="$WORK/p app"; git init -q --bare "$WORK/r.git"; git -C "$d" remote add origin "$WORK/r.git"
push() { out="$(git -C "$d" push origin "$@" 2>&1)"; }
printf '%s\n' "$HEAD_ROW" > "$d/$LOG"; push HEAD:main && ok "no build row yet: the push goes" || bad "no build row" "$out"
echo 0 > "$d/.verdict"; ci "$d"; row "$d" "2026-12-23 13:29:06" M1 build FAIL
push HEAD:main && bad "failed build: pushed" "$out" || case "$out" in *"push refused"*"row M1"*MODEL_UNVERIFIED_OK*) ok "newest build FAIL: refused, with the way out" ;; *) bad "refusal text" "$out" ;; esac
push HEAD:refs/heads/new && bad "failed build, new branch: pushed" "$out" || ok "the same for a new branch"
out="$(MODEL_UNVERIFIED_OK=1 git -C "$d" push origin HEAD:refs/heads/save 2>&1)" && case "$out" in *MODEL_UNVERIFIED_OK=1*) ok "the override pushes and says so" ;; *) bad "silent" "$out" ;; esac || bad "override push" "$out"
row "$d" "2026-12-23 13:30:18" M1 build FAULT; push HEAD:main && ok "a build that could not run does not block" || bad "FAULT blocks" "$out"
row "$d" "2026-12-23 13:31:41" M1 build FAIL; echo z > "$d/a.md"; git -C "$d" commit -qm z -- a.md; push HEAD:main && ok "no model file in the push: it goes" || bad "docs push" "$out"
change "$d" app; ci "$d"; row "$d" "2026-12-23 13:32:41" M1 build PASS; push HEAD:main && ok "newest build PASS: it goes" || bad "PASS" "$out"

echo "== the hook that was there =="
d="$WORK/chain"; proj "$d" app; h="$d/.git/hooks"; rm -f "$h"/pre-*; printf '#!/bin/sh\necho mine >> "$(git rev-parse --show-toplevel)/.ran"; [ ! -e .no ]\n' > "$h/pre-commit"; printf '#!/bin/sh\ncat > .pushed\n' > "$h/pre-push"; chmod +x "$h"/pre-*; printf '.ran\n.pushed\n.no\n' >> "$d/.gitignore"
o="$(mxtk_hooks_ensure "$d" dry)"; [ ! -e "$h/pre-commit.pre-mxtk" ] && ok "dry: nothing written" || bad "dry wrote" "$o"
o="$(mxtk_hooks_ensure "$d")"; [ -x "$h/pre-commit.pre-mxtk" ] && [ -x "$h/pre-push.pre-mxtk" ] && case "$o" in *"kept as pre-commit.pre-mxtk"*) ok "kept and named" ;; *) bad "chain text" "$o" ;; esac || bad "not kept" "$o"
change "$d" app; ci "$d" && [ -s "$d/.ran" ] && [ "$(calls "$d")" = 1 ] && ok "both run on a commit" || bad "chain" "$out"
touch "$d/.no"; echo q > "$d/q"; ci "$d" && bad "its refusal is ignored" "$out" || ok "its refusal refuses"; rm "$d/.no"
git -C "$d" remote add origin "$WORK/r2.git"; git init -q --bare "$WORK/r2.git"; push HEAD:main; grep -q refs/heads/main "$d/.pushed" && ok "it still gets git's ref lines" || bad "stdin" "$out"
s="$(cat "$h"/pre-* | cksum)"; o="$(mxtk_hooks_ensure "$d")"; [ -z "$o" ] && [ "$(cat "$h"/pre-* | cksum)" = "$s" ] && ok "a second run is silent" || bad "second run" "$o"
printf '%s\n' "$MXTK_OLD_SECRET_HOOK" > "$h/pre-commit"; rm "$h/pre-commit.pre-mxtk"; mxtk_hooks_ensure "$d" >/dev/null; [ ! -e "$h/pre-commit.pre-mxtk" ] && grep -q commit-guard "$h/pre-commit" && ok "our earlier secret hook is replaced, not chained" || bad "old own hook"
d="$WORK/hp"; proj "$d" app; rm -f "$d"/.git/hooks/pre-*; git -C "$d" config core.hooksPath .husky; o="$(mxtk_hooks_ensure "$d")"
[ ! -e "$d/.husky" ] && [ "$(printf '%s\n' "$o" | grep -c 'core.hooksPath is set (.husky)')" = 2 ] && ok "core.hooksPath: reported, nothing written" || bad "hooksPath" "$o"

echo "commit-guard: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
