#!/usr/bin/env bash
# Pins bin/cut-score.sh against the maps bin/app-map.sh makes of two real models (fixtures/app-map: the CLI's own answers).
# demo/ is the app that was really cut (its header, "Field run"): Reports taken out with a copy of Shared. The CLI then reported
# 17 broken references in the old app and 10 in the new one, so 17 and 10 are measured, not computed here. No CLI needed.
# Usage: bash tests/wave2/test-cut-score.sh [path-to-cut-score.sh]
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; R="$HERE/../.."; T="${1:-$R/bin/cut-score.sh}"; F="$HERE/fixtures/app-map"
W="$(mktemp -d)"; trap 'rm -rf "${W:?}"' EXIT
n=0; bad=0
ok() { n=$((n+1)); if [ "$2" = "$3" ]; then echo "ok   $1"; else bad=$((bad+1)); echo "FAIL $1"; echo "     want: $3"; echo "     got:  $2"; fi; }
has() { n=$((n+1)); if printf '%s\n' "$2" | grep -qF -- "$3"; then echo "ok   $1"; else bad=$((bad+1)); echo "FAIL $1: no '$3' in"; printf '%s\n' "$2" | cut -c1-400 | sed 's/^/     /'; fi; }
map() { mkdir -p "$W/$1/$2/mprcontents/aa/bb"; : > "$W/$1/$2/App.mpr"; echo one > "$W/$1/$2/mprcontents/aa/bb/aabb-1.mxunit"; MXTK_APPMAP_REPLAY="$F/${3:-$1}" bash "$R/bin/app-map.sh" "$W/$1" >/dev/null 2>&1; }
run() { local p="$W/$1"; shift; OUT="$(bash "$T" "$p" "$@" 2>&1)"; RC=$?; }
map demo .; map tangle app; map stopped app

run demo --cut Reports --copy Shared
ok "the measured cut: exit" "$RC" 0
has "the new app, as the CLI counted" "$OUT" "Breaks in the NEW app: 10 reference(s) (10 page)"
has "the old app, as the CLI counted" "$OUT" "Breaks in the OLD app: 17 reference(s) (16 data, 1 page)"
has "what the copy brings along is named" "$OUT" "Shared (the copy) -> Products: 6 (6 page)"
run demo --cut Reports
has "without the copy its calls cross" "$OUT" "Breaks in the NEW app: 17 reference(s) (11 call, 6 page)"
run demo --cut "Orders, Products"
has "a cut of two: what goes between them does not count" "$OUT" "Breaks in the NEW app: 280 reference(s) (189 call, 48 page, 37 data, 6 associate)"
has "and an association is said to need another way" "$OUT" "no link inside the database any more"
run demo
ok "all modules, the lightest first, model in the root" "$RC $(printf '%s\n' "$OUT" | grep '^| ' | sed 1d | cut -d'|' -f2,3 | tr -d ' ' | tr '\n' ' ')" "0 Reports|34 Shop|153 DemoData|181 Shared|407 Orders|546 Products|561 "
run tangle --cut Samples; ok "model in app/: exit" "$RC" 0; has "what only expressions use counts" "$OUT" "Samples -> Customers: 8 (8 expression)"
run stopped --cut Reports
ok "a map with gaps: exit" "$RC" 3; has "no number looks whole" "$OUT" "OLD app: at least 5"; has "the gap is named" "$OUT" "used-by of Shared"
run demo --cut Report; ok "no such module: exit" "$RC" 2; has "and it names ours" "$OUT" "Ours are: DemoData"
run demo --cut DemoData,Orders,Products,Reports,Shared,Shop; ok "nothing stays: exit" "$RC" 2
run demo --cut Reports --copy Reports; ok "cut and copied: exit" "$RC" 2
map aged . demo
U="$W/aged/mprcontents/aa/bb/aabb-1.mxunit"; run aged --cut Reports --copy Shared; ok "a map of the saved model: exit" "$RC" 0; has "and it says so" "$OUT" "still the saved model"
echo two > "$U"; run aged --cut Reports --copy Shared
ok "a map older than the model: exit" "$RC" 3; has "and how much changed" "$OUT" "1 of 1 parts of the model changed since"; has "and it is said under the numbers" "$OUT" "NOT SHOWN TO BE A MAP OF THE MODEL AS IT IS NOW"
has "the numbers are still there, not as at least" "$OUT" "Breaks in the OLD app: 17 reference(s)"
echo one > "$U"; rm "$W/aged/analysis/app-facts/manifest.json"; run aged; ok "no manifest: exit" "$RC" 3; has "and that the age is not known" "$OUT" "its age is not known"
mkdir "$W/none"; run none; ok "no map: exit" "$RC" 2; has "and how to make it" "$OUT" "bin/app-map.sh"
echo '{"edges": []}' > "$W/demo/analysis/app-facts/dependencies.json"; run demo; ok "a map in another form: exit" "$RC" 2
echo "test-cut-score: $((n-bad)) of $n ok"; [ $bad = 0 ]
