#!/usr/bin/env bash
# Usage: bash tests/wave2/test-obligation-look-round4.sh [path-to-gate-check.sh | path-to-obligation-check.sh]
#
# Round 4 (2026-12-10) of the LOOK obligation, from four unattended field builds that reached
# RELEASE CANDIDATE while PackTrack's Home was "barely styled":
#   W  a LOOK that records a structural divergence from the wireframe (WIREFRAME-MATCH ... = diverges)
#      holds the look obligation and the Stage 5 module close until a later pass says match or the
#      register accepts it; a report with no marker, on a project with wireframes, is no verdict
#   L  theme/web/login.html joins the look scope (theme.login), FAILs while it is the stock Atlas
#      template, and is discharged only by signed-out shots at 1280 and 390
#   P  prototype-look is OWED when wireframes exist and nobody assembled them (was N/A)
#   T  a theme-only commit re-owes the LOOK and nothing else
#   B  the per-module brief obligation (Ready-check ticked; FAULT when rows were applied without one)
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/look-r4.XXXXXX")"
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
# report <dir> <body-lines>: a Core review stamped at HEAD, with a 1280 shot of Core.Home.
report() {
  local d="$1" h; h="$(git -C "$d" rev-parse --short HEAD)"; shot "$d/design/ui-reviews/shots/Home-1280.png"
  { echo "<html><body><p>1 of 1 pages reviewed in Core</p><p>VALID AT: $h</p>"
    echo "<p>Core.Home · yardstick: vs wireframe design/wireframes/Home.html</p>"
    echo "<p>PROOF-OF-LOOK: Core.Home = shots/Home-1280.png</p>"
    printf '%s\n' "$2"; echo "</body></html>"; } > "$d/design/ui-reviews/ui-review-Core.html"
}
DIV='<p>Findings P2 Home still diverges from the wireframe: plain text KPIs, no KPI tiles, and no maintenance, packing, activity or progress lists</p>'

echo "== W: structural divergence from the wireframe =="
P="$(mkp w1)"; report "$P" "$DIV"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAULT*"NO WIREFRAME-MATCH: Core.Home"*) ok "W1 PackTrack's P2 prose with no marker: FAULT, not PASS" ;; *) bad "W1" "$(row "$O" look)" ;; esac
report "$P" "$DIV<p>WIREFRAME-MATCH: Core.Home = diverges: plain text KPIs, no KPI tiles, missing lists</p>"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*"Core(structural divergence from the wireframe: Core.Home(plain text KPIs"*) ok "W2 diverges: look FAIL, severity P2 notwithstanding" ;; *) bad "W2" "$(row "$O" look)" ;; esac
case "$O" in *"WIREFRAME: 0 of 1 looked-at page(s)"*) ok "W2 denominator line: 0 of 1" ;; *) bad "W2 denominator" "$(rows "$O" look)" ;; esac
G="$(bash "$GATE" --no-html "$P" 5 2>/dev/null | grep '^Stage 5')"
case "$G" in *FAIL*"structural divergence"*"Core.Home"*) ok "W3 Stage 5 (module close) FAILs on it" ;; *) bad "W3 Stage 5" "$G" ;; esac
printf 'Accepted divergence Core/Home: KPI strip deferred to release 2 — ASSUMED (auto-mode)\n' >> "$P/PROJECT.md"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*) ok "W4 ASSUMED acceptance outside auto mode does not count" ;; *) bad "W4" "$(row "$O" look)" ;; esac
sed -i.bak 's/^Interview mode: steering/Interview mode: auto/' "$P/PROJECT.md"; rm -f "$P/PROJECT.md.bak"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*"1 of 1"*) ok "W5 ASSUMED acceptance under Interview mode: auto discharges it" ;; *) bad "W5" "$(row "$O" look)" ;; esac
P="$(mkp w6)"; report "$P" "<p>WIREFRAME-MATCH: Core.Home = diverges: no KPI tiles</p>"
printf 'Accepted divergence Core/Home: product owner chose the list form, 2026-12-10 — CONFIRMED\n' >> "$P/PROJECT.md"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W6 CONFIRMED acceptance discharges it" ;; *) bad "W6" "$(row "$O" look)" ;; esac
# W7: fixed in a later pass — an addendum at a NEWER model commit says match; written ABOVE the old
# section (PackTrack prepends its re-LOOKs), so file order alone would pick the wrong line.
P="$(mkp w7)"; h1="$(git -C "$P" rev-parse --short HEAD)"; sleep 1
echo model2 > "$P/App.mpr"; git -C "$P" commit -qam model2; h2="$(git -C "$P" rev-parse --short HEAD)"; shot "$P/design/ui-reviews/shots/Home-1280.png"
{ echo "<p>1 of 1 pages reviewed in Core</p><p>VALID AT: $h2</p><p>WIREFRAME-MATCH: Core.Home = match</p><p>PROOF-OF-LOOK: Core.Home = shots/Home-1280.png</p>"
  echo "<p>VALID AT: $h1</p><p>WIREFRAME-MATCH: Core.Home = diverges: no KPI tiles</p>"; } > "$P/design/ui-reviews/ui-review-Core.html"
O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W7 a later pass that says match clears the divergence (newest VALID AT wins)" ;; *) bad "W7" "$(row "$O" look)" ;; esac
P="$(mkp w8)"; rm -f "$P"/design/wireframes/*.html; report "$P" "$DIV"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "W8 no wireframes: no marker owed" ;; *) bad "W8" "$(row "$O" look)" ;; esac

echo "== L: the sign-in page (captured stock and field copies) =="
for lay in one two; do
  P="$(mkp "l1$lay" "$lay")"; a="$P"; [ "$lay" = two ] && a="$P/app"
  cp "$FX/login-stock.html" "$a/theme/web/login.html"; cp "$FX/logo-stock.png" "$a/theme/web/logo.png"
  report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p>"; O="$(ob "$P")"
  case "$(row "$O" look)" in *FAIL*"theme.login("*"stock Atlas sign-in page: the unedited stock template"*) ok "L1 [$lay-tree] stock login.html: theme.login FAIL" ;; *) bad "L1 [$lay]" "$(row "$O" look)" ;; esac
  case "$(row "$O" look)" in *"of 2 discharged"*) ok "L1 [$lay-tree] the look scope counts the sign-in page (N of 2)" ;; *) bad "L1 scope [$lay]" "$(row "$O" look)" ;; esac
done
cp "$FX/login-packtrack.html" "$a/theme/web/login.html"; O="$(ob "$P")"
case "$(row "$O" look)" in *FAIL*"stock Atlas image"*'stock "mx" logo.png'*) ok "L2 PackTrack's translated page that kept the stock image and logo: FAIL" ;; *) bad "L2" "$(row "$O" look)" ;; esac
cp "$FX/login-roostercommissie.html" "$a/theme/web/login.html"; O="$(ob "$P")"
case "$(row "$O" look)" in *PENDING*"theme.login"*) ok "L3 a branded page no report shot: PENDING" ;; *) bad "L3" "$(row "$O" look)" ;; esac
shot "$P/design/ui-reviews/shots/login-1280.png"
report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p><p>theme.login (signed out)</p><p>PROOF-OF-LOOK: theme.login@1280 = shots/login-1280.png</p>"; O="$(ob "$P")"
case "$O" in *"sign-in page not shot signed out at 1280 and 390: theme.login"*) ok "L4 a 1280 shot alone does not discharge it" ;; *) bad "L4" "$(row "$O" look)" ;; esac
shot "$P/design/ui-reviews/shots/login-390.png"
report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p><p>theme.login (signed out)</p><p>PROOF-OF-LOOK: theme.login@1280 = shots/login-1280.png</p><p>PROOF-OF-LOOK: theme.login@390 = shots/login-390.png</p>"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*"2 of 2"*) ok "L5 shots at 1280 and 390: discharged" ;; *) bad "L5" "$(row "$O" look)" ;; esac

echo "== P: prototype-look =="
P="$(mkp p1)"; O="$(ob "$P")"
case "$(row "$O" prototype-look)" in *PENDING*"assemble-prototype.js"*) ok "P1 wireframes, no prototype: OWED (PENDING), not N/A" ;; *) bad "P1" "$(row "$O" prototype-look)" ;; esac
rm -f "$P"/design/wireframes/*.html; O="$(ob "$P")"
case "$(row "$O" prototype-look)" in *N/A*) ok "P2 no wireframes: N/A" ;; *) bad "P2" "$(row "$O" prototype-look)" ;; esac

echo "== T: a theme-only commit re-owes the LOOK, not the other stamped passes =="
P="$(mkp t1)"; report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p>"
h="$(git -C "$P" rev-parse --short HEAD)"; mkdir -p "$P/docs"
printf 'Skeleton proven: 5 of 5 rows. VALID AT: %s\n' "$h" > "$P/docs/skeleton-proof.md"
git -C "$P" add -A && git -C "$P" commit -qm report; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "T0 current before the theme change" ;; *) bad "T0" "$(row "$O" look)" ;; esac
echo '.x{}' > "$P/theme/web/main.scss"; git -C "$P" add -A && git -C "$P" commit -qm theme; O="$(ob "$P")"
case "$(rows "$O" look)" in *"STALE: Core(valid-at $h, 1 model/theme commit(s) since)"*) ok "T1 theme-only commit: look STALE" ;; *) bad "T1" "$(rows "$O" look)" ;; esac
case "$(row "$O" skeleton)" in *PASS*) ok "T2 the same commit leaves the skeleton proof current" ;; *) bad "T2" "$(row "$O" skeleton)" ;; esac
# The review's own fix: a theme change committed WITH the report is what the report shot.
P="$(mkp t3)"; report "$P" "<p>WIREFRAME-MATCH: Core.Home = match</p>"; echo '.y{}' > "$P/theme/web/main.scss"
git -C "$P" add -A && git -C "$P" commit -qm "LOOK + its css fix"; O="$(ob "$P")"
case "$(row "$O" look)" in *PASS*) ok "T3 a theme fix committed with the report does not stale it" ;; *) bad "T3" "$(rows "$O" look)" ;; esac

echo "== B: the module brief =="
P="$(mkp b1)"; mkdir -p "$P/architecture/modules/Packing" "$P/scripts"
printf ";; row 08\n(add-entity! 'Packing 'PackingLog)\n" > "$P/scripts/08-packing-domain.scm"
{ echo "# Module Brief — Core"; echo; cat "$FX/brief-packtrack-Core.md"; } > "$P/architecture/modules/Core/module-brief.md"
O="$(ob "$P")"
case "$(row "$O" brief)" in *FAULT*"1 of 2 discharged"*"BUILT WITHOUT A BRIEF: Packing(1 row script(s) applied, no brief)"*) ok "B1 PackTrack shape: Core's brief (pack box open) PASS, Packing built without one FAULT" ;; *) bad "B1" "$(rows "$O" brief)" ;; esac
rm -f "$P/scripts/08-packing-domain.scm"; O="$(ob "$P")"
case "$(row "$O" brief)" in *PENDING*"NOT DONE: Packing"*) ok "B2 no rows applied yet: PENDING" ;; *) bad "B2" "$(rows "$O" brief)" ;; esac
{ echo "# Module Brief — Packing"; echo; cat "$FX/brief-dispute-CardOps.md"; } > "$P/architecture/modules/Packing/module-brief.md"; O="$(ob "$P")"
case "$(rows "$O" brief)" in *"READY-CHECK OPEN: Packing(6 of 8 Ready-check boxes ticked"*) ok "B3 Dispute's open folder-plan box: not ready" ;; *) bad "B3" "$(rows "$O" brief)" ;; esac
rm -f "$P/architecture/modules/Packing/module-brief.md"
printf '# Build plan\n\n## Module brief — Packing\n\n' > "$P/architecture/build-plan.md"; cat "$FX/brief-packtrack-Core.md" >> "$P/architecture/build-plan.md"; O="$(ob "$P")"
case "$(row "$O" brief)" in *PASS*"2 of 2"*) ok "B4 a '## Module brief — <M>' section in build-plan.md counts" ;; *) bad "B4" "$(rows "$O" brief)" ;; esac

echo ""; echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
