#!/usr/bin/env bash
# Pins bin/app-map.sh (and the lines of bin/status.sh, bin/app-layer-map.sh and bin/app-report.sh that read its map) against the
# answers of two real models (Mendix CLI 0.9.0-beta, Mendix 11.18). Every fixture is the CLI's own output; only the names of the
# apps' own modules and scheduled events were replaced by neutral ones.
#   tangle/     8 own modules that all reach each other, one dependency that exists only in expressions (Samples -> Customers)
#   demo/       6 own modules, five in a tangle and DemoData on top of them
#   stopped/    the app of tangle/, read with a step limit so low that the CLI stopped: run 1 and 2 half way, 3 to 5 at once
#   protected/  the app of tangle/ with Samples (own) and DataWidgets (Marketplace) set to protected
# The counts below were read from the units on disk by a second reader that shares no code with the script. No CLI needed.
# Usage: bash tests/wave2/test-app-map.sh [path-to-app-map.sh]
export MXTK_NO_GUIDE=1 MXTK_SYNC_SKIP_CLONE_CHECK=1
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; R="$HERE/../.."; T="${1:-$R/bin/app-map.sh}"; F="$HERE/fixtures/app-map"
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
. "$R/bin/lib/portable.sh"; require_py
n=0; bad=0
ok() { n=$((n+1)); if [ "$2" = "$3" ]; then echo "ok   $1"; else bad=$((bad+1)); echo "FAIL $1"; echo "     want: $3"; echo "     got:  $2"; fi; }
has() { n=$((n+1)); if printf '%s\n' "$2" | grep -qF -- "$3"; then echo "ok   $1"; else bad=$((bad+1)); echo "FAIL $1: no '$3' in"; printf '%s\n' "$2" | cut -c1-600 | sed 's/^/     /'; fi; }
hasnt() { n=$((n+1)); if printf '%s\n' "$2" | grep -qF -- "$3"; then bad=$((bad+1)); echo "FAIL $1: '$3' is there"; else echo "ok   $1"; fi; }
# proj <name> <model folder, "" = the root>: a project whose model is one unit file
proj() { mkdir -p "$W/$1/$2/mprcontents/aa/bb"; : > "$W/$1/$2/App.mpr"; echo one > "$W/$1/$2/mprcontents/aa/bb/aabb-1.mxunit"; echo two > "$W/$1/$2/mprcontents/aa/bb/aabb-2.mxunit"; }
run() { local p="$W/$1" r="$2"; shift 2; OUT="$(MXTK_APPMAP_REPLAY="$r" bash "$T" "$p" "$@" 2>&1)"; RC=$?; }
q() { "$PY" - "$W/$1/analysis/app-facts" "$2" <<'P'
import json, os, sys
inv, dep, man = (json.load(open(os.path.join(sys.argv[1], f + ".json"), encoding="utf-8")) for f in ("inventory", "dependencies", "manifest"))
mod = {m["name"]: m for m in inv["modules"]}
edge = {(e["from"], e["to"]): e for e in dep["edges"]}
counts = lambda names: " ".join("%s:%s/%s/%s/%s/%s" % ((x,) + tuple(mod[x][k] for k in ("entities_total", "microflows", "nanoflows", "workflows", "pages"))) for x in names.split())
print(eval(sys.argv[2]))
P
}

proj one app; run one "$F/tangle"
ok "whole map, model in app/: exit" "$RC" 0
ok "counts of our modules" "$(q one 'counts("Customers Invoices Orders Reports Samples Shared Shell Templates")')" \
  "Customers:7/15/0/0/7 Invoices:3/22/0/0/5 Orders:9/45/1/0/13 Reports:4/32/0/0/3 Samples:9/19/0/0/4 Shared:9/16/0/0/5 Shell:0/0/0/0/0 Templates:4/8/0/0/3"
ok "counts of the others, excluded pages in them and named apart" "$(q one 'counts("Administration Atlas_Web_Content FeedbackModule") + " %d" % mod["FeedbackModule"]["excluded"]["Page"]')" \
  "Administration:2/8/0/0/9 Atlas_Web_Content:1/0/2/0/0 FeedbackModule:2/7/11/0/6 3"
ok "every module, each in its class" "$(q one 'sorted((k, sum(m["kind"] == k for m in inv["modules"])) for k in ("own", "marketplace", "framework"))')" "[('framework', 1), ('marketplace', 7), ('own', 8)]"
ok "a dependency with its kinds" "$(q one 'edge["Orders", "Shared"]["edges"], sorted(edge["Orders", "Shared"]["kinds"].items())')" "(210, [('associate', 4), ('call', 183), ('data', 18), ('enumeration', 5)])"
ok "every dependency's kinds add up to its weight, no sort unknown" "$(q one '[k for k, e in edge.items() if sum(e["kinds"].values()) != e["edges"] or "other" in e["kinds"]], len(edge)')" "([], 35)"
ok "a dependency that only expressions have is there, marked" "$(q one 'edge["Samples", "Customers"]["kinds"], dep["counts"]["expression_only_edges"]')" "({'expression': 8}, 1)"
ok "one tangle of eight, eleven pairs" "$(q one 'len(dep["tangles"]["list"]), len(dep["tangles"]["list"][0]), len(dep["bidirectional_pairs"])')" "(1, 8, 11)"
ok "nothing missing, both parts pass" "$(q one 'dep["not_read"], dep["checks"], man["complete"], [s["status"] for s in man["sections"].values()]')" "([], [], True, ['pass', 'pass'])"
P1="$(cat "$W/one/analysis/app-map.html")"
hasnt "the page has no warning" "$P1" "not complete"
has "the page says what it cannot see" "$P1" "What this map cannot see"
hasnt "no path of this machine in the page or the data" "$P1$(cat "$W"/one/analysis/app-facts/*.json)" "$W"
ok "the layer page is made from it, same tangle" "$("$PY" -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get("largest_tangle"))' "$W/one/analysis/app-layer-map.json")" 8

proj two ""; run two "$F/demo"
ok "model in the project root: exit" "$RC" 0
ok "counts of the second app" "$(q two 'counts("DemoData Orders Products Reports Shared Shop")')" "DemoData:1/19/0/0/0 Orders:20/83/7/0/12 Products:39/95/0/0/19 Reports:6/11/0/0/2 Shared:14/24/1/0/9 Shop:9/47/0/0/7"
ok "DemoData uses four modules, nothing uses it, and it is in no tangle" "$(q two 'sum(a == "DemoData" for a, b in edge), sum(b == "DemoData" for a, b in edge), dep["tangles"]["list"]')" "(4, 0, [['Orders', 'Products', 'Reports', 'Shared', 'Shop']])"
run two "$F/demo" --not-ours DemoData,Shop
ok "--not-ours: counted, no longer judged" "$(q two 'mod["Shop"]["kind"], mod["Shop"]["pages"], dep["scope"]["own_modules"], [e for e in dep["edges_from_others"] if e["from"] == "Shop"][0]["to"]')" "('marketplace', 7, ['Orders', 'Products', 'Reports', 'Shared'], 'Shared')"
run two "$F/demo" --not-ours Shopp; ok "--not-ours with a name the app has not: exit" "$RC" 2

proj half app; run half "$F/stopped"
ok "the CLI stopped: exit 3, not 0" "$RC" 3
has "and it is said" "$OUT" "NOT READ  used-by of Shared"
has "with the CLI's reason" "$OUT" "used all its fuel"
has "the summary does not claim the whole" "$OUT" "dependencies at least 34"
ok "what the later runs brought is in it: counts and unused" "$(q half 'counts("Orders"), mod["Templates"]["unused"], man["cli_runs"]')" "('Orders:9/45/1/0/13', [], 6)"
ok "the expression dependency is not known: named, part partial" "$(q half '("Samples", "Customers") in edge, "Customers" in man["sections"]["dependencies"]["not_read"]["used-by"], man["sections"]["dependencies"]["status"]')" "(False, True, 'partial')"
P2="$(cat "$W/half/analysis/app-map.html")"
has "the page starts with it" "$P2" "This map is not complete"
has "the layer page too" "$(cat "$W/half/analysis/app-layer-map.html")" "the used-by of Customers could not be read"

# an answer cut off in the middle of a row, and no second answer: Invoices' counts and all behind it are unknown
mkdir -p "$W/cut"; "$PY" -c 'import sys; t = open(sys.argv[1], encoding="utf-8").read(); open(sys.argv[2], "w", encoding="utf-8").write(t[:t.index("(row inventory Invoices") + 60])' "$F/tangle/1.out" "$W/cut/1.out"
run half "$W/cut"
ok "a cut answer: exit" "$RC" 3
ok "unknown is null, never 0" "$(q half 'counts("Invoices"), mod["Invoices"]["unused"], inv["totals"]["entities_own"], dep["cohesion"][0]["cohesion_pct"]')" "('Invoices:None/None/None/None/None', None, None, None)"
P3="$(cat "$W/half/analysis/app-map.html")"
has "the page says not read" "$P3" "not read</span>"
hasnt "and not that the modules have an order" "$P3" "No tangles"
ok "no dependency read: the part is a fault" "$(q half 'man["sections"]["dependencies"]["status"]')" fault

proj prot app; run prot "$F/protected"
ok "a protected module of ours: exit" "$RC" 3
ok "it is named, the Marketplace one is not a gap" "$(q prot '[(x["part"], x["module"]) for x in dep["not_read"]], mod["DataWidgets"]["protected"]')" "([('protected', 'Samples')], True)"

# the CLI's list of rings against the edges
mkdir -p "$W/odd"; sed 's/^(row edges Shell .*/(row edges Shell ((Shell Shell 1)))/' "$F/tangle/1.out" > "$W/odd/1.out"
proj odd app; run odd "$W/odd"
ok "edges and rings disagree: exit" "$RC" 3
has "and it is said" "$OUT" "DISAGREES"

proj none app; mkdir -p "$W/empty"; printf 'error MML5001 the model could not be opened\n' > "$W/empty/1.out"; run none "$W/empty"
ok "no answer: exit" "$RC" 2
has "with the CLI's reason" "$OUT" "could not be opened"
ok "and no page" "$(ls "$W/none/analysis/app-map.html" 2>/dev/null)" ""
mkdir -p "$W/nomodel"; run nomodel "$F/tangle"; ok "no model: exit" "$RC" 2

fresh() { bash "$T" --freshness "$W/$1" 2>&1; }
has "freshness: still the model" "$(fresh one)" "still the saved model"
echo changed > "$W/one/app/mprcontents/aa/bb/aabb-1.mxunit"; echo new > "$W/one/app/mprcontents/aa/bb/aabb-3.mxunit"
has "freshness: two of three parts changed" "$(fresh one)" "2 of 3 parts of the model changed since"
has "freshness of a map with gaps says so" "$(fresh half)" "with parts not read"
ok "freshness without a map says nothing" "$(fresh none)" ""
"$R/bin/init-project.sh" "$W/one" >/dev/null 2>&1
has "bin/status.sh shows the line" "$(bash "$R/bin/status.sh" "$W/one" 2>&1)" "2 of 3 parts of the model changed since: bin/app-map.sh"
OUT="$(bash "$R/bin/app-report.sh" "$W/one" 2>&1)"; RC=$?
ok "bin/app-report.sh does not make a report out of a map: exit" "$RC" 2
has "and names the page that is there" "$OUT" "analysis/app-map.html"
echo "test-app-map: $((n-bad)) of $n ok"; [ $bad = 0 ]
