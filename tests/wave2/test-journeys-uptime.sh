#!/usr/bin/env bash
# Usage: bash tests/wave2/test-journeys-uptime.sh [toolkit-root]
#
# project-bin/journeys-run.js warns before a long run when the trial runtime would pass 2 hours up during it: it stops itself
# 2 to 4 hours after its start, and every journey after that reads as a failure. The start time comes from the app's own log.
# Golden input is CAPTURED (fixtures/journeys-uptime/CAPTURE.md); only its times are moved. No app, no browser: --plan.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/journeys-run.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/journeys-uptime"
command -v node >/dev/null 2>&1 || { echo "SKIP: no node"; echo "SCORE: 0/0 nothing to test"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/juptime.XXXXXX")"; trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
unset MXTK_RUNTIME_LOG
# move <in> <out> <start, minutes ago> <idle minutes since the last line> [utc]: the capture with its times moved. utc: the
# stamps are UTC whatever zone the test runs in, as in container mode.
cat > "$WORK/move.js" <<'EOF2'
const fs = require('fs'), [,, from, to, ago, idle, utc] = process.argv;
const S = /^(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d)\.(\d+) /, at = l => { const m = S.exec(l); return m && Date.parse(m[1] + 'T' + m[2] + 'Z'); };
const lines = fs.readFileSync(from, 'utf8').split('\n'), start = at(lines.find(l => /successfully started/.test(l)));
const now = Date.now(), end = Math.max(...lines.map(at).filter(Boolean)), last = now - idle * 60000;
// The newest line is written `idle` minutes ago, the start `ago` minutes ago; the lines before the start keep their distance to it.
const place = t => (t === end ? last : t > start ? Math.min(last, now - ago * 60000 + (t - start)) : now - ago * 60000 + (t - start));
const p = n => String(n).padStart(2, '0');
const say = t => { const d = new Date(utc ? t : t - new Date(t).getTimezoneOffset() * 60000); return `${d.getUTCFullYear()}-${p(d.getUTCMonth() + 1)}-${p(d.getUTCDate())} ${p(d.getUTCHours())}:${p(d.getUTCMinutes())}:${p(d.getUTCSeconds())}`; };
fs.writeFileSync(to, lines.map(l => { const t = at(l); return t ? say(place(t)) + '.' + l.slice(20) : l; }).join('\n')); fs.utimesSync(to, new Date(last), new Date(last));
EOF2
# proj <name> <dir of the .mpr>: 20 journeys of 60 s that share a key (one lane: 20 min); T-01 alone takes 1 min. Sets P, LOGF.
proj() {
  P="$WORK/$1"; mkdir -p "$P/tests" "$P/bin" "$P/$2/.mendix-cache/cli/run"; LOGF="$P/$2/.mendix-cache/cli/run/runtime.log"
  cp "$TK/project-bin/journeys-lib.js" "$P/tests/lib.js"
  printf '%s\n' "const T = {}, TAGS = {}; for (let i = 1; i <= 20; i++) { const id = 'T-' + String(i).padStart(2, '0'); T[id] = async () => {}; TAGS[id] = { touches: ['x'] }; }" \
    'module.exports = { T, TAGS };' 'if (require.main === module) { /* not here */ }' > "$P/tests/journeys.js"
}
plan() { out="$(JOURNEYS_ROOT="$P" node "$TK/project-bin/journeys-run.js" --plan --lanes 1 "$@" 2>&1)"; rc=$?; }
warned() { [ $rc = 0 ] && printf '%s\n' "$out" | grep -qE "^journeys-run: WARN the app has been up $1 min \($2\) and this run takes about 20 min: a trial runtime stops itself 2 to 4 hours"; }
quiet() { [ $rc = 0 ] && printf '%s\n' "$out" | grep -q '^estimate: ' && ! printf '%s\n' "$out" | grep -qE 'uptime|has been up'; }

echo "== U1-U4: the 2-hour line, both layouts =="
proj late app; node "$WORK/move.js" "$FX/runtime-trial.log.txt" "$LOGF" 110 0; plan
warned '1(09|10|11)' 'app/.mendix-cache/cli/run/runtime.log' && printf '%s\n' "$out" | grep -q '(stop-app!).*bin/warm-app.sh up' && ok "U1 up 110 min + a 20 min run: warned, with the restart that keeps the data" || bad "U1 exit $rc" "$out"
plan T-01; quiet && ok "U2 the same app, a 1 min run: nothing" || bad "U2 exit $rc" "$out"
proj early app; node "$WORK/move.js" "$FX/runtime-trial.log.txt" "$LOGF" 90 0; plan
quiet && ok "U3 up 90 min + 20 min: ends inside 2 hours, nothing" || bad "U3 exit $rc" "$out"
proj root .; node "$WORK/move.js" "$FX/runtime-trial.log.txt" "$LOGF" 150 45; plan
warned '1(49|50|51)' '.mendix-cache/cli/run/runtime.log' && ok "U4 the .mpr in the project root, last log line 45 min old: up 150 min" || bad "U4 exit $rc" "$out"

echo "== U5-U6: the time zone of the log =="
proj sgt app; TZ=Asia/Singapore node "$WORK/move.js" "$FX/runtime-trial.log.txt" "$LOGF" 110 0
out="$(TZ=Asia/Singapore JOURNEYS_ROOT="$P" node "$TK/project-bin/journeys-run.js" --plan --lanes 1 2>&1)"; rc=$?
warned '1(09|10|11)' 'app/.*' && ok "U5 the log in the machine's own zone (+08:00)" || bad "U5 exit $rc" "$out"
proj container app; node "$WORK/move.js" "$FX/runtime-trial.log.txt" "$LOGF" 110 7 utc
out="$(TZ=America/New_York JOURNEYS_ROOT="$P" node "$TK/project-bin/journeys-run.js" --plan --lanes 1 2>&1)"; rc=$?
warned '1(09|10|11)' 'app/.*' && ok "U6 a UTC log (container) on a machine at -05:00: still 110 min, not 5 hours off" || bad "U6 exit $rc" "$out"

echo "== U7-U10: licensed, stopped, none, too long for any start =="
proj licensed app; grep -v 'started using a trial license' "$FX/runtime-trial.log.txt" > "$WORK/lic.log"; node "$WORK/move.js" "$WORK/lic.log" "$LOGF" 600 0; plan
quiet && ok "U7 a runtime with a licence (the capture without its trial WARNING): nothing after 10 hours" || bad "U7 exit $rc" "$out"
proj stopped app; cat "$FX/runtime-trial.log.txt" "$FX/runtime-shutdown.log.txt" > "$WORK/down.log"; node "$WORK/move.js" "$WORK/down.log" "$LOGF" 200 0; plan
[ $rc = 0 ] && ! printf '%s\n' "$out" | grep -q 'has been up' && printf '%s\n' "$out" | grep -q '^journeys-run: app uptime not checked' && ok "U8 a log that ends in a shutdown is not an app that is up: not checked, said so" || bad "U8 exit $rc" "$out"
proj none app; plan; a="$out"; plan T-01
printf '%s\n' "$a" | grep -q '^journeys-run: app uptime not checked: no running app' && quiet && ok "U9 no log: a long run says it was not checked, a short one says nothing" || bad "U9" "$a"

proj long app; node "$WORK/move.js" "$FX/runtime-trial.log.txt" "$LOGF" 5 0
node -e 'const t = {}; for (let i = 1; i <= 20; i++) t["T-" + String(i).padStart(2, "0")] = 390000; require("fs").writeFileSync(process.argv[1], JSON.stringify(t))' "$P/tests/journey-times.json"; plan
printf '%s\n' "$out" | grep -q 'takes about 130 min.*split the run' && ! printf '%s\n' "$out" | grep -q 'stop-app' && ok "U10 a run longer than 2 hours by itself: split it, a restart does not help" || bad "U10 exit $rc" "$out"

echo "SCORE: $PASS/$((PASS+FAIL))"
[ $FAIL = 0 ]
