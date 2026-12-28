#!/usr/bin/env bash
# test-demo-polish.sh: project-bin/demo-polish.js, without an app.
#   P1 the camera rules (fixtures/demo-polish.selftest.js), with their number
#   P2 a take without a frame is an error, not an empty film
#   P3 a new take clears only a take's own files, not what else is in the folder
#   P4 a real page: recorded, cursor and click logged, rendered to an mp4 that has the take's length
# P4 needs Playwright with chromium and ffmpeg; without them it says NOT RUN and the last line counts it.
#
# Usage: bash tests/wave2/test-demo-polish.sh [path-to-demo-polish.js]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SUT="${1:-$ROOT/project-bin/demo-polish.js}"
W="$(mktemp -d "${TMPDIR:-/tmp}/demo-polish.XXXXXX")"; trap 'rm -rf "$W"' EXIT
PASS=0; FAIL=0; NR=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

out="$(node "$ROOT/tests/wave2/fixtures/demo-polish.selftest.js" "$SUT" 2>&1)"; rc=$?
last="$(printf '%s\n' "$out" | tail -1)"
[ $rc -eq 0 ] && [ "$last" = "41 of 41 camera rules held" ] && ok "P1 $last" || { bad "P1 rc $rc: $last"; printf '%s\n' "$out" | grep '^FAIL'; }

mkdir -p "$W/empty/frames"
printf '{"meta":{"viewport":{"width":1920,"height":1080},"t0":1000,"end":5000,"cuts":[]},"frames":[]}' > "$W/empty/frames.json"
echo '[]' > "$W/empty/events.json"
for c in "render $W/empty $W/e.mp4" "assemble $W/empty $W/e.mp4" "stats $W/empty"; do
  # shellcheck disable=SC2086
  o="$(node "$SUT" $c 2>&1)"; rc=$?
  case "$rc:$o" in 1:*"0 frames"*) ok "P2 ${c%% *} of an empty take is refused" ;; *) bad "P2 ${c%% *}: rc $rc $o" ;; esac
done

cat > "$W/take.js" <<'J'
const polish = require(process.argv[2]), fs = require('fs'), dir = process.argv[3];
(async () => {
  let b; try { b = await polish.playwright().chromium.launch({args: polish.launchArgs(1)}); } catch (e) { console.log('NOT RUN ' + e.message.split('\n')[0]); return; }
  const ctx = await b.newContext({viewport: {width: 1280, height: 720}}); await polish.prepare(ctx);
  const p = await ctx.newPage();
  await p.setContent('<body style="margin:0"><div style="height:1500px">top</div><button id="b" onclick="this.textContent=\'Saved\'">Save</button><div style="height:900px"></div>');
  fs.mkdirSync(dir, {recursive: true}); fs.writeFileSync(dir + '/notes.txt', 'keep me');
  const rec = await polish.startCapture(p, {dir});
  await polish.click(p, p.locator('#b')); const label = await p.locator('#b').textContent();
  const m = await rec.stop(); await b.close();
  const ev = JSON.parse(fs.readFileSync(dir + '/events.json'));
  console.log(JSON.stringify({label, frames: m.frames, ms: m.end - m.t0, kinds: ev.map(e => e.kind), kept: fs.existsSync(dir + '/notes.txt')}));
})().catch(e => { console.log('ERROR ' + e.message); process.exit(1); });
J
o="$(cd "$W" && node "$W/take.js" "$(cd "$(dirname "$SUT")" && pwd)/$(basename "$SUT")" "$W/take" 2>&1)"
case "$o" in
  "NOT RUN"*) NR=2; echo "  NOT RUN P3, P4: $o" ;;
  *)
    case "$o" in *'"kept":true'*) ok "P3 another file in the folder stays" ;; *) bad "P3 $o" ;; esac
    case "$o" in *'"label":"Saved"'*'"kinds":["scroll","click"]'*) ok "P4 the page scrolled, the click arrived, both are logged" ;; *) bad "P4 $o" ;; esac
    if command -v ffmpeg >/dev/null 2>&1 && command -v ffprobe >/dev/null 2>&1; then
      (cd "$W" && node "$SUT" render "$W/take" "$W/t.mp4" >/dev/null 2>"$W/err")
      ms="$(printf '%s' "$o" | sed -n 's/.*"ms":\([0-9]*\).*/\1/p')"
      d="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$W/t.mp4" 2>/dev/null | awk '{printf "%d", $1 * 1000}')"
      [ -n "$d" ] && [ $((d - ms)) -lt 100 ] && [ $((ms - d)) -lt 100 ] && ok "P4 the film is as long as the take ($d ms of $ms)" || bad "P4 film ${d:-none} ms, take $ms ms: $(head -1 "$W/err")"
    else NR=1; echo "  NOT RUN P4 render: no ffmpeg"; fi ;;
esac
echo "passed $PASS, failed $FAIL, not run $NR"
[ "$FAIL" -eq 0 ]
