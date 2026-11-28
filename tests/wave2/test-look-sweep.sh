#!/usr/bin/env bash
# Usage: bash tests/wave2/test-look-sweep.sh [path-to-toolkit-root]
#
# test-look-sweep.sh — the LOOK producer (project-bin/look-shots.js) and the wiring sweep (project-bin/wiring-sweep.js)
# parse REAL Mendix CLI 11.16.1 answers, and the look/sweep obligations read what they write.
#
# Golden input, captured (CLAUDE.md "Shipping an instrument" rule 1), from the copy of the second field build
# (Mendix CLI 11.16.1, Linux x64), fixtures/look-sweep/:
#   model-reads.json   the 15 MCP `read` answers readModel() asked for: (documents 'Page 'Requisitions),
#                      (navigation-view), (security-view), and per page (widget-names), (page-view), allowedRoles
#   sweep.md           bin/wiring-sweep.js's output on the running app
#   ui-review.html     bin/look-shots.js's report, "what I saw" cells filled by the reviewer
# Asserted: 4 pages; 7 clickable model widgets (3 + 2 + 2 + 0); 3 user roles; 2 home pages; 3 menu items; the
# derived routes; the sweep's "S of N" line; the look obligation PASS on the filled report and FAULT with one cell
# emptied or removed, with every look-shots.js trace deleted (manifest key, date key on the route), PASS + WARN on a
# hand-written report dated before the cells, and judged on the module's own report only; the sweep obligation PASS
# on the captured sweep.md; T9: look-shots.js --final --from-shots over the build4 field run's captured manifests
# (fixtures/look-sweep/final/) writes the captured final-look skeleton, --final --close refuses/accepts, and the
# final-look obligation FAULTs the skeleton and PASSes the filled report.
# No app, no browser, no MCP server: readModel() takes the captured answers as its read function.
set -uo pipefail
TK="$(cd "${1:-$(dirname "$0")/../..}" && pwd)"
FX="$TK/tests/wave2/fixtures/look-sweep"
OBCHECK="$TK/bin/lib/obligation-check.sh"
for f in "$TK/project-bin/look-shots.js" "$FX/model-reads.json" "$FX/sweep.md" "$FX/ui-review.html" "$OBCHECK"; do
  [ -r "$f" ] || { echo "missing $f"; exit 2; }
done
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/look-sweep.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

echo "== T1: the model parse of the captured answers =="
out="$(node -e '
const S = require(process.argv[1]); const R = require(process.argv[2]);
S.readModel("Requisitions", async s => { if (!(s in R)) throw new Error("not captured: " + s); return R[s]; }).then(m => {
  const r = S.deriveRoutes(m, {});
  const click = m.pages.map(p => m.info[p].widgets.filter(w => w.clickable).length);
  console.log("pages=" + m.pages.length);
  console.log("clickable=" + click.reduce((a, b) => a + b, 0) + " per-page=" + click.join(","));
  console.log("roles=" + Object.keys(m.userRoles).length + " homes=" + m.homes.length + " menu=" + m.menu.length);
  console.log("change=" + m.pages.flatMap(p => m.info[p].widgets.filter(w => w.mayChangeData).map(w => w.name)).sort().join(","));
  for (const p of m.pages) console.log("route " + p + " = " + (r.routes[p] || []).map(x => x.role + ":" + x.how).join(" | "));
}).catch(e => { console.log("ERR " + e.message); process.exit(1); });
' "$TK/project-bin/look-shots.js" "$FX/model-reads.json" 2>&1)"
echo "$out" | sed 's/^/     /'
grep -qx 'pages=4' <<<"$out" && ok "4 pages from (documents 'Page 'Requisitions)" || bad "page count"
grep -qx 'clickable=7 per-page=3,2,2,0' <<<"$out" && ok "7 clickable model widgets (3,2,2,0)" || bad "clickable widget count"
grep -qx 'roles=3 homes=2 menu=3' <<<"$out" && ok "3 user roles, 2 home pages, 3 menu items" || bad "navigation/security parse"
grep -qx 'change=approveButton,rejectButton,saveButton,submitButton' <<<"$out" && ok "4 data-changing (destructive) actions" || bad "destructive classification"
grep -q 'route Requisitions.Approver_Home = Approver:home page$' <<<"$out" && ok "Approver_Home: Approver's own home page" || bad "role home page route"
grep -q 'route Requisitions.Requisition_Edit = .*Requester:home page > Requester_Home > newButton' <<<"$out" && ok "Requisition_Edit reached through a button of a reached page" || bad "button route"
grep -q 'route Requisitions.Department_Overview = .*Approver:home page > menu "Departments"' <<<"$out" && ok "Department_Overview through the menu" || bad "menu route"

echo "== T2: the captured sweep.md states its denominator and every bad row =="
first="$(head -1 "$FX/sweep.md")"
s="$(grep -oE '^[0-9]+ of [0-9]+ elements exercised' <<<"$first")"
[ -n "$s" ] && ok "line 1: $s" || bad "line 1 has no 'S of N elements exercised'"
rows="$(grep -c '^| [^-P]' "$FX/sweep.md")"; n="$(awk '{print $3}' <<<"$s")"
[ "$rows" = "$n" ] && ok "$rows table rows = N ($n)" || bad "table rows $rows != N $n"
nh="$(grep -oE '[0-9]+ NOTHING HAPPENED' <<<"$first" | awk '{print $1}')"
listed="$(grep -c '^- NOTHING HAPPENED:' "$FX/sweep.md")"
[ "$nh" = "$listed" ] && ok "$nh NOTHING HAPPENED counted = $listed listed" || bad "NOTHING HAPPENED count $nh vs listed $listed"

# A project for the obligation check: one opened module, the captured artifacts, shots >= 10 KB at the cited paths.
P="$WORK/p"; mkdir -p "$P/architecture/modules/Requisitions" "$P/design/ui-reviews" "$P/.claude/loop/sweep/Requisitions"
printf '# Requisitions\n' > "$P/architecture/modules/Requisitions/module-brief.md"
printf '# PROJECT\n' > "$P/PROJECT.md"
cp "$FX/sweep.md" "$P/.claude/loop/sweep/Requisitions/sweep.md"
REP="$P/design/ui-reviews/ui-review-Requisitions-2026-11-27.html"
grep -oE 'PROOF-OF-LOOK: [^ ]+ = [^<]+' "$FX/ui-review.html" | sed 's/^.* = //' | while IFS= read -r s; do
  mkdir -p "$(dirname "$P/design/ui-reviews/$s")"; head -c 12000 /dev/urandom > "$P/design/ui-reviews/$s"; done
look() { cp "$1" "$REP"; bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation look '; }

echo "== T3: look obligation on the filled report -> PASS =="
l="$(look "$FX/ui-review.html")"; echo "     $l"
grep -q 'PASS' <<<"$l" && ok "filled report discharges look" || bad "filled report did not PASS"
cites="$(grep -c 'PROOF-OF-LOOK:' "$FX/ui-review.html")"; cells="$(grep -c 'data-saw=' "$FX/ui-review.html")"
[ "$cells" = 4 ] && [ "$cites" -ge 4 ] && ok "$cells what-I-saw cells, $cites PROOF-OF-LOOK lines" || bad "cells $cells / citations $cites"

echo "== T4: one cell emptied -> FAULT naming the page =="
sed -E '0,/<div class="saw" data-saw="([^"]+)">[^<]*/s//<div class="saw" data-saw="\1">/' "$FX/ui-review.html" > "$WORK/empty.html"
l="$(look "$WORK/empty.html")"; echo "     $l"
grep -q 'FAULT' <<<"$l" && grep -q 'WHAT-I-SAW missing or empty:.*(empty)' <<<"$l" && ok "empty cell refused" || bad "empty cell accepted"

echo "== T5: one cell removed -> FAULT (no WHAT-I-SAW cell) =="
sed -E '0,/<div class="saw" data-saw="[^"]+">[^<]*<\/div>/s///' "$FX/ui-review.html" > "$WORK/removed.html"
l="$(look "$WORK/removed.html")"; echo "     $l"
grep -q 'FAULT' <<<"$l" && grep -q '(no WHAT-I-SAW cell)' <<<"$l" && ok "removed cell refused" || bad "removed cell accepted"

# A report with every look-shots.js trace gone: no LOOK-SKELETON line, no "taken by bin/look-shots.js", no cell.
sed -E '/LOOK-SKELETON:/d; /taken by bin\/look-shots\.js/d; s/<div class="saw" data-saw="[^"]+">[^<]*<\/div>//g' "$FX/ui-review.html" > "$WORK/bare.html"

echo "== T6: off the route, a hand-written report (no marker, no cell, no manifest) is judged as before =="
l="$(look "$WORK/bare.html")"; echo "     $l"
grep -q 'PASS' <<<"$l" && ok "no marker, no cell, no manifest: no what-I-saw rule (no retro-brick)" || bad "rule applied to a hand-written report"
grep -v 'LOOK-SKELETON:' "$WORK/empty.html" > "$WORK/hand.html"
l="$(look "$WORK/hand.html")"; echo "     $l"
grep -q 'FAULT' <<<"$l" && grep -q '(empty)' <<<"$l" && ok "marker deleted, data-saw cells left: still owed (a cell is look-shots.js's own output)" || bad "deleting the marker turned the check off"

echo "== T6b: a generated report with every trace deleted, manifest on disk: still FAULT (the manifest is a key) =="
mkdir -p "$P/design/ui-reviews/shots/Requisitions"; printf '{"module":"Requisitions","pages":[]}\n' > "$P/design/ui-reviews/shots/Requisitions/manifest.json"
l="$(look "$WORK/bare.html")"; echo "     $l"
grep -q 'FAULT' <<<"$l" && grep -q '(no WHAT-I-SAW cell)' <<<"$l" && ok "marker and cells deleted, manifest on disk: refused" || bad "deleting marker and cells turned the check off"
l="$(look "$FX/ui-review.html")"
grep -q 'PASS' <<<"$l" && ok "manifest on disk, every cell filled: PASS" || bad "filled report with a manifest did not PASS"
rm -f "$P/design/ui-reviews/shots/Requisitions/manifest.json"

echo "== T6c: on the Mendix CLI route, every trace AND the manifest deleted: still FAULT (dated on/after the cells) =="
mkdir -p "$P/bin"; : > "$P/bin/mendix-gate.sh"
l="$(look "$WORK/bare.html")"; echo "     $l"
grep -q 'FAULT' <<<"$l" && grep -q '(no WHAT-I-SAW cell)' <<<"$l" && ok "ui-review-<M>-2026-11-27.html on the route: owed by its date" || bad "deleting marker, cells and manifest turned the check off"
l="$(look "$FX/ui-review.html")"
grep -q 'PASS' <<<"$l" && ok "on the route, every cell filled, no manifest: PASS" || bad "filled report on the route did not PASS"

echo "== T6d: on the route, a hand-written report from BEFORE the cells: earlier contract + WARN (build1/build2 shape) =="
rm -f "$REP"; OLD="$P/design/ui-reviews/ui-review-Requisitions-2026-11-26.html"; cp "$WORK/bare.html" "$OLD"
o="$(bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation look ')"; echo "$o" | sed 's/^/     /'
grep -q 'look *PASS' <<<"$o" && ok "dated 2026-11-26, no cells: PASS by the earlier contract" || bad "pre-cell hand-written report not PASS"
grep -q 'WARN, earlier contract: Requisitions(ui-review-Requisitions-2026-11-26.html).*re-LOOK with node bin/look-shots.js' <<<"$o" && ok "WARN names the report and the upgrade (re-LOOK with look-shots.js)" || bad "no upgrade WARN"
cp "$WORK/hand.html" "$OLD"
o="$(bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation look ')"
grep -q 'FAULT' <<<"$o" && ok "dated 2026-11-26 but carrying a data-saw cell, one empty: FAULT" || bad "an old-dated report with cells escaped the rule"
rm -f "$OLD"; rm -f "$P/bin/mendix-gate.sh"

echo "== T6f: the first-commit date is read the same with a relative and an absolute project path (review of r8) =="
# A report named without a date (build2's shape), stamped VALID AT a commit of 2026-11-26, first committed 2026-11-27:
# its date is the commit that added it, so the cells are owed. The lookup used to pass "<rel-root>/design/..." to
# git -C <rel-root>, which doubled the path: FAULT with an absolute path, the earlier contract with a relative one.
G="$WORK/g"; mkdir -p "$G/bin"; cp -R "$P/architecture" "$P/design" "$P/.claude" "$P/PROJECT.md" "$G/"; : > "$G/bin/mendix-gate.sh"
rm -f "$G"/design/ui-reviews/*.html
gc() { GIT_AUTHOR_DATE="$1" GIT_COMMITTER_DATE="$1" git -C "$G" -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m "$2"; }
git -C "$G" init -q && git -C "$G" add PROJECT.md && gc "2026-11-26T10:00:00Z" seed
c1="$(git -C "$G" rev-parse --short=12 HEAD)"
sed "s/VALID AT: 3b2da558c176/VALID AT: $c1/" "$WORK/bare.html" > "$G/design/ui-reviews/ui-review-Requisitions.html"
git -C "$G" add design/ui-reviews/ui-review-Requisitions.html && gc "2026-11-27T12:00:00Z" look
la="$(bash "$OBCHECK" "$G" 2>/dev/null | grep '^Obligation look ')"
lr="$(cd "$WORK" && bash "$OBCHECK" g 2>/dev/null | grep '^Obligation look ')"
echo "     abs: $la"; echo "     rel: $lr"
grep -q 'FAULT' <<<"$la" && grep -q '(no WHAT-I-SAW cell)' <<<"$la" && ok "absolute path: added 2026-11-27, owed: FAULT" || bad "absolute path verdict"
[ "${la%%—*}" = "${lr%%—*}" ] && grep -q 'FAULT' <<<"$lr" && ok "relative path: the same verdict" || bad "relative path verdict differs"

echo "== T6e: a module's look is judged on ITS report, never another module's that mentions it (review of r7) =="
mkdir -p "$P/architecture/modules/Other"; printf '# Other\n' > "$P/architecture/modules/Other/module-brief.md"
sed -E 's/Requisitions\.([A-Za-z_]+) =/Other.\1 =/; s/data-saw="Requisitions\./data-saw="Other./; s/\(Requisitions\./(Other./' "$FX/ui-review.html" \
  | sed -E 's/Requisitions\.([A-Za-z_]+) =/Other.\1 =/g; s/data-saw="Requisitions\./data-saw="Other./g' > "$P/design/ui-reviews/ui-review-Other-2026-11-27.html"
grep -q 'Requisitions' "$P/design/ui-reviews/ui-review-Other-2026-11-27.html" && ok "ui-review-Other mentions Requisitions (its shot paths)" || bad "fixture: Other report does not mention Requisitions"
o="$(look "$WORK/empty.html")"; echo "     $o"
grep -q 'FAULT — 1 of 2 discharged' <<<"$o" && grep -q 'Requisitions(WHAT-I-SAW missing or empty:' <<<"$o" && ok "Requisitions' emptied cell is not covered by ui-review-Other" || bad "another module's report stood in for Requisitions"
rm -rf "$P/architecture/modules/Other" "$P/design/ui-reviews/ui-review-Other-2026-11-27.html"

echo "== T7: sweep obligation reads the captured sweep.md =="
l="$(bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation sweep ')"; echo "     $l"
grep -q 'PASS' <<<"$l" && ok "sweep discharged" || bad "sweep not discharged"

echo "== T7b: a sweep with failing rows is not a discharged sweep =="
SW="$P/.claude/loop/sweep/Requisitions/sweep.md"
sed -E '1s/0 NOTHING HAPPENED, 0 error/1 NOTHING HAPPENED, 0 error/' "$FX/sweep.md" \
  | sed -E '0,/^- none$/s//- NOTHING HAPPENED: Requisition_Edit as Requester \/ saveButton "Save" — no URL, dialog, message, page or data change/' > "$SW"
l="$(bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation sweep ')"; echo "     $l"
grep -q 'FAULT' <<<"$l" && grep -q 'SWEEP FOUND FAILING ELEMENTS: Requisitions(1 NOTHING HAPPENED, 0 error)' <<<"$l" && ok "1 NOTHING HAPPENED: sweep FAULT, named" || bad "a red sweep counted as done"
printf '# PROJECT\n\nWaived obligation sweep/Requisitions: saveButton is a known defect, CR-12 fixes it\n' > "$P/PROJECT.md"
l="$(bash "$OBCHECK" "$P" 2>/dev/null | grep '^Obligation sweep ')"; echo "     $l"
grep -q 'WAIVED' <<<"$l" && ok "a person's waiver line is the accepted disposition" || bad "waiver not honoured"
printf '# PROJECT\n' > "$P/PROJECT.md"; cp "$FX/sweep.md" "$SW"

echo "== T8: look-shots.js --close refuses an empty cell, accepts the filled report =="
Q="$WORK/q"; mkdir -p "$Q/design/ui-reviews"
cp "$WORK/empty.html" "$Q/design/ui-reviews/ui-review-Requisitions-2026-11-27.html"
node "$TK/project-bin/look-shots.js" Requisitions --close --date 2026-11-27 --root "$Q" >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && ok "--close exit 1 on an empty cell" || bad "--close exit $rc on an empty cell"
cp "$FX/ui-review.html" "$Q/design/ui-reviews/ui-review-Requisitions-2026-11-27.html"
node "$TK/project-bin/look-shots.js" Requisitions --close --date 2026-11-27 --root "$Q" >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && grep -q '4 of 4 pages reviewed' "$Q/design/ui-reviews/ui-review-Requisitions-2026-11-27.html" && ok "--close exit 0 and headline '4 of 4 pages reviewed'" || bad "--close on the filled report: exit $rc"

echo "== T9: look-shots.js --final --from-shots: the final-look producer, from the build4 field run's manifests =="
# fixtures/look-sweep/final/<Module>/manifest.json: captured from the build4 field run (2 modules, 5 pages, both
# shot VALID AT a317b1854e7f); final-look-skeleton.html is what --final --from-shots wrote from them there.
FF="$TK/tests/wave2/fixtures/look-sweep/final"
G="$WORK/g"; mkdir -p "$G/design/ui-reviews/shots"; cp -r "$FF/Bookings" "$FF/Rooms" "$G/design/ui-reviews/shots/"
printf '# PROJECT\n' > "$G/PROJECT.md"
FR="$G/design/ui-reviews/final-look-2026-11-28.html"
node "$TK/project-bin/look-shots.js" --final --from-shots --date 2026-11-28 --root "$G" >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && [ -f "$FR" ] && ok "--final --from-shots writes design/ui-reviews/final-look-<date>.html" || bad "--final exit $rc"
diff -q "$FF/final-look-skeleton.html" "$FR" >/dev/null 2>&1 && ok "output identical to the build4 capture" || bad "output differs from the build4 capture"
[ "$(grep -c '<div class="saw" data-saw="[^"]*"></div>' "$FR")" = 5 ] && ok "5 empty WHAT-I-SAW cells (every page of both modules)" || bad "WHAT-I-SAW cell count"
[ "$(grep -c '^<p>PROOF-OF-LOOK: ' "$FR")" = 10 ] && ok "10 PROOF-OF-LOOK lines (5 pages x 2 widths)" || bad "PROOF-OF-LOOK count"
grep -q '^<p>VALID AT: a317b1854e7f</p>' "$FR" && ok "VALID AT = the commit the manifests were shot on" || bad "VALID AT"
grep -q 'class="headline">0 of 5 pages reviewed, 1 of 2 roles signed in' "$FR" && ok "headline denominator '0 of 5 pages, 1 of 2 roles'" || bad "headline"
for f in $(grep -oE 'PROOF-OF-LOOK: [^ ]+ = [^<]+' "$FR" | sed 's/.* = //'); do
  mkdir -p "$G/design/ui-reviews/$(dirname "$f")"; head -c 12000 /dev/urandom > "$G/design/ui-reviews/$f"; done
l="$(bash "$OBCHECK" "$G" 2>/dev/null | grep '^Obligation final-look ' | head -1)"; echo "     $l"
grep -q 'FAULT' <<<"$l" && ok "final-look obligation FAULT on the unfilled skeleton" || bad "an unfilled final skeleton discharged final-look"
node "$TK/project-bin/look-shots.js" --final --close --date 2026-11-28 --root "$G" >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && ok "--final --close exit 1 on empty cells" || bad "--final --close exit $rc on empty cells"
sed -i.bak -E 's#(<div class="saw" data-saw="[^"]+">)(</div>)#\1fixture fill\2#' "$FR"
node "$TK/project-bin/look-shots.js" --final --close --date 2026-11-28 --root "$G" >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && grep -q 'class="headline">5 of 5 pages reviewed, 1 of 2 roles signed in' "$FR" && ok "--final --close exit 0, headline '5 of 5 pages reviewed, 1 of 2 roles'" || bad "--final --close on the filled report: exit $rc"
l="$(bash "$OBCHECK" "$G" 2>/dev/null | grep '^Obligation final-look ' | head -1)"; echo "     $l"
grep -q 'PASS — 1 of 1' <<<"$l" && ok "final-look obligation PASS on the filled, closed report" || bad "filled final report not discharged"
mkdir -p "$WORK/h/design/ui-reviews/shots"; cp -r "$FF/Bookings" "$FF/Rooms" "$WORK/h/design/ui-reviews/shots/"
sed -i.bak 's/"validAt": "a317b1854e7f"/"validAt": "c1f8382aaaaa"/' "$WORK/h/design/ui-reviews/shots/Rooms/manifest.json"
node "$TK/project-bin/look-shots.js" --final --from-shots --date 2026-11-28 --root "$WORK/h" >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && [ ! -f "$WORK/h/design/ui-reviews/final-look-2026-11-28.html" ] && ok "--from-shots refuses modules shot at different commits" || bad "--from-shots mixed commits: exit $rc"
grep -q 'modules with shots (not the whole app' "$FR" && ok "--from-shots with no module named says 'modules with shots', not 'whole app'" || bad "--from-shots claims the whole app"
# --close reads UNREACHABLE from the report itself: a page unreachable when shot stays unreachable after its
# manifest is removed (independent review of r17).
U="$WORK/u"; mkdir -p "$U/design/ui-reviews/shots"; cp -r "$FF/Bookings" "$FF/Rooms" "$U/design/ui-reviews/shots/"
node -e 'const f=process.argv[1], m=JSON.parse(require("fs").readFileSync(f,"utf8")); const e=m.pages.find(x=>x.page==="Rooms.Home_Web"); e.views=[]; e.unreachable="fixture: no route"; require("fs").writeFileSync(f, JSON.stringify(m))' "$U/design/ui-reviews/shots/Rooms/manifest.json"
UR="$U/design/ui-reviews/final-look-2026-11-28.html"
node "$TK/project-bin/look-shots.js" --final --from-shots --date 2026-11-28 --root "$U" >/dev/null 2>&1
sed -i.bak -E 's#(<div class="saw" data-saw="[^"]+">)(</div>)#\1fixture fill\2#' "$UR"; rm -rf "$U/design/ui-reviews/shots/Rooms"
node "$TK/project-bin/look-shots.js" --final --close --date 2026-11-28 --root "$U" >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && grep -q 'class="headline">4 of 5 pages reviewed, 1 of 2 roles' "$UR" && grep -q '1 unreachable: Rooms.Home_Web' "$UR" && ok "--close: UNREACHABLE read from the report (4 of 5 with the manifest gone)" || bad "--close re-read unreachable from today's manifests: exit $rc, $(grep -o 'class="headline">[0-9]* of [0-9]*' "$UR")"

echo
echo "test-look-sweep: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
