#!/usr/bin/env bash
# Usage: bash tests/wave2/test-demo-coverage.sh [toolkit-root]
#
# Demo data per role (skills/mendixcli-build-loop.md "Demo data per role"): project-bin/demo-coverage.js signs in as
# each demo role on a fresh demo start and counts the items of every list its menu opens; the `demo-coverage` row in
# bin/lib/obligations.tsv owes its report at Stage 6 and reads an `empty:` line as the mark saying no.
# Golden input is CAPTURED (fixtures/demo-coverage/CAPTURE.md): the raw counts and reports of two field runs (pr-lean2
# and x4-lean2 release packages on their own runtimes) and the page HTML of six of those pages, plus two pages of list views from an 11.18.0 app (mx1118-*). D1-D4 re-render the
# captured counts (no browser); D5 counts the captured HTML in Chromium when Playwright resolves (PLAYWRIGHT_PATH or
# `require('playwright')`), else says SKIP (it also runs look-dom-check.js's emptyList on the filled 11.18 page); D6 only the http402 licence text reads `blocked: … licence session limit`, "Sign in failed." reads reason unknown, a wrong password neither; O1-O5 run bin/lib/obligation-check.sh on a scratch project.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/demo-coverage.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/demo-coverage"
DC="$TK/project-bin/demo-coverage.js"; OBCHECK="$TK/bin/lib/obligation-check.sh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/demo-cov.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
command -v node >/dev/null || { echo "node not found"; exit 1; }
render() { node "$DC" --from "$1" --out "$WORK/out.txt" --skip "${2:-$WORK/none.tsv}" >/dev/null 2>&1; echo $?; }

echo "== D1/D2: the captured counts re-render to the captured reports, exit 1 =="
for app in pr-lean2 x4-lean2; do
  rc="$(render "$FX/$app.json")"
  [ "$rc" = 1 ] && ok "D-$app exit 1 (empty lists)" || bad "D-$app exit $rc, expected 1"
  diff -q "$WORK/out.txt" "$FX/$app.txt" >/dev/null && ok "D-$app report equals the field run's" \
    || bad "D-$app report differs: $(diff "$WORK/out.txt" "$FX/$app.txt" | head -4 | tr '\n' ' ')"
done
grep -qx 'empty: hannah Approvals (inboxGrid)' "$FX/pr-lean2.txt" && ok "D1 names the CFO's empty inbox (judge 4 P1)" \
  || bad "D1 no 'empty: hannah Approvals' line"
head -1 "$FX/pr-lean2.txt" | grep -qE '^demo-coverage: [0-9]+ of [0-9]+ menu pages checked .*VALID AT [0-9a-f]{7}' \
  && ok "first line states a denominator and VALID AT" || bad "first line: $(head -1 "$FX/pr-lean2.txt")"

echo "== D3: a skip line with a reason allows an empty list; one without a reason is ignored =="
printf 'hannah\tApprovals\tCFO has no request over 25,000 in this test\nerik\tApprovals\n' > "$WORK/skip.tsv"
render "$FX/pr-lean2.json" "$WORK/skip.tsv" >/dev/null
grep -q '^allowed-empty: hannah Approvals (inboxGrid) — CFO has no request' "$WORK/out.txt" && ok "reasoned skip -> allowed-empty" \
  || bad "no allowed-empty line"
grep -q '^empty: hannah Approvals' "$WORK/out.txt" && bad "skipped list still reported empty" || ok "skipped list not reported empty"
grep -q '^empty: erik Approvals' "$WORK/out.txt" && grep -q '^skip line ignored' "$WORK/out.txt" \
  && ok "skip without a reason ignored, said out loud" || bad "skip without a reason was honoured or not reported"

echo "== D4: the requester roles of the same capture have items everywhere -> PASS, exit 0 =="
node -e 'const j=require(process.argv[1]); j.roles=j.roles.filter(r=>["anna","bob","carla"].includes(r.role)); require("fs").writeFileSync(process.argv[2], JSON.stringify(j))' \
  "$FX/pr-lean2.json" "$WORK/req.json"
rc="$(render "$WORK/req.json")"
[ "$rc" = 0 ] && grep -q '^RESULT: PASS' "$WORK/out.txt" && ok "3 roles with items: PASS, exit 0" || bad "exit $rc: $(tail -1 "$WORK/out.txt")"
node -e 'const j=require(process.argv[1]); j.roles[0].pages[1].why="menu: no visible, uncovered menu item"; require("fs").writeFileSync(process.argv[2], JSON.stringify(j))' \
  "$WORK/req.json" "$WORK/nd.json"
rc="$(render "$WORK/nd.json")"
[ "$rc" = 1 ] && grep -q '^NOT DONE: anna My requests' "$WORK/out.txt" && ok "a page not opened: NOT DONE, exit 1" || bad "NOT DONE case exit $rc"

echo "== D6: a sign-in the licence refused is blocked: <role> licence session limit, not a wrong password =="
# The refusal texts are the runtime's own (11.16 deployment/web/js/login_i18n.js http402 and httpdefault, the latter the
# trial cap's 560 answer in the field); the role's other fields are the captured run's.
for case in "402|The current license does not allow more users to sign in.|blocked" "560|Sign in failed.|unknown" \
            "401|The username or password you entered is incorrect.|plain"; do
  code="${case%%|*}"; rest="${case#*|}"; msg="${rest%|*}"; want="${rest##*|}"
  MSG="$msg" node -e 'const j=require(process.argv[1]); const r=j.roles[1]; r.signedIn=false; r.pages=[];
    r.why="login failed for "+r.login+": "+process.env.MSG+" | Sign in User name Password"; require("fs").writeFileSync(process.argv[2], JSON.stringify(j))' \
    "$WORK/req.json" "$WORK/cap.json"
  rc="$(render "$WORK/cap.json")"
  if [ "$want" = blocked ]; then
    [ "$rc" = 1 ] && grep -q '^NOT DONE: blocked: bob.* licence session limit — ' "$WORK/out.txt" && ! grep -q '^RESULT: PASS' "$WORK/out.txt" \
      && ok "http $code: 'NOT DONE: blocked: bob licence session limit', exit 1" || bad "http $code: exit $rc, $(grep -m1 '^NOT DONE' "$WORK/out.txt")"
  elif [ "$want" = unknown ]; then
    [ "$rc" = 1 ] && grep -q '^NOT DONE: bob.* (sign-in) — sign-in failed (reason unknown' "$WORK/out.txt" && ! grep -q 'licence session limit' "$WORK/out.txt" \
      && ok "http $code (generic 'Sign in failed.'): sign-in failed (reason unknown), not a licence limit" || bad "http $code: exit $rc, $(grep -m1 '^NOT DONE' "$WORK/out.txt")"
  else
    [ "$rc" = 1 ] && grep -q '^NOT DONE: bob.* (sign-in) — ' "$WORK/out.txt" && ! grep -q 'blocked:\|reason unknown' "$WORK/out.txt" \
      && ok "http $code (wrong password): plain sign-in NOT DONE, not blocked" || bad "http $code: exit $rc, $(grep -m1 '^NOT DONE' "$WORK/out.txt")"
  fi
done
head -1 "$WORK/out.txt" | grep -q ' of 3 roles' && ok "the refused role still counts in the role denominator" || bad "head: $(head -1 "$WORK/out.txt")"

echo "== D7: coverage counts only on a proven fresh start =="
# The base address and lists are the captured run's; results.jsonl is the captured canary run (fixtures/module-close).
MCR="$(dirname "$FX")/module-close/close-full.results.jsonl"
node - "$DC" "$WORK" "$MCR" "$WORK/req.json" > "$WORK/d7.txt" 2>&1 <<'EOF'
const [dc, work, results, reqFile] = process.argv.slice(2), fs = require('fs'), path = require('path');
const { freshness, render } = require(dc), run = JSON.parse(fs.readFileSync(reqFile, 'utf8'));
const recs = fs.readFileSync(results, 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l)).filter(r => r.status);
const ts = recs.map(r => Date.parse(r.t)), iso = n => new Date(n).toISOString();
const before = iso(Math.min(...ts) - 1000), after = iso(Math.max(...ts) + 1000), now = Math.max(...ts) + 60000;
const rd = path.join(work, 'rd'); fs.mkdirSync(rd);
fs.writeFileSync(path.join(rd, '.judge-app'), `BASE=http://localhost:41001\nHTTP_PORT=41001\nSTARTED=${after}\n`);
const t = (name, f, code, re) => { const r = render({ ...run, fresh: f }); console.log((r.code === code && re.test(r.text) ? 'ok ' : 'bad ') + name + (r.code === code && re.test(r.text) ? '' : ': ' + r.code + ' ' + r.text.split('\n')[2])); };
t('no --started: NOT PROVEN, exit 1', freshness('', run.base, results, now), 1, /NOT proven fresh[\s\S]*fresh start: NOT PROVEN — no --started[\s\S]*RESULT: FAIL/);
t(`tests ran after the start: NOT PROVEN, names all ${recs.length}`, freshness(before, run.base, results, now), 1, new RegExp('NOT PROVEN — ' + recs.length + ' test step'));
t('started after the last test: yes, exit 0', freshness(after, run.base, results, now), 0, /fresh start: yes[\s\S]*RESULT: PASS/);
t('a judge-app.sh run-dir gives the time', freshness(rd, 'http://localhost:41001', results, now), 0, /fresh start: yes — started .*judge-app\.sh/);
t('a run-dir of another app: NOT PROVEN', freshness(rd, 'http://localhost:41999', results, now), 1, /is not the one started there/);
t('a word instead of a time: NOT PROVEN', freshness('yes', run.base, results, now), 1, /neither a judge-app\.sh run-dir nor an ISO time/);
fs.writeFileSync(path.join(work, 'notfresh.txt'), render({ ...run, fresh: freshness('', run.base, results, now) }).text);
EOF
[ "$(grep -c '^ok ' "$WORK/d7.txt")" = 6 ] || bad "D7 $(grep -v '^ok ' "$WORK/d7.txt" | head -3)"
while IFS= read -r l; do case "$l" in ok*) ok "D7 ${l#ok }" ;; esac; done < "$WORK/d7.txt"

echo "== D5: countLists on the captured page HTML =="
{ node - "$DC" "$FX/html" "$TK/project-bin/look-dom-check.js" <<'EOF'
const [dc, dir, look] = process.argv.slice(2);
let pw; try { pw = require(process.env.PLAYWRIGHT_PATH || 'playwright'); } catch (e) { console.log('SKIP'); process.exit(0); }
const { countLists } = require(dc); const fs = require('fs');
const want = { 'pr-lean2-hannah-Dashboard': 'recentGrid=0 waitingGrid=0', 'pr-lean2-hannah-Approvals': 'inboxGrid=0',
  'pr-lean2-anna-Dashboard': 'recentGrid=4', 'pr-lean2-alex-Dashboard': '', 'x4-lean2-ivy.desk-Deskqueue': 'handOutList=1 onLoanList=1',
  'x4-lean2-emma.employee-Myloans': 'loanRequestDataGrid=2',
  'mx1118-Filled': 'currentUserList=1 shortTextList=1 oneRowList=1 manyRowList=2 pagedList=1 nestedList=2',
  'mx1118-Empty': 'currentUserList=1 emptyList=0 nestedEmptyList=2' };   // grids: as the field runs recorded; list views: the <li> rows in the capture (CAPTURE.md)
(async () => {
  let b; try { b = await pw.chromium.launch(); } catch (e) { console.log('SKIP'); return; }
  const p = await b.newPage();
  for (const [f, w] of Object.entries(want)) {
    // The capture holds the page, not Atlas's stylesheet: its one rule these pages rely on at 1440 px is restored here.
    await p.setContent('<style>.hide-desktop{display:none}</style>' + fs.readFileSync(dir + '/' + f + '.html', 'utf8'));
    const got = (await p.evaluate(countLists)).map(l => l.name + '=' + l.items).join(' ');
    console.log((got === w ? 'ok ' : 'bad ') + f + ': ' + got + (got === w ? '' : ' (want ' + w + ')'));
  }
  // the LOOK's emptyList flag reads the same rows: a filled list whose rows hold one character is not empty
  const { CHECK } = require(look);
  await p.setContent(fs.readFileSync(dir + '/mx1118-Filled.html', 'utf8'));
  const r = await p.evaluate(CHECK, { width: 1440 }), flags = r.flags.emptyList || [];
  console.log((r.words && !flags.length ? 'ok ' : 'bad ') + `look-dom-check on mx1118-Filled: ${r.words} words read, emptyList: ` + (flags.join(' ') || 'none'));
  await b.close();
})();
EOF
} > "$WORK/d5.txt" 2>&1 || true
if grep -qx SKIP "$WORK/d5.txt"; then echo "  SKIP D5: no Playwright/Chromium here (field-run counted these pages live)"
else
  while IFS= read -r l; do case "$l" in ok*) ok "D5 ${l#ok }" ;; bad*) bad "D5 ${l#bad }" ;; *) [ -n "$l" ] && bad "D5 $l" ;; esac; done < "$WORK/d5.txt"
fi

echo "== I1: a new project gets bin/demo-coverage.js from init, not only at its first sync =="
( . "$TK/bin/lib/install-manifest.sh" 2>/dev/null; case " $MXTK_PROJECT_BIN " in *" demo-coverage.js "*) exit 0 ;; esac; exit 1 ) \
  && grep -q 'for f in $MXTK_PROJECT_BIN; do' "$TK/bin/init-project.sh" \
  && ok "I1 in MXTK_PROJECT_BIN, and init-project.sh copies that list" || bad "I1 init does not install demo-coverage.js"

echo "== O1-O5: the demo-coverage obligation =="
P="$WORK/p"; mkdir -p "$P/docs/progress"
printf '# PROJECT.md\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"
line() { bash "$OBCHECK" "$P" 2>&1 | grep -E '^Obligation demo-coverage ' | head -1; }
l="$(line)"; case "$l" in *"ON DEMAND — not required"*) ok "O0 no report, not asked for: ON DEMAND" ;; *) bad "O0 expected ON DEMAND: $l" ;; esac
cp "$FX/pr-lean2.txt" "$P/docs/progress/demo-coverage.txt"
l="$(line)"; case "$l" in *FAIL*"THE MARK SAYS NO"*) ok "O0b a run that found empty lists still reads FAIL" ;; *) bad "O0b expected FAIL: $l" ;; esac
rm "$P/docs/progress/demo-coverage.txt"
# From here the register requires the row: PENDING, PASS, FAULT and NOT YET DUE are read as before.
printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation demo-coverage: fixture\n' > "$P/PROJECT.md"
l="$(line)"; case "$l" in *PENDING*test-agent*) ok "O1 no report: PENDING, owner test-agent" ;; *) bad "O1 expected PENDING: $l" ;; esac
cp "$FX/pr-lean2.txt" "$P/docs/progress/demo-coverage.txt"
l="$(line)"; case "$l" in *FAIL*"THE MARK SAYS NO"*"empty list"*) ok "O2 captured pr-lean2 report: FAIL" ;; *) bad "O2 expected FAIL: $l" ;; esac
render "$WORK/req.json" >/dev/null; cp "$WORK/out.txt" "$P/docs/progress/demo-coverage.txt"
l="$(line)"; case "$l" in *PASS*) ok "O3 report with no empty list: PASS" ;; *) bad "O3 expected PASS: $l" ;; esac
printf 'no counts here\n' > "$P/docs/progress/demo-coverage.txt"
l="$(line)"; case "$l" in *FAULT*DENOMINATOR*) ok "O4 report without a denominator: FAULT" ;; *) bad "O4 expected FAULT: $l" ;; esac
cp "$FX/pr-lean2.txt" "$P/docs/progress/demo-coverage.txt"
printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation demo-coverage: fixture\n- Waived obligation demo-coverage: no demo for this release, data comes from the migration\n' > "$P/PROJECT.md"
l="$(line)"; case "$l" in *"(1 waived)"*) ok "O5 waived with a reason: not owed (1 waived)" ;; *) bad "O5 expected (1 waived): $l" ;; esac

render "$WORK/nd.json" >/dev/null; cp "$WORK/out.txt" "$P/docs/progress/demo-coverage.txt"; rm -f "$P/PROJECT.md"
printf '# PROJECT.md\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"
l="$(line)"; case "$l" in *FAIL*"RESULT: FAIL"*) ok "O6 a page NOT DONE, no empty list (RESULT: FAIL): FAIL, not a false PASS" ;; *) bad "O6 expected FAIL: $l" ;; esac
cp "$WORK/notfresh.txt" "$P/docs/progress/demo-coverage.txt"
l="$(line)"; case "$l" in *FAIL*"fresh start: NOT PROVEN"*) ok "O6b every list filled but the start not proven fresh: FAIL, and says why" ;; *) bad "O6b expected FAIL: $l" ;; esac
D=' (derived by gate-check on 2026-12-16; re-run it rather than editing this line).'
for st in 3 5; do
  printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation demo-coverage: fixture\n\n## Current stage\n\n**Stage %s — Build**, in progress%s\n' "$st" "$D" > "$P/PROJECT.md"
  rm -f "$P/docs/progress/demo-coverage.txt"
  l="$(line)"; case "$l" in *"NOT YET DUE"*) ok "O7 derived Stage $st: NOT YET DUE, not PENDING" ;; *) bad "O7 Stage $st expected NOT YET DUE: $l" ;; esac
done
printf '# PROJECT.md\n\nEntry mode: requirements-driven\nRequired obligation demo-coverage: fixture\n\n## Current stage\n\n**Stage 6 — Test**, in progress%s\n' "$D" > "$P/PROJECT.md"
l="$(line)"; case "$l" in *PENDING*) ok "O8 derived Stage 6, no report: PENDING (owed)" ;; *) bad "O8 expected PENDING: $l" ;; esac

echo "demo-coverage: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
