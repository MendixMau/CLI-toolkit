#!/usr/bin/env bash
# tests/canary/run.sh [--measure] [<log-dir>] — build a small real app with THIS checkout of the toolkit, end to end, and
# prove it can still go red. Run after a merge that touches bin/, project-bin/ or the Stage 5-7 path (docs/test-speed/).
#
# tests/xplat/smoke-e2e.sh asks "does the kit install, build and package on this OS" (no server, no browser). This asks
# "does the build loop work": MCP server, row applies, check gate, warm start, journeys in lanes, testflows, a restart
# proof, the module-close count, the journeys obligation, and a planted defect that two of them must catch.
#
#   1 cli      the pinned Mendix CLI resolves, port 8080 is free, node resolves Playwright
#   2 init     bin/init-project.sh <scratch> --blank Canary, then tests/canary/project/ copied over it
#   3 rows     scripts/01..03 through MCP apply, (save!), bin/warm-app.sh check each: domain + access, flow + testflow, pages
#   4 start    bin/warm-app.sh up (cold), then the seed snapshot
#   5 close    node bin/journeys-run.js --module Desk: 12 of 12 planned proofs (10 journeys, 1 testflow, 1 restart)
#   6 gate     bin/lib/obligation-check.sh reads that run: journeys PASS
#   7 control  a wrong XPath in an access rule: the row gate must FAIL (`mendix app check` reads 0 errors on it); then the
#              fee rule is broken and saved: `warm-app.sh test` and journey T-02 must both FAIL
#   8 repair   the rule is put back: both PASS again on a reload
#   9 measure  only with --measure: reload times, testflow warm and cold, journeys in 1, 2 and 5 lanes, 3 runs each (~10 min)
#  10 stop     app and server down, scratch removed (MXTK_CANARY_KEEP=1 keeps it)
#
# Each step prints `CANARY <n> <step> PASS|FAIL (<s>s)`; output in <log-dir>/<n>-<step>.log, all lines in summary.txt,
# numbers in timings.tsv. After a FAIL the rest SKIP; stop always runs. Exit 0 only when every step passed.
# Needs: Mendix CLI (ham/INSTALL-CLI.md), MxBuild 11.18.0, JDK 25, Python 3, Node with Playwright (or PLAYWRIGHT_PATH).
# The demo password is made per run, lives in the environment and the scratch model only, and is masked in the logs.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; ROOT="$(cd "$HERE/../.." && pwd)"
MEASURE=0; [ "${1:-}" = --measure ] && { MEASURE=1; shift; }
LOG="${1:-$(mktemp -d "${TMPDIR:-/tmp}/mxtk-canary-log.XXXXXX")}"; mkdir -p "$LOG"; LOG="$(cd "$LOG" && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/mxtk-canary.XXXXXX")"; P="$W/Canary"
PY=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' 2>/dev/null && { PY=$c; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "canary: no Python 3" >&2; exit 2; }
export MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1 MXTK_LEAKGUARD_DENYFILE="$LOG/leakguard-deny.scratch" DENO_NO_UPDATE_CHECK=1
export MENDIX_CLI_VERSION="${MENDIX_CLI_VERSION:-0.9.0-beta}"
DEMO_PW="$("$PY" -c 'import secrets; print("Demo-" + secrets.token_hex(8) + "-7q")')"; export DEMO_PW
: > "$LOG/summary.txt"; printf 'what\trun\tseconds\n' > "$LOG/timings.tsv"
failed=0; skip=0
now() { "$PY" -c 'import time; print("%.1f" % time.time())'; }
since() { "$PY" -c 'import sys; print("%.1f" % (float(sys.argv[2]) - float(sys.argv[1])))' "$1" "$(now)"; }
timed() { local w="$1" r="$2" t rc; shift 2; t=$(now); "$@"; rc=$?; printf '%s\t%s\t%s\n' "$w" "$r" "$(since "$t")" >> "$LOG/timings.tsv"; return $rc; }
step() {
  local n=$1 name=$2 t rc; shift 2
  if [ "$skip" = 1 ]; then echo "CANARY $n $name SKIP (an earlier step failed)" | tee -a "$LOG/summary.txt"; return 0; fi
  t=$(now); "$@" 2>&1 | sed "s|$DEMO_PW|***|g" > "$LOG/$n-$name.log"; rc=${PIPESTATUS[0]}
  if [ "$rc" -eq 0 ]; then echo "CANARY $n $name PASS ($(since "$t")s)" | tee -a "$LOG/summary.txt"
  else echo "CANARY $n $name FAIL (exit $rc, $(since "$t")s) — log: $LOG/$n-$name.log" | tee -a "$LOG/summary.txt"
    grep -v '^Picked up' "$LOG/$n-$name.log" | tail -25 | sed 's/^/    /'; failed=$((failed+1)); skip=1; fi
}
mcp() { "$PY" "$P/bin/mcp-call.py" "$@" --app Canary; }
apply() { local o; o="$(mcp apply "$1")" || { printf '%s\n' "$o"; return 1; }; printf '%s\n' "$o" | sed 's/(sign-in.*//' | head -c 1500; echo; ! grep -q '(errors ' <<<"$o"; }
# mcp-call.py's child has no cwd to infer from; every project command runs in the project.
in_p() { ( cd "$P" && "$@" ); }

s_cli() {
  . "$ROOT/project-bin/mendix-bin.sh"; resolve_mendix_bin_report || return 1
  v=$(mendix_version); [ "$v" = "$MENDIX_CLI_VERSION" ] || { echo "expected Mendix CLI $MENDIX_CLI_VERSION, found ${v:-none}"; return 1; }
  c=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://localhost:8080/ 2>/dev/null); [ "$c" = 000 ] || { echo "something answers on port 8080 (HTTP $c): the canary needs it, and stops nothing it did not start"; return 1; }
}
s_init() {
  bash "$ROOT/bin/init-project.sh" "$P" --blank Canary || return 1
  echo "Waived stage 4: canary, its rows are fixed and have no plan" >> "$P/PROJECT.md"   # row.sh refuses a first script without a plan
  cp -R "$HERE/project/." "$P/" && mkdir -p "$P/architecture/modules/Desk"
  in_p node -e 'const p = require(process.env.PLAYWRIGHT_PATH || "playwright"); console.log("playwright: " + p.chromium.executablePath())' \
    || { echo "node resolves no Playwright from the project: set PLAYWRIGHT_PATH"; return 1; }
}
s_rows() {
  in_p sh bin/mendix-serve.sh start || return 1
  for r in 01 02 03; do
    body="$(in_p sh bin/row.sh body "$r")" || return 1
    timed "row apply" "$r" apply "${body//@@DEMO_PW@@/$DEMO_PW}" || { echo "row $r: apply failed"; return 1; }
    apply '(save!)' || return 1
    timed "row gate (warm-app.sh check)" "$r" in_p bash bin/warm-app.sh check "$r" || return 1
  done
}
s_start() { timed "cold start" 1 in_p bash bin/warm-app.sh up && apply '(save-app-data! "seed")'; }
mask() { local f; for f in "$LOG"/*.out; do [ -f "$f" ] && sed "s|$DEMO_PW|***|g" "$f" > "$f.m" && mv "$f.m" "$f"; done; }
s_close() {
  timed "module close, 5 lanes" 1 in_p node bin/journeys-run.js --module Desk --lanes 5 | tee "$LOG/close.out"; rc=${PIPESTATUS[0]}
  [ "$rc" = 0 ] && grep -q '^module-close Desk: 12 of 12 planned proofs ran (journey 10 of 10, testflow 1 of 1, restart 1 of 1); 12 PASS, 0 FAIL' "$LOG/close.out"
}
s_gate() { o="$(bash "$ROOT/bin/lib/obligation-check.sh" "$P" 2>&1)"; grep '^Obligation journeys' <<<"$o"; grep -q '^Obligation journeys .*PASS — 1 of 1 discharged' <<<"$o"; }
viewer() { apply "(revoke! 'Desk.Parcel 'Desk.Viewer) (grant! 'Desk.Parcel 'Desk.Viewer 'read-only $1) (save!)"; }
fee() { apply "(change-step! 'Desk.SUB_Parcel_Fee 2 '(end \"$1\")) (save!)"; }
s_control() {
  viewer "'(xpath \"[System.owner = '[%CurrentUser%]']\")" || return 1
  timed "row gate, wrong XPath" control in_p bash bin/warm-app.sh check control > "$LOG/xpath.out"; rc=$?; cat "$LOG/xpath.out"
  [ $rc = 1 ] && grep -q CE0161 "$LOG/xpath.out" || { echo "the row gate did not go red on a wrong XPath (exit $rc)"; return 1; }
  viewer "" && in_p bash bin/warm-app.sh check control || return 1
  fee 13.50 || return 1
  timed "testflow warm, reload included" control in_p bash bin/warm-app.sh test Desk; rc=$?
  [ $rc = 1 ] || { echo "the testflow gate did not go red on a broken rule (exit $rc)"; return 1; }
  in_p node bin/journeys-run.js --no-restore --lanes 1 T-02 | tee "$LOG/control.out"
  grep -q '"row":"T-02".*"result":"FAIL".*12.50\|"row":"T-02".*"result":"FAIL".*13.5' "$LOG/control.out" || { echo "journey T-02 did not go red on a broken rule"; return 1; }
}
s_repair() { fee 12.50 && in_p bash bin/warm-app.sh test Desk && in_p node bin/journeys-run.js --no-restore --lanes 1 T-02; }
s_measure() {
  local i n
  for i in 1 2 3; do
    apply "(change-step! 'Desk.ACT_Parcel_Save 6 '(show-message error \"Enter a code. ($i)\")) (save!)" || return 1; timed "reload, flow change" $i in_p bash bin/warm-app.sh up || return 1
    apply "(transform! 'Desk.Parcel_Overview (lambda (p) (with p 'url \"parcels-$i\"))) (save!)" || return 1; timed "reload, page change" $i in_p bash bin/warm-app.sh up || return 1
    apply "(add-attributes! 'Desk.Parcel '((Note$i String))) (save!)" || return 1; timed "restart, domain change" $i in_p bash bin/warm-app.sh up || return 1
    printf '.canary-%s { color: red; }\n' "$i" >> "$P/app/theme/web/main.scss"; timed "reload, SCSS change" $i in_p bash bin/warm-app.sh up || return 1
    timed "testflow warm, app fresh" $i in_p bash bin/warm-app.sh test Desk || return 1
  done
  for i in 1 2 3; do for n in 1 2 5; do timed "10 journeys, $n lane(s)" $i in_p node bin/journeys-run.js --no-restore --lanes $n || return 1; done; done
  in_p bash bin/warm-app.sh down || return 1
  for i in 1 2 3; do timed "check gate, no server (mendix-gate.sh check)" $i in_p sh bin/mendix-gate.sh check 03 || return 1; done
  for i in 1 2 3; do timed "testflow cold (mendix-gate.sh test)" $i in_p sh bin/mendix-gate.sh test Desk || return 1; done
  timed "MxBuild (mendix-gate.sh build)" 1 in_p sh bin/mendix-gate.sh build 03
}
s_stop() {
  local rc=0 pid=""; [ -d "$P/bin" ] || { rm -rf "$W"; return 0; }
  pid="$(cat "$P/.mendix-serve/server.pid" 2>/dev/null)"
  in_p bash bin/warm-app.sh down
  # The server gets a TERM and takes a moment to go: 15 s, then it counts as left running.
  if [ -n "$pid" ]; then for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do kill -0 "$pid" 2>/dev/null || break; sleep 1; done; fi
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then echo "LEFT RUNNING: MCP server pid $pid"; rc=1; fi
  c=$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://localhost:8080/ 2>/dev/null); [ "$c" = 000 ] || { echo "LEFT RUNNING: the app still answers on port 8080"; rc=1; }
  if [ "${MXTK_CANARY_KEEP:-0}" = 1 ]; then echo "kept: $P"; else rm -rf "$W"; fi
  return $rc
}

# Interrupted: stop what this run started, whatever step it was in.
trap 'trap - INT TERM; echo "CANARY interrupted: stopping the app and the server"; [ -d "$P/.mendix-serve" ] && s_stop || rm -rf "$W"; mask; exit 130' INT TERM
T0=$(now)
echo "CANARY on $(uname -s) $(uname -m), $(getconf _NPROCESSORS_ONLN 2>/dev/null || echo '?') CPUs, toolkit $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo '?'), logs in $LOG" | tee -a "$LOG/summary.txt"
step 1 cli s_cli
step 2 init s_init
step 3 rows s_rows
step 4 start s_start
step 5 close s_close
step 6 gate s_gate
step 7 control s_control
step 8 repair s_repair
[ $MEASURE = 1 ] && step 9 measure s_measure
started=$([ -d "$P/.mendix-serve" ] && echo 1 || echo 0); skip=0
[ "$started" = 1 ] || s_stop() { rm -rf "$W"; }   # nothing of ours was started: stop and claim nothing
step 10 stop s_stop; mask
echo "CANARY result: $failed step(s) failed, $(since "$T0")s in all" | tee -a "$LOG/summary.txt"
[ "$failed" -eq 0 ]
