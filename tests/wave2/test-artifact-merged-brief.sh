#!/usr/bin/env bash
# Usage: bash tests/wave2/test-artifact-merged-brief.sh [path-to-artifact-check.sh]
#
# The artifact check (bin/lib/artifact-check.sh over bin/lib/artifact-manifest.tsv) on three rows:
#   B  module-brief: a `## Module brief — <M>` section of build-plan.md is the brief (small tier and
#      single-module apps, module-brief.md). The gate and the brief obligation already accepted it;
#      the artifact row globbed only files, so pr-lean2 read `module-brief PENDING` with its brief
#      right there (TOOLKIT-FINDINGS:12). The manifest path form `<glob>#<heading>` fixes it.
#   T  test-plan-ids: docs/progress/TEST-PLAN.md, written in 13 of 13 field builds and read by the
#      journeys obligation and the Stage 6 gate, had no manifest row. Now a required (report) row.
#   H  handover: owed by a full build at Stage 7, report-only; never by small-app mode or a change to an existing app.
# Golden input is captured (fixtures/merged-brief/CAPTURE.md). Both bases the check reads are probed:
# the project root and analysis/<name>/. Positive control: on the base (origin/ui/starter-kit) 12 of 16
# fail (B1, B4, B5, B8 x3, T1-T4, M1, M2); B7 is the guard against an over-broad heading match.
set -uo pipefail
CHECK="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/lib/artifact-check.sh}"
[ -r "$CHECK" ] || { echo "no artifact-check.sh at $CHECK"; exit 2; }
MANIFEST="$(cd "$(dirname "$CHECK")" && pwd)/artifact-manifest.tsv"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/merged-brief"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/merged-brief.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
# mkp <name> — a project with the captured plan at the root; register holds the entry mode only.
mkp() {
  local p="$WORK/$1"; mkdir -p "$p/architecture" "$p/docs/progress"
  printf '# Project\n\nEntry mode: requirements-driven\n' > "$p/PROJECT.md"
  cp "$FX/build-plan.md" "$p/architecture/build-plan.md"
  printf '%s' "$p"
}
row() { bash "$CHECK" "$1" 2>/dev/null | grep -m1 "^Artifact $2 "; }

echo "== B: the module brief merged into the plan =="
P="$(mkp b1)"; R="$(row "$P" module-brief)"
case "$R" in *PRESENT*"architecture/build-plan.md (section \"Module brief\")"*) ok "B1 pr-lean2's merged brief reads PRESENT, naming the plan section" ;; *) bad "B1" "$R" ;; esac

# B2: the same plan with the section heading demoted to prose — no brief anywhere.
P="$(mkp b2)"; sed 's/^## Module brief — PurchaseRequests$/Module brief — PurchaseRequests (draft, not a heading)/' \
  "$FX/build-plan.md" > "$P/architecture/build-plan.md"
grep -q '^## Module brief' "$P/architecture/build-plan.md" && bad "B2 setup: heading still present"
R="$(row "$P" module-brief)"
case "$R" in *"PENDING — owed at stage 4"*"[absence holds a mechanical gate shut]"*) ok "B2 'Module brief' in prose only: PENDING, owed" ;; *) bad "B2" "$R" ;; esac

# B3: the separate-file form still counts, and wins the preference order over the section.
P="$(mkp b3)"; mkdir -p "$P/architecture/modules/PurchaseRequests"
awk '/^## Module brief/{f=1} f' "$FX/build-plan.md" > "$P/architecture/modules/PurchaseRequests/module-brief.md"
R="$(row "$P" module-brief)"
case "$R" in *PRESENT*"modules/PurchaseRequests/module-brief.md"*) ok "B3 a module-brief.md file: PRESENT (file form first)" ;; *) bad "B3" "$R" ;; esac

# B4: CRLF line endings (a plan saved on Windows).
P="$(mkp b4)"; awk '{printf "%s\r\n", $0}' "$FX/build-plan.md" > "$P/architecture/build-plan.md"
R="$(row "$P" module-brief)"
case "$R" in *PRESENT*"(section"*) ok "B4 CRLF plan: PRESENT" ;; *) bad "B4" "$R" ;; esac

# B5: second base — the nested analysis/<name>/ layout the check also reads.
P="$WORK/b5"; mkdir -p "$P/analysis/app/architecture"
printf '# Project\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"
cp "$FX/build-plan.md" "$P/analysis/app/architecture/build-plan.md"
R="$(row "$P" module-brief)"
case "$R" in *PRESENT*"analysis/app/architecture/build-plan.md (section"*) ok "B5 nested analysis/<name>/ layout: PRESENT" ;; *) bad "B5" "$R" ;; esac

# B6: an empty plan is the build-plan row's FAULT, never a module-brief EMPTY.
P="$(mkp b6)"; : > "$P/architecture/build-plan.md"
R="$(row "$P" module-brief)"
case "$R" in *FAULT*) bad "B6 empty plan reported as an empty brief" "$R" ;; *) ok "B6 empty plan: no EMPTY verdict on the section row" ;; esac

# B7: "Module brief" with no separator after it is not the merged form (gate-check's stage4_briefs_missing
# reads `Module brief — <M>`), so a heading like "Module brief template" does not discharge the row.
P="$(mkp b7)"; sed 's/^## Module brief — PurchaseRequests$/## Module brief template (to fill per module)/' \
  "$FX/build-plan.md" > "$P/architecture/build-plan.md"
R="$(row "$P" module-brief)"
case "$R" in *PENDING*) ok "B7 '## Module brief template': no separator, PENDING" ;; *) bad "B7" "$R" ;; esac
# B9: a separator with no module after it names no brief; build-ready refuses it too (G below). In both locales, and with CRLF.
for loc in "${LC_ALL-}" C; do for end in '' ' ' $'\r'; do
  P="$(mkp b9)"; printf '# Plan\n\n## Module brief —%s\nbody\n' "$end" > "$P/architecture/build-plan.md"
  R="$( [ -z "$loc" ] || export LC_ALL="$loc"; row "$P" module-brief)"
  case "$R" in *PENDING*) ok "B9 a brief heading with no name: PENDING" ;; *) bad "B9 '$loc' '$end'" "$R" ;; esac
done; done
# B8: the other separators gate-check accepts (–, -, :) still count.
for sep in '–' '-' ':'; do
  P="$(mkp "b8$sep")"; sed "s/^## Module brief — PurchaseRequests\$/## Module brief $sep PurchaseRequests/" \
    "$FX/build-plan.md" > "$P/architecture/build-plan.md"
  R="$(row "$P" module-brief)"
  case "$R" in *PRESENT*"(section"*) ok "B8 separator '$sep': PRESENT" ;; *) bad "B8 separator '$sep'" "$R" ;; esac
done

echo "== T: TEST-PLAN.md is a required row =="
P="$(mkp t1)"; cp "$FX/TEST-PLAN.md" "$P/docs/progress/TEST-PLAN.md"
R="$(row "$P" test-plan-ids)"
case "$R" in *PRESENT*"docs/progress/TEST-PLAN.md"*) ok "T1 captured TEST-PLAN.md: PRESENT" ;; *) bad "T1" "$R" ;; esac
P="$(mkp t2)"; mkdir -p "$P/design/ui-reviews"; printf '<p>review</p>\n' > "$P/design/ui-reviews/ui-review-2026-12-15-PurchaseRequests.html"
R="$(row "$P" test-plan-ids)"
case "$R" in *"PENDING — owed at stage 5"*"[report-only]"*) ok "T2 stage 5 under way, no TEST-PLAN.md: PENDING, owed" ;; *) bad "T2" "$R" ;; esac
P="$(mkp t3)"; R="$(row "$P" test-plan-ids)"
case "$R" in *"PENDING — stage 5 not begun"*) ok "T3 plan only (stage 4): not begun, quiet" ;; *) bad "T3" "$R" ;; esac
P="$(mkp t4)"; printf 'Waived artifact test-plan-ids: journeys live in the client test tool\n' >> "$P/PROJECT.md"
R="$(row "$P" test-plan-ids)"
case "$R" in *"WAIVED — journeys live in the client test tool"*) ok "T4 register waiver: WAIVED with its reason" ;; *) bad "T4" "$R" ;; esac

echo "== H: the hand-over page, a full build at Stage 7 only =="
# hv <name> <build type> <entry mode> <last confirmed stage>
hv() {
  P="$WORK/$1"; mkdir -p "$P"; printf '# Project\n\nBuild type: %s\nEntry mode: %s\n\n## Decisions\n\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n| %s | done | CONFIRMED | - |\n' "$2" "$3" "$4" > "$P/PROJECT.md"
}
for m in migration requirements-driven; do
  hv "h1$m" full "$m" 6; R="$(row "$P" handover)"
  case "$R" in *"PENDING — owed at stage 7"*"[report-only]"*) ok "H1 $m, Stage 6 passed: owed, report-only" ;; *) bad "H1 $m" "$R" ;; esac
done
for c in "poc|requirements-driven|full build only" "poc|migration|full build only" "full|existing-app-change|mode existing-app-change"; do
  IFS='|' read -r b m want <<<"$c"; hv "h2$b$m" "$b" "$m" 6; R="$(row "$P" handover)"
  case "$R" in *"N/A — not owed ($want"*) ok "H2 build type $b, $m: N/A" ;; *) bad "H2 $b $m" "$R" ;; esac
done
hv h3 full requirements-driven 2; A="$(bash "$CHECK" "$P" 2>/dev/null | grep -c 'PENDING — owed')"
mkdir -p "$P/docs"; echo page > "$P/docs/handover.md"; B="$(bash "$CHECK" "$P" 2>/dev/null | grep -c 'PENDING — owed')"
[ "$A" = "$B" ] && [ "$A" -gt 0 ] && ok "H3 a page written early makes nothing else owed ($A before and after)" || bad "H3" "$A before, $B after"

echo "== M: the manifest rows =="
M="$(awk -F'\t' '$1=="test-plan-ids" {print $2"|"$3"|"$7}' "$MANIFEST")"
[ "$M" = "5|docs/progress/TEST-PLAN.md|report" ] && ok "M1 test-plan-ids: stage 5, docs/progress/TEST-PLAN.md, required (report, not optin)" || bad "M1" "$M"
C="$(awk -F'\t' '$1=="module-brief" {print $5}' "$MANIFEST")"
case "$C" in *"gate-check.sh:1121"*) bad "M2 module-brief still cites the stale gate-check.sh:1121" "$C" ;;
  *stage4_briefs_missing*_ob_brief_file*) ok "M2 module-brief cites the readers by name (stage4_briefs_missing, _ob_brief_file)" ;; *) bad "M2" "$C" ;; esac

echo "== G: gate-check build-ready accepts every heading Stage 4 accepts =="
# It read only "## Module brief — X" and "- X": the same plan passed Stage 4 and was refused one step later.
GATE="$(cd "$(dirname "$CHECK")/.." && pwd)/gate-check.sh"
n=0
for loc in "${LC_ALL-}" C; do   # the dashes are three bytes each: the same answer with no UTF-8 locale
for h in '## Module brief — Orders' '### Module brief – Orders' '## Module brief: Orders' '## Module brief : Orders' \
         '## Module brief — `Orders`' '## Module brief — **Orders**' '## Module brief — [Orders](modules/Orders.md)' '## Module brief - `Orders`' \
         '## Module brief —Orders' '## Module brief — Überwachung' \
         '## Module brief —' '## Module brief — ' '## Module brief -' '## Module brief:' '## Module brief template' 'Module brief — Orders'; do
  [ "$loc" != C ] || case "$h" in *–*|*—*|*template) ;; *) continue ;; esac
  n=$((n+1)); P="$WORK/g$n"; mkdir -p "$P/architecture"; printf '# Project\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"
  printf '# Plan\n\n%s\nbody\n' "$h" > "$P/architecture/build-plan.md"
  R="$( [ -z "$loc" ] || export LC_ALL="$loc"; bash "$GATE" "$P" build-ready 2>&1 | grep -m1 -E '(✓|✗) .*module brief')"
  # No brief: a separator with no module after it, the heading of a template, and a line of text.
  case "$h" in *—|*'— '|*-|*brief:|*template|Module*) case "$R" in *"✗ no module brief"*) ok "G$n '$h': refused" ;; *) bad "G$n $h" "$R" ;; esac ;;
    *) case "$R" in *"✓ module brief merged"*) ok "G$n '$h': accepted" ;; *) bad "G$n $h" "$R" ;; esac ;; esac
done; done

# A plan saved as Latin-1 (an older editor on Windows), and names outside A-Z in UTF-8, through both readers and in both locales.
UTF=''; for l in C.UTF-8 en_US.UTF-8; do [ "$(LC_ALL=$l locale charmap 2>/dev/null)" = UTF-8 ] && { UTF=$l; break; }; done
[ -n "$UTF" ] || echo "  SKIP G-l: no UTF-8 locale here, only C is tried"
for loc in $UTF C; do n=0
for h in '## Module brief - \334berwachung' '## Module brief: \351tudes' '## Module brief — Überwachung' '## Module brief — 📦 Orders' '## Module brief – Заказы'; do
  n=$((n+1)); P="$WORK/l$loc$n"; mkdir -p "$P/architecture"; printf '# Project\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"
  printf "# Plan\n\n$h\nbody\n" > "$P/architecture/build-plan.md"
  R="$(export LC_ALL="$loc"; bash "$GATE" "$P" build-ready 2>&1 | grep -m1 -E '(✓|✗) .*module brief')"; A="$(export LC_ALL="$loc"; row "$P" module-brief 2>&1)"
  case "$R|$A" in *"✓ module brief merged"*PRESENT*) ok "G-l$n $loc '$h': accepted by both" ;; *) bad "G-l$n $loc $h" "$R | $A" ;; esac
done; done

echo ""; echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
