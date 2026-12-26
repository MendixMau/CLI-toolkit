#!/usr/bin/env bash
# Usage: bash tests/wave2/test-visual-round.sh [path-to-gate-check.sh]
#
# The visual round as a standard module-close step (bin/lib/visual-round.sh, read by the look
# obligation), on captured field input (fixtures/visual-round/CAPTURE.md):
#   I  a WIREFRAME-MATCH verdict counts only from a reviewer that did not build the pages (X1 FAILs,
#      PurchaseRequests v1.2 passes on its "Independent LOOK round 4" commit)
#   E  the module closes at Open totals P1 0 (open P2s go to the final LOOK), with a 390 shot beside every 1280
#   F  wireframes are frozen at the sign-off: EquipmentLoans' D-5.6 redraw FAILs, a CR-<n> commit or a
#      CONFIRMED register line does not, a register `Wireframes frozen:` line moves the point, and a
#      module whose look is waived is not owed it
# The captured reports cite their shots as Page-1280.png (the field files used an "@" before the width; CAPTURE.md).
# Positive control: the X1 report under the rules before this change (MXTK_VISUAL_ROUND_SINCE=9999-12-31)
# reads PASS — the hole the judge found.
set -uo pipefail
GATE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh}"
TK="$(cd "$(dirname "$GATE")/.." && pwd)"
OBCHECK="$TK/bin/lib/obligation-check.sh"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/visual-round"
command -v git >/dev/null 2>&1 || { echo "SKIP: no git"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/visual-round.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
export MXTK_NO_FETCH=1 MXTK_VISUAL_ROUND_SINCE=2026-12-01 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
ob()   { bash "$OBCHECK" "$1" 2>/dev/null; }
row()  { printf '%s\n' "$1" | grep -E "^Obligation look " | head -1; }
shot() { mkdir -p "$(dirname "$1")"; head -c 12000 /dev/urandom > "$1"; }
REG='# PROJECT.md\n\nToolkit commit: none\nEntry mode: requirements-driven\nInterview mode: steering\n'

# mkp <name> <wireframe-file> <module>: a git project with one module, one wireframe and a model commit.
mkp() {
  local d="$WORK/$1"; mkdir -p "$d/architecture/modules/$3" "$d/design/wireframes" "$d/design/ui-reviews"
  printf "$REG" > "$d/PROJECT.md"; cp "$2" "$d/design/wireframes/"; echo model > "$d/App.mpr"
  git -C "$d" init -q && git -C "$d" add -A && git -C "$d" commit -qm "model" && echo "$d"
}
# place <dir> <captured report> <name> [commit subject]: the report with VALID AT = HEAD, shots for its citations.
place() {
  local d="$1" h p; h="$(git -C "$d" rev-parse --short HEAD)"; sleep 1
  sed -E "s/VALID AT:?[[:space:]]*[0-9a-f]{7,40}/VALID AT: $h/" "$2" > "$d/design/ui-reviews/$3"
  for p in $(grep -oE 'PROOF-OF-LOOK:[[:space:]]*[^=<]+=[[:space:]]*[^<>[:space:]]+' "$d/design/ui-reviews/$3" | sed 's/.*=[[:space:]]*//'); do
    shot "$d/design/ui-reviews/$p"; case "$p" in *-1280.*) shot "$d/design/ui-reviews/${p/-1280./-390.}" ;; esac
  done
  [ -n "${4:-}" ] && { git -C "$d" add design && git -C "$d" commit -qm "$4"; }
  return 0
}

echo "== I: independent verdicts =="
P="$(mkp x1 "$FX/x1/PurchaseRequestDetail.html" PurchaseRequests)"
place "$P" "$FX/x1/ui-review-PurchaseRequests-2026-12-16.html" ui-review-PurchaseRequests-2026-12-16.html "Stage 6 after CR drill: re-LOOK (P1 0/P2 0)"
O="$(ob "$P")"
case "$(row "$O")" in *FAIL*"NOT INDEPENDENT (the report says the builder reviewed its own pages)"*) ok "I1 X1 (the lead read its own shots): look FAIL, not independent" ;; *) bad "I1" "$(row "$O")" ;; esac
r="$(row "$O")"; n=0
for pg in PurchaseRequest_Detail PurchaseRequest_ApprovalTask PurchaseRequest_Edit; do case "$r" in *"PurchaseRequests.$pg "*|*"PurchaseRequests.$pg;"*) n=$((n+1)) ;; esac; done
[ "$n" = 3 ] && ok "I2 the three pages the judge found (Detail, ApprovalTask, Edit) are named" || bad "I2 $n of 3 named" "$r"
case "$r" in *"NO OPEN TOTALS"*) ok "I3 X1 states no open P1/P2 totals line" ;; *) bad "I3" "$r" ;; esac
O="$(MXTK_VISUAL_ROUND_SINCE=9999-12-31 ob "$P")"
case "$(row "$O")" in *PASS*) ok "I4 control: under the old rules the same report PASSes (the hole)" ;; *) bad "I4 control" "$(row "$O")" ;; esac

P="$(mkp pr "$FX/pr/PurchaseRequest_Detail.html" PurchaseRequests)"
place "$P" "$FX/pr/ui-review-PurchaseRequests.html" ui-review-PurchaseRequests.html \
  "Independent LOOK round 4: both modules demo-ready (0 P1, 0 P2); dated 2026-12-09 module reports retired (superseded)"
O="$(ob "$P")"
case "$(row "$O")" in *PASS*"1 of 1"*) ok "I5 PurchaseRequests v1.2 final state: PASS (independent, 0/0, written divergences as P3)" ;; *) bad "I5" "$(printf '%s\n' "$O" | grep '^Obligation look')" ;; esac
case "$O" in *"WIREFRAME: 11 of 11"*) ok "I6 11 of 11 looked-at pages counted" ;; *) bad "I6" "$(printf '%s\n' "$O" | grep 'WIREFRAME:')" ;; esac
P2="$(mkp pr2 "$FX/pr/PurchaseRequest_Detail.html" PurchaseRequests)"
place "$P2" "$FX/pr/ui-review-PurchaseRequests.html" ui-review-PurchaseRequests.html "Review round 4 shots"
case "$(row "$(ob "$P2")")" in *FAIL*"NOT INDEPENDENT (no Reviewer: line)"*) ok "I7 same report, no Reviewer: line and no 'independent' commit: refused" ;; *) bad "I7" "$(row "$(ob "$P2")")" ;; esac
sed -i.bak 's#<h1>#<p>Reviewer: review-agent — did not build PurchaseRequests</p><h1>#' "$P2/design/ui-reviews/ui-review-PurchaseRequests.html"
case "$(row "$(ob "$P2")")" in *PASS*) ok "I8 ... the canonical Reviewer: line discharges it" ;; *) bad "I8" "$(row "$(ob "$P2")")" ;; esac
sed -i.bak 's#Reviewer: review-agent — did not build PurchaseRequests#Reviewer: the lead#' "$P2/design/ui-reviews/ui-review-PurchaseRequests.html"
case "$(row "$(ob "$P2")")" in *FAIL*"NOT INDEPENDENT"*) ok "I9 'Reviewer: the lead' is refused" ;; *) bad "I9" "$(row "$(ob "$P2")")" ;; esac

echo "== E: the exit — 0 P1 at 1280 and 390 =="
f="$P/design/ui-reviews/ui-review-PurchaseRequests.html"
sed -i.bak 's/P2: 0 · P3: 4/P2: 1 · P3: 4/' "$f"
case "$(row "$(ob "$P")")" in *"OPEN P1"*) bad "E1 an open P2 held the module" "$(row "$(ob "$P")")" ;; *) ok "E1 one open P2 does not hold the module: no polish round (its written divergences still need a person)" ;; esac
mv "$f.bak" "$f"; sed -i.bak 's/P1: 0 · P2: 0 · P3: 4/P1: 1 · P2: 0 · P3: 4/' "$f"
case "$(row "$(ob "$P")")" in *FAIL*"OPEN P1 1 · P2 0"*) ok "E1b one open P1: FAIL, the module does not close" ;; *) bad "E1b" "$(row "$(ob "$P")")" ;; esac
mv "$f.bak" "$f"; find "$P/design/ui-reviews/shots" -name '*-390.png' -delete
case "$(row "$(ob "$P")")" in *FAIL*"NO 390 SHOT"*"PurchaseRequests.Dashboard"*) ok "E2 no 390 shot beside the 1280: FAIL" ;; *) bad "E2" "$(row "$(ob "$P")")" ;; esac

echo "== F: the wireframes are frozen at the sign-off =="
P="$WORK/x4"; mkdir -p "$P/design/wireframes" "$P/architecture/modules/Equipment"
{ printf "$REG"; printf '\n'; cat "$FX/x4/PROJECT-rows.md"; } > "$P/PROJECT.md"
cp "$FX/x4/Catalogue.c46ef5f.html" "$P/design/wireframes/Catalogue.html"
git -C "$P" init -q && git -C "$P" add -A && git -C "$P" commit -qm "Stage 3: architecture (2 modules, workflow), design system, 16 wireframes, prototype"
echo model > "$P/App.mpr"; git -C "$P" add App.mpr && git -C "$P" commit -qm "Rows 00-03c: Equipment module (domain, logic, pages, nav)"
cp "$FX/x4/Catalogue.ca1739b.html" "$P/design/wireframes/Catalogue.html"
git -C "$P" commit -qam "Stage 6: RELEASE CANDIDATE (auto-mode); design sync of wireframes (D-5.6), prototype re-looked, 5 demo videos (1 at 390 px)"
cp "$FX/x4/ITApprovals.1405d25.html" "$P/design/wireframes/ITApprovals.html"
git -C "$P" add -A && git -C "$P" commit -qm "CR-02: IT manager as second approver for loans longer than 14 days"
O="$(ob "$P")"
case "$(row "$O")" in *FAIL*"WIREFRAME CHANGED AFTER SIGN-OFF"*"Catalogue.html("*) ok "F1 x4-lean2's D-5.6 redraw: FAIL, wireframe changed after sign-off" ;; *) bad "F1" "$(row "$O")" ;; esac
case "$(row "$O")" in *ITApprovals*) bad "F2 the CR-02 wireframe was named" "$(row "$O")" ;; *) ok "F2 a wireframe added by a CR-<n> commit with its register row is not named" ;; esac
printf 'Wireframe change Catalogue: product owner chose the grid, 2026-12-16 — CONFIRMED\n' >> "$P/PROJECT.md"
case "$(row "$(ob "$P")")" in *"CHANGED AFTER SIGN-OFF"*) bad "F3" "$(row "$(ob "$P")")" ;; *) ok "F3 a CONFIRMED 'Wireframe change <Page>' line sanctions it" ;; esac
sed -i.bak 's/— CONFIRMED$/— ASSUMED/' "$P/PROJECT.md"
case "$(row "$(ob "$P")")" in *"CHANGED AFTER SIGN-OFF"*Catalogue*) ok "F4 ... an ASSUMED one does not" ;; *) bad "F4" "$(row "$(ob "$P")")" ;; esac
printf 'Wireframes frozen: %s\n' "$(git -C "$P" rev-parse --short HEAD~1)" >> "$P/PROJECT.md"
case "$(row "$(ob "$P")")" in *"CHANGED AFTER SIGN-OFF"*) bad "F5" "$(row "$(ob "$P")")" ;; *) ok "F5 a register 'Wireframes frozen: <commit>' line is the freeze point" ;; esac
echo '<p>edited</p>' >> "$P/design/wireframes/ITApprovals.html"
case "$(row "$(ob "$P")")" in *"CHANGED AFTER SIGN-OFF"*"ITApprovals.html(uncommitted)"*) ok "F6 an uncommitted edit after the freeze is named" ;; *) bad "F6" "$(row "$(ob "$P")")" ;; esac

git -C "$P" checkout -q -- design/wireframes/ITApprovals.html
mkdir -p "$P/architecture/modules/Loans" "$P/design/ui-reviews"
printf '<p>WIREFRAME-MATCH: Equipment.Catalogue = match (Catalogue.html: grid)</p>\n' > "$P/design/ui-reviews/ui-review-Equipment.html"
sed -i.bak '/^Wireframes frozen:/d' "$P/PROJECT.md"
case "$(row "$(ob "$P")")" in *"CHANGED AFTER SIGN-OFF"*Catalogue*) ok "F7 (setup) Catalogue owed again, tied to Equipment by its WIREFRAME-MATCH line" ;; *) bad "F7" "$(row "$(ob "$P")")" ;; esac
printf 'Waived obligation look/Equipment: the Equipment pages are replaced next release\n' >> "$P/PROJECT.md"
case "$(row "$(ob "$P")")" in *"CHANGED AFTER SIGN-OFF"*) bad "F8 a waived module's wireframe is still owed" "$(row "$(ob "$P")")" ;; *) ok "F8 Equipment's look is waived: its frozen-wireframe FAIL is not owed" ;; esac

echo
echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
