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
#                                   resolves: playwright as a pinned devDependency. Returns 0 written, 1 present,
#                                   2 not needed (a preinstalled Playwright is used; its version is in
#                                   MXTK_PLAYWRIGHT_FOUND). Field round 4: a cloud container preinstalls
#                                   Playwright with browsers for ITS version under PLAYWRIGHT_BROWSERS_PATH; an
#                                   `npm install` of the pinned version beside it looked for browsers that were
#                                   not there (sampleappa build, 2026-12-09 15:30), so the pin is written only
#                                   where nothing resolves.
#   mxtk_secret_hook_ensure <dir> [dry]  install bin/check-staged-secrets.sh as the pre-commit hook, only when <dir> is
#                                   the top of a git repo with no pre-commit hook and no core.hooksPath; else print one
#                                   line on how to add it (nothing when the hook already names the script). Returns 0
#                                   installed (dry: would be), 1 nothing written.
# docs/integrity/capture.jsonl (2026-12-21): raw client requests the integrity pack records; may hold field values (skills/data-integrity-pack.md).
MXTK_MENDIX_GITIGNORE=".mendix-serve/ .mendix-port node_modules/ test-results/ deployment/ .mendix-cache/ theme-cache/ vendorlib/ *.mpr.lock *.mpr.bak **/javasource/*/proxies/ docs/integrity/capture.jsonl"
MXTK_PLAYWRIGHT_VERSION="1.63.0"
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

mxtk_secret_hook_ensure() {
  local d="$1" dry="${2:-}" hooks hook pre
  [ -f "$d/bin/check-staged-secrets.sh" ] || return 1
  if ! hooks="$(git -C "$d" rev-parse --git-path hooks 2>/dev/null)"; then
    echo "no git repository yet, so no commit-time secret check: run git init, then the toolkit's bin/sync-project.sh"; return 1
  fi
  case "$hooks" in /*|[A-Za-z]:*) ;; *) hooks="$d/$hooks" ;; esac
  hook="$hooks/pre-commit"; pre="$(git -C "$d" rev-parse --show-prefix)"
  grep -q check-staged-secrets "$hook" 2>/dev/null && return 1
  if [ -n "$pre" ] || [ -e "$hook" ] || [ -L "$hook" ] || git -C "$d" config core.hooksPath >/dev/null; then
    echo "secrets are not checked at commit time; add to your pre-commit hook: bash \"\$(git rev-parse --show-toplevel)/${pre}bin/check-staged-secrets.sh\" || exit 1"; return 1
  fi
  [ -z "$dry" ] || { echo "Would install: the pre-commit hook (bin/check-staged-secrets.sh)"; return 0; }
  mkdir -p "$hooks" && cat > "$hook" <<'EOF' && chmod +x "$hook" || return 1
#!/bin/sh
# Refuse a commit that holds a value from a local secret file (.env, .docker/.env). A branch without the script passes.
s="$(git rev-parse --show-toplevel)/bin/check-staged-secrets.sh"
[ ! -f "$s" ] || exec bash "$s"
EOF
  echo "installed the pre-commit hook: bin/check-staged-secrets.sh"
}

mxtk_tests_package_ensure() {
  local d="$1" name
  [ -e "$d/tests/package.json" ] && return 1
  if MXTK_PLAYWRIGHT_FOUND="$(mxtk_playwright_found "$d")"; then return 2; fi
  mkdir -p "$d/tests" || return 1
  name="$(basename "$d" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9\n' '-' | sed 's/^-*//; s/-*$//')"
  printf '{\n  "name": "%s-tests",\n  "private": true,\n  "description": "Journeys (tests/lib.js) and the e2e engine (tests/e2e/). Install: npm install && npx playwright install chromium",\n  "devDependencies": {\n    "playwright": "%s"\n  }\n}\n' \
    "${name:-app}" "$MXTK_PLAYWRIGHT_VERSION" > "$d/tests/package.json"
}
