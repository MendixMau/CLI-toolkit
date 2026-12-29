#!/usr/bin/env bash
# Usage: bash tests/wave2/test-poc-handover.sh [toolkit-root]
#
# Small-app mode (`Build type: poc`) says at the end what the hand-over still owes: the independent judge and the
# must-haves mark (skills/poc-build.md step 9, project-bin/judge-state.py). Two small-app builds were called done
# without a judge (2026-12-28) while gate-check read MANUAL and WAIVED only.
#   H1 young project: silent   H2 model work: PENDING, in all places it is shown, exit 0   H3 full build: silent
#   H4 captured judge reports: clean, P1, security P2, fixed line, CONFIRMED row   H5 the app changed after the judge
#   H6 waivers: with and without a reason, never over a finding   H7 a report that proves nothing   H8 mendix-gate and commit-guard say it
#   H9 older checkout, no git   H12 a replaced unit, a merge that changes the app   H10 pages that cannot be counted, through gate-check   H11 no Python
# judge.json is captured (fixtures/judge-tools/CAPTURE.md); only its `commit` is set to the temp repository's own commit.
# Every case runs with the .mpr at the root and under app/.
set -uo pipefail
TK="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"; TK="$(cd "$TK" && pwd)"
FX="$TK/tests/wave2/fixtures"
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/poc-handover.XXXXXX")" && pwd -P)" || exit 2
trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1${2:+: $2}"; }
want() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1" "wanted '$3', got '$(printf '%s' "$2" | cut -c1-400)'" ;; esac; }
none() { [ -z "$2" ] && ok "$1" || bad "$1" "$2"; }
. "$TK/bin/lib/portable.sh"; PY="$(resolve_py)" || { echo "SKIP: no Python 3"; exit 0; }
printf 'zz-no-client-name-zz\n' > "$WORK/deny"
MXTK_NO_GUIDE=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny" bash "$TK/bin/init-project.sh" "$WORK/seed" >/dev/null 2>&1 </dev/null
[ -f "$WORK/seed/PROJECT.md" ] || { echo "init-project.sh produced no scaffold"; exit 2; }
[ -f "$WORK/seed/bin/judge-state.py" ] && ok "H0 init-project installs bin/judge-state.py" || bad "H0 init-project installs bin/judge-state.py"

g() { git -C "$P" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
save() { g add . && g commit -qm "$1" && SHA="$(g rev-parse HEAD)" && S7="$(printf '%s' "$SHA" | cut -c1-7)"; }
setline() { awk -v k="$1" -v v="$2" 'index($0, k ": ") == 1 { print k ": " v; d = 1; next } { print } END { if (!d) print k ": " v }' \
  "$P/PROJECT.md" > "$P/x.tmp" && mv "$P/x.tmp" "$P/PROJECT.md"; }
N=0
mkp() { # mkp <dir of the .mpr> <build type>
  N=$((N+1)); P="$WORK/p$N"; cp -R "$WORK/seed" "$P"; rm -rf "$P/.git"; mkdir -p "$P/$1"; M="$P/$1/App.mpr"; echo v1 > "$M"
  setline "Build type" "$2"; git init -q "$P"; save start; }
work() { mkdir -p "$P/scripts"; echo '(import (mendix))' > "$P/scripts/01-domain.scm"; echo v2 > "$M"; save build; }
judge() { mkdir -p "$P/docs/judge"; "$PY" -I -c '
import json, sys
j = json.load(open(sys.argv[1], encoding="utf-8")); j["commit"] = sys.argv[3]
json.dump(j, open(sys.argv[2], "w", encoding="utf-8"))' "$(native_path "$FX/judge-tools/$1.judge.json")" "$(native_path "$P/docs/judge/judge.json")" "$SHA"; J7="$S7"; }
note() { printf '%s\n' "$1" >> "$P/PROJECT.md"; }
# What the hand-over says, the must-haves taken as done: fast, and the same code gate-check runs.
ho() { "$PY" -I "$(native_path "$TK/project-bin/judge-state.py")" handover "$(native_path "$P")" --must-haves ok | tr -d '\r'; }
gc() { out="$(bash "$TK/bin/gate-check.sh" "$@" 2>&1)"; rc=$?; line="$(printf '%s\n' "$out" | grep '^Hand-over')"; }

for lay in . app; do
  echo "== .mpr in $lay"
  mkp "$lay" poc
  gc "$P"; none "H1 no model work yet: gate-check is silent" "$line"; rc0=$rc
  work; gc "$P"
  want "H2 model work, no judge: PENDING" "$line" "PENDING — not finished"; want "H2 the judge is named" "$line" "judge: no judge report"
  [ "$rc" = "$rc0" ] && ok "H2 exit code unchanged ($rc)" || bad "H2 exit code" "$rc0 -> $rc"
  want "H2 the Current stage line says it" "$(grep 'hand-over owed' "$P/PROJECT.md")" "hand-over owed: judge"
  want "H2 the board has the row" "$(grep 'Hand-over (small-app mode)' "$P/index.html")" 'status PENDING'
  case "$(grep 'Hand-over (small-app mode)' "$P/index.html")" in *"$WORK"*) bad "H2 no machine path on the board" ;; *) ok "H2 no machine path on the board" ;; esac
  want "H2 status.sh WATCH names it" "$(bash "$TK/bin/status.sh" "$P" --brief 2>&1 | grep WATCH)" "hand-over not finished"
  save board
  out="$("$PY" -I "$(native_path "$P/bin/judge-state.py")" handover "$(native_path "$P")" --must-haves open)"
  want "H2 an open must-haves mark is named too" "$out" "PENDING|judge, must-haves|"

  judge pvn-complex; want "H4 a clean captured report: PASS" "$(ho)" "PASS||"
  gc "$P"; case "$line" in *"judge: "*) bad "H4 gate-check no longer names the judge" "$line" ;; *) ok "H4 gate-check no longer names the judge" ;; esac
  save judged; want "H4 committing the report owes nothing" "$(ho)" "PASS||"
  echo v3 > "$M"; want "H5 an uncommitted app change after it" "$(ho)" "take them out (bin/demo-login-tiles.sh --remove"
  save "users removed"; want "H5 a committed app change after it" "$(ho)" "the app changed after the judged commit $J7 (1 commit(s): $S7"
  note "judge hand-over ($J7): 0000000 demo users removed"; want "H5 a line naming no real commit does not cover it" "$(ho)" "the app changed after"
  note "judge hand-over ($J7): $S7 demo users removed"; want "H5 the hand-over line covers it" "$(ho)" "PASS||"

  judge pvn-migration; want "H4 a security P2 is open" "$(ho)" "J-01 P2 security"
  note "judge J-01 ($J7): fixed in $S7"; want "H4 fixed without a proof stays open" "$(ho)" "J-01 P2 security"
  judged=$J7; echo v4 > "$M"; save "fix J-01"
  note "judge J-01 ($judged): fixed in $S7, proof journey step 12"; want "H4 fixed with its proof: closed, its commit covered" "$(ho)" "PASS||"
  judge prlean2-judge4; want "H4 a P1 is open" "$(ho)" "J-01 P1"
  note "| 2026-12-28 | J-01 ($J7) accepted for the demo | CONFIRMED |"; want "H4 a person's CONFIRMED row closes it" "$(ho)" "PASS||"

  SHA="ffffffffffffffffffffffffffffffffffffffff"; judge pvn-complex; want "H7 a commit that is not here" "$(ho)" "is not in this repository"
  echo '{ not json' > "$P/docs/judge/judge.json"; want "H7 an unreadable report" "$(ho)" "cannot be read as a judge report"
  rm -r "$P/docs/judge"; note "Waived artifact judge-report:"; want "H6 a waiver without a reason does not count" "$(ho)" "PENDING|judge|"
  sed '$d' "$P/PROJECT.md" > "$P/x.tmp" && mv "$P/x.tmp" "$P/PROJECT.md"
  bash "$TK/bin/gate-check.sh" "$P" --waive artifact/judge-report --reason "throwaway spike" >/dev/null 2>&1
  want "H6 gate-check --waive with a reason" "$(ho)" "WAIVED||judge waived: throwaway spike"

  echo v5 > "$M"; save "another round"; judge prlean2-judge4   # a new commit: the CONFIRMED row above names the old one
  want "H6 the waiver does not hide an open P1" "$(ho)" "PENDING|judge|(1) judge: 1 serious finding(s) open"
  gc "$P"; case "$out" in *"--waive artifact/judge-report"*) bad "H6 no judge waiver is offered over a finding" ;; *) ok "H6 no judge waiver is offered over a finding" ;; esac

  # H9 git states: an older checkout, a diverged branch, no git at all.
  mkp "$lay" poc; work; old="$SHA"; echo v3 > "$M"; save later; judge pvn-complex
  want "H9 the judged commit itself" "$(ho)" "PASS||"
  cp -R "$P/docs/judge" "$WORK/jr"; g checkout -q "$old"; mkdir -p "$P/docs"; cp -R "$WORK/jr" "$P/docs/judge.new"; rm -rf "$P/docs/judge" "$WORK/jr"; mv "$P/docs/judge.new" "$P/docs/judge"
  want "H9 a checkout older than the judged commit" "$(ho)" "the app here is not the judged one"
  mv "$P/.git" "$WORK/git$N"; out="$(ho)"; mv "$WORK/git$N" "$P/.git"
  want "H9 no git: says so" "$out" "git cannot read this project"

  # H12 git lists the same change the same way each time: a deleted unit and a similar new one is no rename, and a merge
  # commit's own files are the merge's. Either one mismatched is a false "older checkout" that no register line clears.
  mkp "$lay" poc; U="$P/$lay/mprcontents"; mkdir -p "$U"; i=0; while [ $i -lt 40 ]; do echo "unit line $i"; i=$((i+1)); done > "$U/u1.mxunit"
  work; judge pvn-complex; save judged
  sed 's/line 7$/line seven/' "$U/u1.mxunit" > "$U/u2.mxunit"; rm "$U/u1.mxunit"; save "unit replaced"; a7="$S7"
  g show --name-status --format= -M HEAD | grep -q '^R' && ok "H12 setup: git calls it a rename" || bad "H12 setup: git calls it a rename"
  sed 's/unit line/rewritten/' "$U/u2.mxunit" > "$U/x" && mv "$U/x" "$U/u2.mxunit"; save "unit changed"   # so over both commits it is no rename
  want "H12 replaced and changed units: a normal line is asked for" "$(ho)" "(2 commit(s): "
  note "judge hand-over ($J7): $a7 unit replaced"; note "judge hand-over ($J7): $S7 unit changed"; want "H12 both lines cover it" "$(ho)" "PASS||"

  mkp "$lay" poc; U="$P/$lay/mprcontents"; mkdir -p "$U"; echo base > "$U/u1.mxunit"; work; judge pvn-complex; save judged
  main="$(g rev-parse --abbrev-ref HEAD)"; g checkout -q -b side; echo s > "$P/docs/side.md"; save side
  g checkout -q "$main"; echo m > "$P/docs/main.md"; save main
  g merge -q --no-ff --no-commit side >/dev/null 2>&1; echo new > "$U/u9.mxunit"; echo fixed > "$U/u1.mxunit"; save merge
  want "H12 setup: it is a merge commit" "$(g rev-list --parents -1 HEAD | wc -w | tr -d ' ')" "3"
  want "H12 a merge that changes the app itself: a normal line is asked for" "$(ho)" "(1 commit(s): $S7"
  note "judge hand-over ($J7): $S7 merge repaired"; want "H12 the line covers the merge" "$(ho)" "PASS||"

  # H12 the same merge with the project in a folder of a larger repository: git names a merge's files from the top, whatever --relative says.
  mkp "$lay" poc; rm -rf "$P/.git"; T="$P-mono"; mkdir -p "$T/other" && mv "$P" "$T/app 1"; P="$T"; g init -q; P="$T/app 1"
  gt() { git -C "$T" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
  saveT() { gt add . && gt commit -qm "$1" && SHA="$(gt rev-parse HEAD)" && S7="$(printf '%s' "$SHA" | cut -c1-7)"; }
  M="$P/$lay/App.mpr"; U="$P/$lay/mprcontents"; mkdir -p "$U" "$P/scripts"; echo base > "$U/u1.mxunit"; echo '(import (mendix))' > "$P/scripts/01-domain.scm"; saveT build
  judge pvn-complex; saveT judged; main="$(gt rev-parse --abbrev-ref HEAD)"; gt checkout -q -b side; echo s > "$P/docs/side.md"; saveT side
  gt checkout -q "$main"; echo m > "$T/other/main.mpr"; saveT main; want "H12 subfolder: another project's model is not this app" "$(ho)" "PASS||"
  gt merge -q --no-ff --no-commit side >/dev/null 2>&1; echo fixed > "$U/u1.mxunit"; saveT merge
  want "H12 subfolder: a merge that changes the app: a normal line is asked for" "$(ho)" "(1 commit(s): $S7"
  note "judge hand-over ($J7): $S7 merge repaired"; want "H12 subfolder: the line covers the merge" "$(ho)" "PASS||"

  # H10 the must-haves through gate-check itself: pages made by a helper cannot be counted, which is not "nothing owed".
  mkp "$lay" poc; work
  printf '%s\n' '(define (add-page m n) (create-page! m n))' '(add-page (find-module "App") "Home")' > "$P/scripts/02-pages.scm"; save pages
  mkdir -p "$P/docs/progress"; printf '2026-12-28 10:00\tR1\tcheck\tPASS\t3\n2026-12-28 11:00\tR2\tcheck\tPASS\t3\n' > "$P/docs/progress/GATE-LOG.tsv"
  judge pvn-complex; gc "$P"
  want "H10 setup: the obligation is a FAULT" "$(printf '%s\n' "$out" | grep '^Obligation must-haves')" "FAULT"
  want "H10 pages that cannot be counted: PENDING" "$line" "PENDING — not finished"; want "H10 and named as not measured" "$line" "must-haves: not measured"
  bash "$TK/bin/gate-check.sh" "$P" --waive must-haves --reason "no pages in the demo" >/dev/null 2>&1
  gc "$P"; want "H10 waived by a person: PASS" "$line" "PASS — "

  # H11 no Python: silent without model work, PENDING with it. Every python on the PATH answers 1.
  mkdir -p "$WORK/nopy"; for x in python3 python py; do printf '#!/bin/sh\nexit 1\n' > "$WORK/nopy/$x"; chmod +x "$WORK/nopy/$x"; done  # portability-ok: writes failing stand-ins, runs no Python
  out="$(PATH="$WORK/nopy:$PATH" bash "$TK/bin/gate-check.sh" "$P" 2>&1 | grep '^Hand-over')"; want "H11 no Python, model work: PENDING" "$out" "judge report not read"
  mkp "$lay" poc; out="$(PATH="$WORK/nopy:$PATH" bash "$TK/bin/gate-check.sh" "$P" 2>&1 | grep '^Hand-over')"; none "H11 no Python, no model work: silent" "$out"

  mkp "$lay" full; work; gc "$P"; none "H3 a full build: gate-check is silent" "$line"; none "H3 and so is the script" "$(ho)"

  # H8: the project's own tools. The CLI stand-in replays a captured `mendix check` (fixtures/merge-marker).
  mkp "$lay" poc; work
  printf '#!/bin/sh\ncat "%s"\n' "$FX/merge-marker/check-after-conflict-gnu.txt" > "$WORK/mendix-linux"; chmod +x "$WORK/mendix-linux"
  mg() { out="$(cd "$P" && MENDIX_BIN="$WORK/mendix-linux" sh bin/mendix-gate.sh "$@" 2>&1)"; rc=$?; }
  mg check r1; case "$out" in *"HAND-OVER"*) bad "H8 a check during the build stays quiet" ;; *"GATE check PASS"*) ok "H8 a check during the build stays quiet" ;; *) bad "H8 check" "$out" ;; esac
  mkdir -p "$P/docs"; echo '| R1 | built |' > "$P/docs/trace.md"
  mg check final; want "H8 the final check says the judge is missing" "$out" "HAND-OVER NOT DONE (small-app mode)"
  [ "$rc" = 0 ] && ok "H8 and still exits 0" || bad "H8 exit" "$rc"
  g add docs/trace.md
  out="$(cd "$P" && bash bin/commit-guard.sh pre-commit 2>&1)"; rc=$?
  want "H8 committing docs/trace.md says it" "$out" "HAND-OVER NOT DONE"; [ "$rc" = 0 ] && ok "H8 and the commit is not refused" || bad "H8 commit refused" "$rc $out"
  SHA="$(g rev-parse HEAD)"; judge pvn-complex; mkdir -p "$P/docs/progress/must-haves"; echo x > "$P/docs/progress/must-haves/App.md"
  mg check final; case "$out" in *"HAND-OVER"*) bad "H8 judged: quiet" "$out" ;; *) ok "H8 judged: quiet" ;; esac
done
echo "SCORE: $PASS passed, $FAIL failed"; [ "$FAIL" = 0 ]
