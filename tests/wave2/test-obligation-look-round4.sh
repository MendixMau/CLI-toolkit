#!/usr/bin/env bash
# Usage: bash tests/wave2/test-obligation-look-round4.sh [path-to-gate-check.sh | path-to-obligation-check.sh]
#
# Round 4 (2026-12-10) of the LOOK obligation, from four unattended field builds that reached
# RELEASE CANDIDATE while SampleAppA's Home was "barely styled":
#   W  a LOOK that records a structural divergence from the wireframe (WIREFRAME-MATCH ... = diverges)
#      holds the look obligation and the Stage 5 module close until a later pass says match or the
#      register accepts it; a report with no marker, on a project with wireframes, is no verdict
#   L  theme/web/login.html joins the look scope (theme.login), FAILs while it is the stock Atlas
#      template, and is discharged only by signed-out shots at 1280 and 390
#   P  prototype-look is OWED when wireframes exist and nobody assembled them (was N/A)
#   T  a theme-only commit re-owes the LOOK and nothing else
#   B  the per-module brief obligation (Ready-check ticked; FAULT when rows were applied without one;
#      B6: also a module a row script wrote that has no module folder, upstream #896; B7: never a
#      Marketplace module a row only configures or grants)
# Golden input is captured (fixtures/look-round4/CAPTURE.md), both layouts are probed for the
# sign-in page. Positive control: on stack/3-field (before round 4) 19 of 27 fail (W1-W4, L1-L5, P1, T1, B1-B4).
set -uo pipefail
ARG="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh}"
case "$(basename "$ARG")" in
  obligation-check.sh) OBCHECK="$ARG"; GATE="$(cd "$(dirname "$ARG")/.." && pwd)/gate-check.sh" ;;
  *) GATE="$ARG"; OBCHECK="$(cd "$(dirname "$ARG")" && pwd)/lib/obligation-check.sh" ;;
esac
[ -r "$OBCHECK" ] || { echo "no obligation-check.sh at $OBCHECK"; exit 2; }
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/look-round4"
command -v git >/dev/null 2>&1 || { echo "SKIP: no git"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/look r4.XXXXXX")"   # a space, as in "My Project" (test-path-spaces.sh)
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
export MXTK_NO_FETCH=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
ob()   { bash "$OBCHECK" "$1" 2>/dev/null; }
row()  { printf '%s\n' "$1" | grep -E "^Obligation $2 " | head -1; }
rows() { printf '%s\n' "$1" | grep -E "^Obligation $2 "; }
shot() { head -c 12000 /dev/urandom > "$1"; }   # >= 10 KB: the PROOF-OF-LOOK size floor

# mkp <name> [layout]: a git project with module Core (one page, Home), a wireframe for it, a model
# commit, and a sweep-free register. layout "two" puts the app under app/ (field layout).
mkp() {
  local d="$WORK/$1" a; mkdir -p "$d/architecture/modules/Core" "$d/design/wireframes" "$d/design/ui-reviews/shots"
  a="$d"; [ "${2:-one}" = two ] && a="$d/app"; mkdir -p "$a/theme/web"
  printf '# PROJECT.md\n\nToolkit commit: none\nEntry mode: requirements-driven\nInterview mode: steering\n' > "$d/PROJECT.md"
  printf '<html><body><main class="home"><section class="hero">h</section><div class="kpi">k</div></main></body></html>\n' > "$d/design/wireframes/Home.html"
  echo model > "$a/App.mpr"
  git -C "$d" init -q && git -C "$d" add -A && git -C "$d" commit -qm model
  echo "$d"
}
# report <dir> <body-lines> [open totals]: a Core review stamped at HEAD, with 1280 and 390 shots of
# Core.Home, written as the visual round asks (bin/lib/visual-round.sh): an independent reviewer and
# its open totals (default 0 and 0; a report whose prose leaves a P2 open says so).
report() {
  local d="$1" h; h="$(git -C "$d" rev-parse --short HEAD)"; shot "$d/design/ui-reviews/shots/Home-1280.png"; shot "$d/design/ui-reviews/shots/Home-390.png"
  { echo "<html><body><p>1 of 1 pages reviewed in Core</p><p>VALID AT: $h</p>"
    echo "<p>Reviewer: review-agent — did not build Core</p><p>Open totals P1: 0 · P2: ${3:-0}</p>"
    echo "<p>Core.Home · yardstick: vs wireframe design/wireframes/Home.html</p>"
    echo "<p>PROOF-OF-LOOK: Core.Home = shots/Home-1280.png</p>"
    printf '%s\n' "$2"; echo "</body></html>"; } > "$d/design/ui-reviews/ui-review-Core.html"
}
DIV='<p>Findings P2 Home still diverges from the wireframe: plain text KPIs, no KPI tiles, and no maintenance, packing, activity or progress lists</p>'

echo "== W: structural divergence from the wireframe =="
P="$(mkp w1)"; report "$P" "$DIV"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAULT*"NO WIREFRAME-MATCH: Core.Home"*) ok "W1 SampleAppA's P2 prose with no marker: FAULT, not PASS" ;; *) bad "W1" "$(row "$O" look)" ;; esac
report "$P" "$DIV<p>WIREFRAME-MATCH: Core.Home = diverges: plain text KPIs, no KPI tiles, missing lists</p>" 1; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*"Core(structural divergence from the wireframe: Core.Home(plain text KPIs"*) ok "W2 diverges: look FAIL, severity P2 notwithstanding" ;; *) bad "W2" "$(row "$O" look)" ;; esac
case "$O" in *"WIREFRAME: 0 of 1 looked-at page(s)"*) ok "W2 denominator line: 0 of 1" ;; *) bad "W2 denominator" "$(rows "$O" look)" ;; esac
G="$(bash "$GATE" --no-html "$P" 5 2>/dev/null | grep '^Stage 5')"
case "$G" in *FAIL*"structural divergence"*"Core.Home"*) ok "W3 Stage 5 (module close) FAILs on it" ;; *) bad "W3 Stage 5" "$G" ;; esac
printf 'Accepted divergence Core/Home: KPI strip deferred to release 2 — ASSUMED (auto-mode)\n' >> "$P/PROJECT.md"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*) ok "W4 ASSUMED acceptance outside auto mode does not count" ;; *) bad "W4" "$(row "$O" look)" ;; esac
sed -i.bak 's/^Interview mode: steering/Interview mode: auto/' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*"structural divergence"*) ok "W5 visual round: an ASSUMED acceptance under auto no longer discharges it (PR #85)" ;; *) bad "W5" "$(row "$O" look)" ;; esac
# S: `match` counts the wireframe's sections (module-review.md 4d); fewer found than it has is a divergence.
PS="$(mkp s1)"; report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match (sections 5 of 7)</p>"; O="$(ob "$PS")"
case "$(row "$O" look)" in *FAIL*"structural divergence"*"Core.Home"*"5 of 7"*) ok "S1 match with sections 5 of 7: FAIL, a divergence" ;; *) bad "S1" "$(rows "$O" look)" ;; esac
report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match (sections 7 of 7)</p>"; O="$(ob "$PS")"
case "$(rows "$O" look)" in *"without its section count"*) bad "S2 note on a counted match" "$(rows "$O" look)" ;; *PASS*) ok "S2 sections 7 of 7: PASS, no note" ;; *) bad "S2" "$(rows "$O" look)" ;; esac
report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match</p>"; O="$(ob "$PS")"
case "$(row "$O" look)" in *PASS*) ok "S3 match with no count: still PASS" ;; *) bad "S3" "$(rows "$O" look)" ;; esac
case "$O" in *"without its section count"*"Core.Home"*) ok "S4 ... with a note naming the page" ;; *) bad "S4" "$(rows "$O" look)" ;; esac
for w in "5 of 7 sections" "sections 5/7" "5/7 sections" "sections: 5 of 7"; do
  report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match ($w)</p>"; O="$(ob "$PS")"
  case "$(row "$O" look)" in *FAIL*"5 of 7"*) ok "S6 '$w' is read as a count: FAIL" ;; *) bad "S6 '$w'" "$(rows "$O" look)" ;; esac
done
# Prose after `match` that happens to hold numbers is no count: PASS with the note, never a FAIL.
for w in "; section 3 of 7 is slightly taller" "; 1 of 7 sections uses a deliberate new icon" ", section 3/4 width as drawn" ", checked 12/28 sections 7 of 7"; do
  report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match$w</p>"; O="$(ob "$PS")"
  case "$(rows "$O" look)" in *FAIL*) bad "S8 'match$w'" "$(rows "$O" look)" ;; *PASS*"without its section count"*) ok "S8 'match$w': PASS and the note" ;; *) bad "S8 'match$w'" "$(rows "$O" look)" ;; esac
done
report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match, sections 5 of 7; section 3 of 3 is taller</p>"; O="$(ob "$PS")"
case "$(row "$O" look)" in *FAIL*"5 of 7"*) ok "S9 a real short count with prose behind it: FAIL" ;; *) bad "S9" "$(rows "$O" look)" ;; esac
report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match (7 of 7 sections)</p>"; O="$(ob "$PS")"
case "$(rows "$O" look)" in *"without its section count"*|*FAIL*) bad "S7" "$(rows "$O" look)" ;; *PASS*) ok "S7 '7 of 7 sections': PASS, no note" ;; *) bad "S7" "$(rows "$O" look)" ;; esac
report "$PS" "<p>WIREFRAME-MATCH: Core.Home = match</p>"
mv "$PS/design/ui-reviews/ui-review-Core.html" "$PS/design/ui-reviews/ui-review-2026-12-20-Core.html"; O="$(ob "$PS")"
case "$O" in *"without its section count"*) bad "S5 note on an older report" "$(rows "$O" look)" ;; *) ok "S5 a report dated before the rule: no note" ;; esac
# W5o: the same report dated before the visual round (2026-12-12) keeps round 4's reading.
mv "$P/design/ui-reviews/ui-review-Core.html" "$P/design/ui-reviews/ui-review-2026-12-12-Core.html"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*"1 of 1"*) ok "W5o a 2026-12-12 report: ASSUMED under Interview mode: auto discharges it" ;; *) bad "W5o" "$(row "$O" look)" ;; esac
G="$(bash "$GATE" --no-html "$P" 5 2>/dev/null | grep '^Stage 5')"
case "$G" in *"structural divergence"*) bad "W5o Stage 5 still blocked" "$G" ;; *) ok "W5o ... and releases the Stage 5 module close" ;; esac
case "$(rows "$O" look)" in *"ACCEPTED DIVERGENCE AWAITING A PERSON: Core.Home"*) ok "W5b but it is listed as awaiting a person" ;; *) bad "W5b" "$(rows "$O" look)" ;; esac
OPEN="$(bash -c '. "$1"; mxtk_obligations_report "$2" >/dev/null 2>&1; printf "%s" "$MXTK_OB_OPEN"' _ "$OBCHECK" "$P")"
case "$OPEN" in *"accepted divergence awaiting a person: Core.Home"*) ok "W5c ... and kept open for the RELEASE CANDIDATE line (MXTK_OB_OPEN)" ;; *) bad "W5c" "$OPEN" ;; esac
P="$(mkp w6)"; report "$P" "<p>WIREFRAME-MATCH: Core.Home = diverges: no KPI tiles</p>" 1
printf 'Accepted divergence Core/Home: product owner chose the list form, 2026-12-10 — CONFIRMED\n' >> "$P/PROJECT.md"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W6 CONFIRMED acceptance discharges it" ;; *) bad "W6" "$(row "$O" look)" ;; esac
# W7: fixed in a later pass — an addendum at a NEWER model commit says match; written ABOVE the old
# section (SampleAppA prepends its re-LOOKs), so file order alone would pick the wrong line.
P="$(mkp w7)"; h1="$(git -C "$P" rev-parse --short HEAD)"; sleep 1
echo model2 > "$P/App.mpr"; git -C "$P" commit -qam model2; h2="$(git -C "$P" rev-parse --short HEAD)"; shot "$P/design/ui-reviews/shots/Home-1280.png"; shot "$P/design/ui-reviews/shots/Home-390.png"
{ echo "<p>1 of 1 pages reviewed in Core</p><p>Reviewer: review-agent — did not build Core</p><p>Open totals P1: 0 · P2: 0</p>"
  echo "<p>VALID AT: $h2</p><p>WIREFRAME-MATCH: Core.Home = match</p><p>PROOF-OF-LOOK: Core.Home = shots/Home-1280.png</p>"
  echo "<p>VALID AT: $h1</p><p>WIREFRAME-MATCH: Core.Home = diverges: no KPI tiles</p>"; } > "$P/design/ui-reviews/ui-review-Core.html"
O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W7 a later pass that says match clears the divergence (newest VALID AT wins)" ;; *) bad "W7" "$(row "$O" look)" ;; esac
# W9: same stamp, a prepended addendum says match over the older diverges line (review of 88b8de28).
P="$(mkp w9)"; report "$P" "<p>WIREFRAME-MATCH: Core.Home = diverges: no KPI tiles</p>" 1
sed -i.bak 's|<p>Core.Home · yardstick|<p>wireframe-match: Core.Home = match (tiles built)</p><p>Core.Home · yardstick|' "$P/design/ui-reviews/ui-review-Core.html"; rm -f "$P"/design/ui-reviews/*.bak
O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W9 same VALID AT: match (lower-case marker, prepended) wins over diverges" ;; *) bad "W9" "$(rows "$O" look)" ;; esac
# W10: an undated report last committed before the rule is grandfathered until its next re-LOOK.
P="$(mkp w10)"; report "$P" "$DIV"; git -C "$P" add -A
GIT_COMMITTER_DATE="2026-12-09T12:00:00Z" GIT_AUTHOR_DATE="2026-12-09T12:00:00Z" git -C "$P" commit -qm "report before the rule"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W10 undated report committed 2026-12-09: no marker owed (never retro-brick)" ;; *) bad "W10" "$(rows "$O" look)" ;; esac
# W11: a filename-dated report committed after the rule owes the marks: the later of the two dates
# decides (SampleAppB appends re-LOOKs to ui-review-2026-12-09-Committee.html; re-review of 9d456c04).
P="$(mkp w11)"; report "$P" "$DIV"; mv "$P/design/ui-reviews/ui-review-Core.html" "$P/design/ui-reviews/ui-review-2026-12-09-Core.html"
git -C "$P" add -A; GIT_COMMITTER_DATE="2026-12-10T08:00:00Z" GIT_AUTHOR_DATE="2026-12-10T08:00:00Z" git -C "$P" commit -qm "re-LOOK appended"
O="$(ob "$P")"
case "$(row "$O" look)" in *FAULT*"NO WIREFRAME-MATCH: Core.Home"*) ok "W11 filename 2026-12-09, last commit 2026-12-10: marker owed" ;; *) bad "W11" "$(rows "$O" look)" ;; esac
P="$(mkp w8)"; git -C "$P" rm -q design/wireframes/Home.html && git -C "$P" commit -q --amend -m model; report "$P" "$DIV"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W8 no wireframes: no marker owed" ;; *) bad "W8" "$(row "$O" look)" ;; esac

echo "== L: the sign-in page (captured stock and field copies) =="
for lay in one two; do
  P="$(mkp "l1$lay" "$lay")"; a="$P"; [ "$lay" = two ] && a="$P/app"
  cp "$FX/login-stock.html" "$a/theme/web/login.html"; cp "$FX/logo-stock.png" "$a/theme/web/logo.png"
  report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p>"; O="$(ob "$P")"
  case "$(row "$O" look)" in *FAIL*"theme.login("*"stock Atlas sign-in page: the unedited stock template — brand it, then shoot it signed out at 1280 and 390"*"--waive look/theme.login"*) ok "L1 [$lay-tree] stock login.html: theme.login FAIL, remedy named" ;; *) bad "L1 [$lay]" "$(row "$O" look)" ;; esac
  case "$(row "$O" look)" in *"of 2 discharged"*) ok "L1 [$lay-tree] the look scope counts the sign-in page (N of 2)" ;; *) bad "L1 scope [$lay]" "$(row "$O" look)" ;; esac
done
cp "$FX/login-sampleappa.html" "$a/theme/web/login.html"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*"stock Atlas image"*'stock "mx" logo.png'*) ok "L2 SampleAppA's translated page that kept the stock image and logo: FAIL" ;; *) bad "L2" "$(row "$O" look)" ;; esac
# L2b: the same page restyled from a subfolder of theme/web, own logo: not stock (review of 88b8de28).
mkdir -p "$a/theme/web/login"; printf '.loginpage-image { background-image: url(../img/brand.jpg); }\n' > "$a/theme/web/login/_login.scss"
printf 'brand-logo-bytes' > "$a/theme/web/logo.png"; O="$(ob "$P")"
case "$(row "$O" look)" in *"stock Atlas"*) bad "L2b restyle in theme/web/login/ still read as stock" "$(row "$O" look)" ;; *) ok "L2b restyle in a theme/web subfolder + own logo: not stock" ;; esac
rm -rf "$a/theme/web/login"; mkdir -p "$a/themesource/sampleappa_theme/web"
printf '.loginpage-image { display: none; }\n' > "$a/themesource/sampleappa_theme/web/main.scss"; O="$(ob "$P")"
case "$(row "$O" look)" in *"stock Atlas"*) bad "L2c restyle in a project themesource module still read as stock" "$(row "$O" look)" ;; *) ok "L2c restyle in a project themesource module: not stock" ;; esac
rm -rf "$a/themesource"
cp "$FX/login-sampleappb.html" "$a/theme/web/login.html"; O="$(ob "$P")"
case "$(row "$O" look)" in *PENDING*"theme.login"*) ok "L3 a branded page no report shot: PENDING" ;; *) bad "L3" "$(row "$O" look)" ;; esac
case "$(rows "$O" look)" in *"SIGN-IN PAGE OWED: theme.login"*) ok "L3b ... with the remedy named although no report mentions it" ;; *) bad "L3b" "$(rows "$O" look)" ;; esac
shot "$P/design/ui-reviews/shots/login-1280.png"
report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p><p>theme.login (signed out)</p><p>PROOF-OF-LOOK: theme.login@1280 = shots/login-1280.png</p>"; O="$(ob "$P")"
case "$O" in *"SIGN-IN PAGE OWED: theme.login — shoot theme/web/login.html signed out at 1280 and 390"*) ok "L4 a 1280 shot alone does not discharge it, and the remedy is named" ;; *) bad "L4" "$(rows "$O" look)" ;; esac
shot "$P/design/ui-reviews/shots/login-390.png"
report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p><p>theme.login (signed out)</p><p>PROOF-OF-LOOK: theme.login@1280 = shots/login-1280.png</p><p>PROOF-OF-LOOK: theme.login@390 = shots/login-390.png</p>"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*"2 of 2"*) ok "L5 shots at 1280 and 390: discharged" ;; *) bad "L5" "$(row "$O" look)" ;; esac

# L6: a FAULT on a module must not hide the owed sign-in unit (SampleAppE read "0 of 10", naming none).
# L7: a new app nobody has built on: the shipped template is "nothing there yet". Any work, or an edited page, keeps the FAIL.
for lay in one two; do
  P="$(mkp "l7$lay" "$lay")"; a="$P"; [ "$lay" = two ] && a="$P/app"; rm -rf "$P/architecture"
  cp "$FX/login-stock.html" "$a/theme/web/login.html"; cp "$FX/logo-stock.png" "$a/theme/web/logo.png"; O="$(ob "$P")"
  case "$(rows "$O" look)" in *FAIL\ —*) bad "L7 [$lay-tree] nothing built: FAIL" "$(rows "$O" look)" ;; *"look       PENDING"*"SIGN-IN PAGE NOT STARTED: theme.login"*) ok "L7 [$lay-tree] nothing built, untouched template: PENDING, said why" ;; *) bad "L7 [$lay]" "$(rows "$O" look)" ;; esac
  mkdir -p "$P/scripts"; echo ";; row" > "$P/scripts/01-entity.scm"; O="$(ob "$P")"
  case "$(row "$O" look)" in *FAIL*"stock Atlas sign-in page"*) ok "L7b [$lay-tree] a row script: FAIL" ;; *) bad "L7b [$lay]" "$(row "$O" look)" ;; esac
  rm -r "$P/scripts"; mkdir -p "$P/docs/progress"; printf 'time\trow\tgate\tresult\tseconds\n2026-12-29 10:00:00\tR-1\tcheck\tPASS\t2\n' > "$P/docs/progress/GATE-LOG.tsv"; O="$(ob "$P")"
  case "$(row "$O" look)" in *FAIL*"stock Atlas sign-in page"*) ok "L7c [$lay-tree] a gated row, no script: FAIL" ;; *) bad "L7c [$lay]" "$(row "$O" look)" ;; esac
  rm "$P/docs/progress/GATE-LOG.tsv"
  mkdir -p "$P/scripts/orders"; echo ";; row" > "$P/scripts/orders/01.scm"; O="$(ob "$P")"
  case "$(row "$O" look)" in *FAIL*"stock Atlas sign-in page"*) ok "L7e [$lay-tree] a row script in scripts/<module>/: FAIL" ;; *) bad "L7e [$lay]" "$(row "$O" look)" ;; esac
  rm -r "$P/scripts"; cp "$P/PROJECT.md" "$WORK/reg"
  for line in "Adopted at stage: 5 — live app" "Waived stage 0: live app" "Waived stages: 0, 1, 2, 3, 4 — live app"; do
    printf '\n%s\n' "$line" >> "$P/PROJECT.md"; O="$(ob "$P")"
    case "$(row "$O" look)" in *FAIL*"stock Atlas sign-in page"*) ok "L7f [$lay-tree] '${line%%:*}': an app that was there before keeps the FAIL" ;; *) bad "L7f [$lay] $line" "$(row "$O" look)" ;; esac
    cp "$WORK/reg" "$P/PROJECT.md"
  done
  for d in "$P" "$a"; do   # the project root and, in a two-tree layout, app/ too
    for w in "scripts/old/01.mdl|CREATE MODULE Orders;" "mdlsource/01-domain.mdl|CREATE MODULE Orders;" "mdlsource/phase1/notes.txt|x" \
             'tests/results.jsonl|{"step":"sign in","ok":true}' "docs/progress/GATE-LOG.tsv|R-1 FAIL" "docs/progress/GATE-LOG.tsv|- PASS" "docs/progress/GATE-LOG.tsv|orders PASS"; do
      f="$d/${w%%|*}"; v="${w#*|}"; mkdir -p "$(dirname "$f")"
      case "$f" in *.tsv) printf 'time\trow\tgate\tresult\tseconds\n2026-12-29 10:00:00\t%s\tcheck\t%s\t2\n' "${v% *}" "${v#* }" ;; *) printf '%s\n' "$v" ;; esac > "$f"; O="$(ob "$P")"
      case "$(row "$O" look)" in *FAIL*"stock Atlas sign-in page"*) ok "L7h [$lay-tree] ${f#"$P"/} ($v): FAIL" ;; *) bad "L7h [$lay] ${f#"$P"/} ($v)" "$(row "$O" look)" ;; esac
      rm "$f"
    done
    # not work: a baseline row, a header alone, an empty results file, a placeholder
    printf 'time\trow\tgate\tresult\tseconds\n2026-12-29 10:00:00\tbaseline\tcheck\tPASS\t2\n' > "$d/docs/progress/GATE-LOG.tsv"; : > "$d/tests/results.jsonl"; : > "$d/mdlsource/.gitkeep"
  done
  O="$(ob "$P")"; case "$(rows "$O" look)" in *"look       PENDING"*"no build row, gate run or test result found"*) ok "L7g [$lay-tree] control, all of it undone, a baseline row left: PENDING again" ;; *) bad "L7g [$lay]" "$(rows "$O" look)" ;; esac
  echo "<!-- edited -->" >> "$a/theme/web/login.html"; O="$(ob "$P")"
  case "$(row "$O" look)" in *FAIL*"stock"*) ok "L7d [$lay-tree] an edited page with the stock picture: FAIL" ;; *) bad "L7d [$lay]" "$(row "$O" look)" ;; esac
done
P="$(mkp l6)"; cp "$FX/login-sampleappb.html" "$P/theme/web/login.html"; report "$P" "$DIV"; O="$(ob "$P")"
case "$(rows "$O" look)" in *FAULT*"ALSO NOT DONE: theme.login"*"SIGN-IN PAGE OWED: theme.login"*) ok "L6 FAULT still names the owed theme.login unit and its remedy" ;; *) bad "L6" "$(rows "$O" look)" ;; esac

echo "== P: prototype-look =="
P="$(mkp p1)"; O="$(ob "$P")"
case "$(row "$O" prototype-look)" in *PENDING*"assemble-prototype.js"*) ok "P1 wireframes, no prototype: OWED (PENDING), not N/A" ;; *) bad "P1" "$(row "$O" prototype-look)" ;; esac
rm -f "$P"/design/wireframes/*.html; O="$(ob "$P")"
case "$(row "$O" prototype-look)" in *N/A*) ok "P2 no wireframes: N/A" ;; *) bad "P2" "$(row "$O" prototype-look)" ;; esac

echo "== T: a later theme commit re-owes only a LOOK that left findings open =="
P="$(mkp t1)"; report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p>"
h="$(git -C "$P" rev-parse --short HEAD)"; mkdir -p "$P/docs"
printf 'Skeleton proven: 5 of 5 rows. VALID AT: %s\n' "$h" > "$P/docs/skeleton-proof.md"
git -C "$P" add -A && git -C "$P" commit -qm report; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "T0 current before the theme change" ;; *) bad "T0" "$(row "$O" look)" ;; esac
echo '.x{}' > "$P/theme/web/main.scss"; git -C "$P" add -A && git -C "$P" commit -qm theme; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "T1 a clean look does not expire on a later theme commit (the final LOOK's)" ;; *) bad "T1" "$(rows "$O" look)" ;; esac
case "$(row "$O" skeleton)" in *PASS*) ok "T2 the same commit leaves the skeleton proof current" ;; *) bad "T2" "$(row "$O" skeleton)" ;; esac
# A report that left a structural divergence open: FAIL while it is current, owed again (not FAIL) once the page was rebuilt.
P="$(mkp t3)"; report "$P" "<p>WIREFRAME-MATCH: Core.Home = diverges: no KPI tiles</p>" 1; echo '.y{}' > "$P/theme/web/main.scss"
h="$(git -C "$P" rev-parse --short HEAD)"; git -C "$P" add -A && git -C "$P" commit -qm "LOOK + its css fix"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*"no KPI tiles"*) ok "T3 a theme fix committed with the report does not stale it: FAIL" ;; *) bad "T3" "$(rows "$O" look)" ;; esac
echo '.z{}' > "$P/theme/web/main.scss"; git -C "$P" commit -qam theme; O="$(ob "$P")"
case "$(rows "$O" look)" in *PENDING*"STALE: Core(valid-at $h, 1 model/theme commit(s) since, newest "*")"*) ok "T4 built past an open finding: owed again, commit named" ;; *) bad "T4" "$(rows "$O" look)" ;; esac

echo "== B: the module brief =="
P="$(mkp b1)"; mkdir -p "$P/architecture/modules/Packing" "$P/scripts"
printf ";; row 08\n(add-entity! 'Packing 'PackingLog)\n" > "$P/scripts/08-packing-domain.scm"
{ echo "# Module Brief — Core"; echo; cat "$FX/brief-sampleappa-Core.md"; } > "$P/architecture/modules/Core/module-brief.md"
O="$(ob "$P")"
case "$(row "$O" brief)" in *FAULT*"1 of 2 discharged"*"BUILT WITHOUT A BRIEF: Packing(1 row script(s) applied, no brief)"*) ok "B1 SampleAppA shape: Core's brief (pack box open) PASS, Packing built without one FAULT" ;; *) bad "B1" "$(rows "$O" brief)" ;; esac
rm -f "$P/scripts/08-packing-domain.scm"; O="$(ob "$P")"
case "$(row "$O" brief)" in *PENDING*"NOT DONE: Packing"*) ok "B2 no rows applied yet: PENDING" ;; *) bad "B2" "$(rows "$O" brief)" ;; esac
{ echo "# Module Brief — Packing"; echo; cat "$FX/brief-sampleappe-CardOps.md"; } > "$P/architecture/modules/Packing/module-brief.md"; O="$(ob "$P")"
case "$(rows "$O" brief)" in *"READY-CHECK OPEN: Packing(6 of 8 Ready-check boxes ticked"*) ok "B3 SampleAppE's open folder-plan box: not ready" ;; *) bad "B3" "$(rows "$O" brief)" ;; esac
rm -f "$P/architecture/modules/Packing/module-brief.md"
printf '# Build plan\n\n## Module brief — Packing\n\n' > "$P/architecture/build-plan.md"; cat "$FX/brief-sampleappa-Core.md" >> "$P/architecture/build-plan.md"; O="$(ob "$P")"
case "$(row "$O" brief)" in *PASS*"2 of 2"*) ok "B4 a '## Module brief — <M>' section in build-plan.md counts" ;; *) bad "B4" "$(rows "$O" brief)" ;; esac

# B5: the brief template taken verbatim from skills/module-brief.md, every box ticked but Build steps,
# whose mendixcli-pack.sh name sits on a continuation line (review of 88b8de28).
TPL="$(cd "$(dirname "$OBCHECK")/../.." && pwd)/skills/module-brief.md"
{ echo "# Module Brief — Packing"; awk '/^## Ready-check/{f=1} f&&/^```/{exit} f' "$TPL" \
    | sed 's/^- \[ \]/- [x]/' | awk '/^- \[x\] Build steps/{sub(/\[x\]/, "[ ]")} 1'; } > "$P/architecture/modules/Packing/module-brief.md"
rm -f "$P/architecture/build-plan.md"; O="$(ob "$P")"
case "$(row "$O" brief)" in *PASS*"2 of 2"*) ok "B5 verbatim template, Build steps box open (pack name on the continuation line): ready" ;; *) bad "B5" "$(rows "$O" brief)" ;; esac

# B6 (upstream #896): a module a row script wrote with no architecture/modules/<M>/ directory is owed a
# brief too; a template module the same script writes (Administration.User) is not.
P="$(mkp b6)"; mkdir -p "$P/scripts"; cp "$FX/scripts-sampleappa-excerpt.scm" "$P/scripts/31-dashboard.scm"
{ echo "# Module Brief — Core"; echo; cat "$FX/brief-sampleappa-Core.md"; } > "$P/architecture/modules/Core/module-brief.md"
O="$(ob "$P")"
case "$(row "$O" brief)" in *FAULT*"1 of 2 discharged"*"BUILT WITHOUT A BRIEF: Dashboard("*) case "$(rows "$O" brief)" in *Administration*|*System*) bad "B6 a template module was owed a brief" "$(rows "$O" brief)" ;; *) ok "B6 Dashboard written by a row script, no module folder: owed (FAULT); Administration not" ;; esac ;; *) bad "B6" "$(rows "$O" brief)" ;; esac

# B7 (review of f1e3d570): a row that sets a Marketplace constant or grants a Marketplace page does not make
# that module owe a brief. The two lines are the reviewer's forms (no field build wrote one: every captured
# grant!/allow-*! first argument was a project module), hand-written, labelled as such.
P="$(mkp b7)"; mkdir -p "$P/scripts"
{ echo "# Module Brief — Core"; echo; cat "$FX/brief-sampleappa-Core.md"; } > "$P/architecture/modules/Core/module-brief.md"
printf "(import (scheme base) (mendix))\n(set-constant! 'Email_Connector.Host \"smtp.example.com\")\n(grant! 'SAML20.Login 'Core.User)\n" > "$P/scripts/50-sso.scm"
O="$(ob "$P")"
case "$(rows "$O" brief)" in *Email_Connector*|*SAML20*) bad "B7 a Marketplace module was owed a brief" "$(rows "$O" brief)" ;; *PASS*"1 of 1"*) ok "B7 Marketplace constant and grant: no brief owed (Core only, PASS)" ;; *) bad "B7" "$(rows "$O" brief)" ;; esac

echo ""; echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
