#!/usr/bin/env bash
# Usage: bash tests/wave2/test-gate-green-by-absence.sh [path-to-gate-check.sh]
#
# test-gate-green-by-absence.sh — the obligation, artifact and stage lines that read green, or nothing at
# all, because the thing they look for was never made (#40, #42, #44, L19), and the false alarms next to
# them (L10, L20, L24, L28).
# Input: fixtures/scm-pages/ holds statement forms captured from private builds, names invented (CAPTURE.md).
set -uo pipefail
GC="$(cd "$(dirname "${1:?usage: test-gate-green-by-absence.sh /path/to/bin/gate-check.sh}")" && pwd)/gate-check.sh"
OB="$(dirname "$GC")/lib/obligation-check.sh"; ART="$(dirname "$GC")/lib/artifact-check.sh"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/scm-pages"
[ -r "$OB" ] || { echo "no obligation-check.sh at $OB"; exit 2; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/green-absence.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1: wanted \"$3\" in: $(printf '%s' "$2" | cut -c1-400)" ;; esac; }
hasnt() { case "$2" in *"$3"*) bad "$1: \"$3\" in: $(printf '%s' "$2" | cut -c1-400)" ;; *) ok "$1" ;; esac; }
mkp() { mkdir -p "$WORK/$1/scripts" "$WORK/$1/design/ui-reviews"; printf '# R\n\nEntry mode: requirements-driven\n' > "$WORK/$1/PROJECT.md"; P="$WORK/$1"; }
ob() { bash "$OB" "$P" 2>&1; }
row() { printf '%s\n' "$1" | grep "^Obligation $2 "; }

echo "== #40: pages come from the row scripts =="
mkp built; cp "$FX"/[0-4]*.scm "$P/scripts/"
O="$(ob)"
for r in look journeys must-haves; do
  l="$(row "$O" "$r")"
  has "$r is owed, no brief exists" "$l" "PENDING — 0 of 4 discharged"
  hasnt "$r does not say nothing is owed" "$l" "nothing owed"
done
for r in sweep coherence demo-coverage integrity; do has "$r is not required" "$(row "$O" "$r")" "ON DEMAND — not required"; done
has "the modules are named" "$(row "$O" look)" "Base Catalog Orders Shop"
has "every page by name" "$O" "PAGES: Base.Home, Catalog.Item_Edit, Catalog.Item_Overview, Orders.Line_Edit, Orders.Order_Edit, Shop.TicketOverview, Shop.TicketQueue"

mkdir -p "$P/architecture/modules/Base" "$P/architecture/modules/Catalog" "$P/architecture/modules/Shop"
O="$(ob)"
has "a module with pages and no brief is owed beside the briefed ones" "$(row "$O" journeys)" "0 of 4 discharged; NOT DONE: Base Catalog Orders Shop"
has "only the unbriefed module's pages are listed" "$O" "PAGES WITHOUT A MODULE BRIEF: Orders.Line_Edit, Orders.Order_Edit —"
printf "(create-page! 'Administration 'Account_Overview 'L)\n" > "$P/scripts/99.scm"; O="$(ob)"
has "a template module's page is not told to write a brief" "$O" "PAGES IN A TEMPLATE MODULE: Administration.Account_Overview — created by scripts/*.scm: LOOK/journeys owed; no brief owed"
has "nor listed among the unbriefed" "$O" "PAGES WITHOUT A MODULE BRIEF: Orders.Line_Edit, Orders.Order_Edit —"
rm "$P/scripts/99.scm"
printf 'Waived obligation look/Orders: seen by the client\n' >> "$P/PROJECT.md"
hasnt "a waiver takes the module off the row" "$(row "$(ob)" look | grep PENDING)" "Orders"

mkp crlf; mkdir -p "$P/apps/Shop/scripts"; sed 's/$/\r/' "$FX/20-page-sexpr.scm" > "$P/apps/Shop/scripts/20.scm"
has "apps/<App>/scripts with CR LF" "$(ob)" "PAGES: Shop.TicketOverview, Shop.TicketQueue"

mkp gone; cp "$FX/45-module-name-and-removal.scm" "$P/scripts/45.scm"
printf "; (create-page! 'Core 'Commented 'L)\n(remove-element! 'Base.Home)\n" > "$P/scripts/50.scm"
has "a page removed later, or only in a comment, is not owed" "$(row "$(ob)" look)" "nothing owed"
printf "(define (mk mod n) (create-page! mod n 'L))\n" > "$P/scripts/60.scm"
has "a page the script computes is said, never green" "$(row "$(ob)" look)" "FAULT — no module brief"
printf "(create-page! 'Core 'Start 'L)\n" > "$P/scripts/70.scm"
has "and noted beside the counted ones" "$(ob)" "NOTE — page(s) not counted: the script computes the module, name or type of: computed-name:60.scm"

printf 'Waived obligation look: no pages of ours\n' >> "$P/PROJECT.md"; mv "$P/scripts/45.scm" "$P/scripts/70.scm" "$WORK/"
has "that FAULT can be waived, as the line says" "$(row "$(ob)" look)" "WAIVED — no pages of ours"
has "for the waived row only" "$(row "$(ob)" journeys)" "FAULT — no module brief"
sed -i.bak 's/requirements-driven/existing-app-change/' "$P/PROJECT.md"
O="$(ob)"; hasnt "existing-app-change never takes it" "$(row "$O" journeys)" "FAULT"
has "but says what it did not read" "$O" "page(s) not counted: the script computes"
mv "$WORK/45.scm" "$WORK/70.scm" "$P/scripts/"

echo "== #40: copied and other documents, script folders, comments, order =="
mkp copies; cp "$FX/08-folder-variable.scm" "$FX/60-copies.scm" "$P/scripts/"
has "copies of a page count, a new layout does not" "$(ob)" "PAGES: Base.Users_Overview, Orders.Line_Edit, Orders.Order_Copy, Orders.Order_Edit, Orders.People_Overview ("
printf "(copy-document! 'Orders.SUB_A 'Orders 'SUB_B)\n(copy-document! 'Orders.Thing 'Orders 'Other)\n(allow-page! 'Orders.Other 'Orders.User)\n" > "$P/scripts/61.scm"
printf "(create-document! 'Orders '(Pages\$Page (name \"Made\") (widgets)))\n(create-document! 'Orders tree)\n" > "$P/scripts/62.scm"
O="$(ob)"; has "a copy used as a page, and create-document! of a page" "$O" "Orders.Made, Orders.Order_Copy, Orders.Order_Edit, Orders.Other, Orders.People_Overview ("
has "a copy or document of unknown type is said" "$O" "module, name or type of: Orders.SUB_B(copy) create-document!:62.scm"
mkdir -p "$P/scripts/draft"; printf "(create-page! 'Orders 'Draft 'L)\n" > "$P/scripts/draft/1.scm"; printf "(list 1)\n" > "$P/scripts/draft/2.scm"
O="$(ob)"; has "scripts/<dir>/ is not counted, and named" "$O" "only scripts/*.scm is read, page statements also in: scripts/draft/1.scm"
hasnt "a folder script without pages is not named" "$O" "draft/2.scm"
has "MCP is named as unseen" "$O" "(a page applied without a script (through MCP) is not seen here)"
mkp text
printf "#| (create-page! 'Base 'InBlock 'L)\n #| nested |# (create-page! 'Base 'StillIn 'L)\n|# (create-page! 'Base 'After 'L)\n(note \"(create-page! 'Base 'InString 'L)\n  (create-page! 'Base 'InLongString 'L)\")\n(create-page! 'Base\n  'Split 'L)\n" > "$P/scripts/1.scm"
printf "(create-page! 'Base 'Old 'L)\n" > "$P/scripts/9-old.scm"; printf "(remove-element! 'Base.Old)\n" > "$P/scripts/10-drop.scm"
has "no page from a comment or a string; 10-x comes after 9-x" "$(ob)" "PAGES: Base.After, Base.Split ("

echo "== L10: coherence, when the register requires it, is owed from two modules up =="
for d in text built; do printf 'Required obligation coherence: fixture\n' >> "$WORK/$d/PROJECT.md"; done
O="$(ob)"; has "one module: N/A" "$(row "$O" coherence)" "N/A — one module (Base)"
P="$WORK/built"; has "four modules: owed" "$(row "$(ob)" coherence)" "PENDING — 0 of 1"

echo "== L19: a mention of a stamp is not a stamp =="
mkp stamp; mkdir -p "$P/docs"; REP="$P/docs/skeleton-proof.md"   # a stamped mark that expires; a clean look does not
git -C "$P" init -q . ; git -C "$P" config user.email t@t; git -C "$P" config user.name t
echo a > "$P/a.mpr"; git -C "$P" add -A; git -C "$P" commit -qm one; OLD="$(git -C "$P" rev-parse --short HEAD)"
echo b > "$P/a.mpr"; git -C "$P" commit -qam two; NEW="$(git -C "$P" rev-parse --short HEAD)"
stale() { printf '<p>Skeleton proven: 1 of 1 rows</p>\n%b\n' "$1" > "$REP"; row "$(ob)" skeleton | grep -c STALE; }
while IFS='|' read -r want name text; do
  text="${text//OLD/$OLD}"; text="${text//NEW/$NEW}"
  [ "$(stale "$text")" = "$want" ] && ok "$name" || bad "$name (STALE lines: wanted $want): $text"
done <<'T'
1|prose "was valid at" does not renew an old review|<p>VALID AT: OLD</p>\n<p>The page was valid at NEW too.</p>
1|"Resolved since VALID AT" heading|<pre>VALID AT: OLD\n</pre><h2>Resolved since VALID AT NEW</h2>
1|"(VALID AT …)" of another report|<p>VALID AT: OLD</p><p><small>Replaces the round-2 report (VALID AT NEW, shots in x)</small></p>
1|a sentence that starts with it|<p>VALID AT: OLD</p>\nVALID AT NEW the page still had no title.
0|stamp on its own line|VALID AT: OLD\nVALID AT: NEW
0|stamp at the end of a heading|<h1>Core · 1 of 1 pages · 1280 + 390 · VALID AT: NEW</h1>
0|stamp with a remark after it|<pre>VALID AT: NEW (row 62; the running app)</pre>
0|stamp without the colon, alone in its tag|<p>VALID AT: OLD</p><p>VALID AT NEW</p>
0|stamp without the colon at the end of a line|<p>VALID AT: OLD</p>\n0 empty of 34 lists. VALID AT NEW
0|bold stamp|<p>VALID AT: OLD</p>\n**VALID AT: NEW**
1|only a mention: still dated by it, as before|<p>Checked, valid at OLD that day.</p>
T
printf '<p>Final LOOK: 1 of 1 pages</p>\n<p>It was valid at %s.</p>\n' "$NEW" > "$P/design/ui-reviews/final-look-2026-01-01.html"
has "a final LOOK with only a mention has no stamp" "$(row "$(ob)" final-look)" "NO VALID AT"

echo "== #42: a supplied prototypes folder owes its page map =="
mkp proto; mkdir -p "$P/sources/spec/prototypes/orders"; echo '<html>x</html>' > "$P/sources/spec/prototypes/orders/list.html"
l="$(row "$(ob)" prototype-look)"
has "found, by name and count" "$l" "PENDING — supplied prototypes in sources/spec/prototypes/ (1 html)"
has "names the map" "$l" "design/wireframes/PAGE-MAP.tsv"
mkdir -p "$P/design/wireframes"; printf '# Page\tfile\nOrders.List\t../../sources/spec/prototypes/orders/gone.html\r\n' > "$P/design/wireframes/PAGE-MAP.tsv"
has "a row whose file is not there" "$(row "$(ob)" prototype-look)" "no such file: Orders.List(../../sources/spec/prototypes/orders/gone.html)"
printf 'Orders.List\t../../sources/spec/prototypes/orders/list.html#/x\r\n' > "$P/design/wireframes/PAGE-MAP.tsv"
has "mapped: the LOOK over the supplied files is what is left" "$(row "$(ob)" prototype-look)" "PENDING — 0 of 1 discharged; NOT DONE: project"
head -c 20000 /dev/zero | tr '\0' 'x' > "$P/design/ui-reviews/s.png"
printf '<p>Prototype LOOK: 1 of 1 screen-widths</p>\nPROOF-OF-LOOK: Orders.List@390 = s.png\n' > "$P/design/ui-reviews/prototype-look-2026-12-01.html"
has "which a report discharges, with no assembled page to hash" "$(row "$(ob)" prototype-look)" "PASS"
mkdir -p "$P/sources/spec/prototypes/misc"; echo x > "$P/sources/spec/prototypes/misc/b.html"
has "N of M supplied files mapped, the rest named" "$(ob)" "PAGE MAP: 1 of 2 supplied html file(s) have a page in PAGE-MAP.tsv; none for: misc/b.html"
for d in prototypes-v2 mockups design/prototypes docs/prototypes; do
  mkp "sup-${d//\//-}"; mkdir -p "$P/$d"; echo x > "$P/$d/a.html"
  has "$d is found" "$(row "$(ob)" prototype-look)" "PENDING — supplied prototypes in $d/ (1 html)"
done
P="$WORK/proto"
rm "$P/design/wireframes/PAGE-MAP.tsv"; printf 'Waived obligation prototype-look/page-map: the folder is an old idea\n' >> "$P/PROJECT.md"
has "the map can be waived" "$(row "$(ob)" prototype-look)" "N/A"
mkp noproto; mkdir -p "$P/prototypes"; echo notes > "$P/prototypes/README.md"
has "a folder with no html is no prototype" "$(row "$(ob)" prototype-look)" "N/A"

mkp prototype-x; mkdir -p "$P/docs"; echo x > "$P/docs/guide.html"
has "a project directory named prototype-x is not itself a supplied prototype" "$(row "$(ob)" prototype-look)" "N/A"

echo "== #44: the empty RESUME.md =="
mkp resume; mkdir -p "$P/docs/progress"; cp "$FX/45-module-name-and-removal.scm" "$P/scripts/45.scm"
( . "$(dirname "$OB")/resume-template.sh"; mxtk_resume_template /tk ) > "$P/docs/progress/RESUME.md"
has "scaffold in place: owed" "$(row "$(ob)" resume)" "PENDING — docs/progress/RESUME.md is still the empty scaffold"
printf '\n## Current stage\n\n**Stage 5 — Build** (derived by gate-check on 2026-12-01)\n' >> "$P/PROJECT.md"
has "at Stage 5: not yet" "$(row "$(ob)" resume)" "NOT YET DUE"
has "at Stage 6: owed" "$(row "$(MXTK_CURRENT_STAGE=6 ob)" resume)" "PENDING"
echo '# Stage 6 close' > "$P/docs/progress/STAGE6-CLOSE.md"
has "at Stage 5 with a Stage 6 close file: owed" "$(row "$(ob)" resume)" "PENDING"
has "final-look still waits for the readout" "$(row "$(ob)" final-look)" "NOT YET DUE"
has "status.sh names it" "$(MXTK_NO_FETCH=1 bash "$(dirname "$GC")/status.sh" "$P" 2>&1 | grep 'obligations pending')" "resume: PENDING"
printf 'Waived obligation resume: one-off demo\n' >> "$P/PROJECT.md"
has "waived" "$(row "$(ob)" resume)" "WAIVED — one-off demo"; sed -i.bak '/^Waived obligation resume/d' "$P/PROJECT.md"
rm "$P/docs/progress/STAGE6-CLOSE.md"
printf '# RESUME.md\n\nStage 6 closed; next: the demo.\n' > "$P/docs/progress/RESUME.md"
has "written: PASS" "$(row "$(MXTK_CURRENT_STAGE=6 ob)" resume)" "PASS"
rm "$P/docs/progress/RESUME.md"; has "no file: N/A" "$(row "$(MXTK_CURRENT_STAGE=6 ob)" resume)" "N/A"

has "the re-read line says so" "$(grep 'FL_REREAD" | sed' "$GC")" "Obligation resume (re-read at this run"

echo "== L20: entities in a quoted reason =="
mkp ent; mkdir -p "$P/architecture/modules/Core" "$P/design/wireframes"; echo x > "$P/design/wireframes/Core.Home.html"
head -c 20000 /dev/zero | tr '\0' 'x' > "$P/design/ui-reviews/s.png"
printf '<p>Core: 1 of 1 pages</p><pre>PROOF-OF-LOOK: Core.Home = s.png\nWIREFRAME-MATCH: Core.Home = diverges: KPI&#x27;s &amp; tiles &quot;gone&quot;</pre>\n' > "$P/design/ui-reviews/ui-review-2026-12-11-Core.html"
has "printed as text" "$(row "$(ob)" look)" "KPI's & tiles \"gone\""

echo "== L24: the journeys this route writes =="
mkp jour; mkdir -p "$P/tests"; echo '// T-01' > "$P/tests/journeys.js"
has "tests/journeys.js is the artifact" "$(bash "$ART" "$P" 2>&1 | grep '^Artifact journeys ')" "PRESENT"

echo "== L28: Stage 6 does not ask for docs/report.json =="
echo '<html>t</html>' > "$P/test-report.html"; echo '<html>r</html>' > "$P/design/ui-reviews/ui-review-2026-01-01.html"
hasnt "neither missing nor required" "$(MXTK_NO_FETCH=1 bash "$GC" --no-html "$P" 2>&1 | grep '^Stage 6 ')" "docs/report.json"

echo ""; echo "$PASS ok, $FAIL failed"; [ "$FAIL" -eq 0 ]
