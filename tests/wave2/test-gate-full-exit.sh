#!/usr/bin/env bash
# Usage: bash tests/wave2/test-gate-full-exit.sh bin/gate-check.sh
#
# #40: a gate-check run without a stage exits 1 when it printed a FAIL, and Stage 5 is judged from the built pages and the
# LOOK reports when there is no look ledger. Input: fixtures/scm-pages/ (captured statement forms, see its CAPTURE.md).
#   X1  exit code: a young project 0 · a fresh init 0 · Stage P 1 · a blocking stage 1 · pending work 0 · BRD drift 1 · a waived stage 0
#   X2  a stage query keeps its codes, --closeout its 0, and status.sh and ci-gates.sh still answer
#   X3  Stage 5: no page, unreviewed, partly reviewed, reviewed, waived by module and by page, poc
#   X4  rows gated without a script on disk: "could not be counted", never "nothing owed"
#   X5  progress-report.py: a gate-check exit of 1, 2 or 3 is a verdict, not a failed tool call
set -uo pipefail
GC="$(cd "$(dirname "${1:?usage: test-gate-full-exit.sh /path/to/bin/gate-check.sh}")" && pwd)/gate-check.sh"
BIN="$(dirname "$GC")"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures/scm-pages"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/full exit.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1; unset MXTK_SKIP_GATES MXTK_STRICT_PROTOCOL
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | cut -c1-500 | sed 's/^/       /'; }
has() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1: wanted \"$3\"" "$2" ;; esac; }
mk() { P="$WORK/$1"; mkdir -p "$P/scripts" "$P/design/ui-reviews"; printf '# R\n\nEntry mode: requirements-driven\nWaived stage P: fixture\n' > "$P/PROJECT.md"; }
run() { O="$(bash "$GC" --no-html "$P" ${1:+"$1"} 2>"$WORK/err")"; RC=$?; E="$(cat "$WORK/err")"; S5="$(printf '%s\n' "$O" | grep '^Stage 5 ')"; }
rc() { [ "$RC" = "$2" ] && ok "$1: exit $2" || bad "$1: exit $RC, wanted $2" "$E"; }

echo "== X1 exit code of a full run =="
mk young; run; rc "nothing built, stages pending" 0; [ -z "$(printf '%s' "$E" | grep 'Exit 1')" ] && ok "and says nothing about an exit" || bad "young" "$E"
sed -i.bak '/^Waived stage P/d' "$P/PROJECT.md"; printf '# Intake\n\n## 1. Entry mode\n\nAnswered (CONFIRMED): migration\n\n## 2. Stakes\n\n_Not yet asked._\n' > "$P/intake.md"; run
has "setup: Stage P fails" "$O" "Stage P (Kickoff): FAIL"; rc "Stage P FAIL" 1; has "the reason is named" "$E" "FAIL above on: Stage P."
P="$WORK/fresh"; mkdir -p "$P"; bash "$BIN/init-project.sh" "$P" --no-toolchain >"$WORK/init" 2>&1 || bad "init" "$(tail -5 "$WORK/init")"; run
has "a fresh scaffold: Stage P is not started, not FAIL" "$O" "Stage P (Kickoff): PENDING"; rc "a project fresh from init" 0
case "$O$E" in *"No such file or directory"*) bad "fresh: a raw shell error is printed" "$(printf '%s\n' "$O$E" | grep 'No such file or')" ;; *) ok "fresh: no raw shell error (no GATE-LOG.tsv yet)" ;; esac
has "fresh: the doctor note gives the command with the project" "$O" "/bin/doctor.sh\" \"$P\""
case "$O" in *"no such file in bin/"*) bad "fresh: told to sync for a test-report.js that is there" ;; *) ok "fresh: bin/test-report.js is there, no sync advice" ;; esac
run P; rc "its stage query P does not pass" 3
# work begun without a kickoff keeps the FAIL, whatever the untouched intake says
printf ';; row\n' > "$P/scripts/01-row.scm"; run P; has "a row script, intake untouched: Stage P FAIL" "$O" "Stage P (Kickoff): FAIL"; rc "and the stage query blocks" 1; rm "$P/scripts/01-row.scm"
mkdir -p "$P/docs/progress"; printf 'time\trow\tgate\tresult\tseconds\n' > "$P/docs/progress/GATE-LOG.tsv"; run P; rc "a gate log, intake untouched: FAIL" 1; rm "$P/docs/progress/GATE-LOG.tsv"
cp "$P/PROJECT.md" "$WORK/r0"; printf '\nEntry mode: migration\n' >> "$P/PROJECT.md"; run P; rc "an entry mode declared, intake untouched: FAIL" 1; cp "$WORK/r0" "$P/PROJECT.md"
w() { mkdir -p "$(dirname "$P/$2")"; printf '%s\n' "$3" > "$P/$2"; run P; rc "$1, intake untouched: FAIL" 1; rm "$P/$2"; }
w "a script in scripts/<module>/" scripts/orders/01.scm ';; row'
w "an exec row in docs/BUILD-LOG.md" docs/BUILD-LOG.md '| 2026-12-29T10:00:00Z | `01-entity` | ok |'
w "app/architecture (two-tree)" app/architecture/build-plan.md '# plan'
w "app/design (two-tree)" app/design/ds.css ':root{}'
for d in "" app/; do   # both layouts
  w "${d}scripts/*.mdl" "${d}scripts/01.mdl" 'CREATE MODULE Orders;'
  w "a file in ${d}mdlsource/" "${d}mdlsource/01.mdl" 'CREATE MODULE Orders;'
  w "a test result in ${d}tests/" "${d}tests/results.jsonl" '{"step":"sign in","ok":true}'
  w "a failed gate row in ${d}docs/progress/" "${d}docs/progress/GATE-LOG.tsv" "$(printf '2026-12-29 10:00:00\t-\tcheck\tFAIL\t2')"
done
g() { printf '%s\n' "$2" >> "$P/PROJECT.md"; run P; rc "$1, intake untouched: FAIL" 1; cp "$WORK/r0" "$P/PROJECT.md"; }
g "Build type: poc" "Build type: poc"
g "an adoption" "Adopted at stage: 5 — live app"
sed '/^| Stage | Decision/{n;s/$/\
| P | Three sites | CONFIRMED | chat |/;}' "$WORK/r0" > "$P/PROJECT.md"; grep -q '^| P | Three' "$P/PROJECT.md" || bad "setup: no decision row"
run P; rc "a CONFIRMED decision row, intake untouched: FAIL" 1; cp "$WORK/r0" "$P/PROJECT.md"
printf 'Build type: full\n' >> "$P/PROJECT.md"; printf '# Build log\n\nNothing run yet.\n' > "$P/docs/BUILD-LOG.md"
run P; rc "control, all of it undone, Build type: full and an empty build log: not started" 3; cp "$WORK/r0" "$P/PROJECT.md"; rm "$P/docs/BUILD-LOG.md"
rm "$P/bin/test-report.js"; run; has "test-report.js missing: the sync advice is there" "$O" "no such file in bin/"
cp "$P/intake.md" "$WORK/i0"
awk '{ print } /^_Not yet asked\._/ && !d { print "\nAnswered (CONFIRMED): x"; d=1 }' "$WORK/i0" > "$P/intake.md"; run
[ "$(grep -c '^_Not yet asked\._' "$P/intake.md")" = "$(grep -c '^_Not yet asked\._' "$WORK/i0")" ] && ok "setup: every placeholder is still there" || bad "setup: placeholder lost"
rc "1 question answered below its placeholder" 1; has "and Stage P is named" "$E" "Stage P"
cp "$WORK/i0" "$P/intake.md"
awk '/^_Not yet asked\._/ && !d { print "Answered (CONFIRMED): migration"; d=1; next } { print }' "$P/intake.md" > "$WORK/i" && cp "$WORK/i" "$P/intake.md"; run
rc "kickoff begun, 1 question answered" 1; has "Stage P is named" "$E" "Stage P"
mk drift; printf '\n## Decisions\n\n| Stage | Decision | Status |\n|---|---|---|\n| 2 | Price is per item [sync: brd.json UNSYNCED] | CONFIRMED |\n' >> "$P/PROJECT.md"; run
has "setup: drift fails" "$O" "Drift (BRD sync): FAIL"; rc "BRD drift" 1; has "drift is named" "$E" "BRD drift"
mk built; cp "$FX"/[0-4]*.scm "$P/scripts/"; run; rc "7 built pages, no LOOK" 1; has "Stage 5 is named" "$E" "Stage 5"
printf 'Waived stage 5: reviewed elsewhere\n' >> "$P/PROJECT.md"; run; rc "the same with Stage 5 waived" 0
has "and it says WAIVED" "$S5" "WAIVED"
sed -i.bak 's/^Waived stage 5.*/Adopted at stage: 6 — build was done before/' "$P/PROJECT.md"; run; rc "the same, adopted at Stage 6" 0
sed -i.bak '/^Adopted at stage/d' "$P/PROJECT.md"

echo "== X2 other callers =="
run 5; rc "stage query 5" 1; run 3; rc "stage query 3, pending" 3
bash "$GC" --closeout "$P" 5 >/dev/null 2>&1; RC=$?; rc "--closeout" 0
V="$(bash "$BIN/status.sh" "$P" 2>&1)"; RC=$?; rc "status.sh" 0; has "status.sh names the failing stage" "$V" "Stage 5 — look:"
printf '\n## Current stage\n\n**Stage 5 — Build**, in progress — gates passed: P (derived by gate-check on 2026-12-23)\n' >> "$P/PROJECT.md"
V="$(bash "$BIN/ci-gates.sh" "$P" 2>&1)"; has "ci-gates.sh: Stage 5 in progress is a warning, not a failure" "$V" "WARN  stage  Stage 5 is in progress and its gate FAILs"
sed -i.bak '/^## Current stage/,$d' "$P/PROJECT.md"

echo "== X3 Stage 5 from the built pages =="
run; has "all pages by count and name" "$S5" "FAIL"; has "count" "$S5" "look: 7 of 7 built page(s) are in a module with no valid LOOK report: Base.Home, "
head -c 20000 /dev/zero | tr '\0' 'x' > "$P/design/ui-reviews/s.png"
rep() { printf '<p>%s: %s of %s pages</p>\n<pre>\n' "$1" "$2" "$2" > "$P/design/ui-reviews/ui-review-2026-12-20-$1.html"; shift 2
  local f="$P/design/ui-reviews/ui-review-2026-12-20-${1%%.*}.html" p; for p in "$@"; do printf 'PROOF-OF-LOOK: %s = s.png\n' "$p"; done >> "$f"; echo '</pre>' >> "$f"; }
rep Orders 2 Orders.Line_Edit Orders.Order_Edit; run; has "one module reviewed" "$S5" "look: 5 of 7 built page(s)"
case "$S5" in *Orders.*) bad "a reviewed module is still listed" "$S5" ;; *) ok "the reviewed module's pages are gone" ;; esac
printf 'Waived obligation look/Catalog: seen by the client\nWaived obligation look/Base.Home: static page\n' >> "$P/PROJECT.md"; run
has "a module waiver and a page waiver both count" "$S5" "look: 2 of 7 built page(s)"
rep Shop 2 Shop.TicketOverview Shop.TicketQueue; run
has "all reviewed or waived: MANUAL" "$S5" "MANUAL"; has "what is still open is named" "$S5" "also open: journeys PENDING"; rc "and the full run" 0
mk nopage; run; has "no page built: MANUAL as before" "$S5" "not file-existence-checkable"
mk poc; cp "$FX"/[0-4]*.scm "$P/scripts/"; echo 'Build type: poc' >> "$P/PROJECT.md"; run
has "poc: MANUAL with the count" "$S5" "MANUAL · "; has "poc count" "$S5" "look: 7 of 7 built page(s)"

echo "== X4 gated rows, no script on disk =="
for lay in "" app/; do
  mk "gone${lay%/}"; mkdir -p "$P/$lay" "$P/docs/progress"; echo x > "$P/${lay}App.mpr"
  printf 'time\trow\tgate\tresult\tseconds\n2026-12-20 10:00:00\tbaseline\tcheck\tPASS\t8\n' > "$P/docs/progress/GATE-LOG.tsv"; run
  has "[${lay:-/}] a check of the blank app is no row" "$(printf '%s\n' "$O" | grep '^Obligation journeys ')" "nothing owed"
  printf '2026-12-20 11:00:00\t04-pages\tcheck\tPASS\t8\r\n' >> "$P/docs/progress/GATE-LOG.tsv"; run
  has "[${lay:-/}] a gated row is" "$(printf '%s\n' "$O" | grep '^Obligation journeys ')" "FAULT — no module brief or verify run, and the built pages could not be counted"
done

echo "== X5 progress-report: a gate verdict is not a failed tool call =="
. "$BIN/lib/portable.sh"; require_py
cat > "$WORK/flags.py" <<'PYEOF'
import json, sys
sys.path.insert(0, sys.argv[1])
pr = __import__("progress-report")
cases = [("bash tk/bin/gate-check.sh .", "Exit code 1\nStage P"), ("bash tk/bin/gate-check.sh . 5", "Exit code 2\nx"), ("bash tk/bin/gate-check.sh . 3", "Exit code 3\nx"),
         ("bash tk/bin/gate-check.sh .", "Exit code 127\nnot found"), ("bash tk/bin/gate-check.sh .", "The user doesn't want to proceed"), ("bin/doctor.sh", "Exit code 1\nx"),
         ("bash tk/bin/gate-check.sh . 9", "Exit code 2\nError: unknown stage '9'.")]
with open("s.jsonl", "w") as f:
    for i, (cmd, out) in enumerate(cases):
        f.write(json.dumps({"type": "assistant", "timestamp": "2026-12-23T10:00:00Z", "message": {"id": "m%d" % i, "model": "m", "content": [{"type": "tool_use", "id": "t%d" % i, "name": "Bash", "input": {"command": cmd}}]}}) + "\n")
        f.write(json.dumps({"type": "user", "timestamp": "2026-12-23T10:00:05Z", "message": {"content": [{"type": "tool_result", "tool_use_id": "t%d" % i, "is_error": True, "content": out}]}}) + "\n")
print(" ".join(str(int(c["err"])) for c in pr.scan_transcript("s.jsonl", True)["calls"]))
PYEOF
V="$(cd "$WORK" && PYTHONDONTWRITEBYTECODE=1 "$PY" flags.py "$BIN/../project-bin")"
[ "$V" = "0 0 0 1 1 1 1" ] && ok "gate exits 1, 2, 3 are verdicts; a missing script, a usage error, a refused call and doctor stay failures" || bad "progress-report err flags" "$V"

echo "gate-full-exit: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]
