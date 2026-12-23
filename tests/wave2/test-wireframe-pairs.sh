#!/usr/bin/env bash
# Usage: bash tests/wave2/test-wireframe-pairs.sh [path-to-wireframe-pairs.js]
#
# project-bin/wireframe-pairs.js on captured wireframes (fixtures/wireframe-pairs/CAPTURE.md):
#   P1-P3  the denominator "N of M wireframes paired", exit 1 and the name of every UNPAIRED one
#   P4     pair images at 1280 and 390, built shots named <Page>-<w>.png or <Module>.<Page>@<w>.png
#   P5     drawn from the frozen set (first model commit; a register `Wireframes frozen:` line wins),
#          not from a wireframe edited after it
#   P7     states drawn as .wf-state blocks (screen-brief.md) are annotation: left out of the pair image by default
# SKIP without Node + Playwright.
set -uo pipefail
JS="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/project-bin/wireframe-pairs.js}"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/wireframe-pairs"
command -v git >/dev/null 2>&1 && command -v node >/dev/null 2>&1 || { echo "SKIP: no git or node"; exit 0; }
node -e "require(process.env.PLAYWRIGHT_PATH||'playwright')" >/dev/null 2>&1 || { echo "SKIP: no Playwright (npm i -D playwright, or PLAYWRIGHT_PATH)"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/wf-pairs.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
shot() { mkdir -p "$(dirname "$1")"; head -c 12000 /dev/urandom > "$1"; }

P="$WORK/p"; mkdir -p "$P/design/wireframes" "$P/shots"
cp "$FX/Catalogue.c46ef5f.html" "$P/design/wireframes/Catalogue.html"; cp "$FX/PurchaseRequestDetail.html" "$P/design/wireframes/"
git -C "$P" init -q && git -C "$P" add -A && git -C "$P" commit -qm stage3
echo m > "$P/App.mpr" && git -C "$P" add App.mpr && git -C "$P" commit -qm model
fz="$(git -C "$P" rev-parse --short HEAD)"
cp "$FX/Catalogue.ca1739b.html" "$P/design/wireframes/Catalogue.html"     # the D-5.6 redraw, after the freeze
w=1280; shot "$P/shots/Equipment.Catalogue-$w.png"; w=390; shot "$P/shots/Equipment.Catalogue@$w.png"
out="$(cd "$P" && node "$JS" --shots shots 2>&1)"; rc=$?
case "$out" in *"1 of 2 wireframes paired at 1280 and 390"*) ok "P1 1 of 2 paired, the denominator stated" ;; *) bad "P1" "$out" ;; esac
[ "$rc" = 1 ] && ok "P2 exit 1 while a wireframe is unpaired" || bad "P2 exit $rc"
case "$out" in *"UNPAIRED PurchaseRequestDetail@1280"*) ok "P3 the unpaired one is named" ;; *) bad "P3" "$out" ;; esac
[ -s "$P/design/ui-reviews/wireframe-pairs/Catalogue-1280.png" ] && [ -s "$P/design/ui-reviews/wireframe-pairs/Catalogue-390.png" ] \
  && ok "P4 pair images at 1280 and 390 (both shot-name forms read)" || bad "P4 no pair images"
grep -q "wireframes from $fz (first model commit)" "$P/design/ui-reviews/wireframe-pairs/index.html" \
  && ok "P5 drawn from the frozen set (first model commit), not the edited working tree" || bad "P5" "$(head -3 "$P/design/ui-reviews/wireframe-pairs/index.html")"
first="$(git -C "$P" rev-parse --short HEAD~1)"; printf 'Wireframes frozen: %s\n' "$first" > "$P/PROJECT.md"
out="$(cd "$P" && node "$JS" --shots shots 2>&1)"
grep -q "wireframes from $first (register)" "$P/design/ui-reviews/wireframe-pairs/index.html" \
  && ok "P6 a register 'Wireframes frozen:' line is the freeze point" || bad "P6" "$(head -3 "$P/design/ui-reviews/wireframe-pairs/index.html")"

sed 's#</body>#<div class="wf-state" data-state="empty" style="height:400px;background:red">Nothing yet</div></body>#' "$FX/Catalogue.c46ef5f.html" > "$P/design/wireframes/Catalogue.html"
grep -q wf-state "$P/design/wireframes/Catalogue.html" || bad "P7 fixture: no </body> to add the state to"
git -C "$P" add design/wireframes && git -C "$P" commit -qm state; printf 'Wireframes frozen: %s\n' "$(git -C "$P" rev-parse --short HEAD)" > "$P/PROJECT.md"
pair() { rm -rf "$P/design/ui-reviews"; (cd "$P" && node "$JS" --shots shots "${@:2}" >/dev/null 2>&1); cp "$P/design/ui-reviews/wireframe-pairs/Catalogue-1280.png" "$WORK/$1.png"; }
pair default; pair hidden --hide .wf-contract,.wf-notes,.wf-state; pair shown --hide .wf-contract,.wf-notes
cmp -s "$WORK/hidden.png" "$WORK/shown.png" && bad "P7 fixture: the state block is not visible when shown"
cmp -s "$WORK/default.png" "$WORK/hidden.png" && ok "P7 a drawn .wf-state block is left out of the pair image by default" || bad "P7 the state block shows in the pair image"

echo
echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
