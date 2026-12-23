#!/usr/bin/env bash
# Usage: bash tests/wave2/test-secret-hook.sh /path/to/bin/sync-project.sh
#
# sync-project.sh and init-project.sh install a pre-commit hook that runs bin/check-staged-secrets.sh (through
# bin/commit-guard.sh). A staged .env value is refused, a clean commit passes; an existing hook runs first; core.hooksPath
# and a project in a subfolder get one line instead of a hook. The model checks: test-commit-guard.sh.
# The fake secret is made at run time, so no scanner flags this file.
set -uo pipefail
SYNC="${1:?usage: test-secret-hook.sh /path/to/bin/sync-project.sh}"
TK="$(cd "$(dirname "$SYNC")/.." && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/secret-hook.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny" MXTK_NODE=/bin/false MENDIX_MCP_PORT=1
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name t; git config --global user.email t@t
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -6 | sed 's/^/       /'; }
FAKE="fake$(od -An -N9 -tx1 /dev/urandom | tr -d ' \n')"

proj() {  # proj <dir>: an adopted project with the script and a local secret
  mkdir -p "$1/bin"; cp "$TK/project-bin/check-staged-secrets.sh" "$TK/project-bin/commit-guard.sh" "$TK/project-bin/_common.sh" "$TK/project-bin/mendix-serve.sh" "$1/bin/"
  printf '# PROJECT.md\n' > "$1/PROJECT.md"; printf '.env\n' > "$1/.gitignore"; printf 'API_TOKEN=%s\n' "$FAKE" > "$1/.env"
}
sync() { bash "$SYNC" "$@" 2>&1; }
refuses() {  # refuses <repo> <dir>: the secret is refused, by file name and never by value; a clean commit passes
  local out rc
  printf 'token: %s\n' "$FAKE" > "$2/notes.md"; git -C "$1" add -A
  out="$(git -C "$1" commit -m leak 2>&1)"; rc=$?
  [ $rc != 0 ] && case "$out" in *"$FAKE"*) false ;; *notes.md*) true ;; *) false ;; esac && ok "$3: a staged secret is refused, the value not shown" || bad "$3: secret (rc $rc)" "$(printf '%s' "$out" | sed "s/$FAKE/<value>/g")"
  printf 'clean\n' > "$2/notes.md"; git -C "$1" add -A
  out="$(git -C "$1" commit -m clean 2>&1)" && ok "$3: a clean commit passes" || bad "$3: clean commit" "$out"
}

echo "== no hook yet =="
d="$WORK/a b"; proj "$d"; git -C "$d" init -q; h="$d/.git/hooks/pre-commit"
out="$(sync "$d" --dry-run)"; [ ! -e "$h" ] && case "$out" in *"Would install: the pre-commit hook"*) true ;; *) false ;; esac && ok "--dry-run says so and writes nothing" || bad "dry run" "$out"
out="$(sync "$d")"; [ -x "$h" ] && ok "sync installs the hook" || bad "no hook" "$(printf '%s\n' "$out" | tail -4)"
refuses "$d" "$d" sync
b="$(cksum "$h" 2>/dev/null)"; out="$(sync "$d")"; [ -n "$b" ] && [ "$(cksum "$h")" = "$b" ] && case "$out" in *pre-commit*) false ;; *) true ;; esac && ok "a second sync is silent about it" || bad "second sync" "$(printf '%s\n' "$out" | grep pre-commit)"
# A setting that only looks like a secret by its name: refused, the message says the way out, and that way works.
url="https://sso$RANDOM.example.test/realm"; printf 'KEYCLOAK_URL=%s\n' "$url" >> "$d/.env"; printf 'sso: %s\n' "$url" > "$d/notes.md"; git -C "$d" add -A
out="$(git -C "$d" commit -m url 2>&1)"; rc=$?
[ $rc != 0 ] && case "$out" in *"git rm --cached"*) false ;; *"git restore --staged"*.env.example*) true ;; *) false ;; esac && ok "a non-secret is refused with both ways out" || bad "non-secret (rc $rc)" "$out"
printf 'KEYCLOAK_URL=%s\n' "$url" > "$d/.env.example"; git -C "$d" add -A
out="$(git -C "$d" commit -m url 2>&1)" && ok "published in .env.example, it passes" || bad "published value still refused" "$out"
printf 'token: %s\n' "$FAKE" >> "$d/notes.md"; git -C "$d" add -A
git -C "$d" commit -m leak >/dev/null 2>&1 && bad "the real secret passes beside a published value" || ok "the real secret is still refused"
git -C "$d" restore --staged notes.md; git -C "$d" cat-file -e :notes.md && ok "the remedy unstages a tracked file and does not delete it" || bad "restore --staged"
git -C "$d" checkout -q -- notes.md
rm "$d/bin/check-staged-secrets.sh" "$d/bin/commit-guard.sh"; echo x > "$d/x"; git -C "$d" add -A; git -C "$d" commit -qm x >/dev/null 2>&1 && ok "a checkout without the script can commit" || bad "script absent blocks the commit"

echo "== left alone, one line printed =="
for how in hookspath subfolder nogit; do
  d="$WORK/$how"; proj "$d"; top="$d"; pre=""
  case $how in
    hookspath) git -C "$d" init -q; git -C "$d" config core.hooksPath .husky ;;
    subfolder) top="$WORK/mono"; mkdir "$top"; mv "$d" "$top/sub"; d="$top/sub"; pre=sub/; git -C "$top" init -q ;;
  esac
  hk="$top/.git/hooks/pre-commit"; b="$(cat "$hk" 2>/dev/null)"; out="$(sync "$d")"
  line="$(printf '%s\n' "$out" | grep -c -e "${pre}bin/commit-guard.sh\\\\*\" pre-commit || exit 1" -e 'no check at commit time')"
  [ "$(cat "$hk" 2>/dev/null)" = "$b" ] && [ ! -e "$d/.husky/pre-commit" ] && [ "$line" = 1 ] && ok "$how: nothing written, one line" || bad "$how: $line line(s)" "$(printf '%s\n' "$out" | grep -i secret)"
  if [ $how = subfolder ]; then  # the printed line works: paths are taken from the project folder
    printf '#!/bin/sh\n%s\n' "$(printf '%s\n' "$out" | sed -n 's/.*pre-commit hook: //p' | head -1)" > "$hk"; chmod +x "$hk"; refuses "$top" "$d" "printed line, project in a subfolder"
  fi
done

echo "== init =="
d="$WORK/fresh"; mkdir "$d"; git -C "$d" init -q; out="$(bash "$TK/bin/init-project.sh" "$d" </dev/null 2>&1)"
[ -x "$d/.git/hooks/pre-commit" ] && ok "init installs the hook" || bad "init" "$(printf '%s\n' "$out" | tail -4)"

echo "secret-hook: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
