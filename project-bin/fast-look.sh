#!/usr/bin/env bash
# bin/fast-look.sh — the module-close LOOK in about a minute: warm app, model page list, parallel capture with
# dom-check, one tile per page and role, and a review packet for an independent reviewer (skills/fast-look.md).
#
#   bin/fast-look.sh <Module>[,<Module>...]   every page of the module(s) — the module-close LOOK
#   bin/fast-look.sh --all                    every page of every app module (not Marketplace modules)
#   bin/fast-look.sh --changed [--base <ref>] only the pages the model change can show on (bin/model-impact.py);
#                                             a fix-round packet — it never discharges a module LOOK
#   bin/fast-look.sh report <Module> [<run-dir>]
#                                             the reviewer filled <run>/<Module>/VERDICTS.md: write
#                                             design/ui-reviews/ui-review-<Module>-fast-<date>.html (the look obligation's mark)
#   bin/fast-look.sh prune <label>            keep the 3 newest runs of a label plus every run a ui-review report cites
#   options: --n 6 (parallel pages; 8 on an idle box) · --widths 1280,900,390 · --roles a,b (tests/users.json labels)
#            --no-start (refuse instead of calling (start-app!) when the app is stale) · --keep-sessions
#
# Steps and where the time goes (field run on EssentialsBank, skills/fast-look.md "Field run"):
#   1 warm     bin/warm-app.sh up: (start-app!) only when the saved model moved — 0 s fresh, ~7 s reload, ~20 s restart
#   2 pages    bin/model-impact.py inventory (and `git` for --changed): ~1-3 s, no Mendix CLI
#   3 capture  bin/look-capture.js: N parallel contexts, signed in once per role, ready-waits, dom-check in the visit
#              and, for a module or --all, axe-core once per page and role (not installed: UNMEASURED)
#   4 tiles    bin/look-tiles.js: wireframe | built at 1280 / 390 / 900, <=1568 px per image
#   5 packet   bin/fast-look-packet.py packet: PACKET.md (brief, severity scale, flags by check and page), VERDICTS.md and
#              the page checks: accessibility, page title and H1, demo data. Printed at the end, never a refusal
# Then ONE reviewer per module, in parallel, that did not build the pages, reads PACKET.md and fills VERDICTS.md;
# the lead runs `bin/fast-look.sh report <Module>`. The final LOOK (Stage 6, whole app) stays a full independent
# review (module-review.md "The final LOOK"): fast-look can feed it shots, it does not replace it.
#
# Run dir: design/ui-reviews/fast-look/<label>-<yyyymmdd-hhmmss>/ (inventory.json, meta.json, results.jsonl, shots/,
# tiles/, <Module>/PACKET.md, <Module>/VERDICTS.md); the 3 newest runs per label are kept. The report cites its shots
# there, so commit that run with the report. Accounts: tests/users.json + $DEMO_PW; recipes for pages with
# parameters: tests/look-recipes.json (look-capture.js header). Producer of every input: the model (pages), the warm
# app (warm-app.sh), the project's journey setup (users.json, DEMO_PW); consumer of the output: the reviewer, then the
# look obligation (bin/lib/obligation-check.sh reads design/ui-reviews/ui-review-*.html).
# Exit: 0 packet(s) written · 1 a step failed · 2 usage · 3 the app is stale and --no-start · 4 the MCP server is held.
set -u
here="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$here/.." && pwd)"
PY=""; for c in "${PYTHON:-}" python3 python; do  # portability-ok: interpreter probe
  [ -n "$c" ] && command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { PY="$c"; break; }
done
[ -n "$PY" ] || { echo "fast-look: no Python 3" >&2; exit 2; }
command -v node >/dev/null 2>&1 || { echo "fast-look: no node" >&2; exit 2; }
app=""; for d in "$root" "$root/app"; do ls "$d"/*.mpr >/dev/null 2>&1 && [ -d "$d/mprcontents" ] && { app="$d"; break; }; done
[ -n "$app" ] || { echo "fast-look: no MPR v2 model (*.mpr + mprcontents/) at $root or $root/app" >&2; exit 2; }
runs="$root/design/ui-reviews/fast-look"
ms() { "$PY" -c 'import time; print(int(time.time()*1000))'; }
usage() { sed -n '2,15p' "$0" >&2; exit 2; }

# prune <label>: keep the 3 newest runs of a label, and NEVER a run a LOOK report cites: its PROOF-OF-LOOK shots are what
# the look obligation checks on disk (obligation-check.sh _ob_look_proof_broken), so deleting them breaks the report.
prune() {
  local cited d n
  cited="$(cat "$root"/design/ui-reviews/ui-review-*.html 2>/dev/null | tr -d '\r' \
           | grep -oE 'PROOF-OF-LOOK:[^=<]*=[[:space:]]*fast-look/[^/<>[:space:]]+' | sed 's#.*fast-look/##' | LC_ALL=C sort -u)"
  n=0
  ls -1dt "$runs/$1"-*/ 2>/dev/null | while read -r d; do
    d="${d%/}"; n=$((n+1)); [ "$n" -le 3 ] && continue
    printf '%s\n' "$cited" | grep -qxF "${d##*/}" && continue
    rm -rf "$d"
  done
}
if [ "${1:-}" = prune ]; then [ -n "${2:-}" ] || usage; prune "$2"; exit 0; fi

if [ "${1:-}" = report ]; then
  mod="${2:-}"; [ -n "$mod" ] || usage
  run="${3:-}"
  if [ -z "$run" ]; then
    run="$(ls -1dt "$runs"/*/ 2>/dev/null | while read -r d; do [ -f "$d$mod/VERDICTS.md" ] && { printf '%s' "${d%/}"; break; }; done)"
  fi
  [ -n "$run" ] && [ -d "$run" ] || { echo "fast-look: no run with $mod/VERDICTS.md under $runs" >&2; exit 1; }
  exec "$PY" "$here/fast-look-packet.py" report "$run" --module "$mod" --root "$root"
fi

target="" base="" n=6 widths="1280,900,390" roles="" nostart=0 keep=""
while [ $# -gt 0 ]; do
  case "$1" in
    --all) target=--all ;; --changed) target=--changed ;;
    --base) base="${2:-}"; shift ;; --n) n="${2:-6}"; shift ;; --widths) widths="${2:-}"; shift ;;
    --roles) roles="${2:-}"; shift ;; --no-start) nostart=1 ;; --keep-sessions) keep=--keep-sessions ;;
    -h|--help) usage ;; -*) echo "fast-look: unknown option $1" >&2; usage ;;
    *) target="$1" ;;
  esac; shift
done
[ -n "$target" ] || usage
T0=$(ms); declare -a TIMES=()
step() { TIMES+=("$1 $(( $(ms) - $2 )) ms"); }

# 1 warm app
t=$(ms)
if [ "$nostart" = 1 ]; then "$here/warm-app.sh" status || { echo "fast-look: the app is stale or down and --no-start was given" >&2; exit 3; }
else "$here/warm-app.sh" up; rc=$?; [ $rc -eq 0 ] || exit $rc; fi
BASE="$("$here/warm-app.sh" url)"; export BASE
step warm "$t"

# 2 pages from the model
label="$target"; case "$target" in --all) label=all ;; --changed) label=changed ;; esac
label="$(printf '%s' "$label" | tr ',' '+')"
run="$runs/$label-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$run"
t=$(ms)
"$PY" "$here/model-impact.py" inventory "$app" > "$run/inventory.json" || { echo "fast-look: model inventory failed" >&2; exit 1; }
impact=""
case "$target" in
  --all) pages="$("$PY" -c 'import json,sys; print(",".join(p["qname"] for p in json.load(open(sys.argv[1]))["pages"]))' "$run/inventory.json")" ;;
  --changed)
    [ -n "$base" ] || base="$(sed -n 's/^commit=//p' "$root/.mendix-serve/fast-look/last-run" 2>/dev/null | head -1)"
    [ -n "$base" ] || base=HEAD
    "$PY" "$here/model-impact.py" git "$root" "$base" > "$run/impact.json" || { echo "fast-look: model impact against $base failed" >&2; exit 1; }
    impact="$run/impact.json"
    pages="$("$PY" -c 'import json,sys; print(",".join(json.load(open(sys.argv[1]))["must_review"]))' "$impact")"
    "$PY" -c 'import json,sys; d=json.load(open(sys.argv[1])); print("fast-look: --changed vs %s: %d of %d pages (%s)" % (d["base"], len(d["must_review"]), len(d["pages"]), "FULL PASS: " + "; ".join(d["full_pass"][:3]) if d["full_pass"] else "%d skipped" % d["skipped"]))' "$impact" ;;
  *) pages="$("$PY" -c 'import json,sys; m=set(sys.argv[2].split(",")); d=json.load(open(sys.argv[1])); bad=m-set(d["modules"]); bad and sys.exit("fast-look: no such app module: " + ",".join(sorted(bad)) + " (app modules: " + ",".join(d["modules"]) + ")"); print(",".join(p["qname"] for p in d["pages"] if p["module"] in m))' "$run/inventory.json" "$target")" || exit 2 ;;
esac
step pages "$t"
[ -n "$pages" ] || { echo "fast-look: no pages to look at"; rm -rf "$run"; exit 0; }
commit="$(git -C "$root" rev-parse --short HEAD 2>/dev/null)"
dirty=false
if [ -n "$(git -C "$root" status --porcelain -- '*.mpr' mprcontents '*/mprcontents' theme themesource app/theme app/themesource 2>/dev/null)" ]; then
  # Uncommitted model files. Demo users switched on for the session (their password must never be committed,
  # mendixcli-build-loop.md "Demo passwords") change no page: only a real unit or theme change makes the capture dirty.
  "$PY" "$here/model-impact.py" git "$root" HEAD 2>/dev/null | "$PY" -c 'import json,sys; d=json.load(sys.stdin); sys.exit(0 if not d["changed_units"] and not d["theme_files"] else 1)' || dirty=true
fi
[ "$dirty" = true ] && echo "fast-look: NOTE the model has uncommitted changes — this packet can be reviewed, but only a capture taken after the commit can discharge the look obligation"
"$PY" - "$run/meta.json" "$root" "$commit" "$dirty" "$widths" "${roles:-}" "$pages" "$target" <<'PY'
import json, sys, datetime, os
f, root, commit, dirty, widths, roles, pages, target = sys.argv[1:9]
if not roles:
    try: roles = ','.join(json.load(open(os.path.join(root, 'tests', 'users.json'))).keys())
    except Exception: roles = ''
json.dump(dict(commit=commit, dirty=dirty == 'true', widths=[int(w) for w in widths.split(',') if w], roles=[r for r in roles.split(',') if r],
               pages=pages.split(','), changed=target == '--changed', target=target, at=datetime.datetime.now().isoformat(timespec='seconds')), open(f, 'w'), indent=1)
PY

# 3 capture + dom-check
t=$(ms)
node "$here/look-capture.js" --root "$root" --inventory "$run/inventory.json" --pages "$pages" --out "$run" \
  --widths "$widths" --n "$n" $([ "$target" = --changed ] && echo --no-axe) ${roles:+--roles "$roles"} $keep > "$run/capture.log" 2>&1; crc=$?
[ $crc -le 1 ] || { cat "$run/capture.log" >&2; exit 1; }
step capture "$t"

# 4 tiles
t=$(ms)
node "$here/look-tiles.js" --results "$run" --root "$root" > "$run/tiles.log" 2>&1 || { cat "$run/tiles.log" >&2; exit 1; }
step tiles "$t"

# 5 packet per module
t=$(ms)
mods="$(printf '%s' "$pages" | tr ',' '\n' | sed 's/\..*//' | LC_ALL=C sort -u)"
for m in $mods; do
  "$PY" "$here/fast-look-packet.py" packet "$run" --module "$m" --inventory "$run/inventory.json" ${impact:+--impact "$impact"} > "$run/$m.packet.json" || exit 1
done
step packet "$t"
mkdir -p "$root/.mendix-serve/fast-look"; printf 'commit=%s\nrun=%s\n' "$commit" "$run" > "$root/.mendix-serve/fast-look/last-run"
prune "$label"

load=""; [ -r /proc/loadavg ] && load=" · load $(cut -d' ' -f1-3 /proc/loadavg)"
echo "fast-look: $(tail -1 "$run/capture.log" | "$PY" -c 'import json,sys
try:
  d=json.loads(sys.stdin.read()); print("%d visits, %d pages, %d timeouts, %d failed, no recipe: %d" % (d["visits"], d["pages"], d["timeouts"], d["fails"], len(d["norecipe"])))
except Exception: print("capture summary unreadable")')"
echo "fast-look: $(printf '%s · ' "${TIMES[@]}")total $(( $(ms) - T0 )) ms$load"
for m in $mods; do echo "fast-look: $m — $(cat "$run/$m.packet.json")"; echo "  packet: ${run#"$root"/}/$m/PACKET.md"; sed 's/^/  /' "$run/$m/page-checks.txt"; done
echo "fast-look: next — one reviewer per module (did not build it) reads PACKET.md and fills VERDICTS.md; then: bin/fast-look.sh report <Module>"
[ $crc -eq 0 ] || { echo "fast-look: some visits failed (see results.jsonl 'fail')" >&2; exit 1; }
exit 0
