#!/usr/bin/env bash
# Usage: bash tests/wave2/test-judge-tools.sh [toolkit-root]
#
# The build judge's two scripts (skills/build-judge.md): project-bin/judge-report.js computes the verdict from a
# judge's judge.json, project-bin/judge-video.js validates a JSON step script before it opens a browser.
# Golden input is CAPTURED, never hand-written: fixtures/judge-tools/ holds the judge.json, video script and
# video.json the two calibration judges wrote on 2026-12-11 (fresh agents on the SampleAppA and SampleAppB
# field builds; fixtures/judge-tools/CAPTURE.md). Mutations below start from those captures.
# judge-app.sh (the judge's own runtime) is tested on the captured Default.conf of a real release package
# (fixtures/judge-tools/sampleappb-package-Default.conf) and on its refusals; starting a package needs a 370 MB zip, so
# the start itself is field-proven only (CAPTURE.md). Needs node; opens no browser and no app.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/judge-report.js" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/judge-tools"
REP="$TK/project-bin/judge-report.js"; VID="$TK/project-bin/judge-video.js"
WORK="$(mktemp -d)"
trap 'for r in run1 run10 run run-root run-app jvm/jdk-21; do [ -f "$WORK/$r/.judge-app" ] && sh "$WORK/proj/bin/judge-app.sh" stop "$WORK/$r" >/dev/null 2>&1; done; rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
command -v node >/dev/null || { echo "node not found"; exit 1; }

# The report reads its template from its own directory: run a copy of the pair, as a project's bin/ has it.
cp "$REP" "$TK/project-bin/judge-report.template.html" "$WORK/"
R="$WORK/judge-report.js"

# J1/J2: the captured verdicts, recomputed from the captured judge.json files.
for app in sampleappa sampleappb; do
  want_rc="$(sed -n 1p "$FX/$app.expected")"; want_line="$(sed -n 2p "$FX/$app.expected")"
  out="$(node "$R" "$FX/$app.judge.json" --out "$WORK/$app.html" 2>&1)"; rc=$?
  [ "$rc" = "$want_rc" ] && ok "J-$app exit $rc" || bad "J-$app exit $rc, expected $want_rc: $out"
  case "$out" in "$want_line"*) ok "J-$app verdict line" ;; *) bad "J-$app verdict line: $(printf '%s' "$out" | head -1) (expected '${want_line}…')" ;; esac
  n="$(node -e 'const j=require(process.argv[1]);console.log(j.findings.length)' "$FX/$app.judge.json")"
  rows="$(grep -o '<td class="mono">J-[0-9]*' "$WORK/$app.html" | wc -l | tr -d ' ')"
  [ "$rows" = "$n" ] && ok "J-$app report lists $n of $n findings" || bad "J-$app report lists $rows of $n findings"
done

# J3: a grade above its ceiling is capped. Take the captured SampleAppA judgement and add one P1 to the aspect
# with the best grade; it must read poor, the verdict must be NOT DEMO-READY, exit 1.
node -e '
const fs=require("fs"); const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));
const a=j.aspects.find(x=>x.grade==="excellent")||j.aspects.find(x=>x.grade==="good");
j.findings.push({id:"J-99",aspect:a.id,severity:"P1",title:"seeded P1",where:"-",expected:"-",evidence:["docs/judge/evidence.log"],rerun:"-"});
fs.writeFileSync(process.argv[2],JSON.stringify(j)); console.log(a.id);' "$FX/sampleappa.judge.json" "$WORK/cap.json" > "$WORK/cap.aspect"
asp="$(cat "$WORK/cap.aspect")"
out="$(node "$R" "$WORK/cap.json" --out "$WORK/cap.html" 2>&1)"; rc=$?
[ "$rc" = 1 ] && ok "J3 a seeded P1 makes it exit 1" || bad "J3 exit $rc"
case "$out" in *"NOT DEMO-READY"*"$asp poor (capped from"*) ok "J3 $asp capped to poor" ;; *) bad "J3 no cap on $asp: $(printf '%s' "$out" | head -1)" ;; esac

# J3b: the captured migration report said DEMO-READY over a security P2 (a read across users, shipped 2026-12-24).
out="$(node "$R" "$FX/pvn-migration.judge.json" --out "$WORK/mig.html" 2>&1)"; rc=$?
case "$rc:$out" in 1:*"NOT DEMO-READY"*"security fair (capped from good)"*) ok "J3b a security P2 is NOT DEMO-READY" ;; *) bad "J3b rc=$rc $(printf '%s' "$out" | head -1)" ;; esac
out="$(node "$R" "$FX/pvn-complex.judge.json" --out "$WORK/cx.html" 2>&1)"; rc=$?
case "$rc:$out" in 0:*"VERDICT: DEMO-READY"*) ok "J3b control: a security P3 stays DEMO-READY" ;; *) bad "J3b control rc=$rc $(printf '%s' "$out" | head -1)" ;; esac

# J4: an aspect the judge left out is unmeasured and blocks the verdict.
node -e 'const fs=require("fs");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));j.aspects=j.aspects.filter(a=>a.id!=="video");fs.writeFileSync(process.argv[2],JSON.stringify(j));' "$FX/sampleappa.judge.json" "$WORK/nov.json"
out="$(node "$R" "$WORK/nov.json" --out "$WORK/nov.html" 2>&1)"; rc=$?
case "$rc:$out" in 1:*"NOT DEMO-READY"*"video unmeasured"*) ok "J4 a missing aspect reads unmeasured, exit 1" ;; *) bad "J4 rc=$rc $(printf '%s' "$out" | head -1)" ;; esac

# J5: a NOT RUN check caps the aspect at fair.
node -e 'const fs=require("fs");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));const a=j.aspects.find(x=>x.grade==="good"||x.grade==="excellent");a.checks=(a.checks||[]).concat([{name:"seeded",result:"NOT RUN: seeded reason",denominator:"0 of 1"}]);j.findings=j.findings.filter(f=>f.aspect!==a.id||f.severity!=="P1");fs.writeFileSync(process.argv[2],JSON.stringify(j));console.log(a.id)' "$FX/sampleappa.judge.json" "$WORK/nr.json" > "$WORK/nr.aspect"
asp="$(cat "$WORK/nr.aspect")"
out="$(node "$R" "$WORK/nr.json" --out "$WORK/nr.html" 2>&1)"
case "$out" in *"$asp fair (capped from"*) ok "J5 NOT RUN caps $asp at fair" ;; *) bad "J5 $(printf '%s' "$out" | head -1)" ;; esac

# J6: a finding without evidence is invalid input (rule 2), exit 2.
node -e 'const fs=require("fs");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));j.findings[0].evidence=[];fs.writeFileSync(process.argv[2],JSON.stringify(j));' "$FX/sampleappa.judge.json" "$WORK/noev.json"
node "$R" "$WORK/noev.json" --out "$WORK/noev.html" >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "J6 a finding with no evidence is refused (exit 2)" || bad "J6 exit $rc"

# J7-J10 start from a CLEAN version of the captured SampleAppB judgement (own runtime, sha present): every
# aspect excellent, every check PASS, no findings. J7 is the positive control: it must read DEMO-READY (exit 0).
clean() {  # clean <out.json> <node expression applied to j>
  node -e 'const fs=require("fs");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));
j.findings=[];j.aspects.forEach(a=>{a.grade="excellent";(a.checks||[]).forEach(c=>c.result="PASS")});
eval(process.argv[3]);fs.writeFileSync(process.argv[2],JSON.stringify(j));' "$FX/sampleappb.judge.json" "$1" "$2"
}
clean "$WORK/c0.json" ""
out="$(node "$R" "$WORK/c0.json" --out "$WORK/c0.html" 2>&1)"; rc=$?
case "$rc:$out" in "0:JUDGE VERDICT: DEMO-READY"*) ok "J7 control: a clean own-runtime judgement reads DEMO-READY (exit 0)" ;; *) bad "J7 rc=$rc $(printf '%s' "$out" | head -1)" ;; esac
clean "$WORK/c1.json" 'j.aspects.forEach(a=>(a.checks||[]).forEach(c=>c.result="NOT RUN: no time"))'
out="$(node "$R" "$WORK/c1.json" --out "$WORK/c1.html" 2>&1)"; rc=$?
case "$rc:$out" in 1:*"NOT DEMO-READY"*"ui fair (capped from excellent)"*"security fair (capped from excellent)"*) ok "J8 'NOT RUN: reason' on every check caps every aspect at fair" ;; *) bad "J8 rc=$rc $(printf '%s' "$out" | head -1)" ;; esac
clean "$WORK/c2.json" 'j.aspects[0].checks[0].result="DONE"'
node "$R" "$WORK/c2.json" --out "$WORK/c2.html" >/dev/null 2>&1; rc=$?
[ "$rc" = 2 ] && ok "J9 a check result outside PASS/FAIL/NOT RUN/N/A is refused (exit 2)" || bad "J9 exit $rc"
clean "$WORK/c3.json" 'j.aspects.find(a=>a.id==="ui").checks[0].result="FAIL"'
out="$(node "$R" "$WORK/c3.json" --out "$WORK/c3.html" 2>&1)"
case "$out" in *"NOT DEMO-READY"*"ui fair (capped from excellent)"*) ok "J9 a FAIL check with no finding caps its aspect at fair" ;; *) bad "J9 $(printf '%s' "$out" | head -1)" ;; esac
clean "$WORK/c4.json" 'delete j.packageSha256'
out="$(node "$R" "$WORK/c4.json" --out "$WORK/c4.html" 2>&1)"; rc=$?
case "$rc:$out" in 1:*"NOT DEMO-READY"*"unmeasured: no packageSha256"*) ok "J10 no packageSha256 reads NOT DEMO-READY (unmeasured)" ;; *) bad "J10 rc=$rc $(printf '%s' "$out" | head -1)" ;; esac

# V1: the captured video script validates; its take and step counts match the video.json it produced.
out="$(node "$VID" "$FX/sampleappa.video-script.json" --validate --out "$WORK/v" 2>&1)"; rc=$?
takes="$(node -e 'const v=require(process.argv[1]);console.log(v.takes.length)' "$FX/sampleappa.video.json")"
steps="$(node -e 'const v=require(process.argv[1]);console.log(v.takes.reduce((n,t)=>n+t.steps,0))' "$FX/sampleappa.video.json")"
case "$rc:$out" in "0:judge-video: script OK: $takes takes, $steps steps"*) ok "V1 captured script: $takes takes, $steps steps (as video.json)" ;; *) bad "V1 rc=$rc $(printf '%s' "$out" | head -1) (video.json: $takes takes, $steps steps)" ;; esac
[ -e "$WORK/v" ] && bad "V1 --validate wrote output" || ok "V1 --validate writes nothing"

# V2: a broken step is refused before any browser starts (exit 2, names the step).
node -e 'const fs=require("fs");const s=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));s.takes[0].steps.splice(1,0,{do:"tap",text:"x"});fs.writeFileSync(process.argv[2],JSON.stringify(s));' "$FX/sampleappa.video-script.json" "$WORK/bad.json"
out="$(node "$VID" "$WORK/bad.json" --validate 2>&1)"; rc=$?
case "$rc:$out" in 2:*"step 2"*'"do" must be one of'*) ok "V2 an unknown step is refused with its number" ;; *) bad "V2 rc=$rc $out" ;; esac

# V3: the password never reaches the output, also when the script points at a password file.
printf 'Secret-Value-For-Fixture-123\n' > "$WORK/pw"
node -e 'const fs=require("fs");const s=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));s.password={file:process.argv[3]};fs.writeFileSync(process.argv[2],JSON.stringify(s));' "$FX/sampleappa.video-script.json" "$WORK/pw.json" "$WORK/pw"
out="$(node "$VID" "$WORK/pw.json" --validate 2>&1)"
case "$out" in *Secret-Value-For-Fixture*) bad "V3 password printed" ;; *) ok "V3 password not printed" ;; esac

# V4: no video before the pre-judge gate (build-judge.md). The refusal comes before Playwright is even looked up.
VP="$WORK/vp"; mkdir -p "$VP/bin" "$VP/docs/progress" "$VP/docs/judge/video"; cp "$VID" "$VP/bin/"; : > "$VP/bin/mendix-gate.sh"
cp "$FX/sampleappa.video-script.json" "$VP/docs/judge/video/script.json"
may() { node -e 'const p=require("path"),v=require(process.argv[1]+"/bin/judge-video.js");process.stdout.write(v.notYet(process.argv[1],p.join(process.argv[1],"docs/judge/video/script.json"))||"may record")' "$VP"; }
is() { case "$(may)" in "$2"*) ok "$1" ;; *) bad "$1: $(may)" ;; esac; }
out="$(node "$VP/bin/judge-video.js" "$VP/docs/judge/video/script.json" 2>&1)"; rc=$?
case "$rc:$out" in 2:*REFUSED*"no pre-judge line"*) ok "V4 no pre-judge line: refused, exit 2" ;; *) bad "V4 rc=$rc $out" ;; esac
node "$VP/bin/judge-video.js" "$VP/docs/judge/video/script.json" --validate >/dev/null 2>&1 && ok "V4 --validate is not refused" || bad "V4 --validate refused"
printf 'pre-judge: works 9 of 9, ui 16 of 20, testing 3 of 3, 0 P1, commit 1a2b3c4\n' > "$VP/docs/progress/STAGE6-CLOSE.md"; is "V4 ui 16 of 20: refused" "the pre-judge line in"
printf 'pre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 0 P1, commit 1a2b3c4\n' > "$VP/docs/progress/STAGE6-CLOSE.md"; is "V4 a commit this repository does not have: refused, says how to deepen" "the pre-judge line in docs/progress/STAGE6-CLOSE.md does not pass: its commit 1a2b3c4 is not in this repository (a shallow clone? git fetch --unshallow)"
vg() { git -C "$VP" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
mkdir -p "$VP/app"; echo model > "$VP/app/App.mpr"; vg init -q; vg add -A; vg commit -qm release
printf 'pre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 0 P1, commit %s\n' "$(vg rev-parse --short HEAD)" > "$VP/docs/progress/STAGE6-CLOSE.md"
vg add -A; vg commit -qm docs; is "V4 control: a passing line on the release commit, docs committed since, may record" "may record"
echo changed > "$VP/app/App.mpr"; is "V4 app changed and not committed: refused" "the pre-judge line in docs/progress/STAGE6-CLOSE.md does not pass: the app was rebuilt since"
vg commit -qam fix; is "V4 app rebuilt since the pre-judge: refused" "the pre-judge line in docs/progress/STAGE6-CLOSE.md does not pass: the app was rebuilt since"
PJ="$(sed -n 's/^pre-judge:.*commit //p' "$VP/docs/progress/STAGE6-CLOSE.md")"; FIX="$(vg rev-parse --short HEAD)"
printf 're-run: full %s, fix %s (local: a label), ran T-12, commit %s\n' "$PJ" "$FIX" "$FIX" >> "$VP/docs/progress/STAGE6-CLOSE.md"; is "V4 that fix on a re-run line: may record" "may record"
cp "$VP/docs/progress/STAGE6-CLOSE.md" "$WORK/close.ok"   # the same line, but its full run is the fix itself: that fix is not after it
sed "s/re-run: full $PJ,/re-run: full $FIX,/" "$WORK/close.ok" > "$VP/docs/progress/STAGE6-CLOSE.md"; is "V4 the full run's own commit listed as a fix: refused" "the pre-judge line in docs/progress/STAGE6-CLOSE.md does not pass: the app was rebuilt since"
cp "$WORK/close.ok" "$VP/docs/progress/STAGE6-CLOSE.md"
echo again > "$VP/app/App.mpr"; is "V4 a change after the re-run line: refused" "the pre-judge line in docs/progress/STAGE6-CLOSE.md does not pass: the app was rebuilt since"; vg commit -qam fix2
rm "$VP/docs/progress/STAGE6-CLOSE.md"; cp "$FX/sampleappa.judge.json" "$VP/docs/judge/judge.json"
vg add -A; vg commit -qm merged
is "V4 an older judge's report (captured judge.json) merged into the build: refused" "no pre-judge line"
node -e 'const fs=require("fs"),f=process.argv[1],j=JSON.parse(fs.readFileSync(f,"utf8"));j.commit=process.argv[2];fs.writeFileSync(f,JSON.stringify(j))' "$VP/docs/judge/judge.json" "$(vg rev-parse HEAD)"
is "V4 the judge of this commit, ui/works/testing graded: may record" "may record"
rm "$VP/docs/judge/judge.json"; printf '# P\n\nBuild type: poc\n' > "$VP/PROJECT.md"; is "V4 a POC has no Stage 6 gate: may record" "may record"

# A1: the port/password block is written once and replaced on a second write; the package's own lines stay.
APP="$TK/project-bin/judge-app.sh"
cp "$FX/sampleappb-package-Default.conf" "$WORK/Default.conf"
sh "$APP" conf "$WORK/Default.conf" 41001 41002 pw-one
sh "$APP" conf "$WORK/Default.conf" 42001 42002 pw-two
blocks="$(grep -c '^# >>> judge-app' "$WORK/Default.conf")"
[ "$blocks" = 1 ] && ok "A1 one judge block after two writes" || bad "A1 $blocks judge blocks"
grep -q '^runtime.http.port = 42001$' "$WORK/Default.conf" && ! grep -q 41001 "$WORK/Default.conf" && ok "A1 the second write wins" || bad "A1 ports"
awk '/^# >>> judge-app/{s=1} !s{print} /^# <<< judge-app/{s=0}' "$WORK/Default.conf" | cmp -s - "$FX/sampleappb-package-Default.conf" \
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

# A4-A6: process control on real processes. The package is the captured Default.conf plus a stand-in bin/start
# (serves HTTP on the configured port and logs the runtime's start line), so the 370 MB runtime is not needed;
# the logic under test is which processes start and stop touch. Linux (/proc) or `ps -o pgid`.
. "$TK/bin/lib/portable.sh"; PY="$(resolve_py)" || PY=""
if [ -n "$PY" ] && command -v curl >/dev/null && command -v zip >/dev/null; then
  P="$WORK/proj"; mkdir -p "$P/bin" "$WORK/pkg/bin" "$WORK/pkg/etc/configurations" "$WORK/jdk/bin"
  cp "$APP" "$TK/project-bin/mendix-java.sh" "$TK/project-bin/mendix-bin.sh" "$P/bin/"
  cp "$FX/sampleappb-package-Default.conf" "$WORK/pkg/etc/configurations/Default.conf"
  { echo '#!/bin/sh'
    echo "port=\$(sed -n 's/^runtime.http.port = //p' etc/configurations/Default.conf | tail -1)"
    printf 'exec "%s" server.py "$port"\n' "$PY"; } > "$WORK/pkg/bin/start"
  # The start line comes once the port is bound, as the runtime writes it. `echo; python -m http.server` wrote it first,
  # then http.server looked up the machine's name before listening: seconds on macOS, longer than judge-app waits.
  cat > "$WORK/pkg/server.py" <<'PYEOF'
import http.server, sys
class S(http.server.HTTPServer):
    def server_bind(self):  # without the name lookup
        self.socket.bind(self.server_address); self.server_name, self.server_port = self.server_address
s = S(('127.0.0.1', int(sys.argv[1])), http.server.SimpleHTTPRequestHandler)
print('Core: Mendix Runtime successfully started, the application is now available.', flush=True)
s.serve_forever()
PYEOF
  chmod +x "$WORK/pkg/bin/start"; printf '#!/bin/sh\necho "openjdk version \"21.0.1\""\n' > "$WORK/jdk/bin/java"; chmod +x "$WORK/jdk/bin/java"
  (cd "$WORK/pkg" && zip -qr "$WORK/fake.zip" .)
  export MENDIX_JAVA_HOME="$WORK/jdk" MXTK_JAVA_MAJOR=21 JUDGE_APP_WAIT=30
  up() { curl -s -o /dev/null -w '%{http_code}' -m 3 "$(sed -n 's/^BASE=//p' "$1/.judge-app")/" 2>/dev/null; }
  sh "$P/bin/judge-app.sh" start "$WORK/fake.zip" "$WORK/run1" > "$WORK/a4.out" 2>&1
  sh "$P/bin/judge-app.sh" start "$WORK/fake.zip" "$WORK/run10" >> "$WORK/a4.out" 2>&1
  if [ "$(up "$WORK/run1")" = 200 ] && [ "$(up "$WORK/run10")" = 200 ]; then
    sh "$P/bin/judge-app.sh" stop "$WORK/run1" >/dev/null 2>&1
    [ "$(up "$WORK/run1")" != 200 ] && [ "$(up "$WORK/run10")" = 200 ] && ok "A4 stop run1 stops run1 only (run10 still serves)" || bad "A4 run1=$(up "$WORK/run1") run10=$(up "$WORK/run10")"
    # a relative run-dir, started and stopped from its parent: the runtime stops, the calling shell survives
    (cd "$WORK" && sh "$P/bin/judge-app.sh" start "$WORK/fake.zip" run >/dev/null 2>&1)
    r200="$(up "$WORK/run")"
    (cd "$WORK" && sh "$P/bin/judge-app.sh" stop run >/dev/null 2>&1); alive=$?
    [ "$r200" = 200 ] && [ "$(up "$WORK/run")" != 200 ] && [ "$alive" = 0 ] && [ "$(up "$WORK/run10")" = 200 ] \
      && ok "A5 relative run-dir: started, stopped, caller and run10 untouched" || bad "A5 up=$r200 after=$(up "$WORK/run") rc=$alive run10=$(up "$WORK/run10")"
    # stop called from INSIDE the run-dir: the runtime stops, the calling shell (cwd = run-dir) survives
    sh "$P/bin/judge-app.sh" start "$WORK/fake.zip" "$WORK/run" >/dev/null 2>&1
    out="$(cd "$WORK/run" && sh "$P/bin/judge-app.sh" stop . >/dev/null 2>&1; echo caller-alive)"
    [ "$out" = caller-alive ] && [ "$(up "$WORK/run")" != 200 ] && ok "A5 stop from inside the run-dir: runtime stopped, caller alive" || bad "A5 inside: '$out' up=$(up "$WORK/run")"
    # a recorded PID that is not this run-dir's runtime (reused, or edited) is never signalled
    sleep 300 & foreign=$!
    sed -i.bak "s/^PID=.*/PID=$foreign/" "$WORK/run10/.judge-app"
    sh "$P/bin/judge-app.sh" stop "$WORK/run10" >/dev/null 2>&1
    kill -0 "$foreign" 2>/dev/null && ok "A6 a PID outside the run-dir is not signalled" || bad "A6 foreign pid killed"
    kill "$foreign" 2>/dev/null; mv "$WORK/run10/.judge-app.bak" "$WORK/run10/.judge-app"
    sh "$P/bin/judge-app.sh" stop "$WORK/run10" >/dev/null 2>&1
    [ "$(up "$WORK/run10")" != 200 ] && ok "A6 run10 stops on its own PID" || bad "A6 run10 still up"
  else bad "A4 stand-in runtimes did not start: run1=$(up "$WORK/run1") run10=$(up "$WORK/run10")"; cat "$WORK/a4.out" "$WORK"/run1*/judge-app.log; fi
  unset MENDIX_JAVA_HOME MXTK_JAVA_MAJOR JUDGE_APP_WAIT
  # A7: the JDK found by the /usr/lib/jvm scan (no MENDIX_JAVA_HOME, as a fresh machine has it). resolve_java's loop
  # variable was the global `d`, so start unzipped the package into the JDK folder (3 field builds; the workaround was
  # MENDIX_JAVA_HOME, which A4-A6 set and so never saw it). Both layouts: the major (21) comes from the cache beside
  # <root>/X.mpr and <root>/app/X.mpr, so the scan only finds the stub JDK when the layout is read.
  for lay in root app; do
    rm -rf "$WORK/jvm"; mkdir -p "$WORK/jvm/jdk-21/bin"
    { echo '#!/bin/sh'; echo "echo 'openjdk version \"21.0.1\" 2023-10-17' >&2"; } > "$WORK/jvm/jdk-21/bin/java"; chmod +x "$WORK/jvm/jdk-21/bin/java"
    Q="$WORK/proj-$lay"; m="$Q"; [ "$lay" = app ] && m="$Q/app"
    mkdir -p "$Q/bin" "$m/.mendix-serve"; cp "$P/bin/"*.sh "$Q/bin/"; : > "$m/X.mpr"; sleep 1; echo 21 > "$m/.mendix-serve/java-major"
    out="$(env -u MENDIX_JAVA_HOME -u JAVA_HOME -u JAVA_HOME_21_X64 -u MXTK_JAVA_MAJOR -u MENDIX_PROJECT MXTK_JVM_DIR="$WORK/jvm" \
      MXTK_JAVA_HOME_BIN=false HOME="$WORK" JUDGE_APP_WAIT=30 sh "$Q/bin/judge-app.sh" start "$WORK/fake.zip" "$WORK/run-$lay" 2>&1 </dev/null)"
    if [ -f "$WORK/run-$lay/etc/configurations/Default.conf" ] && [ -f "$WORK/run-$lay/.judge-app" ] \
       && [ ! -e "$WORK/jvm/jdk-21/etc" ] && [ ! -e "$WORK/jvm/jdk-21/.judge-app" ]; then
      ok "A7 $lay layout, JDK from the jvm scan: package unzipped into the run-dir, JDK folder untouched"
    else bad "A7 $lay layout: run-dir has $(ls -A "$WORK/run-$lay" 2>/dev/null | tr '\n' ' ')· JDK folder has $(ls -A "$WORK/jvm/jdk-21" | tr '\n' ' ')· $(printf '%s' "$out" | head -1)"; fi
    for r in "$WORK/run-$lay" "$WORK/jvm/jdk-21"; do [ -f "$r/.judge-app" ] && sh "$Q/bin/judge-app.sh" stop "$r" >/dev/null 2>&1; done
  done
else echo "  NOT RUN A4-A7: needs Python 3, curl and zip"; fi

# J11-J16: UI check 5 (pairwise against a reference, X2 §6 cap) and demo data under `works` (X2, 2026-12-16), on the captured
# pr-lean2 judge 4 judgement (ui poor through one P1: the CFO's empty inbox) and X2's three pairwise runs.
PJ="$FX/prlean2-judge4.judge.json"
want_line="$(sed -n 2p "$FX/prlean2-judge4.expected")"
out="$(node "$R" "$PJ" --out "$WORK/pj.html" 2>&1)"; rc=$?
[ "$rc" = "$(sed -n 1p "$FX/prlean2-judge4.expected")" ] && case "$out" in "$want_line"*) true ;; *) false ;; esac \
  && ok "J11 captured pr-lean2 judge 4 recomputes: $want_line" || bad "J11 exit $rc: $(printf '%s' "$out" | head -1)"
mkpw() { node -e 'const fs=require("fs"); const j=JSON.parse(fs.readFileSync(process.argv[1])); const r=JSON.parse(process.argv[3]);
  if (r) j.pairwise={reference:"ham-build-purchase-requests-lean@87146bf", runs:r};
  if (process.argv[4]==="works") { j.findings.forEach(f=>{ if (/CFO/.test(f.title)) f.aspect="works"; }); j.aspects.find(a=>a.id==="ui").grade="good"; }
  fs.writeFileSync(process.argv[2], JSON.stringify(j));' "$PJ" "$WORK/pj-$1.json" "$2" "${3:-}"; }
X2='[{"build":12,"reference":1,"tie":3},{"build":11,"reference":3,"tie":2},{"build":10,"reference":4,"tie":2}]'
X2R='[{"build":1,"reference":12,"tie":3},{"build":3,"reference":11,"tie":2},{"build":4,"reference":10,"tie":2}]'
mkpw won "$X2"
out="$(node "$R" "$WORK/pj-won.json" --out "$WORK/pj-won.html" 2>&1)"; rc=$?
[ "$rc" = 1 ] && printf '%s' "$out" | grep -q '· ui poor,' && grep -q 'visual better — won 3, lost 0 of 3 runs' "$WORK/pj-won.html" \
  && ok "J12 pairwise better (X2: won 3 of 3) never lifts a grade: the ui P1 still caps ui at poor" || bad "J12 exit $rc: $out"
mkpw works null works
out="$(node "$R" "$WORK/pj-works.json" --out "$WORK/pj-works.html" 2>&1)"
printf '%s' "$out" | grep -q '1 P1, .* ui good, .* works poor' && ok "J13 the demo-data P1 filed under works (rubric): the ui ceiling allows good, works poor" || bad "J13: $out"
mkpw worse "$X2R" works
out="$(node "$R" "$WORK/pj-worse.json" --out "$WORK/pj-worse.html" 2>&1)"
printf '%s' "$out" | grep -q '· ui fair (capped from good)' && grep -q 'pairwise visual worse' "$WORK/pj-worse.html" \
  && ok "J14 pairwise worse (reference won 3 of 3): ui good capped at fair" || bad "J14: $out"
mkpw same '[{"build":12,"reference":1,"tie":3},{"build":3,"reference":11,"tie":2},{"build":5,"reference":5,"tie":6}]' works
out="$(node "$R" "$WORK/pj-same.json" --out "$WORK/pj-same.html" 2>&1)"
printf '%s' "$out" | grep -q '· ui good,' && grep -q 'visual same' "$WORK/pj-same.html" && ok "J15 pairwise split (1 won, 1 lost, 1 tied): visual same, ui good stands" || bad "J15: $out"
mkpw bad '[{"build":12,"reference":1,"tie":3}]'
node "$R" "$WORK/pj-bad.json" --out "$WORK/pj-bad.html" >/dev/null 2>&1; [ $? = 2 ] && ok "J16 pairwise with 1 run instead of 3: invalid, exit 2" || bad "J16 not refused"

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
