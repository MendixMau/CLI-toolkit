#!/usr/bin/env bash
# Usage: bash tests/wave2/test-journeys-error-id.sh [toolkit-root]
#
# project-bin/journeys-lib.js (tests/lib.js): a step that fails on a Mendix 11.18 error dialog reports the dialog's Error ID
# and the app-log entry with that ID (the microflow and the step). Golden input is CAPTURED from a running 11.18 app:
# fixtures/journeys-error-id/CAPTURE.md. No app, no browser: the page double below runs the library's own DOM query on the
# captured HTML. Older dialogs and the app's own messages carry no ID; those cases are the captured dialog minus its footer note.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/journeys-lib.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/journeys-error-id"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; echo "SCORE: 0/0 nothing to test"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/jerrid.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -12; }
unset MXTK_RUNTIME_LOG
# page(html): evaluate(fn) runs fn with a document whose querySelectorAll finds `.a .b` selectors by their last class.
cat > "$WORK/page.js" <<'EOF2'
const fs = require('fs');
const text = h => h.replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim();
module.exports = html => ({
  evaluate: async fn => {
    global.document = { querySelectorAll: sel => {
      const want = sel.split(',').map(s => s.trim().split(/\s+/).pop().replace(/^\./, '')), out = [];
      for (const m of html.matchAll(/<(\w+)[^>]*\bclass="([^"]*)"[^>]*>/g)) {
        if (!m[2].split(/\s+/).some(c => want.includes(c))) continue;
        const from = m.index + m[0].length; out.push({ offsetParent: {}, innerText: text(html.slice(from, html.indexOf('</' + m[1] + '>', from))) });
      }
      return out; } };
    return fn();
  },
  screenshot: async () => {},
});
EOF2
# run <name> <log dir in the project, or -> <log> <html file> <step body>: one step on that dialog; sets out and P.
run() {
  P="$WORK/$1"; mkdir -p "$P/tests"; cp "$TK/project-bin/journeys-lib.js" "$P/tests/lib.js"; cp "$4" "$P/dialog.html"
  [ "$2" = - ] || { mkdir -p "$P/$2/.mendix-cache/cli/run"; cp "$3" "$P/$2/.mendix-cache/cli/run/runtime.log"; }
  printf '%s\n' "const L = require('./tests/lib.js'), page = require('../page.js')(require('fs').readFileSync('dialog.html', 'utf8'));" \
    "(async () => { await L.step('T-01', 'save', 'press Save', page, async () => { $5 }); })();" > "$P/run.js"
  out="$(cd "$P" && node run.js 2>&1)"
}
field() { node -e 'const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8").trim().split("\n").pop()); const v = r[process.argv[2]]; console.log(v === undefined ? "(none)" : v)' "$P/tests/results-steps.jsonl" "$1"; }
D="$FX/dialog-11.18.html"; LOGD="$FX/runtime-dialog.log.txt"
sed 's#<span class="mx-dialog-footer-note"[^>]*>[^<]*</span>##' "$D" > "$WORK/no-id.html"
grep -q 'Error ID' "$WORK/no-id.html" && bad "E0 the fixture without an ID still has one"

echo "== E1-E3: the captured 11.18 dialog, both layouts =="
run app app "$LOGD" "$D" "return false;"
[ "$(field errorId)" = 91211df1 ] && field defect | grep -q '^UI: An error occurred, please contact your system administrator. | Error ID: 91211df1$' \
  && ok "E1 the ID is read from the dialog's footer: errorId and the defect text carry it" || bad "E1" "$out"
printf '%s\n' "$out" | grep -q '^  Error ID 91211df1 in app/.mendix-cache/cli/run/runtime.log:' && printf '%s\n' "$out" | grep -q '^    2026-12-23 15:14:35.403 ERROR - Connector: \[Error ID: 91211df1\]' \
  && printf '%s\n' "$out" | grep -q "at Desk.ACT_Boom (CreateOrChangeVariable : 'Create Integer/Long variable')$" && ! printf '%s\n' "$out" | grep -qi 'stacktrace\|MxExpressionImpl' \
  && ok "E2 the report prints the log entry down to the microflow and the step, without the Java stack" || bad "E2" "$out"
run root . "$LOGD" "$D" "throw new Error('locator.click: Timeout 8000ms exceeded.\n  more');"
printf '%s\n' "$out" | grep -q '^  Error ID 91211df1 in .mendix-cache/cli/run/runtime.log:' && field defect | grep -q '^locator.click: Timeout 8000ms exceeded. | UI: An error occurred' && field errorLog | grep -q 'Desk.ACT_Boom' \
  && ok "E3 the .mpr in the project root, and a step that threw: same entry, also in results-steps.jsonl" || bad "E3" "$out"

echo "== E4-E6: the right entry, and none =="
sed 's/91211df1/4568dfff/' "$D" > "$WORK/second.html"
run two app "$FX/runtime-two-errors.log.txt" "$WORK/second.html" "return false;"
printf '%s\n' "$out" | grep -q '^    2026-12-23 15:27:14.146 ERROR - Connector: \[Error ID: 4568dfff\]' && ! printf '%s\n' "$out" | grep -q '5e905e40' \
  && ok "E4 two errors in the log: only the entry of this dialog's ID" || bad "E4" "$out"
run other app "$FX/runtime-two-errors.log.txt" "$D" "return false;"
printf '%s\n' "$out" | grep -q "^  Error ID 91211df1: not in app/.mendix-cache/cli/run/runtime.log; read (app-log 'error)" && [ "$(field errorLog)" = "(none)" ] \
  && ok "E5 an ID the log does not hold (the app was started again): says so and names the file" || bad "E5" "$out"
run nolog - "" "$D" "return false;"
printf '%s\n' "$out" | grep -q '^  Error ID 91211df1: not in an app log on disk (none under app/.mendix-cache/cli/run; set MXTK_RUNTIME_LOG); read (app-log' \
  && ok "E6 no app log on disk: the ID is still reported" || bad "E6" "$out"

echo "== E7-E9: nothing changes without an ID =="
run noid app "$LOGD" "$WORK/no-id.html" "return false;"
[ "$(node -e 'console.log(Object.keys(JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))).join())' "$P/tests/results-steps.jsonl")" = t,row,scenario,step,result,evidence,defect ] \
  && [ "$(field defect)" = "UI: An error occurred, please contact your system administrator." ] && [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] \
  && ok "E7 a dialog without an ID (older than 11.18, or the app's own message): the record is what it was" || bad "E7" "$out"
run pass app "$LOGD" "$D" "return true;"
[ "$(field errorId)" = "(none)" ] && [ "$(field result)" = PASS ] && [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] && ok "E8 a step that passes while a dialog is open looks nothing up" || bad "E8" "$out"
run gate app "$LOGD" "$D" "return false;"
[ "$(node -e 'console.log(Object.keys(JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))).join())' "$P/tests/results.jsonl")" = t,run,id,status,scenario,step ] \
  && ok "E9 tests/results.jsonl, which the gates read, keeps its shape" || bad "E9" "$(cat "$P/tests/results.jsonl")"

echo "SCORE: $PASS/$((PASS+FAIL))"
[ $FAIL = 0 ]
