#!/usr/bin/env bash
# bin/ui-kit.sh <project-root> [--title "App title"] [--no-model]
#
# Installs the HAM UI starter kit into a Mendix CLI project so the app shell looks right the first time instead of after
# 2-3 LOOK fix rounds (X3: the recurring LOOK/judge defects of 9 field builds; the table is in the PR that added this).
#   theme  <app>/theme/web/_ham-ui-kit.scss (+ @import in main.scss), js/ham-phone-nav.js, index.html (title + script)
#   model  project-bin/ui-starter.scm: AppShell.App_Layout (sidebar open on desktop), AppShell.SNIP_UserBar (user + Sign
#          out), pages on the Atlas layouts moved onto it, an icon per menu item; then (save!)
# init-project.sh --blank runs it once (model included, before any server holds the project). Idempotent: a theme file
# that exists is left alone (except an unedited older ham-phone-nav.js, which is updated; an index.html of the app's own only gains the script line); the model part makes only what
# is missing. --no-model: theme only, e.g. while an MCP server holds the project; then send bin/ui-starter.scm through
# apply with @@APP_TITLE@@ and @@VIA_KIT@@ (#f) substituted and its import line removed (sed ... | grep -v '^(import'; bin/row.sh body reads
# scripts/<row>.scm only), and (save!) in its own apply only when the result's (errors) list is empty.
# Producer for: skills/ui-preflight-pages.md "The scaffold's shell", tests/lib.js menu()/atWidth().
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLKIT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
KIT="$TOOLKIT_ROOT/project-bin/ui-kit"
. "$TOOLKIT_ROOT/project-bin/mendix-bin.sh"

ROOT=""; TITLE=""; MODEL=1
while [ $# -gt 0 ]; do
  case "$1" in
    --title) TITLE="${2:?--title needs a value}"; shift ;;
    --no-model) MODEL=0 ;;
    -h|--help) sed -n '2,3p' "$0" | sed 's/^# //'; exit 0 ;;
    -*) echo "ui-kit: unknown option $1" >&2; exit 2 ;;
    *) [ -z "$ROOT" ] || { echo "ui-kit: extra argument $1" >&2; exit 2; }; ROOT="$1" ;;
  esac; shift
done
[ -n "$ROOT" ] || { sed -n '2p' "$0" | sed 's/^# //' >&2; exit 2; }
ROOT="$(cd "$ROOT" && pwd)"
MPR="$(MENDIX_PROJECT= find_project_mpr "$ROOT" 2>/dev/null || true)"
[ -n "$MPR" ] || { echo "ui-kit: no .mpr under $ROOT (run init-project.sh --blank first)" >&2; exit 3; }
WEB="$(dirname "$MPR")/theme/web"
[ -d "$WEB" ] || { echo "ui-kit: no theme/web beside $MPR" >&2; exit 3; }
# default title: the model's name in words (PurchaseRequests -> Purchase Requests)
[ -n "$TITLE" ] || TITLE="$(basename "$MPR" .mpr | sed -E 's/([a-z0-9])([A-Z])/\1 \2/g')"
case "$TITLE" in *'|'*|*'"'*|*'\'*|*'<'*|*'&'*) echo "ui-kit: the title may not hold | \" \\ < &" >&2; exit 2 ;; esac
say() { echo "ui-kit: $*"; }

# ---- theme ----
if [ -e "$WEB/_ham-ui-kit.scss" ]; then
  cmp -s "$KIT/_ham-ui-kit.scss" "$WEB/_ham-ui-kit.scss" || say "keep theme/web/_ham-ui-kit.scss (differs from the toolkit copy)"
else cp "$KIT/_ham-ui-kit.scss" "$WEB/_ham-ui-kit.scss"; say "created theme/web/_ham-ui-kit.scss"; fi
if grep -qE '^@import "ham-ui-kit";' "$WEB/main.scss" 2>/dev/null; then :; else
  printf '@import "ham-ui-kit";\n' >> "$WEB/main.scss"; say "main.scss imports ham-ui-kit (app partials go after it)"; fi
mkdir -p "$WEB/js"
# a copy nobody edited (3229571578: before the Escape guard; 1314713348: before the group fix) is refreshed; an edited one
# is kept, and said. A change to ham-phone-nav.js adds the checksum of the version it replaces here.
if [ -e "$WEB/js/ham-phone-nav.js" ]; then
  if cmp -s "$KIT/ham-phone-nav.js" "$WEB/js/ham-phone-nav.js"; then :
  else case "$(tr -d '\r' < "$WEB/js/ham-phone-nav.js" | cksum)" in
    "3229571578 1503"|"1314713348 3232")
      cp "$KIT/ham-phone-nav.js" "$WEB/js/ham-phone-nav.js"; say "updated theme/web/js/ham-phone-nav.js (Escape keeps the desktop sidebar open; a tap on a menu group keeps the phone sidebar open); rebuild the app" ;;
    *) say "keep theme/web/js/ham-phone-nav.js (differs from the toolkit copy: without its Escape block, Escape closes the desktop sidebar; without isGroup, a tap on a menu group closes the phone sidebar)" ;;
  esac; fi
else cp "$KIT/ham-phone-nav.js" "$WEB/js/ham-phone-nav.js"; say "created theme/web/js/ham-phone-nav.js"; fi
if [ ! -e "$WEB/index.html" ]; then
  sed "s|@@APP_TITLE@@|$TITLE|" "$KIT/index.html" > "$WEB/index.html"; say "created theme/web/index.html (title \"$TITLE\", phone nav)"
elif ! grep -q 'ham-phone-nav.js' "$WEB/index.html"; then
  if grep -q '</body>' "$WEB/index.html"; then
    # awk, not sed: BSD sed writes a literal "n" for \n in a replacement (macOS)
    awk '!d && /<\/body>/ { sub(/<\/body>/, "  <script src=\"js/ham-phone-nav.js?{{cachebust}}\"></script>\n  </body>"); d=1 } { print }' \
      "$WEB/index.html" > "$WEB/index.html.ui-kit" && mv "$WEB/index.html.ui-kit" "$WEB/index.html"
    say "theme/web/index.html: phone-nav script added (the app's own file kept)"
  else say "WARNING: theme/web/index.html has no </body>: add <script src=\"js/ham-phone-nav.js\"></script> by hand"; fi
fi

# ---- model ----
[ "$MODEL" = 1 ] || { say "model part skipped (--no-model): send bin/ui-starter.scm through apply"; exit 0; }
# the model half opens the sidebar on desktop; only the theme half closes it at phone width: never one without the other
for f in _ham-ui-kit.scss js/ham-phone-nav.js; do
  [ -s "$WEB/$f" ] || { echo "ui-kit: theme/web/$f is missing: the model half would leave the sidebar open at phone width; nothing applied" >&2; exit 1; }
done
grep -q 'ham-phone-nav.js' "$WEB/index.html" 2>/dev/null \
  || { echo "ui-kit: theme/web/index.html does not load js/ham-phone-nav.js; add the script line, then re-run; nothing applied" >&2; exit 1; }
resolve_mendix_bin || true
[ -x "${MENDIX:-}" ] || { echo "ui-kit: no mendix CLI (MENDIX_BIN); theme installed, model part not run" >&2; exit 2; }
mendix_cmds  # MX_RUN: `script run` (0.0.11-beta) or run-scheme (project-bin/mendix-bin.sh)
case "$MENDIX" in *mendix-linux) ;; *) . "$TOOLKIT_ROOT/project-bin/mendix-java.sh"; resolve_java25 >/dev/null || exit 2 ;; esac
# errors the app had BEFORE the kit: say which modules, and touch nothing (the save below needs an error-free run)
pre="$(printf '%s\n' "(import (scheme base) (mendix))" \
  "(define own (map qualified-name (filter (lambda (m) (and (not (property m 'fromAppStore)) (not (eq? (qualified-name m) 'System)))) (modules))))" \
  "(apply append (map (lambda (m) (let ((n (length (diagnostics (ref m 'Module) 'error)))) (if (> n 0) (list (list m n)) '()))) own))" \
  | mendix_scm | "$MENDIX" $MX_RUN "$MPR" - --value 2>/dev/null | grep -v '^Picked up' | tail -1)"
case "$pre" in
  "()") ;;
  "(("*) echo "ui-kit: the model already has errors, before the kit: $pre (module error-count); fix those first, nothing saved" >&2; exit 1 ;;
  *) echo "ui-kit: could not read the model's errors (${pre:-no output}); nothing applied" >&2; exit 1 ;;
esac
# save only when the run left no error in the app's own modules (us-errors, the script's last define)
out="$( { sed "s|@@APP_TITLE@@|$TITLE|; s|@@VIA_KIT@@|#t|" "$TOOLKIT_ROOT/project-bin/ui-starter.scm"; printf '(if (null? us-errors) (save!) (quote not-saved))\n'; } \
  | mendix_scm | "$MENDIX" $MX_RUN "$MPR" - 2>&1 | grep -v '^Picked up' || true)"
case "$out" in
  *"(saved saved)"*|*"(saved #t)"*) say "model: AppShell.App_Layout + SNIP_UserBar, pages moved, menu icons; saved" ;;
  *) echo "$out" | head -20 >&2; echo "ui-kit: the model part failed, or its own changes left errors (above); nothing saved" >&2; exit 1 ;;
esac
