#!/usr/bin/env bash
# Usage: bash tests/wave2/test-test-noise.sh [toolkit-root]
#
# What keeps a test run about the app: the smoke set, the checks before a run (ids, order, lock, seed counts) and the cascade
# rule of project-bin/journeys-run.js and journeys-lib.js, and project-bin/copy-check.js behind the pre-commit hook.
# The journeys are the captured ones of fixtures/parallel-journeys on its browser stub; the model unit is captured
# (fixtures/copy-check/CAPTURE.md). No app, no browser. Needs node and git; ~15 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -d "$TK/project-bin" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
TK="$(cd "$TK" && pwd)"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures"; PJ="$FX/parallel-journeys"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; echo "SCORE: 0/0 nothing to test"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/noise.XXXXXX")"
trap 'kill "${SPID:-}" 2>/dev/null; [ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | tail -8 | sed 's/^/         /'; }
export PLAYWRIGHT_PATH="$PJ/playwright-stub.js" MENDIX_MCP_URL="http://127.0.0.1:9/mcp" DEMO_PW=fixture-only LOGIN_RETRY_MS=1 SEAT_WAIT_MS=300
mkp() {  # mkp <name> <plan lines...>: a project with the captured journeys; each id named in $P/red fails its step
  P="$WORK/$1"; shift; mkdir -p "$P/tests" "$P/bin" "$P/docs/progress"
  cp "$TK/project-bin/journeys-lib.js" "$P/tests/lib.js"; cp "$TK/project-bin/"{journeys-run,test-guard}.js "$P/bin/"
  sed 's/return true; });/return !(require("fs").existsSync("red") \&\& require("fs").readFileSync("red", "utf8").split(" ").includes(id)); });/' "$PJ/journeys.js" > "$P/tests/journeys.js"
  grep -q 'includes(id)' "$P/tests/journeys.js" || bad "fixture: the captured journeys have another step line"
  printf '{ "admin": "demo_admin", "staff": "demo_staff", "partner": "demo_partner" }\n' > "$P/tests/users.json"
  { echo '| Id | Module | Kind | Run |'; echo '|---|---|---|---|'; for i in T-02 T-08 T-12 T-18; do echo "| $i | Shop | journey | |"; done; [ $# = 0 ] || printf '%s\n' "$@"; } > "$P/docs/progress/TEST-PLAN.md"
}
J() { out="$(cd "$P" && STUB_LOG="$P/stub.log" node bin/journeys-run.js "$@" 2>&1)"; rc=$?; }
N() { J --no-restore "$@"; }
says() { grep -q -- "$1" <<<"$out"; }
ids() { node -e 'const s=new Set(require("fs").readFileSync(process.argv[1],"utf8").split("\n").filter(Boolean).map(JSON.parse).filter(r=>r.id).map(r=>r.id+":"+r.status));console.log([...s].sort().join(" "))' "$P/tests/results.jsonl" 2>/dev/null; }
tag() { printf '%s\n' "$1" >> "$P/tests/journeys.js"; }

echo "== S: the smoke set =="
mkp smoke '' 'Smoke set: T-02, `T-12`'; N --smoke T-18
[ "$rc" = 0 ] && [ "$(ids)" = "T-02:PASS T-12:PASS T-18:PASS" ] && ok "S1 --smoke T-18 runs the plan's smoke set and T-18, nothing else" || bad "S1 exit $rc $(ids)" "$out"
N --module Shop --smoke; a=$rc; mkp nosmoke; N --smoke T-18
[ "$a$rc" = 22 ] && says 'needs a line .Smoke set:' && [ ! -e "$P/stub.log" ] && ok "S2 no smoke line in the plan, or --smoke with --module: exit 2, says what to write" || bad "S2 $a/$rc" "$out"
J --plan; a="$out"; J --plan T-18; [ "$rc" = 0 ] && grep -q 'NOTE: this is every journey' <<<"$a" && ! says 'NOTE: this is every' && ok "S3 a bare run of the whole file is told about --smoke; a run by id is not" || bad "S3" "$a"

echo "== P: the plan, before anything starts =="
mkp dup '| T-02 | Other | journey | |'; N T-02; a=$rc; o="$out"; N --module Shop; b=$rc
[ "$a" = 2 ] && grep -q 'REFUSED: T-02: more than one row' <<<"$o" && [ "$b" = 0 ] && ok "P1 a duplicate id is refused when the run needs it; a module with only one of the two rows runs" || bad "P1 $a/$b" "$o"
N --module all; a=$rc; N T-18; [ "$a" = 2 ] && [ "$rc" = 0 ] && ok "P2 --module all is refused; a run of another id is not held up" || bad "P2 $a/$rc" "$out"
N --why "renumbering tonight" T-02
[ "$rc" = 0 ] && says 'overruled (--why renumbering tonight)' && grep -q '"why":"renumbering tonight"' "$P/tests/results-steps.jsonl" && ok "P3 --why overrules a refusal and is written down" || bad "P3 $rc" "$out"

echo "== L: one run at a time =="
mkp lock; tag 'if (process.env.SLOW) { const f = T["T-18"]; T["T-18"] = async () => { await f(); await new Promise(r => setTimeout(r, 6000)); }; }'
( cd "$P" && SLOW=1 STUB_LOG="$P/s1.log" exec node bin/journeys-run.js --no-restore T-18 > "$P/first.txt" 2>&1 ) & SPID=$!
for _ in $(seq 1 100); do grep -q '"row":"T-18"' "$P/first.txt" 2>/dev/null && break; sleep 0.1; done
N T-12; a=$rc; o="$out"; out="$(cd "$P" && BASE=http://localhost:8099 STUB_LOG="$P/s2.log" node bin/journeys-run.js --no-restore T-12 2>&1)"; b=$?
[ "$a" = 2 ] && grep -q 'REFUSED: another journeys run of this project' <<<"$o" && [ "$b" = 0 ] && ok "L1 a second run on the same app is refused without 'Test guard: on'; a second runtime of the same project is not" || bad "L1 $a/$b" "$o"
out="$(cd "$P" && MXTK_TEST_GUARD_PARENT=1 STUB_LOG="$P/s3.log" node bin/journeys-run.js --no-restore T-12 2>&1)"; [ $? = 0 ] && ok "L2 a run that a planned Run command starts is part of its parent" || bad "L2" "$out"
kill -9 "$SPID" 2>/dev/null; wait "$SPID" 2>/dev/null; SPID=""; N T-12; a=$rc; N T-12
[ "$a$rc" = 00 ] && ok "L3 a killed run does not hold the lock, a finished one frees it" || bad "L3 $a/$rc" "$out"
rm "$P/bin/test-guard.js"; N T-12; [ "$rc" = 0 ] && says 'no run lock' && ok "L4 without bin/test-guard.js the run goes on and says there is no lock" || bad "L4 $rc" "$out"

echo "== D: the seed data =="
mkp seed '' 'Seed counts: open orders 10, users 3+'; tag 'module.exports.SEED = async () => ({ "open orders": Number(process.env.ORDERS), users: 7 });'
export ORDERS=10; J T-12; a=$rc; o="$out"; ORDERS=12; J T-12
[ "$a" = 0 ] && grep -q 'seed data as planned: 2 of 2' <<<"$o" && [ "$rc" = 2 ] && says 'REFUSED: the test data is not the planned seed: open orders: 12, the plan says 10' && [ "$(ids)" = T-12:PASS ] \
  && ok "D1 counts as planned: runs (3+ takes 7); 12 for 10: refused by name, no journey started" || bad "D1 $a/$rc $(ids)" "$out"
N T-12; a=$rc; o="$out"; J --why "after the import test" T-12
[ "$a$rc" = 00 ] && grep -q 'WARN seed data (--no-restore): open orders: 12' <<<"$o" && says 'overruled' && ok "D2 --no-restore warns, --why overrules" || bad "D2 $a/$rc" "$out"
mkp noseed '' 'Seed counts: orders 10, about twenty users'; J T-12
[ "$rc" = 0 ] && says 'exports no SEED function' && says 'no "<name> <number>": about twenty users' && ok "D3 declared and not measured, or not readable: a warning, never a silent pass" || bad "D3 $rc" "$out"

echo "== C: cascades =="
mkp chain; tag "TAGS['T-12'].after = 'T-18'; TAGS['T-09'].after = ['T-12']; TAGS['T-13'].after = 'T-09';"
N --lanes 3 T-12 T-02; [ "$rc" = 0 ] && says 'added T-18' && says 'lane [0-9]*: T-18, T-12 ' && ok "C1 after: the journey it comes after is added, and runs first in the same lane" || bad "C1 $rc" "$out"
rm -f "$P/tests/results.jsonl"; echo "T-18" > "$P/red"; sed -i.bak 's/^T-18$/T-18 x/' "$P/red"; N --lanes 3 T-13 T-02
[ "$rc" = 1 ] && [ "$(ids)" = "T-02:PASS T-09:SKIPPED T-12:SKIPPED T-13:SKIPPED T-18:FAIL" ] && says '^journeys-run: 1 PASS, 1 FAIL, 3 SKIPPED' && says 'T-13 not started: SKIPPED (cascade of T-18/ran-' \
  && ok "C2 T-18 red: T-12, T-09 and the tail journey T-13 behind it are SKIPPED, not FAIL; one red is one FAIL" || bad "C2 $rc $(ids)" "$out"
tag "TAGS['T-18'].after = 'T-09';"; N T-12; a=$rc; o="$out"; mkp unk; tag "TAGS['T-12'].after = 'T-99';"; N T-12
[ "$a$rc" = 22 ] && grep -q 'circle' <<<"$o" && says 'names T-99, which is no journey' && ok "C3 a circle or an unknown id in after: exit 2 by name" || bad "C3 $a/$rc" "$o$out"
mkp steps; tag "T['T-12'] = async () => { const L = require('./lib'); await L.step('T-12', 'x', 'save', null, async () => 'no message'); await L.step('T-12', 'x', 'reopen', null, async () => false); await L.step('T-12', 'x', 'other list', null, async () => true); throw new Error('row gone'); };"
N T-12; r="$(node -e 'console.log(require("fs").readFileSync(process.argv[1],"utf8").split("\n").filter(Boolean).map(JSON.parse).filter(x=>x.id).map(x=>[x.step,x.status,x.cascade||"-"].join("=")).join(" | "))' "$P/tests/results.jsonl")"
[ "$rc" = 1 ] && [ "$r" = "save=FAIL=- | reopen=SKIPPED=T-12/save | other list=PASS=- | crash=SKIPPED=T-12/save" ] && ok "C4 in one journey: the first red is the FAIL, a later red and the crash are its cascade, a later green stays PASS" || bad "C4 $rc $r" "$out"
mkp owed; tag "TAGS['T-12'].after = 'T-18';"; echo "T-18 x" > "$P/red"; mkdir -p "$P/architecture/modules/Shop"; N --module Shop
[ "$rc" = 1 ] && says '^module-close Shop: 3 of 4 planned proofs ran.*2 PASS, 1 FAIL' && says 'NOT RUN: T-12 (journey): SKIPPED (cascade of T-18/' && says 'then run only these ids: node bin/journeys-run.js T-18 T-12 ' \
  && grep -q 'Shop(3 of 4 planned proofs ran; NOT RUN: T-12/journey)' <<<"$(bash "$TK/bin/lib/obligation-check.sh" "$P" 2>/dev/null)" \
  && ok "C5 a module close counts a SKIPPED journey as not run, and so does the obligation; the re-run line names both" || bad "C5 $rc" "$out"

mkp needs; { echo '| Id | Module | Kind | Run | Needs |'; echo '|---|---|---|---|---|'; echo '| T-08 | Shop | journey | | - |'; echo '| T-02 | Shop | journey | | the demo users |'
  echo '| T-12 | Shop | journey | | `T-08` |'; echo '| T-18 | Other | journey | | T-12, T-08 |'; echo '| P-01 | Shop | restart | `touch ran-it` | T-18 |'; echo; echo 'Smoke set: T-02'; } > "$P/docs/progress/TEST-PLAN.md"
N --smoke T-12; a=$rc; o="$out"; i="$(ids)"; rm "$P/tests/results.jsonl"; N P-01
[ "$a$rc" = 00 ] && [ "$i" = "T-02:PASS T-08:PASS T-12:PASS" ] && grep -q 'added T-08' <<<"$o" && grep -q 'Needs column names what is no journey, left out: the (T-02)' <<<"$o" && [ "$(ids)" = "P-01:PASS T-08:PASS T-12:PASS T-18:PASS" ] \
  && ok "C6 the plan's Needs: --smoke T-12 brings T-08 and nothing else; a Run command brings its whole line of needs; prose is named and left out" || bad "C6 $a/$rc $i / $(ids)" "$o$out"
rm "$P/ran-it" "$P/tests/results.jsonl"; echo "T-08 x" > "$P/red"; N --module Shop
[ "$rc" = 1 ] && [ ! -e "$P/ran-it" ] && says 'NOT RUN: P-01 (restart): SKIPPED (cascade of T-08/' && says 'module-close Shop: 2 of 4' && ok "C7 a red need: the Run command behind it is not started; the other module's journey is no part of the count" || bad "C7 $rc" "$out"
sed 's/^const TAGS = {/const TAGS = {}; const OLD = {/' "$P/tests/journeys.js" > "$P/j" && mv "$P/j" "$P/tests/journeys.js"; N --plan T-12
says 'untagged (in the tail until tagged): T-08, T-12' && ok "C8 a need does not make an untagged journey a tagged one" || bad "C8" "$out"

echo "== W: words the model no longer has =="
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
for app in . app; do
  P="$WORK/copy $app"; U="$P/$app/mprcontents/ab/shell.mxunit"; mkdir -p "$P/bin" "$P/tests" "$(dirname "$U")"; cp "$TK/project-bin/copy-check.js" "$TK/project-bin/commit-guard.sh" "$P/bin/"
  gzip -dc "$FX/copy-check/shell-before.mxunit.gz" > "$U"; echo m > "$P/$app/App.mpr"
  printf "await click(p, 'Main menu');\n// 'Main menu' in a comment\nawait has(p, \"Main men\");\nawait menu(p, 'Storybook');\n" > "$P/tests/journeys.js"
  git -C "$P" init -q; git -C "$P" add .; git -C "$P" commit -qm base
  C() { out="$(cd "$P" && node bin/copy-check.js "$@" 2>&1)"; rc=$?; }
  gzip -dc "$FX/copy-check/shell-after.mxunit.gz" > "$U"; git -C "$P" add .; C
  [ "$rc" = 1 ] && says '^copy-check: 1 test string' && says 'tests/journeys.js:1  "Main menu"' && ok "W1 ($app) a caption the row removed, still asserted: named with file and line; a comment, half a word and a text still there are not" || bad "W1 ($app) $rc" "$out"
  out="$(cd "$P" && MODEL_UNVERIFIED_OK=1 bash bin/commit-guard.sh pre-commit 2>&1)"; rc=$?
  [ "$rc" = 0 ] && says '"Main menu"' && ok "W2 ($app) the pre-commit hook says it and does not refuse for it" || bad "W2 ($app) $rc" "$out"
  sed -i.bak "s/click(p, 'Main menu')/hook(p, 'mainMenu')/" "$P/tests/journeys.js"; C; a=$rc; git -C "$P" add tests/journeys.js; C
  [ "$a" = 1 ] && [ "$rc" = 0 ] && says 'none asserted in 1 test' && ok "W3 ($app) a test corrected in the same commit is quiet; one corrected on disk only is not" || bad "W3 ($app) $a/$rc" "$out"
done
git -C "$P" commit -qm row; cp "$P/app/mprcontents/ab/shell.mxunit" "$WORK/u"; C HEAD~1 HEAD; a=$rc; C nope; b=$rc
[ "$a$b" = 02 ] && ok "W4 two commits by name; an unknown one is exit 2, not a pass" || bad "W4 $a/$b" "$out"
rm -r "$P/app/mprcontents"; git -C "$P" add -A; git -C "$P" commit -qm v1; echo m2 > "$P/app/App.mpr"; git -C "$P" add .; C
[ "$rc" = 0 ] && says 'NOT CHECKED: app/App.mpr' && ok "W5 an .mpr without mprcontents: NOT CHECKED is said" || bad "W5 $rc" "$out"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" = 0 ]
