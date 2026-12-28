# mendix-project-files.sh — the Mendix CLI project files that init-project.sh writes and sync-project.sh
# restores on a fresh clone. Source, do not execute. One list, one writer each, so init and sync never
# disagree (field round 3, a fresh-clone reproducibility test of an unattended build: after `git clone` +
# sync, .mendix-port was missing, app/theme-cache/ had been committed and conflicted on pull, and the
# journeys could not resolve Playwright).
#
#   MXTK_MENDIX_GITIGNORE           the .gitignore entries. Granular on purpose, never the app folder itself
#                                   (field round 4: the sampleappe build had a blanket `apps/` line, so a clone
#                                   had scripts and no models). A pattern with no inner slash matches at every
#                                   depth, so one line covers the root, app/ and apps/<App>/ layouts;
#                                   javasource proxies need `**/` for the same reason.
#   mxtk_gitignore_blanket <project-dir>  prints the .gitignore lines that ignore a whole app folder (app/,
#                                   apps/, apps/*, ...), one per line; nothing when there are none. Never edits:
#                                   init and sync only WARN (review of round 4: removing the line on every sync broke
#                                   the two-tree layout, app/ as its own git repo, and made secret-bearing models
#                                   stageable). Skipped: a line when that folder (or one of apps/*) holds its own .git,
#                                   and a line whose previous line is the opt-out comment `# mxtk: keep` (.gitignore
#                                   has no trailing comments, so the marker sits on the line above).
#   mxtk_gitignore_blanket_note <project-dir> <lines>  prints the warning text: what the line does here (whether
#                                   this repo tracks any .mpr), how to delete it, and how to keep it.
#   mxtk_mendix_port_ensure <dir> <py>   create <dir>/.mendix-port (a free local port) when absent and no
#                                   MENDIX_MCP_URL / MENDIX_MCP_PORT is set. It is gitignored on purpose (each
#                                   checkout picks its own port), so every clone needs one. Prints the port when
#                                   it created the file; returns 0 created, 1 nothing to do.
#   mxtk_playwright_found <dir>     prints "<version> <path>" of the Playwright node resolves from <dir>/tests
#                                   (tests/node_modules, NODE_PATH, a global install) and returns 0 when it is
#                                   1.40 or newer; returns 1 when none resolves or it is older. MXTK_NODE names
#                                   the node binary (default: node on PATH).
#   mxtk_tests_package_ensure <dir>      write <dir>/tests/package.json when absent AND no usable Playwright
#                                   resolves: playwright and axe-core (fast-look's accessibility check)
#                                   as pinned devDependencies. Returns 0 written, 1 present,
#                                   2 not needed (a preinstalled Playwright is used; its version is in
#                                   MXTK_PLAYWRIGHT_FOUND). Field round 4: a cloud container preinstalls
#                                   Playwright with browsers for ITS version under PLAYWRIGHT_BROWSERS_PATH; an
#                                   `npm install` of the pinned version beside it looked for browsers that were
#                                   not there (sampleappa build, 2026-12-09 15:30), so the pin is written only
#                                   where nothing resolves.
#   mxtk_hooks_ensure <dir> [dry]   install .git/hooks/pre-commit and pre-push, two stubs that call bin/commit-guard.sh, only
#                                   when <dir> is the top of a git repo without core.hooksPath. A hook that was there is
#                                   kept as <hook>.pre-mxtk and runs first. Else print how to add the calls (nothing when
#                                   they are there). Returns 0 written (dry: would be), 1 nothing written.
# docs/integrity/capture.jsonl (2026-12-21): raw client requests the integrity pack records; may hold field values (skills/data-integrity-pack.md).
# /.claude/loop/ (upstream #941): machine-local ledgers (look, gate cache, verify); gate-check.sh and ci-gates.sh call it git-ignored.
MXTK_MENDIX_GITIGNORE=".mendix-serve/ .mendix-port node_modules/ test-results/ deployment/ .mendix-cache/ theme-cache/ vendorlib/ *.mpr.lock *.mpr.bak **/javasource/*/proxies/ docs/integrity/capture.jsonl /.claude/loop/"
MXTK_PLAYWRIGHT_VERSION="1.63.0"
MXTK_AXE_VERSION="4.14.1"
MXTK_PLAYWRIGHT_FOUND=""

mxtk_gitignore_blanket() {
  local d="$1" l
  [ -f "$d/.gitignore" ] || return 0
  tr -d '\r' < "$d/.gitignore" | awk '
    /^[ \t]*\/?apps?(\/\*{0,2})?\/?[ \t]*$/ { if (prev !~ /^[ \t]*#[ \t]*mxtk:[ \t]*keep/) print }
    { prev = $0 }' | while IFS= read -r l; do
    case "$l" in *apps*) set -- "$d"/apps/*/.git; [ -e "$1" ] && continue ;; *) [ -e "$d/app/.git" ] && continue ;; esac
    printf '%s\n' "$l"
  done
}

mxtk_gitignore_blanket_note() {
  local d="$1" lines="$2" what
  if [ -n "$(git -C "$d" ls-files -- '*.mpr' 2>/dev/null | head -1)" ]; then
    what="it hides every NEW file under that folder from git (new modules, mprcontents units, theme files)"
  else
    what="this repo tracks no .mpr, so a clone has no model"
  fi
  printf '%s\n' "blanket app-folder line(s) in .gitignore: $lines — $what. Build outputs are already ignored line by line." \
    "Delete the line(s) by hand once secrets are scrubbed (skills/mendixcli-gotchas.md \"Model secrets\")." \
    "Keep one on purpose: put '# mxtk: keep' on the line above it. (app/ as its own git repo is never flagged.)"
}

mxtk_mendix_port_ensure() {
  local d="$1" py="$2" p
  [ -e "$d/.mendix-port" ] && return 1
  [ -n "${MENDIX_MCP_URL:-}" ] || [ -n "${MENDIX_MCP_PORT:-}" ] && return 1
  p="$("$py" -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')" || return 1
  [ -n "$p" ] || return 1
  printf '%s\n' "$p" > "$d/.mendix-port" && printf '%s' "$p"
}

mxtk_playwright_found() {
  local d="$1" node="${MXTK_NODE:-node}" out v maj min
  node="$(command -v "$node" 2>/dev/null)" || return 1
  case "$node" in /*) ;; *) node="$PWD/$node" ;; esac   # the probe runs from tests/: keep a relative path valid
  out="$(cd "$d/tests" 2>/dev/null || cd "$d"; "$node" -e 'try{const p=require.resolve("playwright/package.json");console.log(require(p).version+" "+require("path").dirname(p))}catch(e){process.exit(1)}' 2>/dev/null)" || return 1
  v="${out%% *}"; maj="${v%%.*}"; min="${v#*.}"; min="${min%%.*}"
  case "$maj$min" in ''|*[!0-9]*) return 1 ;; esac
  [ "$maj" -gt 1 ] || { [ "$maj" -eq 1 ] && [ "$min" -ge 40 ]; } || return 1
  printf '%s' "$out"
}

mxtk_hook_stub() {  # <hook>  -> the stub's text. The branch checked out may have no guard script: then nothing is checked.
  local in='' feed=''
  [ "$1" != pre-push ] || { in='in="$(cat)"'; feed='printf "%s\n" "$in" | '; }  # git gives pre-push the refs on stdin, once
  cat <<EOF
#!/bin/sh
# Calls bin/commit-guard.sh. Written by the toolkit's sync-project.sh; a hook that was here before is $1.pre-mxtk, run first.
$in
h="\$(dirname "\$0")/$1.pre-mxtk"
[ ! -x "\$h" ] || ${feed}"\$h" "\$@" || exit 1
s="\$(git rev-parse --show-toplevel)/bin/commit-guard.sh"
[ ! -f "\$s" ] || ${feed}bash "\$s" $1
EOF
}

# The pre-commit hook this function's predecessor wrote (until 2026-12-23): ours, so replaced and not chained.
MXTK_OLD_SECRET_HOOK='#!/bin/sh
# Refuse a commit that holds a value from a local secret file (.env, .docker/.env). A branch without the script passes.
s="$(git rev-parse --show-toplevel)/bin/check-staged-secrets.sh"
[ ! -f "$s" ] || exec bash "$s"'

mxtk_hooks_ensure() {
  local d="$1" dry="${2:-}" hooks pre h f why wrote=1 miss=""
  [ -f "$d/bin/commit-guard.sh" ] || return 1
  if ! hooks="$(git -C "$d" rev-parse --git-path hooks 2>/dev/null)"; then
    echo "no git repository yet, so no check at commit time: run git init, then the toolkit's bin/sync-project.sh"; return 1
  fi
  case "$hooks" in /*|[A-Za-z]:*) ;; *) hooks="$d/$hooks" ;; esac
  pre="$(git -C "$d" rev-parse --show-prefix)"; why=""
  [ -z "$pre" ] || why="this project is a subfolder of its git repository"
  ! git -C "$d" config core.hooksPath >/dev/null || why="core.hooksPath is set ($(git -C "$d" config core.hooksPath))"
  for h in pre-commit pre-push; do
    f="$hooks/$h"
    if grep -q 'commit-guard\.sh' "$f" 2>/dev/null; then
      { [ -n "$why" ] || [ "$(cat "$f")" = "$(mxtk_hook_stub $h)" ] || ! grep -q '^# Calls bin/commit-guard.sh' "$f"; } && continue
    elif [ -n "$why" ]; then miss="$miss $h"; continue
    elif [ -e "$f" ] || [ -L "$f" ]; then
      if [ "$(cat "$f" 2>/dev/null)" != "$MXTK_OLD_SECRET_HOOK" ]; then
        if [ -e "$f.pre-mxtk" ] || [ -L "$f.pre-mxtk" ]; then
          echo "$h: both $h and $h.pre-mxtk hold a hook that is not ours; left as is. Merge them into $h.pre-mxtk, delete $h, then sync again"; continue
        fi
        [ -n "$dry" ] || mv "$f" "$f.pre-mxtk" || continue
        echo "$h: the hook that was there ${dry:+would be }kept as $h.pre-mxtk and run first"
      fi
    fi
    wrote=0
    if [ -n "$dry" ]; then echo "Would install: the $h hook (bin/commit-guard.sh)"; continue; fi
    mkdir -p "$hooks" && mxtk_hook_stub $h > "$f" && chmod +x "$f" && echo "installed the $h hook: bin/commit-guard.sh"
  done
  for h in $miss; do
    echo "$why, so the $h check was not installed; add to that repository's $h hook: bash \"\$(git rev-parse --show-toplevel)/${pre}bin/commit-guard.sh\" $h || exit 1"
  done
  return $wrote
}

mxtk_tests_package_ensure() {
  local d="$1" name
  [ -e "$d/tests/package.json" ] && return 1
  if MXTK_PLAYWRIGHT_FOUND="$(mxtk_playwright_found "$d")"; then return 2; fi
  mkdir -p "$d/tests" || return 1
  name="$(basename "$d" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9\n' '-' | sed 's/^-*//; s/-*$//')"
  printf '{\n  "name": "%s-tests",\n  "private": true,\n  "description": "Journeys (tests/lib.js) and the e2e engine (tests/e2e/). Install: npm install && npx playwright install chromium",\n  "devDependencies": {\n    "axe-core": "%s",\n    "playwright": "%s"\n  }\n}\n' \
    "${name:-app}" "$MXTK_AXE_VERSION" "$MXTK_PLAYWRIGHT_VERSION" > "$d/tests/package.json"
}
