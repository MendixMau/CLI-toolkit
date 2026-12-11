#!/usr/bin/env bash
# Usage: bash tests/wave2/test-judge-tools.sh [toolkit-root]
#
# The build judge's two scripts (skills/build-judge.md): project-bin/judge-report.js computes the verdict from a
# judge's judge.json, project-bin/judge-video.js validates a JSON step script before it opens a browser.
# Golden input is CAPTURED, never hand-written: fixtures/judge-tools/ holds the judge.json, video script and
# video.json the two calibration judges wrote on 2026-12-11 (fresh agents on the PackTrack and Roostercommissie
# field builds; fixtures/judge-tools/CAPTURE.md). Mutations below start from those captures.
# judge-app.sh (the judge's own runtime) is tested on the captured Default.conf of a real release package
# (fixtures/judge-tools/rooster-package-Default.conf) and on its refusals; starting a package needs a 370 MB zip, so
# the start itself is field-proven only (CAPTURE.md). Needs node; opens no browser and no app.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/judge-report.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/judge-tools"
REP="$TK/project-bin/judge-report.js"; VID="$TK/project-bin/judge-video.js"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
command -v node >/dev/null || { echo "node not found"; exit 1; }

# The report reads its template from its own directory: run a copy of the pair, as a project's bin/ has it.
cp "$REP" "$TK/project-bin/judge-report.template.html" "$WORK/"
R="$WORK/judge-report.js"

# J1/J2: the captured verdicts, recomputed from the captured judge.json files.
for app in packtrack rooster; do
  want_rc="$(sed -n 1p "$FX/$app.expected")"; want_line="$(sed -n 2p "$FX/$app.expected")"
  out="$(node "$R" "$FX/$app.judge.json" --out "$WORK/$app.html" 2>&1)"; rc=$?
  [ "$rc" = "$want_rc" ] && ok "J-$app exit $rc" || bad "J-$app exit $rc, expected $want_rc: $out"
  case "$out" in "$want_line"*) ok "J-$app verdict line" ;; *) bad "J-$app verdict line: $(printf '%s' "$out" | head -1) (expected '${want_line}…')" ;; esac
  n="$(node -e 'const j=require(process.argv[1]);console.log(j.findings.length)' "$FX/$app.judge.json")"
  rows="$(grep -o '<td class="mono">J-[0-9]*' "$WORK/$app.html" | wc -l | tr -d ' ')"
  [ "$rows" = "$n" ] && ok "J-$app report lists $n of $n findings" || bad "J-$app report lists $rows of $n findings"
done

# J3: a grade above its ceiling is capped. Take the captured PackTrack judgement and add one P1 to the aspect
# with the best grade; it must read poor, the verdict must be NOT DEMO-READY, exit 1.
node -e '
const fs=require("fs"); const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));
const a=j.aspects.find(x=>x.grade==="excellent")||j.aspects.find(x=>x.grade==="good");
j.findings.push({id:"J-99",aspect:a.id,severity:"P1",title:"seeded P1",where:"-",expected:"-",evidence:["docs/judge/evidence.log"],rerun:"-"});
fs.writeFileSync(process.argv[2],JSON.stringify(j)); console.log(a.id);' "$FX/packtrack.judge.json" "$WORK/cap.json" > "$WORK/cap.aspect"
asp="$(cat "$WORK/cap.aspect")"
out="$(node "$R" "$WORK/cap.json" --out "$WORK/cap.html" 2>&1)"; rc=$?
[ "$rc" = 1 ] && ok "J3 a seeded P1 makes it exit 1" || bad "J3 exit $rc"
case "$out" in *"NOT DEMO-READY"*"$asp poor (capped from"*) ok "J3 $asp capped to poor" ;; *) bad "J3 no cap on $asp: $(printf '%s' "$out" | head -1)" ;; esac

# J4: an aspect the judge left out is unmeasured and blocks the verdict.
node -e 'const fs=require("fs");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));j.aspects=j.aspects.filter(a=>a.id!=="video");fs.writeFileSync(process.argv[2],JSON.stringify(j));' "$FX/packtrack.judge.json" "$WORK/nov.json"
out="$(node "$R" "$WORK/nov.json" --out "$WORK/nov.html" 2>&1)"; rc=$?
case "$rc:$out" in 1:*"NOT DEMO-READY"*"video unmeasured"*) ok "J4 a missing aspect reads unmeasured, exit 1" ;; *) bad "J4 rc=$rc $(printf '%s' "$out" | head -1)" ;; esac

# J5: a NOT RUN check caps the aspect at fair.
node -e 'const fs=require("fs");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));const a=j.aspects.find(x=>x.grade==="good"||x.grade==="excellent");a.checks=(a.checks||[]).concat([{name:"seeded",result:"NOT RUN",denominator:"0 of 1"}]);j.findings=j.findings.filter(f=>f.aspect!==a.id||f.severity!=="P1");fs.writeFileSync(process.argv[2],JSON.stringify(j));console.log(a.id)' "$FX/packtrack.judge.json" "$WORK/nr.json" > "$WORK/nr.aspect"
asp="$(cat "$WORK/nr.aspect")"
out="$(node "$R" "$WORK/nr.json" --out "$WORK/nr.html" 2>&1)"
case "$out" in *"$asp fair (capped from"*) ok "J5 NOT RUN caps $asp at fair" ;; *) bad "J5 $(printf '%s' "$out" | head -1)" ;; esac

# J6: a finding without evidence is invalid input (rule 2), exit 2.
node -e 'const fs=require("fs");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));j.findings[0].evidence=[];fs.writeFileSync(process.argv[2],JSON.stringify(j));' "$FX/packtrack.judge.json" "$WORK/noev.json"
node "$R" "$WORK/noev.json" --out "$WORK/noev.html" >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "J6 a finding with no evidence is refused (exit 2)" || bad "J6 exit $rc"

# V1: the captured video script validates; its take and step counts match the video.json it produced.
out="$(node "$VID" "$FX/packtrack.video-script.json" --validate --out "$WORK/v" 2>&1)"; rc=$?
takes="$(node -e 'const v=require(process.argv[1]);console.log(v.takes.length)' "$FX/packtrack.video.json")"
steps="$(node -e 'const v=require(process.argv[1]);console.log(v.takes.reduce((n,t)=>n+t.steps,0))' "$FX/packtrack.video.json")"
case "$rc:$out" in "0:judge-video: script OK: $takes takes, $steps steps"*) ok "V1 captured script: $takes takes, $steps steps (as video.json)" ;; *) bad "V1 rc=$rc $(printf '%s' "$out" | head -1) (video.json: $takes takes, $steps steps)" ;; esac
[ -e "$WORK/v" ] && bad "V1 --validate wrote output" || ok "V1 --validate writes nothing"

# V2: a broken step is refused before any browser starts (exit 2, names the step).
node -e 'const fs=require("fs");const s=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));s.takes[0].steps.splice(1,0,{do:"tap",text:"x"});fs.writeFileSync(process.argv[2],JSON.stringify(s));' "$FX/packtrack.video-script.json" "$WORK/bad.json"
out="$(node "$VID" "$WORK/bad.json" --validate 2>&1)"; rc=$?
case "$rc:$out" in 2:*"step 2"*'"do" must be one of'*) ok "V2 an unknown step is refused with its number" ;; *) bad "V2 rc=$rc $out" ;; esac

# V3: the password never reaches the output, also when the script points at a password file.
printf 'Secret-Value-For-Fixture-123\n' > "$WORK/pw"
node -e 'const fs=require("fs");const s=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));s.password={file:process.argv[3]};fs.writeFileSync(process.argv[2],JSON.stringify(s));' "$FX/packtrack.video-script.json" "$WORK/pw.json" "$WORK/pw"
out="$(node "$VID" "$WORK/pw.json" --validate 2>&1)"
case "$out" in *Secret-Value-For-Fixture*) bad "V3 password printed" ;; *) ok "V3 password not printed" ;; esac

# A1: the port/password block is written once and replaced on a second write; the package's own lines stay.
APP="$TK/project-bin/judge-app.sh"
cp "$FX/rooster-package-Default.conf" "$WORK/Default.conf"
sh "$APP" conf "$WORK/Default.conf" 41001 41002 pw-one
sh "$APP" conf "$WORK/Default.conf" 42001 42002 pw-two
blocks="$(grep -c '^# >>> judge-app' "$WORK/Default.conf")"
[ "$blocks" = 1 ] && ok "A1 one judge block after two writes" || bad "A1 $blocks judge blocks"
grep -q '^runtime.http.port = 42001$' "$WORK/Default.conf" && ! grep -q 41001 "$WORK/Default.conf" && ok "A1 the second write wins" || bad "A1 ports"
awk '/^# >>> judge-app/{s=1} !s{print} /^# <<< judge-app/{s=0}' "$WORK/Default.conf" | cmp -s - "$FX/rooster-package-Default.conf" \
  && ok "A1 the package lines are unchanged" || bad "A1 package lines changed"

# A2: a run-dir with files the script did not write (a shared or preview runtime) is refused and left alone.
mkdir -p "$WORK/shared/etc"; : > "$WORK/shared/etc/keep"; : > "$WORK/app.zip"
out="$(sh "$APP" start "$WORK/app.zip" "$WORK/shared" 2>&1)"; rc=$?
[ "$rc" = 2 ] && [ -f "$WORK/shared/etc/keep" ] && case "$out" in *"never reuse a shared or preview runtime"*) true ;; *) false ;; esac \
  && ok "A2 a foreign run-dir is refused (exit 2) and kept" || bad "A2 rc=$rc $out"
sh "$APP" stop "$WORK/shared" >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "A2 stop refuses a runtime it did not start" || bad "A2 stop rc=$rc"
sh "$APP" start >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "A3 usage error exits 2" || bad "A3 rc=$rc"

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
