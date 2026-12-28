#!/usr/bin/env bash
# Usage: bash tests/wave2/test-fresh-clone-files.sh /path/to/bin/sync-project.sh
#
# A fresh clone of a Mendix CLI project lacks what is gitignored or was never written (field round 3,
# a fresh-clone reproducibility test of an unattended build): .mendix-port (so `bin/mendix-serve.sh start`
# said "no port"), a theme-cache/ entry (app/theme-cache/ was committed and conflicted on pull) and
# tests/package.json (journeys: "Cannot find module 'playwright'"). sync-project.sh, the documented
# after-clone step, now restores all three, never overwrites, and is idempotent; the .gitignore it
# extends is the captured init-written one (fixtures/fresh-clone-files/CAPTURE.md), LF and CRLF.
set -uo pipefail
SYNC="${1:?usage: test-fresh-clone-files.sh /path/to/bin/sync-project.sh}"
TK="$(cd "$(dirname "$SYNC")/.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/fresh-clone-files"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"
unset MENDIX_MCP_URL MENDIX_MCP_PORT
# node with no Playwright by default (the case that needs tests/package.json); a case below fakes a preinstalled one.
printf '#!/bin/sh\nexit 1\n' > "$WORK/node-none"; chmod +x "$WORK/node-none"
printf '#!/bin/sh\necho "1.56.1 /opt/node-tools/node_modules/playwright"\n' > "$WORK/node-pw"; chmod +x "$WORK/node-pw"
export MXTK_NODE="$WORK/node-none"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

clone() {  # clone <name> [crlf] → a committed project as a fresh clone has it
  local d="$WORK/$1"
  mkdir -p "$d/bin" "$d/app/theme-cache/web" "$d/tests"
  cp "$TK/project-bin/mendix-serve.sh" "$d/bin/"
  printf '# PROJECT.md\n' > "$d/PROJECT.md"
  printf 'body{}\n' > "$d/app/theme-cache/web/theme.compiled.css"
  if [ "${2:-}" = crlf ]; then sed 's/$/\r/' "$FX/init-written.gitignore" > "$d/.gitignore"; else cp "$FX/init-written.gitignore" "$d/.gitignore"; fi
  git -C "$d" init -q && git -C "$d" add -A && git -C "$d" -c user.email=t@t -c user.name=t commit -qm clone
  printf '%s' "$d"
}

echo "fresh clone: sync restores .mendix-port, theme-cache/, tests/package.json"
d="$(clone lf)"
out="$(bash "$SYNC" "$d" 2>&1)"
[ -s "$d/.mendix-port" ] && grep -qE '^[0-9]+$' "$d/.mendix-port" && ok ".mendix-port created with a port" || bad ".mendix-port: $(cat "$d/.mendix-port" 2>&1)"
grep -qx 'theme-cache/' "$d/.gitignore" && ok "theme-cache/ added to .gitignore" || bad "no theme-cache/ line"
case "$out" in *"⚠️  theme-cache is tracked"*"rm -r --cached app/theme-cache/"*) ok "the tracked app/theme-cache/ is a warning with the exact untrack command" ;; *) bad "no untrack warning" ;; esac
[ -n "$(git -C "$d" ls-files app/theme-cache)" ] && ok "sync never untracks it itself" || bad "sync ran git rm"
grep -q '"playwright": "[0-9]' "$d/tests/package.json" 2>/dev/null && ok "tests/package.json pins playwright" || bad "tests/package.json: $(cat "$d/tests/package.json" 2>&1)"
grep -q '"axe-core": "[0-9]' "$d/tests/package.json" 2>/dev/null && node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "$d/tests/package.json" && ok "and axe-core, in valid JSON" || bad "no axe-core pin"
case "$out" in *"npm install"*) ok "the sync output says npm install" ;; *) bad "no npm install step printed" ;; esac
port="$(cat "$d/.mendix-port")"; printf '{"devDependencies":{"playwright":"9.9.9"}}\n' > "$d/tests/package.json"
bash "$SYNC" "$d" >/dev/null 2>&1
[ "$(cat "$d/.mendix-port")" = "$port" ] && ok "second sync keeps the port" || bad "port changed on re-run"
[ "$(grep -cx 'theme-cache/' "$d/.gitignore")" = 1 ] && ok "second sync does not re-add theme-cache/" || bad "theme-cache/ duplicated"
[ "$(grep -cx '/.claude/loop/' "$d/.gitignore")" = 1 ] && git -C "$d" check-ignore -q .claude/loop/look/owed.tsv && ok "/.claude/loop/ added once and git ignores a ledger in it" || bad "/.claude/loop/: $(grep -c 'claude/loop' "$d/.gitignore") line(s)"
mkdir "$WORK/init"; for _ in 1 2; do bash "$TK/bin/init-project.sh" "$WORK/init" --no-toolchain </dev/null >/dev/null 2>&1; done
[ "$(grep -cx '/.claude/loop/' "$WORK/init/.gitignore")" = 1 ] && ok "init writes /.claude/loop/, and a re-run does not repeat it" || bad "init: /.claude/loop/ missing or repeated"
grep -q '9.9.9' "$d/tests/package.json" && ok "an existing tests/package.json is never overwritten" || bad "package.json overwritten"

d="$(clone crlf crlf)"; bash "$SYNC" "$d" >/dev/null 2>&1
[ "$(grep -c $'^theme-cache/\r$' "$d/.gitignore")" = 1 ] && ok "CRLF .gitignore: theme-cache/ appended once, in CRLF" || bad "CRLF: $(grep -n theme-cache "$d/.gitignore" | od -c | head -2)"
[ "$(grep -c '^\.mendix-port' "$d/.gitignore")" = 1 ] && ok "CRLF .gitignore: existing entries not re-appended" || bad "CRLF duplicates"

d="$(clone envport)"; MENDIX_MCP_PORT=7363 bash "$SYNC" "$d" >/dev/null 2>&1
[ ! -e "$d/.mendix-port" ] && ok "MENDIX_MCP_PORT set (a harness owns the server) → no .mendix-port" || bad ".mendix-port written despite MENDIX_MCP_PORT"

echo "preinstalled Playwright: used as is, no package.json, no npm install"
d="$(clone pw)"; out="$(MXTK_NODE="$WORK/node-pw" bash "$SYNC" "$d" 2>&1)"
[ ! -e "$d/tests/package.json" ] && ok "no tests/package.json when node resolves playwright 1.56.1" || bad "package.json written: $(cat "$d/tests/package.json")"
case "$out" in *"Using: the preinstalled playwright 1.56.1"*) ok "sync names the preinstalled version" ;; *) bad "no Using: line" ;; esac
case "$out" in *"npm install &&"*) bad "npm install still advised" ;; *) ok "no npm install advice" ;; esac
printf '{"devDependencies":{"playwright":"1.63.0"}}\n' > "$d/tests/package.json"
out="$(MXTK_NODE="$WORK/node-pw" bash "$SYNC" "$d" 2>&1)"
case "$out" in *"pins playwright 1.63.0; node already resolves the preinstalled 1.56.1"*) ok "a committed pin beside a preinstalled one: skip npm install" ;; *) bad "no pin note" ;; esac

echo "blanket app-folder line (captured sampleappe .gitignore): warned with the line to delete, never edited"
d="$(clone blanket)"; cp "$FX/sampleappe-blanket.gitignore" "$d/.gitignore"
mkdir -p "$d/apps/Hub/mprcontents" "$d/apps/Hub/deployment" "$d/apps/Hub/javasource/hub/proxies" "$d/apps/Hub/vendorlib"
touch "$d/apps/Hub/Hub.mpr" "$d/apps/Hub/mprcontents/a.mxunit" "$d/apps/Hub/deployment/x" "$d/apps/Hub/Hub.mpr.lock" \
      "$d/apps/Hub/javasource/hub/proxies/P.java" "$d/apps/Hub/vendorlib/v.jar"
before="$(cat "$d/.gitignore")"
out="$(bash "$SYNC" "$d" 2>&1)"
case "$out" in *"⚠️  blanket app-folder line(s) in .gitignore: apps/ — this repo tracks no .mpr, so a clone has no model"*"Delete the line(s) by hand"*"# mxtk: keep"*) ok "plain: warns with the line, the true reason, how to delete and how to keep" ;; *) bad "no blanket warning: $(printf '%s' "$out" | grep -i blanket)" ;; esac
grep -qx 'apps/' "$d/.gitignore" && ok "the apps/ line is left in place" || bad "sync edited the blanket line"
[ "$(printf '%s\n' "$before" | grep -c .)" -le "$(grep -c . "$d/.gitignore")" ] && ok "no line removed from .gitignore" || bad "lines removed"
git -C "$d" check-ignore -q apps/Hub/Hub.mpr && ok "models stay ignored until the user deletes the line" || bad "model became stageable"
bash "$SYNC" "$d" >/dev/null 2>&1; grep -qx 'apps/' "$d/.gitignore" && ok "second sync: still not edited" || bad "second sync edited it"
d="$(clone keep)"; printf '# mxtk: keep\napp/\n' >> "$d/.gitignore"; out="$(bash "$SYNC" "$d" 2>&1)"
case "$out" in *"blanket app-folder"*) bad "opt-out ignored" ;; *) ok "opt-out: '# mxtk: keep' above the line, no warning" ;; esac
d="$(clone nested)"; printf 'app/\n' >> "$d/.gitignore"; git -C "$d/app" init -q; out="$(bash "$SYNC" "$d" 2>&1)"
case "$out" in *"blanket app-folder"*) bad "nested app/.git warned" ;; *) ok "two-tree: app/ is its own repo, no warning" ;; esac
grep -qx 'app/' "$d/.gitignore" && ok "two-tree: app/ line untouched" || bad "two-tree: line removed"
d="$(clone tracked)"; printf 'x\n' > "$d/app/X.mpr"; git -C "$d" add app/X.mpr; git -C "$d" -c user.email=t@t -c user.name=t commit -qm m; printf 'apps/\n' >> "$d/.gitignore"
out="$(bash "$SYNC" "$d" 2>&1)"
case "$out" in *"hides every NEW file under that folder"*) ok "a repo that tracks a model is not told 'a clone has no model'" ;; *) bad "wrong reason: $(printf '%s' "$out" | grep -i -A1 blanket)" ;; esac
d="$(clone single)"; mkdir -p "$d/app/javasource/core/proxies" "$d/app/vendorlib"; touch "$d/app/X.mpr" "$d/app/X.mpr.bak" "$d/app/javasource/core/proxies/P.java" "$d/app/vendorlib/v.jar"
bash "$SYNC" "$d" >/dev/null 2>&1
git -C "$d" check-ignore -q app/X.mpr && bad "single app/: model ignored" || ok "single app/: X.mpr visible with the granular lines"
for p in app/X.mpr.bak app/javasource/core/proxies/P.java app/vendorlib/v.jar app/theme-cache/web/theme.compiled.css; do
  git -C "$d" check-ignore -q --no-index "$p" && ok "single app/: still ignored: $p" || bad "single app/: not ignored: $p"
done
d="$(clone multi)"; mkdir -p "$d/apps/Hub/javasource/hub/proxies" "$d/apps/Hub/theme-cache"; touch "$d/apps/Hub/Hub.mpr" "$d/apps/Hub/Hub.mpr.lock" "$d/apps/Hub/javasource/hub/proxies/P.java" "$d/apps/Hub/theme-cache/t.css"
bash "$SYNC" "$d" >/dev/null 2>&1
git -C "$d" check-ignore -q apps/Hub/Hub.mpr && bad "multi apps/: model ignored" || ok "multi apps/: Hub.mpr visible with the granular lines"
for p in apps/Hub/Hub.mpr.lock apps/Hub/javasource/hub/proxies/P.java apps/Hub/theme-cache/t.css; do
  git -C "$d" check-ignore -q --no-index "$p" && ok "multi apps/: still ignored: $p" || bad "multi apps/: not ignored: $p"
done

echo "passed $PASS, failed $FAIL"
[ "$FAIL" -eq 0 ]
