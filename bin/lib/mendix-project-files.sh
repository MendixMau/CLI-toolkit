# mendix-project-files.sh — the Mendix CLI project files that init-project.sh writes and sync-project.sh
# restores on a fresh clone. Source, do not execute. One list, one writer each, so init and sync never
# disagree (field round 3, a fresh-clone reproducibility test of an unattended build: after `git clone` +
# sync, .mendix-port was missing, app/theme-cache/ had been committed and conflicted on pull, and the
# journeys could not resolve Playwright).
#
#   MXTK_MENDIX_GITIGNORE           the .gitignore entries (theme-cache/ = any level: app/ or root; a build output
#                                   rewritten by every app start)
#   mxtk_mendix_port_ensure <dir> <py>   create <dir>/.mendix-port (a free local port) when absent and no
#                                   MENDIX_MCP_URL / MENDIX_MCP_PORT is set. It is gitignored on purpose (each
#                                   checkout picks its own port), so every clone needs one. Prints the port when
#                                   it created the file; returns 0 created, 1 nothing to do.
#   mxtk_tests_package_ensure <dir>      write <dir>/tests/package.json when absent: playwright as a devDependency,
#                                   pinned (tests/lib.js and tests/e2e/*.js require('playwright')). Returns 0
#                                   written, 1 present. Next step for the user: cd tests && npm install.
MXTK_MENDIX_GITIGNORE=".mendix-serve/ .mendix-cache/ deployment/ app/.mendix-cache/ app/deployment/ .mendix-port docs/packs/ node_modules/ test-results/ theme-cache/"
MXTK_PLAYWRIGHT_VERSION="1.63.0"

mxtk_mendix_port_ensure() {
  local d="$1" py="$2" p
  [ -e "$d/.mendix-port" ] && return 1
  [ -n "${MENDIX_MCP_URL:-}" ] || [ -n "${MENDIX_MCP_PORT:-}" ] && return 1
  p="$("$py" -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')" || return 1
  [ -n "$p" ] || return 1
  printf '%s\n' "$p" > "$d/.mendix-port" && printf '%s' "$p"
}

mxtk_tests_package_ensure() {
  local d="$1" name
  [ -e "$d/tests/package.json" ] && return 1
  mkdir -p "$d/tests" || return 1
  name="$(basename "$d" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9\n' '-' | sed 's/^-*//; s/-*$//')"
  printf '{\n  "name": "%s-tests",\n  "private": true,\n  "description": "Journeys (tests/lib.js) and the e2e engine (tests/e2e/). Install: npm install && npx playwright install chromium",\n  "devDependencies": {\n    "playwright": "%s"\n  }\n}\n' \
    "${name:-app}" "$MXTK_PLAYWRIGHT_VERSION" > "$d/tests/package.json"
}
