#!/usr/bin/env bash
# cut-score.sh — what breaks when an app is cut in two: the references each cut would sever, counted from the app map.
#
#   bin/cut-score.sh [project-dir]                              every module of ours taken out alone, the lightest first
#   bin/cut-score.sh [project-dir] --cut A,B [--copy C,D]       one cut: A and B move to a new app, C and D (shared helpers)
#                                                               go into both. All other modules stay
# WHY. Cuts are compared by what crosses them, and adding that up by hand from the map goes wrong, most of all with a copied
# module: what the copy itself points at comes along. This adds up and says what each kind has to become. It does not judge: the
# lightest cut is often a poor one, and whether to split at all comes first (skills/decompose-app.md).
#
# INPUT: analysis/app-facts/dependencies.json, which bin/app-map.sh writes (skills/decompose-app.md step 2 runs it).
# A number is references stored in the model, as on the map, not calls at run time and not days of work. It leaves out what the
# map cannot see (Java, JavaScript, names built at run time, OQL text, page URLs, other apps, rows in the database) and an
# expression that names a module which is also used in another way.
# Exit: 0 counted from a whole map of the model as it is saved now · 3 counted, but do not choose a cut on it, and the screen says
#       why: parts were not read or a check failed (each number is "at least"), or the map is older than the model or its age is not
#       known (a number can be too high or too low) · 2 nothing counted (no map, a name that is no module of ours). Not a gate: no stage or status reads it.
# Field run (2026-12-28, CLI 0.9.0-beta, Mendix 11.18): a weblog app of 6 own modules, one module cut out and one copied. The
# script says 17 references break in the old app and 10 in the new one. Then it was really done: module export, import in an empty
# app, removal in the old one. The CLI reported CE7710 (a reference to something that is not there) 17 and 10 times.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/lib/portable.sh"
ROOT=""; CUT=""; COPY=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//'; exit 0 ;;
    --cut|--copy) { [ $# -ge 2 ] && [ -n "$2" ]; } || { echo "cut-score: $1 needs module names" >&2; exit 2; }
      if [ "$1" = --cut ]; then CUT=$2; else COPY=$2; fi; shift 2 ;;
    -*) echo "cut-score: unknown option $1 (--help)" >&2; exit 2 ;;
    *) [ -z "$ROOT" ] || { echo "cut-score: one project folder, not two ($1)" >&2; exit 2; }; ROOT=$1; shift ;;
  esac
done
ROOT=${ROOT:-.}; [ -z "$COPY" ] || [ -n "$CUT" ] || { echo "cut-score: --copy goes with --cut" >&2; exit 2; }
D="$ROOT/analysis/app-facts/dependencies.json"
[ -f "$D" ] || { echo "cut-score: no map at $D. Make it: bin/app-map.sh $ROOT" >&2; exit 2; }
require_py
AGE=$(bash "$HERE/app-map.sh" --freshness "$ROOT" 2>/dev/null | tr -d '\r')
[ -n "$AGE" ] || AGE="app map: its age is not known (no analysis/app-facts/manifest.json, or no model here); make it again: bin/app-map.sh"
echo "$AGE"; OLD=1; case "$AGE" in *", still the saved model"*) OLD="" ;; esac
"$PY" - "$D" "$CUT" "$COPY" "$OLD" <<'P'
import collections, json, sys
try: sys.stdout.reconfigure(newline="\n", encoding="utf-8", errors="replace")
except AttributeError: pass
def stop(t): sys.stderr.write("cut-score: %s\n" % t); sys.exit(2)
try:
    with open(sys.argv[1], encoding="utf-8") as f: d = json.load(f)
    ours = d["scope"]["own_modules"]; gaps = ["%s of %s" % (x["part"], x["module"]) for x in d["not_read"]] + ["a failed check: %s" % x for x in d["checks"]]
    edges = {(e["from"], e["to"]): e["kinds"] for e in d["edges"]}; back = [(e["from"], e["to"], e["edges"]) for e in d["edges_from_others"]]
except (ValueError, KeyError, TypeError) as e: stop("the map is in a form this script does not know (%s: %s). Make it again: bin/app-map.sh" % (type(e).__name__, e))
def pick(s):
    n = [x.strip() for x in s.split(",") if x.strip()]; bad = [x for x in n if x not in ours]
    if bad: stop("no module of ours: %s. Ours are: %s" % (", ".join(bad), ", ".join(ours)))
    return set(n)
BECOMES = [("inherit", "BLOCKS: an entity cannot inherit from one in another app. Give it its own attributes first"),
           ("associate", "no link inside the database any more: an association to an external entity, or the other side's key as an attribute"),
           ("data", "one app owns the entity, the other reads it over a service or keeps a copy it never changes"),
           ("call", "a helper: copy it. A step of the business: a published service, and the two sides no longer roll back together"),
           ("page", "a link to the other app, or the button goes"), ("enumeration", "copy it, and the values have to stay the same in both"),
           ("access", "roles of its own in each app"), ("expression", "by hand: an XPath or expression cannot look into another app")]
def crossing(side, other):                       # references from documents in `side` to modules that are not in that app
    return [(a, b, k) for (a, b), k in sorted(edges.items()) if a in side and b in other]
def total(rows):
    c = collections.Counter()
    for _, _, k in rows: c.update(k)
    return c
def words(c): return ", ".join("%d %s" % (n, k) for k, n in sorted(c.items(), key=lambda x: (-x[1], x[0]))) or "none"
least = "at least " if gaps else ""
if not ours: stop("the map has no module of ours")
if sys.argv[2]:
    cut, copy = pick(sys.argv[2]), pick(sys.argv[3])
    if cut & copy: stop("in --cut and in --copy: " + ", ".join(sorted(cut & copy)))
    stay = set(ours) - cut - copy
    if not stay: stop("nothing stays in the old app: that is a move, not a split")
    new, old = crossing(cut | copy, stay), crossing(stay | copy, cut)
    print("Cut: %s to a new app%s. Stays: %s.\n" % (", ".join(sorted(cut)), "; %s in both" % ", ".join(sorted(copy)) if copy else "", ", ".join(sorted(stay))))
    for t, rows in (("Breaks in the NEW app", new), ("Breaks in the OLD app", old)):
        c = total(rows); print("%s: %s%d reference(s) (%s)" % (t, least, sum(c.values()), words(c)))
        for a, b, k in sorted(rows, key=lambda r: -sum(r[2].values())): print("  %s%s -> %s: %d (%s)" % (a, " (the copy)" if a in copy else "", b, sum(k.values()), words(k)))
    both = total(new + old)
    if both: print("\nWhat they have to become:")
    for k, t in BECOMES:
        if both.get(k): print("  %-11s %4d  %s" % (k, both[k], t))
    for k in sorted(set(both) - {k for k, _ in BECOMES}): print("  %-11s %4d  a kind this script does not know: look at it" % (k, both[k]))
    if copy: print("\nA copied module is two modules from that day on. An entity in it is two tables: %s must hold none that both apps change." % ", ".join(sorted(copy)))
    for a, b, n in back:
        if b in cut: print("Also: %s, not ours, uses %s: %d" % (a, b, n))
else:
    rows = []
    for m in ours:
        o, i = total(crossing({m}, set(ours) - {m})), total(crossing(set(ours) - {m}, {m})); rows.append((sum((o + i).values()), m, o, i))
    print("Each module of ours taken out alone. The lightest is not the best: skills/decompose-app.md, step 3.\n")
    print("| Module | Breaks | It uses the rest | The rest uses it | Entities tied together |\n|---|---|---|---|---|")
    for n, m, o, i in sorted(rows, key=lambda r: (r[0], r[1])):
        t = o + i; print("| %s | %s%d | %s | %s | %s |" % (m, least, n, words(o), words(i), "%d" % (t["associate"] + t["inherit"]) if t["associate"] + t["inherit"] else "none"))
print("\nNot in these numbers: Java and JavaScript, names built at run time, OQL text, page URLs, other apps that call this one, and every row in the database.")
why = []
if gaps: print("\nNOT A WHOLE MAP, every number is \"at least\". Not read: " + "; ".join(gaps)); why.append("is not whole")
if sys.argv[4]: print("\nNOT SHOWN TO BE A MAP OF THE MODEL AS IT IS NOW (first line above): a number can be too high or too low. Make it again: bin/app-map.sh"); why.append("is older than the model, or its age is not known")
if why: sys.stdout.flush(); sys.stderr.write("cut-score: the map %s, so do not choose a cut on it\n" % " and ".join(why)); sys.exit(3)
P
