#!/usr/bin/env bash
# test-assemble-prototype.sh: ids and styles survive the assembly into prototype.html.
# Ported from upstream PR #990: its #915, #918 and wireframe-kit cases only (the full upstream fixture was cut from this fork).
# Each names a defect the prototype had with exit 0: SVG arrowheads that vanished, a centred card drawn top-left.
#
# Usage: bash tests/wave2/test-assemble-prototype.sh [path-to-assemble-prototype.js]
set -u
TOOLKIT="$(cd "$(dirname "$0")/../.." && pwd)"
SUT="${1:-$TOOLKIT/project-bin/assemble-prototype.js}"
SUT="$(cd "$(dirname "$SUT")" && pwd)/$(basename "$SUT")"
PASS=0; FAIL=0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
ok()   { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad()  { FAIL=$((FAIL+1)); printf '  FAIL %s\n     %s\n' "$1" "${2:-}"; }
check(){ if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected '$3', got '$2'"; fi; }
has()  { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "missing '$3'" ;; esac; }
hasnt(){ case "$2" in *"$3"*) bad "$1" "unexpected '$3'" ;; *) ok "$1" ;; esac; }
count(){ printf '%s' "$1" | grep -o -- "$2" | wc -l | tr -d ' '; }
command -v node >/dev/null 2>&1 || { echo "test-assemble-prototype: node not available, skipping"; exit 0; }

# ── #915: url(#X) references move with the ids they name; #918: a head comment that says <style> ──
# Before #915 the ids were namespaced and every url(#X) still named the old id, so SVG arrowheads,
# gradients and clip paths vanished from prototype.html (exit 0). Before #918 the head <style> regex
# started inside a comment mentioning "<style>" and the first CSS rule got the comment as selector.
U="$TMP/urlref"; mkdir -p "$U/wf"; echo '/* ds */' > "$U/ds.css"
cat > "$U/wf/ArrowDemo.html" <<'WF'
<html><head><style>.x { fill: url(#g1) }</style></head><body>
<a href="Comment.html">c</a>
<svg><defs><marker id="arr" viewBox="0 0 10 10"><path d="M0,0 L10,5 L0,10 z"/></marker>
<linearGradient id="g1"><stop offset="0" stop-color="#000"/></linearGradient>
<clipPath id="clip"><rect width="5" height="5"/></clipPath></defs>
<path d="M10,30 L180,30" marker-end="url(#arr)"/>
<rect width="50" height="10" fill="url('#g1')"/>
<rect style="clip-path: url(#clip)" fill="url(#not-on-this-screen)"/>
</svg>
<style>.y { stroke: url(#arr) }</style>
</body></html>
WF
cat > "$U/wf/Comment.html" <<'WF'
<html><head><!-- note: the <style> below is drawing layout -->
<style>.first-rule{display:flex;justify-content:center} .second-rule{color:#123456}</style></head>
<body><a href="ArrowDemo.html">a</a><script>/* <!-- kept: JS, not an HTML comment --> */ var k = 1;</script></body></html>
WF
node "$SUT" --wireframes "$U/wf" --ds "$U/ds.css" --out "$U/prototype.html" >/dev/null 2>&1 </dev/null
UH="$(cat "$U/prototype.html" 2>/dev/null)"
has   "both screens are assembled" "$UH" 'data-route="arrow-demo"'
has   "#915 marker-end url(#X) is namespaced with its id" "$UH" 'marker-end="url(#arrow-demo--arr)"'
has   "#915 quoted fill url('#X') is namespaced" "$UH" "fill=\"url('#arrow-demo--g1')\""
has   "#915 url(#X) inside style= is namespaced" "$UH" 'clip-path: url(#arrow-demo--clip)'
has   "#915 a url(#X) naming no id on this screen is left as drawn" "$UH" 'fill="url(#not-on-this-screen)"'
hasnt "#915 no url() still names a bare screen id" "$UH" 'url(#arr)'
check "#915 a body <style> url(#X) is namespaced once, not twice" "$(count "$UH" 'arrow-demo--arrow-demo--')" "0"
has   "#915 a body <style> url(#X) is namespaced" "$UH" 'stroke: url(#arrow-demo--arr)'
has   "#918 the first rule after a head comment mentioning <style> is scoped" "$UH" 'section[data-route="comment"] .first-rule{display:flex'
hasnt "#918 the comment text is not read as CSS" "$UH" 'below is drawing layout'
has   "#918 a <!-- inside a <script> is kept (JS, not a comment)" "$UH" 'kept: JS, not an HTML comment'

# ── the shipped low-fi sheet: a wireframe's <link> is not carried, so the file is inlined ──
K="$TMP/kit"; mkdir -p "$K/design/wireframes"
printf '.btn { min-height: 44px }\n' > "$K/design/ds.css"
cp "$TOOLKIT/templates/design/wireframe.css" "$K/design/wireframes/wireframe.css"
cat > "$K/design/wireframes/Home.html" <<'WF'
<html><head><title>Start</title><link rel="stylesheet" href="wireframe.css"><link rel="stylesheet" href="../ds.css"></head>
<body><main><h1>Start</h1></main></body></html>
WF
( cd "$K" && node "$SUT" >/dev/null 2>&1 )
KH="$(cat "$K/design/prototype.html" 2>/dev/null)"
check "wireframe.css inlined exactly once"        "$(count "$KH" '<style data-proto-wireframe>')" "1"
case "$KH" in *'<style data-proto-wireframe>'*'<style data-proto-ds>'*) ok "wireframe.css comes before ds.css, so ds.css wins" ;; *) bad "wireframe.css comes before ds.css" "order wrong" ;; esac
hasnt "no wireframe.css file: no extra style block" "$UH" 'data-proto-wireframe'
hasnt "the sheet holds no tag text"               "$(cat "$K/design/wireframes/wireframe.css")" '<'
for case_ in own other; do
  C="$TMP/kit-$case_"; mkdir -p "$C/design/wireframes"; echo '/* ds */' > "$C/design/ds.css"
  if [ "$case_" = own ]; then echo '.row{}' > "$C/design/wireframes/wireframe.css"; href=wireframe.css
  else cp "$TOOLKIT/templates/design/wireframe.css" "$C/design/wireframes/my-wireframe.css"; href=my-wireframe.css; fi
  printf '<html><head><link rel="stylesheet" href="%s"></head><body><h1>Start</h1></body></html>\n' "$href" > "$C/design/wireframes/Home.html"
  ( cd "$C" && node "$SUT" >/dev/null 2>&1 )
  [ -f "$C/design/prototype.html" ] || bad "$case_: prototype written" ""
  hasnt "$case_ stylesheet is not the kit: no style block" "$(cat "$C/design/prototype.html" 2>/dev/null)" '<style data-proto-wireframe>'
done
hasnt "no external reference in the sheet"        "$(cat "$K/design/wireframes/wireframe.css")" '@import'
hasnt "no url() in the sheet"                     "$(cat "$K/design/wireframes/wireframe.css")" 'url('

# ── an older, locally edited or missing prototype-route.js beside the two readers: a warning, never a crash ──
# Two real ways to get there: `sync-project.sh <p> --only-bin process-map.js` on an older project, and a normal sync,
# which refreshes these two and keeps an edited prototype-route.js. Both ended in "kitCss is not a function".
PB="$(dirname "$SUT")"; FIXPM="$TOOLKIT/tests/wave2/fixtures/process-map"
for h in old missing; do
  B="$TMP/h-$h"; mkdir -p "$B/bin"; cp "$PB/assemble-prototype.js" "$PB/process-map.js" "$PB/process-map.template.html" "$B/bin/"
  # old = the helper as it was before the kit: no kitCss function, no export
  [ "$h" = missing ] || sed -e '/^function kitCss/,/^}/d' -e 's/kitCss, //' "$PB/prototype-route.js" > "$B/bin/prototype-route.js"
  cp -R "$FIXPM/." "$B/p"; cp "$TOOLKIT/templates/design/wireframe.css" "$B/p/design/wireframes/"
  node "$B/bin/process-map.js" anchor --project "$B/p" >/dev/null 2>&1
  E="$(node "$B/bin/process-map.js" build --project "$B/p" 2>&1 >/dev/null)"; rc=$?
  check "process-map builds with a helper that is $h" "$rc" "0"
  has   "...and names the update" "$E" "--upgrade-bin prototype-route.js"
  check "...in one line" "$(printf '%s\n' "$E" | grep -c 'kitCss')" "1"
  E="$(cd "$B/p" && node "$B/bin/assemble-prototype.js" 2>&1 >/dev/null)"; rc=$?
  if [ "$h" = old ]; then check "assemble-prototype assembles with an old helper" "$rc" "0"
  else check "assemble-prototype without its helper stops with a message, no stack" "$rc" "2"; hasnt "...no stack trace" "$E" "    at "; fi
  has   "...and names the update" "$E" "--upgrade-bin prototype-route.js"
done

printf '\ntest-assemble-prototype: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
