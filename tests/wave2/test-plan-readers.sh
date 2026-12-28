#!/usr/bin/env bash
# test-plan-readers.sh: three programs read the test plan and must count the same tests: the Stage 6 gate (plan_kinds in
# bin/gate-check.sh), bin/test-report.js (owed) and bin/progress-report.py (plan_tests). One plan with every shape the rule
# names, one real plan (fixtures/test-report, CAPTURE.md); the answer of each is `<id> <kind>` per test that counts and
# `<id> N/A` per test that does not. Also where the plan is found: the rule of bin/lib/test-plan.sh in the same programs.
#
# Usage: bash tests/wave2/test-plan-readers.sh [toolkit root]
set -uo pipefail
ROOT="$(cd "${1:-$(dirname "${BASH_SOURCE[0]}")/../..}" && pwd)"; . "$ROOT/bin/lib/portable.sh"; . "$ROOT/bin/lib/test-plan.sh"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/test-report"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; exit 0; }
PY="$(resolve_py 2>/dev/null || true)"; [ -n "$PY" ] || { echo "SKIP: no Python 3 found"; exit 0; }
W="$(mktemp -d "${TMPDIR:-/tmp}/plan-readers.XXXXXX")"; trap 'rm -rf "$W"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -z "${2:-}" ] || printf '%s\n' "$2"; }

# The gate's reader is a function inside bin/gate-check.sh: its own lines, run as they stand.
awk '/^invariants = set\(/ { p = 1 } /^if mode == "prejudge":/ { p = 0 } p' "$ROOT/bin/gate-check.sh" > "$W/kinds.py"
grep -q '^def plan_kinds' "$W/kinds.py" && grep -q '^    return kinds' "$W/kinds.py" || { bad "plan_kinds was not found in bin/gate-check.sh: nothing compared"; echo "plan-readers: $PASS passed, $FAIL failed"; exit 1; }
cat > "$W/gate.py" <<'P'
import json, os, re, sys
plan = sys.argv[2]; integrity = {}
rd = lambda p: open(p, encoding="utf-8").read()
f = os.path.join(sys.argv[1], "docs", "integrity", "results.jsonl")
for i, l in enumerate(rd(f).splitlines() if os.path.isfile(f) else []): integrity[i] = json.loads(l)
exec(rd(sys.argv[3]))
k = plan_kinds()
print("\n".join(["%s %s" % x for x in k.items()] + [i + " N/A" for i in na]))
P
cat > "$W/page.py" <<'P'
import importlib.util, sys
s = importlib.util.spec_from_file_location("pr", sys.argv[2]); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
out, na = m.plan_tests(sys.argv[1])
print("\n".join(["%s %s" % (i, t["kind"]) for i, t in out.items()] + [i + " N/A" for i in na]))
P
cat > "$W/report.js" <<'P'
const [root, lib, plan] = process.argv.slice(2), d = require(lib).collect(root, require('fs').readFileSync(plan, 'utf8'));
console.log([...d.rows.map(r => r.id + ' ' + r.kind), ...d.na.map(i => i + ' N/A')].join('\n'));
P
same() {  # same <what> <project> <plan file> [expected]
  "$PY" "$W/gate.py" "$2" "$3" "$W/kinds.py" 2>&1 | tr -d '\r' | sort > "$W/a"
  "$PY" "$W/page.py" "$2" "$ROOT/project-bin/progress-report.py" 2>&1 | tr -d '\r' | sort > "$W/b"
  node "$W/report.js" "$2" "$ROOT/project-bin/test-report.js" "$3" 2>&1 | sort > "$W/c"
  [ -z "${4:-}" ] || printf '%s\n' "$4" | sort > "$W/want"; [ -n "${4:-}" ] || cp "$W/a" "$W/want"
  local n r r2; n="$(grep -c . "$W/want")"; r=""
  for r2 in "a the gate" "b progress-report.py" "c test-report.js"; do cmp -s "$W/want" "$W/${r2%% *}" || r="$r
${r2#* }: $(diff "$W/want" "$W/${r2%% *}" | grep '^[<>]' | tr '\n' ' ')"; done
  [ "$n" -gt 0 ] && [ -z "$r" ] && ok "$1: the three agree on $n of $n rows" || bad "$1 ($n rows; < is wanted, > is read):" "$r"
}

R="$W/p"; mkdir -p "$R/docs/progress" "$R/docs/integrity"; T="$R/docs/progress/TEST-PLAN.md"
printf '{"action":"a","invariant":"INV-1","case":"c","pass":true,"t":"2026-12-27T09:00:00Z"}\n' > "$R/docs/integrity/results.jsonl"
cat > "$T" <<'P'
# Test plan

| Id | Module | Kind | Run | Requirement |
|:---|:---:|---|---|---|
| T-01 | Order | journey | | UC-1 |
| **T-02** | `Order`, Stock | **Race** | `node x.js \| tee y` | a \| in a cell |
| `T-03` | Order | - | - | no kind |
| T-04 | Order | – | | an en dash is no kind |
| T-05 | - | unit | | no module yet |
| T-06 | Order | N/A no second user here | | |
| T-07 | N/A one user only | race | | |
| T-08 | Order | journey | N/A | a bare N/A has no reason |
| T-09 | Order | journey | N/A runs on the phone only | |
| X-10 | Order | | | an id of another form counts here |
| T-01 | Stock | race | | the same id again |
|  | Order | journey | | no id |

| Test | Modules | Status |
|---|---|---|
| T-20 | Order | n/a: not in this release |
| T-21 | Stock | open |

Text between.

| Id | What | Result |
|---|---|---|
| T-30 | backup | |
| R-31 | a requirement, no test | |
| INV-1 | never negative | |
| INV-2 | nobody measured it | |
| T-32 | restore | N/A no server yet |

| Owner | What |
|---|---|
| T-40 | a table without an Id or a Module column |

  | Id | Module |
  |---|---|
  | T-50 | Order |
P
WANT='T-01 journey
T-02 race
T-03 journey
T-04 journey
T-05 unit
T-06 N/A
T-07 N/A
T-08 journey
T-09 N/A
X-10 journey
T-20 N/A
T-21 journey
T-30 other
INV-1 other
T-32 N/A
T-50 journey'
same "every shape" "$R" "$T" "$WANT"
tr -d '\r' < "$T" | awk '{ printf "%s\r\n", $0 }' > "$W/crlf"; cp "$W/crlf" "$T"; same "the same plan with Windows line ends" "$R" "$T" "$WANT"
Q="$W/real"; mkdir -p "$Q/docs/progress"; cp "$FX/TEST-PLAN.md" "$Q/docs/progress/"; same "a real plan" "$Q" "$Q/docs/progress/TEST-PLAN.md"
[ "$(grep -c . "$W/want")" = 39 ] && ok "the real plan has the 39 tests its own run counted" || bad "the real plan: $(grep -c . "$W/want") rows, 39 expected"

echo "== where the plan is =="
found=0; tot=0
at() {  # at <case> <expected path or nothing> <file=kind>...
  local c="$1" want="$2" L="$W/at-$1" x f a b d e; shift 2; mkdir -p "$L/bin"; cp "$ROOT"/project-bin/test-report.js "$ROOT"/project-bin/journeys-run.js "$L/bin/"
  for x in "$@"; do f="$L/${x%%=*}"; mkdir -p "$(dirname "$f")"; case "${x#*=}" in
    module) printf '| Id | Module |\n|---|---|\n| T-01 | %s |\n' "${x%%=*}" ;; id) printf '| Id | Test |\n|---|---|\n| T-01 | x |\n' ;; prose) printf 'We test by hand.\n\n| Who | When |\n|---|---|\n| a | b |\n' ;; esac > "$f"; done
  tot=$((tot+1)); a="$(mxtk_test_plan_file "$L" || true)"
  b="$("$PY" -c 'import importlib.util, sys
s = importlib.util.spec_from_file_location("pr", sys.argv[2]); m = importlib.util.module_from_spec(s); s.loader.exec_module(m); sys.stdout.write(m.plan_file(sys.argv[1]))' "$L" "$ROOT/project-bin/progress-report.py" | tr -d '\r')"
  e=""; [ -z "$want" ] || e="$(cat "$L/$want")"
  # test-report.js names no path; with a plan of one test and no result it says so, without one it says that there is none
  d="$(node "$L/bin/test-report.js" 2>&1)"; case "$d" in *"none of the 1 planned"*) d=plan ;; *"no test plan with test rows"*) d="" ;; esac
  [ "$a" = "$want" ] && [ "$b" = "$e" ] && [ "$d" = "${want:+plan}" ] && found=$((found+1)) || bad "$c: wanted '${want:-none}', test-plan.sh '$a', test-report.js '${d:-none}', progress-report.py $([ "$b" = "$e" ] && echo agrees || echo "differs: $b")"
}
at new docs/progress/TEST-PLAN.md docs/progress/TEST-PLAN.md=module architecture/test-plan.md=id
at old1 architecture/test-plan.md architecture/test-plan.md=module docs/test-plan.md=id
at old2 docs/test-plan.md architecture/test-plan.md=prose docs/test-plan.md=id
at prose "" architecture/test-plan.md=prose
at none ""
[ $found = $tot ] && [ $tot = 5 ] && ok "5 of 5 places: the three agree with bin/lib/test-plan.sh"
echo "plan-readers: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]
