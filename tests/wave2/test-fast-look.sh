#!/usr/bin/env bash
# Usage: bash tests/wave2/test-fast-look.sh [path-to-project-bin]
#
# bin/fast-look.sh's parsers and its report, on captured field input (fixtures/fast-look/CAPTURE.md). No app, no
# browser: the capture itself is proven by the field run the PR cites.
#   G  fast-look-packet.py groups: E2's real dom-check output (EssentialsBank 2db486e, 392 visits) -> its counts
#   M  model-impact.py diff: real units of 57e9bf8 -> 2db486e (P18): changed units, render/action tiers, must-review
#   S  model-impact.py diff with E5's real SCSS diff (2a29e8b..565ff12): the popup rule maps to the popup pages; mixin
#      calls naming widgets this model subset does not hold are unmapped, so the pass goes full
#   I  model-impact.py inventory: pages, popup layout, parameters, App Store modules left out
#   R  fast-look-packet.py report on the field run's capture (Inventory, 13 pages, 63 visits): the report the gate's
#      look obligation reads (PASS at 0/0, FAIL on an open P2), and every refusal (no reviewer, the builder as reviewer,
#      a page with no verdict, a --changed run, a dirty capture), in both layouts
#   U  a page the capture did not reach holds the report until a recipe shoots it or the register waives it
#   P  `fast-look.sh prune` never deletes a run a ui-review report cites (its PROOF-OF-LOOK shots)
#   F  warm-app.sh's start form: (start-app!) on CLI 0.x (0.0.11 and the captured 0.9.0-beta), (start-app! 'keep-data) on 11.16.x
set -uo pipefail
PB="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/project-bin}"
PB="$(cd "$PB" && pwd)"; TK="$(cd "$PB/.." && pwd)"
OBCHECK="$TK/bin/lib/obligation-check.sh"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/fast-look"
PY=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' 2>/dev/null && { PY="$c"; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "SKIP: no Python 3"; exit 0; }
command -v git >/dev/null 2>&1 || { echo "SKIP: no git"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/fast look.XXXXXX")"   # a space, as in "My Project" (test-path-spaces.sh)
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
q()   { "$PY" -c "import json,sys; d=json.load(open(sys.argv[1])); print($2)" "$1" 2>&1; }
export MXTK_NO_FETCH=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

echo "== G: dom-check flags grouped by check and page (E2 capture) =="
"$PY" "$PB/fast-look-packet.py" groups "$FX/dom-check-2db486e.jsonl" > "$WORK/g.json"
[ "$(q "$WORK/g.json" "d['counts'].get('ok'), d['counts'].get('refused')")" = "368 24" ] && ok "G1 368 visits shot, 24 refused" || bad "G1" "$(q "$WORK/g.json" "d['counts']")"
[ "$(q "$WORK/g.json" "len(d['groups']), sum(g['check'] == 'pagerFew' for g in d['groups'])")" = "31 25" ] && ok "G2 31 (check, page) groups, 25 of them pagerFew (E2: 7 checks, pagerFew one per page)" || bad "G2" "$(q "$WORK/g.json" "len(d['groups'])")"
g() { q "$WORK/g.json" "[(g['widths'], g['roles']) for g in d['groups'] if g['check'] == '$1' and g['page'] == '$2']"; }
[ "$(g colMisalign Audit_Count)" = "[([390], ['admin'])]" ] && ok "G3 J3-03 colMisalign on Audit_Count at 390 only" || bad "G3" "$(g colMisalign Audit_Count)"
[ "$(g badDate User_Overview)" = "[([1024, 1280], ['admin'])]" ] && ok "G4 J3-01 badDate on User_Overview at 1024 and 1280" || bad "G4" "$(g badDate User_Overview)"
[ "$(g gridScroll Partner_Overview)" = "[([900], ['admin', 'staff'])]" ] && ok "G5 the Partner_Overview 900 cut r7 missed, both roles" || bad "G5" "$(g gridScroll Partner_Overview)"
[ "$(g hscroll login)" = "[([390], ['signed-out'])]" ] && ok "G6 R3-05 sign-in at 390 scrolls sideways" || bad "G6" "$(g hscroll login)"

echo "== M: model diff, P18 (57e9bf8 -> 2db486e), captured units =="
"$PY" "$PB/model-impact.py" diff "$FX/model/base/app" "$FX/model/head/app" > "$WORK/m.json" 2>"$WORK/m.err" || bad "M0 diff ran" "$(head -3 "$WORK/m.err")"
[ "$(q "$WORK/m.json" "len(d['changed_units']), len(d['full_pass']), len(d['pages'])")" = "6 0 4" ] && ok "M1 6 changed units, no full-pass trigger, 4 pages in the subset" || bad "M1" "$(q "$WORK/m.json" "[c['qname'] for c in d['changed_units']], d['full_pass']")"
[ "$(q "$WORK/m.json" "d['must_review']")" = "['Inventory.Audit_ConfirmFinalize', 'Inventory.Audit_Start']" ] && ok "M2 must review = the two changed page units (render)" || bad "M2" "$(q "$WORK/m.json" "d['must_review']")"
[ "$(q "$WORK/m.json" "d['tier']['Catalog.Kit_Allocate'], d['tier']['Catalog.ItemCategory_NewEdit']")" = "action none" ] && ok "M3 Kit_Allocate is action tier (ACT_Kit_Allocate -> SUB_Stock_Apply): journeys, not LOOK" || bad "M3" "$(q "$WORK/m.json" "d['tier']")"
[ "$(q "$WORK/m.json" "d['skipped']")" = "2" ] && ok "M4 2 of 4 pages skipped" || bad "M4" "$(q "$WORK/m.json" "d['skipped']")"

echo "== S: SCSS scope (E5's 2a29e8b..565ff12 diff on the same units) =="
"$PY" "$PB/model-impact.py" diff "$FX/model/base/app" "$FX/model/head/app" --files "$FX/scss/files.txt" \
  --scss-diff "$FX/scss/2a29e8b-565ff12.diff" --scss-root "$FX/scss" > "$WORK/s.json" 2>&1 || bad "S0 diff ran"
[ "$(q "$WORK/s.json" "sum(x.startswith('unmapped SCSS') for x in d['full_pass'])")" = "6" ] && ok "S1 6 mixin lines name grids this subset does not hold: unmapped, full pass" || bad "S1" "$(q "$WORK/s.json" "d['full_pass']")"
[ "$(q "$WORK/s.json" "sorted(p for p, w in d['why'].items() if any('SCSS' in x for x in w))")" = "['Catalog.ItemCategory_NewEdit', 'Catalog.Kit_Allocate', 'Inventory.Audit_ConfirmFinalize', 'Inventory.Audit_Start']" ] \
  && ok "S2 the .modal-dialog rule maps to the 4 popup pages" || bad "S2" "$(q "$WORK/s.json" "d['why']")"

echo "== I: inventory =="
"$PY" "$PB/model-impact.py" inventory "$FX/model/head/app" > "$WORK/i.json" 2>&1 || bad "I0 inventory ran"
[ "$(q "$WORK/i.json" "len(d['pages']), all(p['popup'] for p in d['pages'])")" = "4 True" ] && ok "I1 4 pages, all popups (their layout is a ModalPopup)" || bad "I1" "$(q "$WORK/i.json" "[(p['qname'], p['popup']) for p in d['pages']]")"
[ "$(q "$WORK/i.json" "[x['name'] for p in d['pages'] if p['qname'] == 'Inventory.Audit_Start' for x in p['params']]")" = "['AuditStart']" ] && ok "I2 Audit_Start needs its AuditStart parameter (so a recipe)" || bad "I2" "$(q "$WORK/i.json" "d['pages']")"
case "$(q "$WORK/i.json" "d['modules']")" in *Atlas_Core*) bad "I3 App Store modules listed" ;; *) ok "I3 App Store modules (Atlas_Core) are not app modules" ;; esac

echo "== R: the report the look obligation reads (field run, Inventory) =="
# mkp <name> [two]: a git project with module Inventory opened, a wireframe, a model commit; the captured run copied in
# with its commit set to HEAD, 12 KB placeholder shots at every path a report can cite.
mkp() {
  local d="$WORK/$1" a run; mkdir -p "$d/architecture/modules/Inventory" "$d/design/wireframes"
  a="$d"; [ "${2:-one}" = two ] && a="$d/app"; mkdir -p "$a/theme/web"
  printf '# PROJECT.md\n\nToolkit commit: none\nEntry mode: requirements-driven\nInterview mode: steering\n' > "$d/PROJECT.md"
  printf '<html><body><main><h1>Audits</h1></main></body></html>\n' > "$d/design/wireframes/Audit_Overview.html"
  echo model > "$a/App.mpr"
  git -C "$d" init -q && git -C "$d" add -A && git -C "$d" commit -qm model
  run="$d/design/ui-reviews/fast-look/Inventory-run"; mkdir -p "$run/Inventory"
  cp "$FX/run-inventory/results.jsonl" "$FX/run-inventory/inventory.json" "$run/"
  sed -E "s/\"commit\": \"[0-9a-f]+\"/\"commit\": \"$(git -C "$d" rev-parse --short HEAD)\"/" "$FX/run-inventory/meta.json" > "$run/meta.json"
  "$PY" -c 'import json,sys,os
for l in open(sys.argv[1]):
    r=json.loads(l)
    if r.get("ok"):
        p=os.path.join(sys.argv[2], r["file"]); os.makedirs(os.path.dirname(p), exist_ok=True); open(p,"wb").write(os.urandom(12000))' "$run/results.jsonl" "$run"
  sleep 1; echo "$d"
}
# verdicts <dir> <reviewer> [extra line for Audit_Count] [skip page]
verdicts() {
  local run="$1/design/ui-reviews/fast-look/Inventory-run"
  { echo "# Verdicts — Inventory"; echo; echo "Reviewer: $2"; echo
    "$PY" -c 'import json,sys
for q in sorted({json.loads(l)["page"] for l in open(sys.argv[1]) if json.loads(l).get("ok")}):
    if q == sys.argv[3]: continue
    print("## " + q); print("WIREFRAME-MATCH: %s = %s" % (q, "match" if q.endswith("Audit_Overview") else "no wireframe"))
    if q.endswith("Audit_Count") and sys.argv[2]: print(sys.argv[2])
    print()' "$run/results.jsonl" "${3:-}" "${4:-}"; } > "$run/Inventory/VERDICTS.md"
}
rep() { (cd "$1" && "$PY" "$PB/fast-look-packet.py" report design/ui-reviews/fast-look/Inventory-run --module Inventory --root "$1" --date 2026-12-21) 2>&1; }
look() { bash "$OBCHECK" "$1" 2>/dev/null | grep -E '^Obligation look ' | head -1; }

for layout in one two; do
  P="$(mkp "r-$layout" "$layout")"
  verdicts "$P" "review-agent — did not build Inventory"
  out="$(rep "$P")"
  f="$P/design/ui-reviews/ui-review-Inventory-fast-2026-12-21.html"
  case "$out" in *'"pages": 13, "of": 13'*'"P1": 0, "P2": 0'*) ok "R1 ($layout-tree) report written: 13 of 13 pages, 0 P1, 0 P2" ;; *) bad "R1 ($layout)" "$out" ;; esac
  [ "$(grep -c 'PROOF-OF-LOOK: Inventory\.[A-Za-z_]*@390 = ' "$f" 2>/dev/null)" = 13 ] && ok "R2 ($layout-tree) a 390 citation per page (13)" || bad "R2 ($layout)" "$(grep -c PROOF-OF-LOOK "$f" 2>/dev/null)"
  r="$(look "$P")"
  case "$r" in *PASS*"1 of 1"*) ok "R3 ($layout-tree) the look obligation reads it: PASS" ;; *) bad "R3 ($layout)" "$r" ;; esac
  verdicts "$P" "review-agent — did not build Inventory" "- P2 390: SYSTEM header sits over the counted input (columns misaligned)"
  rep "$P" >/dev/null; r="$(look "$P")"
  case "$r" in *PASS*"1 of 1"*) ok "R4 ($layout-tree) an open P2 does not hold the module (the final LOOK's): PASS" ;; *) bad "R4 ($layout)" "$r" ;; esac
  verdicts "$P" "review-agent — did not build Inventory" "- P1 390: the save button is off the screen"
  rep "$P" >/dev/null; r="$(look "$P")"
  case "$r" in *FAIL*"OPEN P1 1 · P2 0"*) ok "R4b ($layout-tree) an open P1 holds the module: FAIL" ;; *) bad "R4b ($layout)" "$r" ;; esac
done
P="$(mkp r-refuse)"; rm -f "$P"/design/ui-reviews/ui-review-*.html
verdicts "$P" "<your agent name> — did not build Inventory"
case "$(rep "$P")" in *refused*"no Reviewer"*) ok "R5 refused: the Reviewer line was never filled" ;; *) bad "R5" "$(rep "$P")" ;; esac
verdicts "$P" "the lead (built these pages)"
case "$(rep "$P")" in *refused*"names the lead or a builder"*) ok "R6 refused: the builder as its own reviewer" ;; *) bad "R6" "$(rep "$P")" ;; esac
verdicts "$P" "the lead — did not build Inventory"
case "$(rep "$P")" in *refused*"names the lead or a builder"*) ok "R6b refused: the lead, whatever escape text follows" ;; *) bad "R6b" "$(rep "$P")" ;; esac
verdicts "$P" "review-agent — did not build Inventory" "" "Inventory.Transfer_Detail"
case "$(rep "$P")" in *refused*"no verdict section for Inventory.Transfer_Detail"*) ok "R7 refused: a shot page with no verdict" ;; *) bad "R7" "$(rep "$P")" ;; esac
verdicts "$P" "review-agent — did not build Inventory"
run="$P/design/ui-reviews/fast-look/Inventory-run"; cp "$run/meta.json" "$WORK/meta.keep"
sed -i.bak 's/"changed": false/"changed": true/' "$run/meta.json"; rm -f "$run/meta.json.bak"
case "$(rep "$P")" in *refused*"--changed run"*) ok "R8 refused: a --changed packet never discharges a module" ;; *) bad "R8" "$(rep "$P")" ;; esac
cp "$WORK/meta.keep" "$run/meta.json"; sed -i.bak 's/"dirty": false/"dirty": true/' "$run/meta.json"; rm -f "$run/meta.json.bak"
case "$(rep "$P")" in *refused*"uncommitted model"*) ok "R9 refused: a capture of an uncommitted model" ;; *) bad "R9" "$(rep "$P")" ;; esac
ls "$P"/design/ui-reviews/ui-review-*.html >/dev/null 2>&1 && bad "R10 a refused report left a file" || ok "R10 no report file after any refusal"

echo "== U: a page the capture did not reach holds the report unless the register waives it =="
P="$(mkp r-unreached)"; run="$P/design/ui-reviews/fast-look/Inventory-run"
# Derived from the captured run: Transfer_Detail's visits replaced by the line look-capture.js writes for a page
# with a required parameter and no recipe.
grep -v '"page":"Inventory.Transfer_Detail"' "$FX/run-inventory/results.jsonl" > "$run/results.jsonl"
echo '{"page": "Inventory.Transfer_Detail", "module": "Inventory", "norecipe": "needs Transfer (no recipe in tests/look-recipes.json)"}' >> "$run/results.jsonl"
verdicts "$P" "review-agent"
out="$(rep "$P")"
case "$out" in *refused*"Inventory.Transfer_Detail not looked at (needs Transfer"*"tests/look-recipes.json"*"--waive look/Inventory.Transfer_Detail"*) ok "U1 refused: 12 of 13 shot, the 13th names its recipe and the waiver" ;; *) bad "U1" "$out" ;; esac
printf 'Waived obligation look/Inventory.Transfer_Detail: read-only detail, covered by the journeys T-07 shots\n' >> "$P/PROJECT.md"
git -C "$P" commit -qam "waive one page"; h="$(git -C "$P" rev-parse --short HEAD)"
sed -i.bak -E "s/\"commit\": \"[0-9a-f]+\"/\"commit\": \"$h\"/" "$run/meta.json"; rm -f "$run/meta.json.bak"; sleep 1
find "$run/shots" -name '*.png' -exec touch {} +
out="$(rep "$P")"; f="$P/design/ui-reviews/ui-review-Inventory-fast-2026-12-21.html"
case "$out" in *'"pages": 12, "of": 13'*) ok "U2 waived: the report is written, 12 of 13" ;; *) bad "U2" "$out" ;; esac
grep -q 'NOT DONE: Inventory.Transfer_Detail — waived in the register' "$f" 2>/dev/null && ok "U3 the waived page has its NOT DONE line" || bad "U3" "$(grep -o 'NOT DONE[^<]*' "$f" 2>/dev/null)"
case "$(look "$P")" in *PASS*) ok "U4 the look obligation accepts 12 of 13 with the NOT DONE line" ;; *) bad "U4" "$(look "$P")" ;; esac

echo "== P: rotation keeps every run a report cites =="
P="$(mkp r-prune)"; mkdir -p "$P/bin" "$P/mprcontents"; cp "$PB/fast-look.sh" "$P/bin/"
rm -rf "$P/design/ui-reviews/fast-look/Inventory-run"  # mkp's own run is dated now: from 2026-12-23 on it pushed a dated run out
for i in 1 2 3 4 5; do mkdir -p "$P/design/ui-reviews/fast-look/Inventory-2026122$i-000000"; touch -t "2026122${i}0000" "$P/design/ui-reviews/fast-look/Inventory-2026122$i-000000"; done
printf '<pre>VALID AT: abc1234\nPROOF-OF-LOOK: Inventory.Audit_Overview@1280 = fast-look/Inventory-20261221-000000/shots/admin/Inventory/Audit_Overview-1280.png</pre>\n' > "$P/design/ui-reviews/ui-review-Inventory-fast-2026-12-21.html"
bash "$P/bin/fast-look.sh" prune Inventory >/dev/null 2>&1
left="$(ls "$P/design/ui-reviews/fast-look" | tr '\n' ' ')"
[ "$left" = "Inventory-20261221-000000 Inventory-20261223-000000 Inventory-20261224-000000 Inventory-20261225-000000 " ] \
  && ok "P1 the 3 newest runs and the cited oldest one are kept; the uncited 4th is pruned" || bad "P1" "$left"

echo "== F: the start form follows the CLI version =="
P="$WORK/form"; mkdir -p "$P/bin"; cp "$PB/warm-app.sh" "$PB/mendix-bin.sh" "$PB/model-impact.py" "$P/bin/"; touch "$P/App.mpr"
printf '#!/bin/sh\necho "mendix 0.0.11-beta (2026-12-15), reading and writing projects as Mendix 11.18.0, MPR v2"\n' > "$P/m011"
printf '#!/bin/sh\necho "mendix 11.16.1 (2026-11-10)"\n' > "$P/m1116"; chmod +x "$P/m011" "$P/m1116"
[ "$(MENDIX_BIN="$P/m011" bash "$P/bin/warm-app.sh" form)" = "(start-app!)" ] && ok "F1 CLI 0.0.11: (start-app!) (it refuses 'keep-data, MML2002)" || bad "F1" "$(MENDIX_BIN="$P/m011" bash "$P/bin/warm-app.sh" form)"
[ "$(MENDIX_BIN="$P/m1116" bash "$P/bin/warm-app.sh" form)" = "(start-app! 'keep-data)" ] && ok "F2 CLI 11.16.1: (start-app! 'keep-data) (a bare start empties the database)" || bad "F2" "$(MENDIX_BIN="$P/m1116" bash "$P/bin/warm-app.sh" form)"
# F3: the captured 0.9.0-beta --version ("Mendix CLI 0.9.0-beta (2026-12-16, ...)", then a blank line and the save versions);
# the field run's warm-app start, reload and restart used this form (fixtures/cli-0.9/CAPTURE.md)
printf '#!/bin/sh\ncat "%s"\n' "$(cd "$FX/../cli-0.9" && pwd)/version.txt" > "$P/m09"; chmod +x "$P/m09"
[ "$(MENDIX_BIN="$P/m09" bash "$P/bin/warm-app.sh" form)" = "(start-app!)" ] && ok "F3 CLI 0.9.0-beta (captured --version): (start-app!), the data-keeping start" || bad "F3" "$(MENDIX_BIN="$P/m09" bash "$P/bin/warm-app.sh" form)"

echo "== $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
