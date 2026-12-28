#!/usr/bin/env bash
# test-demo-login-tiles.sh: demo sign-in tiles stay on the builder's machine, and a build that leaves it refuses them.
#   T1-T5  bin/demo-login-tiles.sh in both layouts: written, git-ignored first, no password printed or in the page,
#          strict check fails, --remove gives the page back byte for byte
#   T6-T8  nothing read is not a pass; a password file in git fails; no DEMO_PW, no change
#   T9-T11 mendix-gate.sh: `build release` and `build <row> --keep` refuse before the build; a plain build does not
#   T12    the package itself: a zip and a folder with the tile files FAIL (exit 3) and the gate deletes the package
#   T13    a project without tiles: the same verdict as before
#   T14    ts-sync.sh push refuses
#   T15    which repository answers: none yet, app/ its own (ignored by the outer one or not), git gives an error. Each case ends
#          with a real `git add -A` in every repository, and the names it staged are read
#   T16    a loader that was committed is named by the plain check
# Input: fixtures/demo-login-tiles/login.html, a sign-in page of a trial app (Mendix 11.18), and the captured package
# configuration of fixtures/release-strip. Names and passwords are invented. No CLI and no app: the build is a stand-in.
#
# Usage: bash tests/wave2/test-demo-login-tiles.sh [path-to-project-bin]
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; BIN="${1:-$HERE/../../project-bin}"; BIN="$(cd "$BIN" && pwd)"
FX="$HERE/fixtures"; W="$(mktemp -d "${TMPDIR:-/tmp}/tiles.XXXXXX")"; trap 'rm -rf "$W"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
P=0; F=0; ok() { P=$((P+1)); echo "  ok   $1"; }; bad() { F=$((F+1)); echo "  FAIL $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -12 | sed 's/^/       /'; return 0; }
PY=""; for c in python3 python; do "$c" -c 'import sys; sys.exit(sys.version_info[0] != 3)' 2>/dev/null && { PY=$c; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "FAIL: no Python 3, nothing was tested"; exit 1; }
PW='Demo-a</script>"b'"'"'7q'
mk() {  # mk <name> <app folder: . or app>
  local r="$W/$1" a; a="$r/$2"; mkdir -p "$r/bin" "$r/tests" "$a/theme/web" "$a/deployment/web" "$a/mprcontents"
  cp "$BIN"/demo-login-tiles.sh "$BIN"/mendix-gate.sh "$BIN"/mendix-bin.sh "$BIN"/mendix-java.sh "$r/bin/" 2>/dev/null
  cp "$FX/demo-login-tiles/login.html" "$a/theme/web/"; cp "$FX/demo-login-tiles/login.html" "$a/deployment/web/"; : > "$a/App.mpr"
  printf '{"clerk":"clerk.ann","lead":"lead.ben","again":"clerk.ann"}\n' > "$r/tests/users.json"; printf 'node_modules/\r\n' > "$r/.gitignore"
  ( cd "$r" && git init -q . && git add -A && git -c user.email=t@t -c user.name=t commit -qm i ) >/dev/null 2>&1
}
for L in . app; do
  mk "p$L" "$L"; R="$W/p$L"; A="$R/$L"; T="$R/bin/demo-login-tiles.sh"
  o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; rc=$?
  [ $rc = 0 ] && grep -q '2 tile(s): clerk.ann, lead.ben' <<<"$o" && ok "T1 $L: 2 tiles from tests/users.json, exit 0" || bad "T1 $L: rc $rc" "$o"
  n=0; for f in "$A/theme/web" "$A/deployment/web"; do [ -s "$f/demo-login.local.js" ] && git -C "$R" check-ignore -q "$f/demo-login.local.js" && n=$((n+1)); done
  [ $n = 2 ] && ok "T2 $L: 2 of 2 password files are git-ignored (CRLF .gitignore)" || bad "T2 $L: $n of 2" "$(cat "$R/.gitignore")"
  if grep -qF "a</script" <<<"$o" || grep -qF 'Demo-a' "$A/theme/web/login.html" || grep -qF 'clerk.ann' "$A/theme/web/login.html" || grep -q '</script>' "$A/theme/web/demo-login.local.js"; then bad "T3 $L: a password or name leaked"; else ok "T3 $L: no password in the output, no name or password in the page, the password cannot close the script"; fi
  o="$(bash "$T" --check 2>&1)"; r1=$?; o2="$(bash "$T" --check --strict 2>&1)"; r2=$?
  [ $r1 = 0 ] && [ $r2 = 1 ] && [ "$(grep -c '^FAIL' <<<"$o2")" = 4 ] && ok "T4 $L: --check 0, --check --strict 1 and names 4 of 4 files" || bad "T4 $L: $r1 $r2" "$o2"
  bash "$T" --remove >/dev/null 2>&1; o="$(bash "$T" --check --strict 2>&1)"; rc=$?
  cmp -s "$A/theme/web/login.html" "$FX/demo-login-tiles/login.html" && cmp -s "$A/deployment/web/login.html" "$FX/demo-login-tiles/login.html" && [ ! -e "$A/theme/web/demo-login.local.js" ] \
    && [ $rc = 0 ] && grep -q '2 sign-in page(s) read' <<<"$o" && ok "T5 $L: --remove gives both pages back byte for byte; strict 0 with its denominator" || bad "T5 $L: rc $rc" "$o"
done
mkdir -p "$W/none/bin"; cp "$BIN/demo-login-tiles.sh" "$W/none/bin/"; o="$(bash "$W/none/bin/demo-login-tiles.sh" --check --strict 2>&1)"; rc=$?
[ $rc = 3 ] && grep -q 'NOTHING READ' <<<"$o" && ok "T6 no sign-in page: exit 3, NOTHING READ, not a pass" || bad "T6 rc $rc" "$o"
R="$W/papp"; T="$R/bin/demo-login-tiles.sh"; echo x > "$R/app/theme/web/demo-login.local.js"; git -C "$R" add -f app/theme/web/demo-login.local.js
o="$(bash "$T" --check 2>&1)"; rc=$?; o2="$(DEMO_PW=x bash "$T" 2>&1)"; r2=$?
[ $rc = 1 ] && grep -q 'is in git' <<<"$o" && [ $r2 = 3 ] && ok "T7 a password file in git fails the plain check, and no new password is written into it" || bad "T7 $rc $r2" "$o $o2"
git -C "$R" rm -qf --cached app/theme/web/demo-login.local.js; rm "$R/app/theme/web/demo-login.local.js"
o="$(env -u DEMO_PW bash "$T" 2>&1)"; rc=$?; [ $rc = 3 ] && cmp -s "$R/app/theme/web/login.html" "$FX/demo-login-tiles/login.html" && ok "T8 no DEMO_PW: exit 3, page untouched" || bad "T8 rc $rc" "$o"

# --- the gate, with a stand-in for the build that copies a prepared package ---------------------------------------
zipit() { "$PY" - "$1" "$2" <<'PY'
import os, sys, zipfile
with zipfile.ZipFile(sys.argv[2], 'w') as z:
    for dp, _, fs in os.walk(sys.argv[1]):
        for f in fs: p = os.path.join(dp, f); z.write(p, os.path.relpath(p, sys.argv[1]).replace(os.sep, '/'))
PY
}
cp -R "$FX/release-strip/pr-1117-raw" "$W/clean"; mkdir -p "$W/clean/app/web"; cp "$FX/demo-login-tiles/login.html" "$W/clean/app/web/"; zipit "$W/clean" "$W/clean.zip"
DEMO_PW="$PW" bash "$T" >/dev/null 2>&1; cp -R "$W/clean" "$W/dirty"; cp "$R/app/theme/web/login.html" "$R/app/theme/web/demo-login.local.js" "$W/dirty/app/web/"; zipit "$W/dirty" "$W/dirty.zip"
mkdir -p "$W/stub" "$W/tmp"; printf '#!/bin/sh\n[ "$1" = create-portable-package ] && { echo built >> "%s/built"; cp "$PKG" "$4"; exit 0; }; exit 2\n' "$W" > "$W/stub/mendix-linux"; chmod +x "$W/stub/mendix-linux"
gate() { ( cd "$R" && TMPDIR="$W/tmp" PKG="$1" MENDIX_BIN="$W/stub/mendix-linux" sh bin/mendix-gate.sh build "${@:2}" 2>&1 ); }
o="$(gate "$W/dirty.zip" release)"; rc=$?
[ $rc = 1 ] && [ ! -e "$W/built" ] && grep -q 'GATE build REFUSED: demo sign-in tiles' <<<"$o" && tail -1 "$R/docs/progress/GATE-LOG.tsv" | grep -q 'release	build	FAIL' && ok "T9 build release refuses before the build and logs FAIL" || bad "T9 rc $rc" "$o"
o="$(gate "$W/dirty.zip" M1 --keep)"; rc=$?; [ $rc = 1 ] && [ ! -e "$W/built" ] && ok "T10 a kept package of any row is refused too" || bad "T10 rc $rc" "$o"
o="$(gate "$W/dirty.zip" M1)"; rc=$?; [ $rc = 0 ] && grep -q 'GATE build PASS' <<<"$o" && ok "T11 a plain build, whose package is thrown away, is not stopped" || bad "T11 rc $rc" "$o"
n=0; for x in "$W/dirty.zip" "$W/dirty"; do o="$(sh "$R/bin/mendix-gate.sh" release-strip "$x" 2>&1)"; rc=$?; [ $rc = 3 ] && grep -q 'app/web/demo-login.local.js, app/web/login.html' <<<"$o" && n=$((n+1)); done
[ $n = 2 ] && ok "T12 the package check finds both files in a zip and in a folder (exit 3)" || bad "T12 $n of 2" "$o"
bash "$T" --remove >/dev/null; o="$(gate "$W/dirty.zip" M1 --keep)"; rc=$?   # clean folders, but the package holds them: a stale copy
[ $rc = 1 ] && grep -q 'the package is deleted' <<<"$o" && ! grep -q '^package:' <<<"$o" && [ -z "$(find "$W/tmp" -name app.zip)" ] && ok "T12 a package that got them anyway fails the gate and is deleted" || bad "T12b rc $rc" "$o"
o="$(gate "$W/clean.zip" M1 --keep)"; rc=$?
[ $rc = 0 ] && grep -q 'none in the package (.* 1 HTML page(s) read)' <<<"$o" && grep -q '^package:' <<<"$o" && ok "T13 without tiles the build passes and says what it read" || bad "T13 rc $rc" "$o"

mkdir -p "$W/kit" "$W/ts"; cp "$BIN"/ts-sync.sh "$BIN"/_common.sh "$BIN"/demo-login-tiles.sh "$W/kit/"; ( cd "$W/ts" && git init -q . )
: > "$R/app/mprcontents/a.mxunit"; DEMO_PW="$PW" bash "$T" >/dev/null 2>&1
o="$(cd "$R" && PROJECT_ROOT="$R" TS_CLONE="$W/ts" bash "$W/kit/ts-sync.sh" push 2>&1)"; rc=$?
[ $rc = 1 ] && grep -q 'REFUSING to push: demo sign-in tiles' <<<"$o" && [ ! -e "$W/ts/theme" ] && ok "T14 ts-sync.sh push refuses and copies nothing" || bad "T14 rc $rc" "$o"

# --- T15: does a real `git add -A` take the password file? ----------------------------------------------------------
bare() { mk "$1" app; rm -rf "$W/$1/.git"; R="$W/$1"; T="$R/bin/demo-login-tiles.sh"; }   # the project without a repository
gc() { git -C "$1" -c user.email=t@t -c user.name=t "${@:2}"; }
seen=0; staged() { for d in "$@"; do git -C "$d" add -A >/dev/null 2>&1; o3="$(git -C "$d" ls-files)"; seen=$((seen + $(grep -c . <<<"$o3"))); grep 'demo-login\.local' <<<"$o3"; done; }
pwfiles() { ls "$R"/app/theme/web/demo-login.local.js "$R"/app/deployment/web/demo-login.local.js 2>/dev/null | wc -l | tr -d ' '; }
verdict() {  # verdict <what> <password files expected> <text> <repository>...: `seen` keeps "nothing staged at all" from passing
  local w="$1" n="$2" t="$3"; shift 3; seen=0; b="$(pwfiles)"; staged "$@" > "$W/staged"; h="$(cat "$W/staged")"
  [ "$b" = "$n" ] && [ -z "$h" ] && [ "$seen" -gt 3 ] && ok "T15 $w: $b password file(s) written, 0 staged among $seen name(s)" || bad "T15 $w: $b of $n written, seen $seen, staged: $h" "$t"
}
bare norepo; o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; c="$(bash "$T" --check 2>&1)"; rc=$?
[ $rc = 0 ] && ! grep -q 'git-ignored' <<<"$c" && grep -q '0 ignored by the repository that holds them, 2 with no repository yet' <<<"$c" && ok "T15 no repository: --check says so and does not say git-ignored" || bad "T15 check rc $rc" "$c"
cp -R "$R" "$W/norepo2"; git init -q "$R"; verdict "no repository, then git init in the project" 2 "$o" "$R"
R="$W/norepo2"; git init -q "$R/app"; verdict "no repository, then git init in app/" 2 "$o" "$R/app"
mk later app; R="$W/later"; T="$R/bin/demo-login-tiles.sh"; o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; git init -q "$R/app"; verdict "one repository, then git init in app/" 2 "$o" "$R/app"
mk sub app; R="$W/sub"; T="$R/bin/demo-login-tiles.sh"; git init -q "$R/app/theme"; o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; verdict "theme/ is a repository of its own" 2 "$o" "$R/app/theme" "$R"
mk moved app; R="$W/moved"; T="$R/bin/demo-login-tiles.sh"; o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; DEMO_PW="$PW" bash "$T" >/dev/null 2>&1; mkdir "$R/app2"; mv "$R/app/theme" "$R/app2/theme"
[ -s "$R/app2/theme/web/demo-login.local.js" ] || bad "T15 moved: no password file in app2, nothing tested"
[ "$(tr -d '\r' < "$R/.gitignore" | grep -cxF demo-login.local.js)" = 1 ] && verdict "theme/ moved to app2/ afterwards" 1 "$o" "$R" || bad "T15 moved: the bare name is not once in .gitignore" "$(cat "$R/.gitignore")"
git -C "$R" add -f app2/theme/web/demo-login.local.js; c="$(bash "$T" --check 2>&1)"; rc=$?; [ $rc = 1 ] && grep -q 'app2/theme/web/demo-login.local.js is in git' <<<"$c" && ok "T15 a password file in git in a folder the script does not know fails --check" || bad "T15 stray $rc" "$c"
for k in project theme; do   # put into git, then --remove: the password is still in every clone
  bare "gone$k"; [ $k = project ] && G="$R" || G="$R/app/theme"; git init -q "$R"; git init -q "$G"; DEMO_PW="$PW" bash "$T" >/dev/null 2>&1; git -C "$G" add -f "$(cd "$R/app/theme/web" && pwd -P)/demo-login.local.js"
  bash "$T" --remove >/dev/null 2>&1; [ ! -e "$R/app/theme/web/demo-login.local.js" ] || bad "T15 gone $k: --remove left the file, nothing tested"
  c="$(bash "$T" --check 2>&1)"; r1=$?; c2="$(bash "$T" --check --strict 2>&1)"; r2=$?
  [ $r1$r2 = 11 ] && [ "$(grep -c '^FAIL app/theme/web/demo-login.local.js is in git' <<<"$c")" = 1 ] && grep -q 'is in git' <<<"$c2" && ok "T15 removed from the disk, still in git ($k repository): --check and --strict fail" || bad "T15 gone $k $r1 $r2" "$c $c2"
done
bare quiet; git init -q "$R"; rm -f "$R/.gitignore"; o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; rc=$?; [ $rc = 0 ] && ! grep -q 'No such file' <<<"$o" && ok "T15 no .gitignore in the project: no noise" || bad "T15 quiet rc $rc" "$o"
bare norule; echo x > "$R/app/theme/web/demo-login.local.js"; o="$(bash "$T" --check 2>&1)"; rc=$?; [ $rc = 1 ] && grep -q 'no ignore line for a later one' <<<"$o" && ok "T15 no repository and no ignore line: --check fails" || bad "T15 norule $rc" "$o"
for k in ignored seen; do
  bare "own$k"; git init -q "$R/app"; gc "$R/app" add -A; gc "$R/app" commit -qm i; git init -q "$R"; [ $k = seen ] || printf '/app/\n' >> "$R/.gitignore"
  o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; c="$(bash "$T" --check 2>&1)"; rc=$?; [ $rc = 0 ] && grep -q '2 ignored by the repository' <<<"$c" || bad "T15 own $k check $rc" "$c"
  verdict "app/ is its own repository, $k by the outer one" 2 "$o" "$R" "$R/app"
done
bare own; git init -q "$R"; GIT_TEST_ASSUME_DIFFERENT_OWNER=1 git -C "$R" status >/dev/null 2>&1 && bad "T15 this git does not know the ownership switch, the case was NOT tested"
cp "$R/.gitignore" "$W/gi"; o="$(GIT_TEST_ASSUME_DIFFERENT_OWNER=1 DEMO_PW="$PW" bash "$T" 2>&1)"; rc=$?
[ $rc = 3 ] && grep -q 'dubious ownership' <<<"$o" && cmp -s "$R/.gitignore" "$W/gi" && cmp -s "$R/app/theme/web/login.html" "$FX/demo-login-tiles/login.html" && ok "T15 dubious ownership: refused with git's own words, nothing changed" || bad "T15 owner rc $rc" "$o"
echo x > "$R/app/theme/web/demo-login.local.js"; c="$(GIT_TEST_ASSUME_DIFFERENT_OWNER=1 bash "$T" --check 2>&1)"; r2=$?; rm "$R/app/theme/web/demo-login.local.js"; [ $r2 = 1 ] && grep -q 'git did not say' <<<"$c" && ok "T15 dubious ownership: --check fails, it does not say git-ignored" || bad "T15 owner check $r2" "$c"
verdict "dubious ownership" 0 "$o" "$R"
bare broken; echo 'gitdir: /nowhere/x' > "$R/.git"; o="$(DEMO_PW="$PW" bash "$T" 2>&1)"; rc=$?; [ $rc = 3 ] && [ "$(pwfiles)" = 0 ] && ok "T15 a broken .git link is an error, not 'no repository'" || bad "T15 broken rc $rc" "$o"

mk loader app; R="$W/loader"; T="$R/bin/demo-login-tiles.sh"; DEMO_PW="$PW" bash "$T" >/dev/null 2>&1; a="$(bash "$T" --check 2>&1)"; gc "$R" add -A; c="$(bash "$T" --check 2>&1)"; rc=$?
[ $rc = 0 ] && ! grep -q '^NOTE' <<<"$a" && [ "$(grep -c '^NOTE .*login.html is in git with the tiles' <<<"$c")" = 2 ] && ok "T16 the plain check names 2 of 2 pages whose loader is in git, and none before" || bad "T16 rc $rc" "$c"
echo "passed $P, failed $F"; [ $F = 0 ]
