#!/usr/bin/env bash
# Usage: bash tests/wave2/test-ui-kit.sh [toolkit-root]
#
# The UI starter kit (X3): bin/ui-kit.sh (installer), project-bin/ui-starter.scm (model half), project-bin/ui-kit/
# (theme half), tests/lib.js menu()/atWidth(), and its wiring into init-project.sh --blank and the install manifest.
# Offline part (always): the installer on a project tree with an empty .mpr and the stock theme files, --no-model.
# Evidence part (always): fixtures/ui-kit/shots/*/measure.json are CAPTURED from the field run (CAPTURE.md); the stock
# arm is the positive control that the measurements can see each defect, the kit arm that the kit removed it.
# Live part (UI_KIT_LIVE=1 and a mendix CLI): a fresh blank app, the kit with its model half, then the fixture's
# module row and a starter re-run; asserts what the run returns and that mendix check stays at 0 errors. ~40 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -x "$TK/bin/ui-kit.sh" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/ui-kit"
KIT="$TK/bin/ui-kit.sh"
. "$TK/bin/lib/portable.sh"   # resolve_py
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

mkproj() {  # mkproj <dir> <App>: an empty .mpr and the blank app's theme/web (main.scss as create-project writes it)
  mkdir -p "$1/app/theme/web/js"; : > "$1/app/$2.mpr"
  printf '@import "custom-variables";\n@import "theme-dark";\n@import "theme-neutral";\n' > "$1/app/theme/web/main.scss"
}

# U1: a fresh install writes the three theme files, the import once, the title from the model name
P="$WORK/p1"; mkproj "$P" PurchaseRequests
out="$("$KIT" "$P" --no-model 2>&1)"; rc=$?
[ "$rc" = 0 ] && ok "U1 install exit 0" || bad "U1 install exit $rc: $out"
for f in _ham-ui-kit.scss js/ham-phone-nav.js index.html; do
  [ -s "$P/app/theme/web/$f" ] && ok "U1 theme/web/$f written" || bad "U1 theme/web/$f missing"
done
grep -q '<title>Purchase Requests</title>' "$P/app/theme/web/index.html" && ok "U1 title from the model name" || bad "U1 title: $(grep -o '<title>.*</title>' "$P/app/theme/web/index.html")"
grep -q 'js/ham-phone-nav.js' "$P/app/theme/web/index.html" && ok "U1 index.html loads the phone nav" || bad "U1 no phone-nav script"
grep -q '@@' "$P/app/theme/web/index.html" && bad "U1 placeholder left in index.html" || ok "U1 no placeholder left"
[ "$(grep -c '^@import "ham-ui-kit";' "$P/app/theme/web/main.scss")" = 1 ] && ok "U1 main.scss imports the kit once" || bad "U1 import count"
case "$out" in *"model part skipped"*) ok "U1 --no-model says the model part was skipped" ;; *) bad "U1 no skip notice: $out" ;; esac

# U1b: the single-tree layout (the .mpr at the project root, theme/web beside it) installs the same way
P1b="$WORK/p1b"; mkdir -p "$P1b/theme/web"; : > "$P1b/Tracker.mpr"; printf '@import "custom-variables";\n' > "$P1b/theme/web/main.scss"
"$KIT" "$P1b" --no-model >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && [ -s "$P1b/theme/web/_ham-ui-kit.scss" ] && grep -q '<title>Tracker</title>' "$P1b/theme/web/index.html" \
  && ok "U1b single-tree layout: installed beside the root .mpr" || bad "U1b single-tree layout (rc $rc)"

# U2: a second run changes nothing
( cd "$P/app/theme/web" && cat main.scss index.html _ham-ui-kit.scss js/ham-phone-nav.js | cksum ) > "$WORK/before"
"$KIT" "$P" --no-model >/dev/null 2>&1; rc=$?
( cd "$P/app/theme/web" && cat main.scss index.html _ham-ui-kit.scss js/ham-phone-nav.js | cksum ) > "$WORK/after"
[ "$rc" = 0 ] && cmp -s "$WORK/before" "$WORK/after" && ok "U2 re-run is a no-op" || bad "U2 re-run changed files (rc $rc)"

# U3: the app's own index.html keeps its content and gains the script once; an edited kit partial is kept
P="$WORK/p3"; mkproj "$P" SampleAppB
printf '<html><head><title>Own</title></head>\n<body>\n<div id="root"></div>\n</body>\n</html>\n' > "$P/app/theme/web/index.html"
printf '// edited by the app\n' > "$P/app/theme/web/_ham-ui-kit.scss"
out="$("$KIT" "$P" --no-model 2>&1)"; "$KIT" "$P" --no-model >/dev/null 2>&1
grep -q '<title>Own</title>' "$P/app/theme/web/index.html" && ok "U3 own index.html kept" || bad "U3 own index.html replaced"
[ "$(grep -c 'ham-phone-nav.js' "$P/app/theme/web/index.html")" = 1 ] && ok "U3 script added exactly once over two runs" || bad "U3 script count $(grep -c 'ham-phone-nav.js' "$P/app/theme/web/index.html")"
grep -q 'edited by the app' "$P/app/theme/web/_ham-ui-kit.scss" && ok "U3 edited kit partial kept" || bad "U3 edited kit partial overwritten"
case "$out" in *"keep theme/web/_ham-ui-kit.scss"*) ok "U3 says it kept the edited partial" ;; *) bad "U3 silent about the edited partial: $out" ;; esac

# U4: refusals — no model (3), a title that would break the sed/HTML (2), an index.html without </body> (warn, unchanged)
mkdir -p "$WORK/empty"; "$KIT" "$WORK/empty" --no-model >/dev/null 2>&1; rc=$?
[ "$rc" = 3 ] && ok "U4 no .mpr: exit 3" || bad "U4 no .mpr: exit $rc"
P="$WORK/p4"; mkproj "$P" App
"$KIT" "$P" --no-model --title 'A|B' >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "U4 title with | refused: exit 2" || bad "U4 title with |: exit $rc"
[ -e "$P/app/theme/web/index.html" ] && bad "U4 refused run still wrote index.html" || ok "U4 refused run wrote nothing"
printf '<html>no body tag\n' > "$P/app/theme/web/index.html"
out="$("$KIT" "$P" --no-model 2>&1)"
case "$out" in *WARNING*"</body>"*) ok "U4 index.html without </body>: warns" ;; *) bad "U4 no warning: $out" ;; esac
[ "$(cat "$P/app/theme/web/index.html")" = '<html>no body tag' ] && ok "U4 that index.html is unchanged" || bad "U4 index.html changed"

# U5: the model half is well-formed and placeholder-driven; the kit is wired where a project gets it
S="$TK/project-bin/ui-starter.scm"
bal="$(sed 's/;.*$//' "$S" | tr -cd '()' | awk '{o=gsub(/\(/,"");c=gsub(/\)/,""); print o-c}')"
[ "$bal" = 0 ] && ok "U5 ui-starter.scm parentheses balance" || bad "U5 ui-starter.scm parentheses off by $bal"
grep -q '@@APP_TITLE@@' "$S" && ok "U5 ui-starter.scm takes the title placeholder" || bad "U5 no @@APP_TITLE@@"
grep -q '"$TOOLKIT_ROOT/bin/ui-kit.sh"' "$TK/bin/init-project.sh" && ok "U5 init --blank runs ui-kit.sh" || bad "U5 init does not run ui-kit.sh"
grep -q 'part demoUsers' "$TK/bin/init-project.sh" && ok "U5 init --blank removes the template demo users" || bad "U5 template demo users stay"
. "$TK/bin/lib/install-manifest.sh" 2>/dev/null
case " $MXTK_PROJECT_BIN " in *" ui-starter.scm "*) ok "U5 ui-starter.scm in the install manifest (sync refreshes it)" ;; *) bad "U5 ui-starter.scm not in MXTK_PROJECT_BIN" ;; esac
grep -q 'for f in $MXTK_PROJECT_BIN; do' "$TK/bin/init-project.sh" && ok "U5 init installs bin/ui-starter.scm (it copies the install manifest)" || bad "U5 init does not install ui-starter.scm"
grep -q '"-7q"' "$TK/skills/mendixcli-build-loop.md" && ok "U5 demo-password recipe always has a digit" || bad "U5 demo-password recipe can lack a digit"

# U5b (review of #72): the three guards are in the code, not only in the text
grep -q "'EnumerationAttributeType" "$S" && grep -q '(us-enum-attr? a)' "$S" && ok "U5b badge step filters on Enumeration attributes" || bad "U5b badge step does not check the attribute type"
grep -q "(if us-layout-new '(Atlas_Core.Atlas_Default Atlas_Core.Atlas_TopBar) '(Atlas_Core.Atlas_Default))" "$S" \
  && ok "U5b Atlas_TopBar pages move only on the run that makes the layout" || bad "U5b Atlas_TopBar pages move on every run"
grep -q "(map (lambda (m) (diagnostics (ref m 'Module) 'error)) us-own-modules)" "$S" && ok "U5b errors read over every module of the app's own" || bad "U5b errors read over AppShell only"
grep -q '(if (null? us-errors) (save!)' "$KIT" && ok "U5b ui-kit.sh saves only without errors" || bad "U5b ui-kit.sh saves regardless of errors"
grep -q '(if us-via-kit' "$S" && grep -q 's|@@VIA_KIT@@|#t|' "$KIT" && ok "U5b the theme-half reminder is left out when ui-kit.sh runs the starter" || bad "U5b theme-half reminder printed on every run"
grep -q 'already has errors, before the kit' "$KIT" && ok "U5b errors from before the kit are named apart" || bad "U5b pre-existing errors not told apart"
grep -q "theme-half-required" "$S" && ok "U5b the starter's result names the theme half it needs" || bad "U5b no theme-half warning in the result"
# the installer refuses the model half when the phone nav is not loaded (an app index.html without </body>): offline
P="$WORK/p5"; mkproj "$P" Guarded; printf '<html>no body tag\n' > "$P/app/theme/web/index.html"
out="$(MENDIX_BIN=/nonexistent "$KIT" "$P" 2>&1)"; rc=$?
[ "$rc" = 1 ] && case "$out" in *"does not load js/ham-phone-nav.js"*"nothing applied"*) true ;; *) false ;; esac \
  && ok "U5b model half refused without the phone nav: exit 1" || bad "U5b model half not refused (rc $rc): $out"
rm -f "$P/app/theme/web/_ham-ui-kit.scss"; printf '<html><body></body></html>\n' > "$P/app/theme/web/index.html"
: > "$P/app/theme/web/_ham-ui-kit.scss"   # present but empty = edited away: kept by the installer, refused by the guard
out="$(MENDIX_BIN=/nonexistent "$KIT" "$P" 2>&1)"; rc=$?
[ "$rc" = 1 ] && case "$out" in *"_ham-ui-kit.scss is missing"*) true ;; *) false ;; esac \
  && ok "U5b model half refused without the theme partial: exit 1" || bad "U5b empty partial not refused (rc $rc): $out"

# U6: tests/lib.js exports the two helpers
if command -v node >/dev/null; then
  ex="$(node -e 'const l=require(process.argv[1]);console.log(typeof l.menu, typeof l.atWidth)' "$TK/project-bin/journeys-lib.js" 2>&1)"
  [ "$ex" = "function function" ] && ok "U6 lib.js exports menu and atWidth" || bad "U6 lib.js exports: $ex"
else ok "U6 skipped (no node)"; fi

# U7: the captured field run. Stock arm = positive control (the probe sees each defect), kit arm = defect gone.
# The assertions are in fixtures/ui-kit/measure-check.py (one "ok   "/"FAIL " line each).
if PY="$(resolve_py 2>/dev/null)"; then
  res="$("$PY" "$FX/measure-check.py" "$FX/shots/stock/measure.json" "$FX/shots/kit/measure.json" 2>&1)"
  while IFS= read -r l; do case "$l" in "ok   "*) ok "${l#ok   }" ;; *) bad "${l#FAIL }" ;; esac; done <<< "$res"
else ok "U7 skipped (no Python)"; fi

# U8 (live, opt-in): the kit on a fresh blank app, the fixture's module row, the starter re-run, mendix check
if [ "${UI_KIT_LIVE:-0}" = 1 ]; then
  . "$TK/project-bin/mendix-bin.sh"; resolve_mendix_bin || true
  if [ -x "${MENDIX:-}" ]; then
    mendix_cmds   # MX_RUN/MX_CREATE/MX_CHECK: 0.0.11-beta groups (script run) or 0.0.7 flat names (run-scheme)
    . "$TK/project-bin/mendix-java.sh"; resolve_java25 >/dev/null || true   # else the check below reports CE6208: the machine's Java, not the app
    L="$WORK/live"; mkdir -p "$L"
    "$MENDIX" $MX_CREATE --app-name LiveKit --output-dir "$L/app" >/dev/null 2>&1
    # a module named like a user role: (diagnostics 'User ...) is ambiguous there, the kit must ask for the module by type
    "$MENDIX" $MX_RUN "$L/app/LiveKit.mpr" -e "(import (scheme base) (mendix)) (create-module! 'User) (save!)" >/dev/null 2>&1
    out="$(MENDIX_BIN="$MENDIX" "$KIT" "$L" 2>&1)"; rc=$?
    [ "$rc" = 0 ] && case "$out" in *"model: AppShell"*saved*) true ;; *) false ;; esac && ok "U8 kit with its model half on a blank app with a module User" || bad "U8 kit: rc $rc $out"
    # the fixture row is written for 0.0.11 (allow!); 0.0.7 named it allow-page!
    { sed "s|@@DEMO_PW@@|Live-Fixture-7q|" "$FX/field-app.scm"; echo "(save!)"; } | mendix_scm \
      | { if [ "$MX_FORM" = flat ]; then sed 's/^(allow! /(allow-page! /'; else cat; fi; } | "$MENDIX" $MX_RUN "$L/app/LiveKit.mpr" - >/dev/null 2>&1
    r="$(sed 's|@@APP_TITLE@@|Live Kit|; s|@@VIA_KIT@@|#f|' "$S" | mendix_scm | "$MENDIX" $MX_RUN "$L/app/LiveKit.mpr" - -n 2>&1 | grep -o '(ui-starter.*(errors ()))')"
    { sed 's|@@APP_TITLE@@|Live Kit|; s|@@VIA_KIT@@|#f|' "$S"; echo '(if (null? us-errors) (save!) (quote not-saved))'; } | mendix_scm | "$MENDIX" $MX_RUN "$L/app/LiveKit.mpr" - >/dev/null 2>&1
    t="$(sed 's|@@APP_TITLE@@|Live Kit|; s|@@VIA_KIT@@|#f|' "$S" | mendix_scm | "$MENDIX" $MX_RUN "$L/app/LiveKit.mpr" - -n 2>&1 | grep -c 'theme-half-required')"
    [ "$t" -ge 1 ] && ok "U8 a run not started by ui-kit.sh names the theme half it needs" || bad "U8 no theme-half reminder on the MCP route"
    case "$r" in *"(moved-pages 1) (icons-added 3) (badge-columns 1)"*) ok "U8 re-run: 1 page moved, 3 icons, 1 badge column, 0 errors" ;; *) bad "U8 re-run returned: ${r:-nothing}" ;; esac
    "$MENDIX" $MX_CHECK "$L/app/LiveKit.mpr" >/dev/null 2>&1 && ok "U8 mendix check: 0 errors" || bad "U8 mendix check reports errors"
    r="$( { cat "$FX/rerun-guards.scm"; sed 's|@@APP_TITLE@@|Live Kit|; s|@@VIA_KIT@@|#f|' "$S" | grep -v '^(import'; } | mendix_scm | "$MENDIX" $MX_RUN "$L/app/LiveKit.mpr" - -n 2>&1 | grep -o '(moved-pages [0-9]*) (icons-added [0-9]*) (badge-columns [0-9]*)')"
    [ "$r" = "(moved-pages 0) (icons-added 0) (badge-columns 0)" ] && ok "U8 re-run leaves an Atlas_TopBar page and a String *Status column alone" || bad "U8 guards re-run returned: ${r:-nothing}"
    E="$WORK/err"; mkdir -p "$E"; "$MENDIX" $MX_CREATE --app-name ErrKit --output-dir "$E/app" >/dev/null 2>&1
    "$MENDIX" $MX_RUN "$E/app/ErrKit.mpr" -e "(import (scheme base) (mendix)) (create-microflow! 'MyFirstModule '(microflow ACT_Broken (returns Boolean) (1 change Nope (set MyFirstModule.X.Y \"1\")) (2 end \"true\"))) (save!)" >/dev/null 2>&1
    out="$(MENDIX_BIN="$MENDIX" "$KIT" "$E" 2>&1)"; rc=$?
    has="$("$MENDIX" $MX_RUN "$E/app/ErrKit.mpr" -e "(import (scheme base) (mendix)) (memq 'AppShell (map qualified-name (modules)))" 2>&1 | grep -c AppShell)"
    case "$out" in *"already has errors, before the kit: ((MyFirstModule "*"fix those first, nothing saved"*) ok "U8 pre-existing errors named by module" ;; *) bad "U8 pre-existing errors message: $out" ;; esac
    [ "$rc" = 1 ] && [ "$has" = 0 ] && ok "U8 an app with errors: model half not saved, exit 1" || bad "U8 app with errors: rc $rc, AppShell saved=$has"
  else ok "U8 skipped (UI_KIT_LIVE=1 but no mendix CLI)"; fi
fi

echo "test-ui-kit: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
