#!/usr/bin/env bash
# Usage: bash tests/wave2/test-module-layout.sh project-bin/mendix-gate.sh
#
# The microflows and nanoflows a module added or gave other steps get Studio Pro's auto layout (mendix-gate.sh layout <M> --changed) before
# the tests of the module close (journeys-run.js --module) and before the release package; every other flow stays where a person put
# it, and whatever goes wrong, the model is as it was. Golden input: units of a real app and the answers of the real CLI and server
# (fixtures/auto-layout/changed, CAPTURE.md); the CLI and the server are stand-ins that write those captured files.
# Both layouts (.mpr at the root, under app/), a folder with a space. The real CLI and server: MENDIX_LIVE=1.
set -uo pipefail
SUT="${1:?usage: test-module-layout.sh /path/to/project-bin/mendix-gate.sh}"; case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
PB="$(cd "$(dirname "$SUT")" && pwd)"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures"; export LX="$FX/auto-layout/changed"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/module-layout.XXXXXX")" || exit 2; trap 'rm -rf "${WORK:?}"' EXIT
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1 PYTHONDONTWRITEBYTECODE=1 TMPDIR="$WORK/tmp"; mkdir -p "$TMPDIR"
git config --global user.name t; git config --global user.email t@example.com; git config --global init.defaultBranch main; git config --global core.autocrlf false
unset MENDIX_ENGINE MENDIX_METAMODEL MENDIX_PROJECT MXTK_LAYOUT_FOR BASE 2>/dev/null
PY=""; for c in "${PYTHON:-}" python3 python; do  # portability-ok: interpreter probe
  [ -n "$c" ] && "$c" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1 && { PY="$c"; break; }
done
PASS=0; FAIL=0; out=""; rc=0
t() { local n="$1"; shift; if "$@"; then PASS=$((PASS+1)); echo "  ok   $n"; else FAIL=$((FAIL+1)); echo "  FAIL $n"; printf 'rc=%s %s\n' "$rc" "$out" | head -14 | sed 's/^/       /'; fi; }
has() { case "$out" in *"$1"*) return 0 ;; esac; return 1; }
STEPS=mprcontents/50/db/50db5bcd-ca01-435e-a166-0fd43f7ecbe8.mxunit; NAN=mprcontents/73/76/7376c054-5e14-4f32-a1f3-23ace9c94f72.mxunit
WORDS=mprcontents/fb/79/fb79f06d-efc8-45c6-a24a-52a13b6d6c74.mxunit
GL=docs/progress/GATE-LOG.tsv; export RL_SET="$WORK/set" RL_LOG="$WORK/log"

# the CLI. `script run` keeps the script it got and writes the captured laid-out files; set/run says otherwise: errors, crash
cat > "$WORK/mendix-linux" <<'S'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$LX/../../cli-0.9/help.txt" ;; "--version "*) cat "$LX/../../cli-0.9/version.txt" ;;
  "app check") echo check >> "$RL_LOG"; [ ! -e "$RL_SET/second" ] || echo second >> "$3"; [ ! -e "$RL_SET/stop" ] || kill -TERM "$(cat "$RL_SET/stop")"; r=$(sed -n 1p "$RL_SET/check" 2>/dev/null); sed -i.bak 1d "$RL_SET/check" 2>/dev/null; cat "$LX/../../cli-0.9/check-pass.txt"; exit "${r:-0}" ;;
  "app build") echo build >> "$RL_LOG"; exit 9 ;;
  "script run") cat > "$RL_LOG.scm"; echo run >> "$RL_LOG"; a=$(dirname "$3")
    case "$(cat "$RL_SET/run" 2>/dev/null)" in
      errors) cat "$LX/../run-errors-not-saved.txt"; exit 0 ;;
      crash) echo half > "$a/mprcontents/50/db/50db5bcd-ca01-435e-a166-0fd43f7ecbe8.mxunit"; echo half > "$3"; echo "Unhandled exception"; exit 70 ;;
    esac
    cp -R "$LX/laid/mprcontents" "$a/"; echo saved >> "$3"; cat "$LX/run.txt" ;;
esac
S
chmod +x "$WORK/mendix-linux"; export MENDIX_BIN="$WORK/mendix-linux"
gl() { cut -f2-4 "$d/$GL" | sed 1d | tr '\t\n' ' ,'; }
mk() {  # mk <name> <dir of the .mpr>: the hand-arranged app, the module's brief, then its rows: saved, checked and committed
  d="$WORK/$1"; A="$2"; RL_SET="$d.set"; mkdir -p "$RL_SET" "$d/bin" "$d/$A" "$d/tests" "$d/docs/progress" "$d/architecture/modules/MyFirstModule"
  for f in mendix-bin.sh mendix-java.sh mendix-gate.sh model-impact.py layout-app.scm journeys-run.js journeys-lib.js test-guard.js; do cp "$PB/$f" "$d/bin/"; done
  printf '#!/bin/sh\n[ ! -e "$RL_SET/early" ] || echo early >> "%s/App.mpr"\nexit 3\n' "$d/$A" > "$d/bin/mendix-serve.sh"; chmod +x "$d/bin/mendix-serve.sh"
  cp -R "$LX/base/." "$d/$A/"; echo "# P" > "$d/PROJECT.md"; printf '| Id | Module | Kind | Run |\n|---|---|---|---|\n| P-01 | MyFirstModule | health | `echo test >> "$RL_LOG"` |\n' > "$d/docs/progress/TEST-PLAN.md"
  M="${A#.}"; M="${M:+$M/}"; git -C "$d" init -q; save base; echo b > "$d/architecture/modules/MyFirstModule/module-brief.md"; save brief
  cp -R "$LX/edited/mprcontents" "$d/$A/"
  find "$d/$A" \( -name '*.mpr' -o -name '*.mxunit' \) -exec touch -t 202612010000 {} +; sh "$d/bin/mendix-gate.sh" check 1 >/dev/null 2>&1; save rows; : > "$RL_LOG"
}
save() { git -C "$d" add -A; git -C "$d" commit -qm "$1"; }
lay() { out="$(sh "$d/bin/mendix-gate.sh" layout "${1:-MyFirstModule}" --changed 2>&1)"; rc=$?; }
close() { out="$(cd "$d" && node bin/journeys-run.js --module MyFirstModule 2>&1)"; rc=$?; }
is() { cmp -s "$d/$A/$2" "$LX/$1/$2"; }   # is <stage> <file>
tidy() { [ -z "$(ls "$TMPDIR" | grep layout)" ]; }
same() { [ -z "$(git -C "$d" status --porcelain -- "${M}App.mpr" "${M}mprcontents")" ] && tidy; }
notes() { printf '%s\n' "$out" | grep -c 'NOTE: auto layout'; }

for A in . app; do
  echo "== .mpr in $A =="
  mk "p $A" "$A"
  if command -v node >/dev/null 2>&1; then close
    t "the module close lays out first, checks once, then tests" eval '[ $rc = 0 ] && has "GATE layout PASS: 2 of 3 new or changed flow(s) moved" && [ "$(tr "\n" " " < "$RL_LOG")" = "run check test " ] && has "module-close MyFirstModule: 1 of 1"'
  else lay; fi
  t "only the new flow, the microflow and the nanoflow with another step went to the layout" grep -qF "(define la-only '(MyFirstModule.ACT_New MyFirstModule.ACT_Steps MyFirstModule.NAN_Count ))" "$RL_LOG.scm"
  t "they are laid out; the flow with only another text keeps its places" eval 'is laid $STEPS && is laid $NAN && is edited $WORDS && tidy'
  t "gate log: the layout and its one check" eval '[ "$(gl)" = "1 check PASS,MyFirstModule layout PASS,MyFirstModule check PASS," ]'
  : > "$RL_LOG"; lay; t "again: not a word, no call of the CLI" eval '[ $rc = 0 ] && [ -z "$out" ] && [ ! -s "$RL_LOG" ]'
  lay all; t "all, right after it: the same" eval '[ $rc = 0 ] && [ -z "$out" ] && [ ! -s "$RL_LOG" ]'

  mk "off $A" "$A"; echo '- **Auto layout:** off' >> "$d/PROJECT.md"; lay
  t "Auto layout: off in PROJECT.md: no run, no word" eval '[ $rc = 0 ] && [ -z "$out" ] && [ ! -s "$RL_LOG" ]'
  mk "err $A" "$A"; echo errors > "$RL_SET/run"; lay
  t "the layout run leaves errors: one NOTE, model as it was" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && same'
  mk "crash $A" "$A"; echo crash > "$RL_SET/run"; lay
  t "the CLI dies with half a file written: put back, one NOTE" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && same'
  mk "chk $A" "$A"; printf '1\n0\n' > "$RL_SET/check"; lay
  t "the check fails after the layout: put back, checked again" eval '[ $rc = 0 ] && has "the check did not pass after it" && same && [ "$(gl)" = "1 check PASS,MyFirstModule layout PASS,MyFirstModule check FAIL,MyFirstModule check PASS," ]'
  mk "bad $A" "$A"; echo 1 > "$RL_SET/check"; sh "$d/bin/mendix-gate.sh" check 2 >/dev/null 2>&1; : > "$RL_LOG"; lay; t "the newest check of this model failed: no layout, one NOTE" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && has "the last check of this model failed" && [ ! -s "$RL_LOG" ]'
  mk "two $A" "$A"; echo 1 > "$RL_SET/check"; : > "$RL_SET/second"; lay
  t "a second script wrote the model during that check: nothing put back, one NOTE" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && has "newer change, so nothing was undone" && is laid $STEPS && [ "$(tail -1 "$d/$A/App.mpr")" = second ] && tidy'
done
stopped() { sh -c 'echo $$ > "$RL_SET/$2"; exec sh "$1" layout MyFirstModule --changed' x "$d/bin/mendix-gate.sh" "${1:-stop}" > "$WORK/o" 2>&1; rc=$?; out="$(cat "$WORK/o")"; }
mk stop app; stopped; t "stopped during the check: the model is put back" eval '[ $rc = 130 ] && same'
mk stop2 app; : > "$RL_SET/second"; stopped
t "stopped, and a second script wrote the model: nothing put back, said" eval '[ $rc = 130 ] && has "nothing was undone" && is laid $STEPS && [ "$(tail -1 "$d/app/App.mpr")" = second ] && tidy'

mkdir "$WORK/path"; printf '#!/bin/sh\n"%s" "$@"; r=$?\ncase "$2" in */layout-before.*) [ ! -e "$RL_SET/back" ] || kill -TERM "$(cat "$RL_SET/back")" ;; esac; exit $r\n' "$(command -v cp)" > "$WORK/path/cp"; chmod +x "$WORK/path/cp"
mk stop3 app; printf '1\n0\n' > "$RL_SET/check"; PATH="$WORK/path:$PATH" stopped back
t "a signal after each file put back: every file is put back all the same" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && same'
mk early app; : > "$RL_SET/early"; lay
t "the model changed between the copy and the layout: no layout, one NOTE" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && has "the model changed just now" && [ ! -s "$RL_LOG" ] && is edited $STEPS && tidy'

echo "== Stage 6: the release build =="
mk rel app; lay; save laid; : > "$RL_LOG"; build() { out="$(MXTK_WARM_BUILD=0 sh "$d/bin/mendix-gate.sh" build release 2>&1)"; }
build; t "nothing changed since the last layout: straight to the build" eval '[ "$(cat "$RL_LOG")" = build ]'
cp "$LX/base/$STEPS" "$d/app/$STEPS"; save fix; : > "$RL_LOG"; build
t "a fix gave one flow other steps: that one is laid out before the build" eval '[ "$(tr "\n" " " < "$RL_LOG")" = "run check build " ] && grep -qF "(define la-only '"'(MyFirstModule.ACT_Steps ))"'" "$RL_LOG.scm"'
t "that fix was not checked before: the log says so" eval 'case "$(gl)" in *"release layout PASS, with model changes not checked before,release check PASS,"*) true ;; *) false ;; esac'
mk nolog app; build
t "a committed app with no earlier layout: straight to the build, the model unchanged" eval '[ "$(cat "$RL_LOG")" = build ] && has "no earlier layout is known" && same'
mk onlyall app; lay all
t "a module that closes with all alone: its brief is the base" eval '[ $rc = 0 ] && has "GATE layout PASS: 2 of 3" && is laid $STEPS'
mk judged app; printf -- '- pre-judge: works 9 of 9, commit 1a2b3c4\n' > "$d/docs/progress/STAGE6-CLOSE.md"; lay; a="$(notes)"; lay all; b="$(notes)"; build
t "a pre-judge line: no layout for a module, for all or for the release" eval '[ "$a$b$(notes)" = 111 ] && has "the pre-judge was done" && [ "$(cat "$RL_LOG")" = build ] && same'
mk plain app; out="$(MXTK_WARM_BUILD=0 sh "$d/bin/mendix-gate.sh" build 1 2>&1)"; t "a build that is no release: no layout" eval '[ "$(cat "$RL_LOG")" = build ]'

echo "== what it must not touch, and what it cannot know =="
changed() { out="$("$PY" "$d/bin/model-impact.py" flows-changed "$d/app" "$d" "$1" 2>&1)"; rc=$?; }
names() { [ $rc = 0 ] && [ "$(printf '%s\n' "$out" | cut -f1 | tr '\n' ' ')" = "$1" ]; }
mk moved app; cp -R "$LX/base/." "$d/app/"   # a person drags one step: the same length, another place
"$PY" - "$d/app/$STEPS" <<'P'
import sys; p = sys.argv[1]; b = open(p, 'rb').read(); assert b.count(b'150;207') == 1; open(p, 'wb').write(b.replace(b'150;207', b'155;203'))
P
changed MyFirstModule; t "a step a person moved is no change of the flow (the new flow alone is listed)" names "MyFirstModule.ACT_New "
mk plan app; (cd "$d" && rm -rf .git architecture && git init -q && git add bin && git commit -qm kit && git add -A && git commit -qm app)
changed MyFirstModule; t "no brief, no earlier layout: nothing, with the reason" eval '[ $rc = 2 ] && has "no start of this work is known"'
echo p > "$d/docs/light-plan.md"; save plan; cp "$LX/base/$STEPS" "$d/app/$STEPS"
changed MyFirstModule; t "small-app mode counts from its plan" names "MyFirstModule.ACT_Steps "
mk late app; (cd "$d" && rm -rf .git && git init -q && git add architecture && git commit -qm brief && git add -A && git commit -qm app)
changed MyFirstModule; t "an app that came in after the brief: its flows are not new" names " "
mk whole app; (cd "$d" && rm -rf .git && git init -q && mkdir -p architecture/modules/Orders && mv architecture/modules/MyFirstModule/* architecture/modules/Orders/ && rmdir architecture/modules/MyFirstModule && git add architecture && git commit -qm brief && mkdir -p app/mprcontents/00 && echo x > app/mprcontents/00/x && git add app/mprcontents/00 && git commit -qm first && git add -A && git commit -qm import)
: > "$d/docs/progress/TEST-PLAN.md"; changed Orders
t "a module that came in whole and no brief or test names: left alone, by name" eval 'has "left alone: MyFirstModule" && ! has ACT_'
mk nohead app; rm -rf "$d/.git"; (cd "$d" && git init -q && git add bin && git commit -qm kit); lay
t "a model no commit holds yet: nothing, said once" eval '[ $rc = 0 ] && has "no commit holds this model yet" && [ ! -s "$RL_LOG" ]'
mk lock app; echo "{\"ProcessId\": $$, \"MachineName\": \"$(uname -n)\"}" > "$d/app/App.mpr.lock"; lay
t "Studio Pro has the app open: no run, said once" eval '[ $rc = 0 ] && has "another program has the app open" && [ ! -s "$RL_LOG" ]'
mk old app; sed -i.bak "s/'@@FLOWS@@/#f/" "$d/bin/layout-app.scm"; lay
t "an older layout script, which would move every flow: not run" eval '[ $rc = 0 ] && has "older" && [ ! -s "$RL_LOG" ]'
if command -v node >/dev/null 2>&1; then
  mk oldgate app; sed -i.bak 's/^do_layout_changed()/x()/' "$d/bin/mendix-gate.sh"; close
  t "an older gate, which would take --changed for a row: not called" eval '[ $rc = 0 ] && [ "$(cat "$RL_LOG")" = test ]'
  mk busy app; L="$(node -e 'console.log(require(process.argv[1]).runLockFile(process.argv[2], "http://other"))' "$d/bin/test-guard.js" "$d")"; echo $$ > "$L"; lay
  t "a journeys run of this project is going: no layout, one NOTE" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && has "a test run is using the app (pid $$)" && [ ! -s "$RL_LOG" ] && same'
  rm -f "$L"
fi

echo "== with the MCP server up: through it =="
serve() {
  printf '#!/bin/sh\nexit 0\n' > "$d/bin/mendix-serve.sh"; echo 1 > "$RL_SET/rev"
  cat > "$d/bin/mcp-call.py" <<'P'
import os, shutil, sys   # answers with the captures; only the revision numbers of (apps) are its own
fx, app, st, a = os.environ['LX'], os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'app'), os.environ['RL_SET'], sys.argv[1:]
def text(f):
    with open(f) as h: return h.read()
def cap(n): print(text(os.path.join(fx, 'srv-%s.txt' % n)))
def flag(n): return os.path.exists(os.path.join(st, n))
def rev(n):
    with open(os.path.join(st, 'rev'), 'w') as h: h.write(str(n))
def put(stage):
    top = os.path.join(fx, stage)
    for d, _, fs in os.walk(top):
        for f in fs: shutil.copyfile(os.path.join(d, f), os.path.join(app, os.path.relpath(os.path.join(d, f), top)))
with open(os.environ['RL_LOG'], 'a') as h: h.write('mcp %s\n' % a[1])
if a[1] == '(apps)':
    r = text(os.path.join(st, 'rev')).strip(); s = text(os.path.join(fx, 'srv-apps.txt')); s = s[:s.index('(revisions')] + '(revisions %s %s)' % (r, r) + s[s.index(')', s.index('(revisions')) + 1:]
    print(s.replace('unsaved #f', 'unsaved #t') if flag('unsaved') else s)
elif a[1] == '--file':
    with open(os.environ['RL_LOG'] + '.scm', 'w') as h: h.write(text(a[2]))
    if flag('nothing'): cap('nothing')
    elif flag('notsaved'): rev(2); cap('notsaved')
    elif flag('slow'): cap('in-progress')
    else: put('laid'); rev(2); cap('moved')
elif a[1] == '(app-status)' and flag('stuck'): cap('in-progress')
elif a[1] == '(app-status)': put('laid'); rev(2); cap('finished')
elif a[1].startswith('(if (= (revision) %s) (list (undo!) ' % text(os.path.join(st, 'rev')).strip()):
    if '(save!)' in a[1]: put('edited')
    rev(1); cap('undone' if '(save!)' in a[1] else 'undone-nosave')
elif flag('lost'): sys.exit(2)
else: cap('moved-on')
P
  cat > "$d/bin/warm-app.sh" <<'S'
#!/bin/sh
echo "warm $1" >> "$RL_LOG"; [ "$1" = check ] || { echo "warm-app: stale"; exit 0; }
[ ! -e "$RL_SET/stop" ] || kill -TERM "$(cat "$RL_SET/stop")"
r=$(sed -n 1p "$RL_SET/warm" 2>/dev/null); sed -i.bak 1d "$RL_SET/warm" 2>/dev/null; [ ! -e "$RL_SET/other" ] || echo 3 > "$RL_SET/rev"
case "${r:-PASS}" in PASS) c=0 ;; FAIL) c=1 ;; *) c=2 ;; esac
printf '%s\t%s\tcheck\t%s\t3\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$2" "${r:-PASS}" >> "$(dirname "$0")/../docs/progress/GATE-LOG.tsv"; exit $c
S
}
calls() { tr '\n' ',' < "$RL_LOG"; }
mk srv app; serve; mkdir "$d/.mendix-serve"; echo x > "$d/.mendix-serve/served-model"; lay
t "one apply that saves itself, the warm check, the running app served again" eval '[ $rc = 0 ] && has "GATE layout PASS: 2 of 3" && [ "$(calls)" = "mcp (apps),mcp --file,warm check,warm status,warm up," ] && is laid $STEPS'
t "its script has no import line and saves only without errors" eval '! grep -q "^(import" "$RL_LOG.scm" && grep -qF "(if (null? la-errors) (save!)" "$RL_LOG.scm"'
mk srv0 app; serve; : > "$RL_SET/nothing"; echo FAIL > "$RL_SET/warm"; g="$(gl)"; lay
t "nothing moved, (revisions 1 1), and a check would fail: no check, no undo, no log row; the new flow is still there" eval '[ $rc = 0 ] && has "already in place" && [ "$(calls)" = "mcp (apps),mcp --file," ] && [ "$(gl)" = "$g" ] && same'
: > "$RL_LOG"; lay; t "and the next time the server is not asked at all" eval '[ -z "$out" ] && [ ! -s "$RL_LOG" ]'
mk srvf app; serve; printf 'FAIL\nPASS\n' > "$RL_SET/warm"; lay
t "the warm check fails: undone and saved in the server, checked again" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && [ "$(calls)" = "mcp (apps),mcp --file,warm check,mcp (if (= (revision) 2) (list (undo!) (save!)) '"'moved-on"'),warm check," ] && is edited $STEPS && tidy'
mk srvo app; serve; echo FAIL > "$RL_SET/warm"; : > "$RL_SET/other"; lay
t "the check fails and somebody changed the model meanwhile: nothing undone, one NOTE" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && has "nothing was undone" && [ "$(cat "$RL_SET/rev")" = 3 ] && is laid $STEPS'
mk srvt app; serve; stopped; t "stopped during the warm check: says the flows are not checked" eval '[ $rc = 130 ] && has "may be laid out and are not checked" && tidy'
mk srvl app; serve; echo FAIL > "$RL_SET/warm"; : > "$RL_SET/other"; : > "$RL_SET/lost"; lay
t "no answer to the undo: said so, not that it was undone or kept" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && has "did not confirm the undo"'
mk srve app; serve; : > "$RL_SET/notsaved"; lay
t "errors, so not saved: the moves are taken out of the server, no save" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && [ "$(calls)" = "mcp (apps),mcp --file,mcp (if (= (revision) 2) (list (undo!) ) '"'moved-on"')," ] && same'
mk srvs app; serve; : > "$RL_SET/slow"; lay
t "a layout longer than one request: waited for, then checked" eval '[ $rc = 0 ] && has "GATE layout PASS: 2 of 3" && [ "$(calls)" = "mcp (apps),mcp --file,mcp (app-status),warm check," ]'
: > "$RL_SET/stuck"; cp "$LX/edited/$STEPS" "$d/app/$STEPS"; rm "$d/docs/progress/LAYOUT-LOG.tsv"; : > "$RL_LOG"; g="$(gl)"; lay
t "one that never ends: said, nothing undone, no log row" eval '[ $rc = 0 ] && [ "$(notes)" = 1 ] && has "still at it" && ! grep -q "undo\|save\|warm" "$RL_LOG" && [ "$(gl)" = "$g" ] && tidy'
mk srvn app; serve; echo FAULT > "$RL_SET/warm"; lay
t "a warm check that cannot run: the check on the saved files decides" eval '[ $rc = 0 ] && is laid $STEPS && grep -qx check "$RL_LOG"'
mk srvu app; serve; : > "$RL_SET/unsaved"; lay
t "unsaved work in the server: not saved by this, said once" eval '[ $rc = 0 ] && has "changes that are not saved" && [ "$(calls)" = "mcp (apps)," ] && same'

if [ "${MENDIX_LIVE:-0}" = 1 ]; then
  echo "== the real CLI and server =="; unset MENDIX_BIN; . "$PB/mendix-bin.sh"; resolve_mendix_bin || true
  if [ -x "${MENDIX:-}" ]; then
    mendix_cmds; d="$WORK/live"; A=app; M=app/; mkdir -p "$d/bin" "$d/architecture/modules/MyFirstModule" "$d/docs/progress"; cp "$PB"/*.* "$d/bin/"; echo '# P' > "$d/PROJECT.md"; cp "$WORK/srv/docs/progress/TEST-PLAN.md" "$d/docs/progress/"
    printf '.mendix-serve/\n.mendix-port\n.mendix-cache/\ndeployment/\n' > "$d/.gitignore"; export MENDIX_MCP_PORT=7463
    "$MENDIX" $MX_CREATE --app-name App --output-dir "$d/app" >/dev/null 2>&1
    r() { "$MENDIX" $MX_RUN "$d/app/App.mpr" -e "$1" >/dev/null 2>&1; }; m() { "$PY" "$d/bin/mcp-call.py" apply "$1" --app App 2>&1; }
    places() { "$MENDIX" $MX_RUN "$d/app/App.mpr" -n --value -e "(map (lambda (o) (cdr (assq 'relativeMiddlePoint (cdr (element o))))) (microflow-objects (ref 'MyFirstModule.$1)))" 2>/dev/null | grep -v '^Picked up' | tail -1; }
    down="(for-each (lambda (f) (for-each (lambda (o) (let ((p (cdr (assq 'relativeMiddlePoint (cdr (element o)))))) (set-properties! o (list (list 'relativeMiddlePoint (car p) (+ 77 (cadr p))))))) (microflow-objects f)))"
    files() { (cd "$d/app" && find App.mpr mprcontents -type f -exec cksum {} + | sort); }
    r "(for-each (lambda (n) (create-microflow! 'MyFirstModule (list 'microflow n '(returns Boolean) '(1 log info \"'X'\" \"a\") '(2 end \"true\")))) '(ACT_Quiet ACT_Steps)) $down (list (ref 'MyFirstModule.ACT_Quiet) (ref 'MyFirstModule.ACT_Steps))) (save!)"
    git -C "$d" init -q; save base; echo b > "$d/architecture/modules/MyFirstModule/module-brief.md"; save brief; q="$(places ACT_Quiet)"
    step="(insert-step! 'MyFirstModule.ACT_Steps 1 2 '(log info \"'X'\" \"b\")) $down (list (ref 'MyFirstModule.ACT_Steps))) (save!)"
    r "$step"; sleep 1; sh "$d/bin/mendix-gate.sh" check 1 >/dev/null 2>&1; lay
    t "L1 no server: a step put into a hand-arranged flow: laid out and checked" eval 'has "GATE layout PASS: 1 of 1" && case "$(places ACT_Steps)" in "((110 130) "*) true ;; *) false ;; esac'
    t "L2 the flow beside it stays where the person put it" eval '[ "${q#((110 207)}" != "$q" ] && [ "$(places ACT_Quiet)" = "$q" ]'
    rm "$d/docs/progress/LAYOUT-LOG.tsv"; s="$(files)"; lay; t "L3 once more: already in place, no file of the model changes" eval 'has "already in place" && [ "$s" = "$(files)" ]'
    save row; bash "$d/bin/mendix-serve.sh" start >/dev/null 2>&1; bash "$d/bin/warm-app.sh" up 2>&1 | tail -1
    m "$step" >/dev/null; bash "$d/bin/warm-app.sh" check 2 >/dev/null 2>&1; close
    t "L4 the server, through the module close: laid out, checked, the app served again, tested" eval '[ $rc = 0 ] && has "GATE layout PASS: 1 of 1" && has "warm-app: applied" && has "module-close MyFirstModule: 1 of 1"'
    t "L5 the app is fresh for the tests" eval 'out="$(bash "$d/bin/warm-app.sh" status 2>&1)"; has "warm-app: fresh"'
    m "(create-microflow! 'MyFirstModule (list 'microflow 'ACT_New '(returns Boolean) '(1 log info \"'X'\" \"a\") '(2 end \"true\"))) (save!)" >/dev/null
    j="$(find "$d/app/javasource" -name '*.java' ! -path '*/proxies/*' | head -1)"; cp "$j" "$WORK/java"; echo 'broken {' >> "$j"; s="$(files)"; lay
    t "L6 a new flow already in place beside a Java mistake: no undo, the flow is still there" eval 'has "already in place" && [ "$s" = "$(files)" ] && [ -n "$(places ACT_New)" ]'
    m "$step" >/dev/null; s="$(files | grep mprcontents)"; lay
    t "L7 a layout that moved a flow, and that mistake fails the check: only the layout is undone" eval 'has "GATE check FAIL" && [ "$(notes)" = 1 ] && [ "$s" = "$(files | grep mprcontents)" ] && [ -n "$(places ACT_New)" ]'
    # another client: the check gate, after it wrote to the model
    mv "$d/bin/warm-app.sh" "$d/bin/warm-real.sh"; printf '#!/bin/sh\n[ "$1" != check ] || "%s" "%s/bin/mcp-call.py" apply "$(cat "%s/other.scm")" --app App >/dev/null\nexec bash "%s/bin/warm-real.sh" "$@"\n' "$PY" "$d" "$WORK" "$d" > "$d/bin/warm-app.sh"
    other="(create-microflow! 'MyFirstModule (list 'microflow 'ACT_NAME '(1 end))) (save!)"; echo "$other" | sed s/NAME/Other/ > "$WORK/other.scm"
    cp "$WORK/java" "$j"; bash "$d/bin/warm-real.sh" check 3 >/dev/null 2>&1; echo 'broken {' >> "$j"; m "$step" >/dev/null; lay
    t "L8 the same, and another client wrote during the check: nothing undone, its flow is there" eval '[ "$(notes)" = 1 ] && has "nothing was undone" && [ -n "$(places ACT_Other)" ] && case "$(places ACT_Steps)" in "((110 130) "*) true ;; *) false ;; esac'
    bash "$d/bin/warm-real.sh" down >/dev/null 2>&1; bash "$d/bin/mendix-serve.sh" stop >/dev/null 2>&1
    echo "$other" | sed s/NAME/Second/ > "$WORK/other.scm"; r "$step"; export REAL="$MENDIX"
    printf '#!/bin/sh\n[ "$1 $2" != "app check" ] || { "$REAL" script run "$3" -e "$(cat "%s/other.scm")" >/dev/null 2>&1; "$REAL" "$@"; exit 1; }\nexec "$REAL" "$@"\n' "$WORK" > "$WORK/mendix-second"; chmod +x "$WORK/mendix-second"
    out="$(MENDIX_BIN="$WORK/mendix-second" sh "$d/bin/mendix-gate.sh" layout MyFirstModule --changed 2>&1)"
    t "L9 no server, and a second script run during a check that fails: nothing put back" eval '[ "$(notes)" = 1 ] && has "nothing was undone" && [ -n "$(places ACT_Second)" ]'
  else echo "  (no mendix CLI: the live part did not run)"; fi
fi
echo "module-layout: $PASS passed, $FAIL failed"; [ "$FAIL" = 0 ]
