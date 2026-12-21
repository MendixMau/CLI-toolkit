#!/usr/bin/env bash
# Usage: bash tests/wave2/test-cli09-gates.sh [toolkit-root]
#
# Mendix CLI 0.9.0-beta in the kit's scripts: project-bin/mendix-bin.sh (mendix_cmds, mendix_version,
# mendix_lock_check, mendix_engine_note) and project-bin/mendix-gate.sh test / build / upgrade, plus row.sh's exit 7.
# A CLI stand-in (named mendix-linux, so the gate skips the JDK lookup) replays the CAPTURED outputs in
# fixtures/cli-0.9/ (CAPTURE.md: field copy of EssentialsBank 2db486e on 0.9.0-beta + MxBuild 11.18.0, and SPIKE-118),
# on both layouts (./ and app/). Offline, ~5 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
[ -f "$TK/project-bin/mendix-gate.sh" ] || TK="$(cd "$(dirname "$0")/../.." && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/cli-0.9"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cli09.XXXXXX")"; trap 'kill "${SPID:-}" 2>/dev/null; rm -rf "$WORK"' EXIT
PASS=0; FAIL=0; cd "$WORK" || exit 2   # the stand-in writes where it is told; never into the caller's tree
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/         /'; }

# The stand-in. CL_HELP / CL_VERSION: which captured --help / --version; CL_BUILD: fail9 | ok | err0 | notc | chost;
# app test picks the capture by the name it is given; app convert records its arguments.
mkdir -p "$WORK/stub"
cat > "$WORK/stub/mendix-linux" <<'STUB'
#!/bin/sh
FX=$CL_FX; W=$CL_WORK
case "$1 ${2:-}" in
  "--help "*) cat "${CL_HELP:-$FX/help.txt}" ;;
  "--version "*) cat "${CL_VERSION:-$FX/version.txt}" ;;
  "app check") cat "$FX/check-pass.txt" ;;
  "app test")
    shift 2; j=""; names=""; while [ $# -gt 0 ]; do case "$1" in --json) j=$2; shift ;; --configuration) echo "cfg=$2" > "$W/test-cfg"; shift ;; *.mpr) ;; *) names="$names $1" ;; esac; shift; done
    case "$names" in
      *TEST_F09_Pass*) cp "$FX/test-pass.json" "$j"; exit 0 ;;
      *Nope*) cat "$FX/test-unknown.txt" >&2; exit 3 ;;
      *Partners*) cat "$FX/test-notests.txt"; exit 0 ;;
      *Locked*) echo "error: The app is already open in another process (1)" >&2; exit 7 ;;
      *Flaky*) if [ ! -e "$W/chost-seen" ]; then : > "$W/chost-seen"; cat "$FX/component-host-fail.txt"; exit 64; fi; cp "$FX/test-pass.json" "$j"; exit 0 ;;
      *) cp "$FX/test-module-fail.json" "$j"; echo "✖ 1 passed · 1 failed · 0 errors"; exit 1 ;;
    esac ;;
  "app build")
    out=$5; d=$(dirname "$out")
    case "${CL_BUILD:-ok}" in
      fail9) cat "$FX/build-fail-log-tail.txt"; cp "$FX/build-fail.errors.json" "$d/app.errors.json"; exit 9 ;;
      err0) echo "BUILD SUCCEEDED"; echo zip > "$out"; cp "$FX/build-fail.errors.json" "$d/app.errors.json"; exit 0 ;;
      notc) cat "$FX/build-no-toolchain.txt" >&2; exit 12 ;;
      chost) if [ ! -e "$W/chost-seen" ]; then : > "$W/chost-seen"; cat "$FX/component-host-fail.txt"; exit 64; fi; echo zip > "$out"; exit 0 ;;
      *) echo "BUILD SUCCEEDED"; echo zip > "$out"; exit 0 ;;
    esac ;;
  "app convert") echo "$*" > "$W/convert-args"; echo "22 warnings, 0 errors, 0 deprecations  (the project's check; it doesn't stop the save)"; echo "Saved 593 units as Mendix 11.18.0, MPR v2"; exit 0 ;;
  "script run") echo "$*" > "$W/run-args"; echo "error: The app at 'x' is already open in another process (4242). Opening an app more than once is not supported" >&2; exit 7 ;;
  "script check") echo "No problems found" ;;
  *) echo "stand-in: $1 ${2:-} not captured" >&2; exit 2 ;;
esac
STUB
chmod +x "$WORK/stub/mendix-linux"
mk() {  # mk <dir of the .mpr, relative to the project>
  rm -rf "$WORK/p" "$WORK"/chost-seen "$WORK"/convert-args "$WORK"/test-cfg "$WORK"/run-args; mkdir -p "$WORK/p/bin" "$WORK/p/$1/mprcontents" "$WORK/p/scripts"
  for f in mendix-gate.sh mendix-bin.sh mendix-java.sh row.sh; do cp "$TK/project-bin/$f" "$WORK/p/bin/"; done
  printf '#!/bin/sh\nexit 3\n' > "$WORK/p/bin/mendix-serve.sh"; chmod +x "$WORK/p/bin/mendix-serve.sh"   # not running
  : > "$WORK/p/$1/App.mpr"; MPRDIR="$WORK/p/$1"
}
G() { mkdir -p "$WORK/tmp"; env -u MENDIX_ENGINE -u MENDIX_METAMODEL TMPDIR="$WORK/tmp" MENDIX_BIN="$WORK/stub/mendix-linux" CL_FX="$FX" CL_WORK="$WORK" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }
glog() { cat "$WORK/p/docs/progress/GATE-LOG.tsv" 2>/dev/null; }

# M: the captured --help/--version are read right (mendix-bin.sh)
mb() { env -u MENDIX_ENGINE -u MENDIX_METAMODEL "$@" MENDIX_BIN="$WORK/stub/mendix-linux" CL_FX="$FX" CL_WORK="$WORK" sh -c '. "$1"; resolve_mendix_bin; mendix_cmds; echo "$MX_FORM|$MX_ENGINE_SEL|$MX_TARGET|$MX_TEST|${MX_ENGINE_IGNORED:-}|$(mendix_version)|${MENDIX_ENGINE:-}"; mendix_engine_note' _ "$TK/project-bin/mendix-bin.sh" 2>&1; }
out="$(mb)"
[ "$(printf '%s\n' "$out" | head -1)" = "groups|app|--target-version|app test||0.9.0-beta|" ] && ok "M1 0.9 --help (lists update): engine follows the app, --target-version, app test; version 0.9.0-beta from 'Mendix CLI 0.9.0-beta (...)'" || bad "M1 0.9" "$out"
out="$(mb MENDIX_ENGINE=11.17)"
case "$out" in *"|11.17|0.9.0-beta|11.17"*"note: MENDIX_ENGINE/MENDIX_METAMODEL=11.17 is ignored by this Mendix CLI"*) ok "M2 0.9 + MENDIX_ENGINE=11.17: kept as MX_ENGINE_IGNORED, one note line names it" ;; *) bad "M2 engine note" "$out" ;; esac
out="$(mb CL_HELP="$FX/help-0.0.11.txt" CL_VERSION="$FX/version-0.0.11.txt" MENDIX_METAMODEL=11.16)"
[ "$(printf '%s\n' "$out" | head -1)" = "groups|env|--to|app test||0.0.11-beta|11.16" ] && ! printf '%s\n' "$out" | grep -q '^note:' \
  && ok "M3 0.0.11 --help: MENDIX_METAMODEL passed on as MENDIX_ENGINE, convert --to, no note; version 0.0.11-beta" || bad "M3 0.0.11" "$out"
out="$(env DENO_NO_UPDATE_CHECK= sh -c '. "$1"; echo "deno=$DENO_NO_UPDATE_CHECK pin=$MXTK_CLI_PIN/$MXTK_ENGINE_PIN"' _ "$TK/project-bin/mendix-bin.sh")"
[ "$out" = "deno=1 pin=0.9.0-beta/11.18" ] && ok "M4 sourcing mendix-bin.sh sets DENO_NO_UPDATE_CHECK=1 and the pins" || bad "M4" "$out"

# L: one writer (mendix_lock_check), with the captured lock file's shape
lk() { sh -c '. "$1"; mendix_lock_check "$2" "${3:-}"; echo "rc=$?"' _ "$TK/project-bin/mendix-bin.sh" "$@" 2>&1; }
mkdir -p "$WORK/l"; : > "$WORK/l/App.mpr"
[ "$(lk "$WORK/l/App.mpr")" = "rc=0" ] && ok "L1 no lock: write allowed" || bad "L1" "$(lk "$WORK/l/App.mpr")"
sleep 60 & SPID=$!
host="$(uname -n | cut -d. -f1)"
sed -e "s/\"ProcessId\":[0-9]*/\"ProcessId\":$SPID/" -e "s/\"MachineName\":\"[^\"]*\"/\"MachineName\":\"$host\"/" "$FX/mpr.lock.json" > "$WORK/l/App.mpr.lock"
[ "$(lk "$WORK/l/App.mpr" "$SPID")" = "rc=0" ] && ok "L2 lock held by our own server's pid: allowed (write through it)" || bad "L2" "$(lk "$WORK/l/App.mpr" "$SPID")"
out="$(lk "$WORK/l/App.mpr" 1)"
case "$out" in *"another writer holds the app"*"process $SPID on $host"*"rc=1") ok "L3 lock held by another live process: refused, names pid and machine" ;; *) bad "L3" "$out" ;; esac
sed -e "s/\"ProcessId\":[0-9]*/\"ProcessId\":999999/" -e "s/\"MachineName\":\"[^\"]*\"/\"MachineName\":\"$host\"/" "$FX/mpr.lock.json" > "$WORK/l/App.mpr.lock"
out="$(lk "$WORK/l/App.mpr")"
case "$out" in *"stale lock"*"rc=0") ok "L4 lock of a dead process on this machine: warned as stale, allowed (the CLI decides)" ;; *) bad "L4" "$out" ;; esac

sed -e "s/\"ProcessId\":[0-9]*/\"ProcessId\":999999/" -e "s/\"MachineName\":\"[^\"]*\"/\"MachineName\":\"crashed-container-7f3a\"/" "$FX/mpr.lock.json" > "$WORK/l/App.mpr.lock"
out="$(lk "$WORK/l/App.mpr")"
case "$out" in *"another writer holds the app"*"on crashed-container-7f3a"*"the lock is stale: delete $WORK/l/App.mpr.lock"*"rc=1") ok "L5 dead pid on another host (a crashed container): refused, and the refusal names the way out (delete the lock)" ;; *) bad "L5" "$out" ;; esac
uhost="$(printf '%s' "$host" | tr '[:lower:]' '[:upper:]')"
sed -e "s/\"ProcessId\":[0-9]*/\"ProcessId\":999999/" -e "s/\"MachineName\":\"[^\"]*\"/\"MachineName\":\"$uhost\"/" "$FX/mpr.lock.json" > "$WORK/l/App.mpr.lock"
out="$(lk "$WORK/l/App.mpr")"
case "$out" in *"stale lock"*"rc=0") ok "L6 dead pid, machine name differing only in case ($uhost): this machine, stale, allowed" ;; *) bad "L6" "$out" ;; esac

for lay in . app; do
  # T: the testflow gate
  mk "$lay"; out="$(G test Catalog.TEST_F09_Pass)"; rc=$?
  [ $rc = 0 ] && case "$out" in "GATE test PASS: 1 passed, 0 failed, 0 errors (Catalog.TEST_F09_Pass, "*) true ;; *) false ;; esac && glog | grep -q $'Catalog.TEST_F09_Pass\ttest\tPASS' \
    && ok "T1[$lay] exit 0, passed 1: PASS, GATE-LOG row" || bad "T1[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(G test Catalog --configuration Field09)"; rc=$?
  [ $rc = 1 ] && case "$out" in *"GATE test FAIL: 1 passed, 1 failed, 0 errors (Catalog"*"failed Catalog.TEST_F09_Fail: Expected 3, got 2"*"assert: Expected 3, got 2"*) true ;; *) false ;; esac \
    && [ "$(cat "$WORK/test-cfg" 2>/dev/null)" = cfg=Field09 ] && ok "T2[$lay] exit 1: FAIL names the failed test and its assertion; --configuration passed on" || bad "T2[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(G test Catalog.TEST_F09_Nope)"; rc=$?
  [ $rc = 2 ] && case "$out" in *"GATE test COULD NOT RUN (exit 3): error: The app has no testflow named 'Catalog.TEST_F09_Nope'"*"never a pass"*) true ;; *) false ;; esac && glog | grep -q $'test\tFAULT' \
    && ok "T3[$lay] exit 3 (unknown testflow): a fault, exit 2" || bad "T3[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(G test Partners)"; rc=$?
  [ $rc = 3 ] && case "$out" in *"GATE test PENDING: no testflow ran (Partners: No testflows found in the app)"*) true ;; *) false ;; esac && glog | grep -q $'test\tPENDING' \
    && ok "T4[$lay] no testflows (exit 0): PENDING, exit 3, never green" || bad "T4[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(G test Flaky)"; rc=$?
  [ $rc = 0 ] && case "$out" in *"Component Host did not start (exit 64); retrying once"*"GATE test PASS"*) true ;; *) false ;; esac \
    && ok "T5[$lay] Component Host failed to start: one retry, then PASS" || bad "T5[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(G test Locked)"; rc=$?
  [ $rc = 2 ] && case "$out" in *"exit 7): another writer holds the app"*) true ;; *) false ;; esac && ok "T6[$lay] exit 7: another writer, exit 2" || bad "T6[$lay] (rc $rc)" "$out"

  # B: the build gate
  mk "$lay"; out="$(CL_BUILD=fail9 G build m1)"; rc=$?
  [ $rc = 1 ] && case "$out" in *"GATE build FAIL (exit 9, "*", 21 error(s) in app.errors.json)"*"BUILD FAILED"*) true ;; *) false ;; esac \
    && ok "B1[$lay] exit 9 + errors.json: FAIL, 21 errors counted from the captured errors.json" || bad "B1[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(CL_BUILD=err0 G build m2)"; rc=$?
  [ $rc = 1 ] && case "$out" in *"GATE build FAIL (exit 0, "*"21 error(s) in app.errors.json"*) true ;; *) false ;; esac \
    && ok "B2[$lay] exit 0 with a zip but errors.json lists errors: FAIL" || bad "B2[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(CL_BUILD=chost G build m3)"; rc=$?
  [ $rc = 0 ] && case "$out" in *"retrying once"*"GATE build PASS"*) true ;; *) false ;; esac && ok "B3[$lay] Component Host failure: one retry, then PASS" || bad "B3[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(CL_BUILD=notc G build m4)"; rc=$?
  [ $rc = 1 ] && case "$out" in *"GATE build FAIL (exit 12"*"toolchain download <the app's Mendix version>"*"11.18.0 for an 11.18 app"*) true ;; *) false ;; esac \
    && ! printf '%s\n' "$out" | grep -q 'MENDIX_ENGINE=11.17' && ok "B4[$lay] exit 12 (no MxBuild): the hint names the app's version, no 11.17 workaround" || bad "B4[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(G build m5)"; rc=$?
  [ $rc = 0 ] && case "$out" in "GATE build PASS ("*) true ;; *) false ;; esac && ok "B5[$lay] exit 0, zip, no errors.json: PASS" || bad "B5[$lay] (rc $rc)" "$out"

  # U: upgrade = convert in place, the stale cache out, then check
  mk "$lay"; mkdir -p "$MPRDIR/.mendix-cache/cli/cache/x" "$MPRDIR/.mendix-cache/cli/upgrade"
  out="$(G upgrade 11.18)"; rc=$?
  [ $rc = 0 ] && case "$(cat "$WORK/convert-args" 2>/dev/null)" in "app convert --target-version 11.18 -p $(cd "$MPRDIR" && pwd)") true ;; *) false ;; esac \
    && [ ! -d "$MPRDIR/.mendix-cache/cli/cache" ] && [ -d "$MPRDIR/.mendix-cache/cli/upgrade" ] \
    && case "$out" in *"Saved 593 units as Mendix 11.18.0"*"removed .mendix-cache/cli/cache"*"GATE upgrade PASS: Mendix 11.18"*"GATE check PASS"*) true ;; *) false ;; esac \
    && ok "U1[$lay] app convert --target-version 11.18 -p <app dir>; .mendix-cache/cli/cache removed (backup kept); then check PASS" || bad "U1[$lay] (rc $rc) $(cat "$WORK/convert-args" 2>/dev/null)" "$out"
  mk "$lay"; out="$(CL_HELP="$FX/help-0.0.11.txt" G upgrade 11.18)"; rc=$?
  case "$(cat "$WORK/convert-args" 2>/dev/null)" in "app convert --to 11.18 -p "*) ok "U2[$lay] 0.0.11: app convert --to" ;; *) bad "U2[$lay] (rc $rc)" "$(cat "$WORK/convert-args" 2>/dev/null) $out" ;; esac
  mk "$lay"; sed -e "s/\"ProcessId\":[0-9]*/\"ProcessId\":$SPID/" -e "s/\"MachineName\":\"[^\"]*\"/\"MachineName\":\"$host\"/" "$FX/mpr.lock.json" > "$MPRDIR/App.mpr.lock"
  out="$(G upgrade 11.18)"; rc=$?
  [ $rc = 1 ] && [ ! -e "$WORK/convert-args" ] && case "$out" in *"another writer holds the app"*"GATE upgrade REFUSED"*) true ;; *) false ;; esac \
    && ok "U3[$lay] another live writer holds <App>.mpr.lock: REFUSED before convert" || bad "U3[$lay] (rc $rc)" "$out"
  mk "$lay"; out="$(G upgrade latest)"; rc=$?
  [ $rc = 2 ] && [ ! -e "$WORK/convert-args" ] && ok "U4[$lay] upgrade needs a version: usage, exit 2" || bad "U4[$lay] (rc $rc)" "$out"

  # R: row.sh apply maps the CLI's exit 7 to "another writer"
  mk "$lay"; printf '(import (scheme base) (mendix))\n(add-attribute! (quote M.E) (quote A) (quote String))\n' > "$WORK/p/scripts/r1.scm"
  cat > "$WORK/stub/dry-ok" <<'EOS'
#!/bin/sh
case "$1 ${2:-}" in "script run") case " $* " in *" --dry-run "*) echo "(run (revisions 0 0))"; exit 0 ;; esac ;; esac
exec "$(dirname "$0")/mendix-linux" "$@"
EOS
  chmod +x "$WORK/stub/dry-ok"; cp "$WORK/stub/dry-ok" "$WORK/stub/r-mendix-linux"
  out="$(env MENDIX_BIN="$WORK/stub/r-mendix-linux" CL_FX="$FX" CL_WORK="$WORK" sh "$WORK/p/bin/row.sh" apply r1 2>&1)"; rc=$?
  [ $rc = 2 ] && case "$out" in *"another writer holds the app (exit 7"*"nothing saved"*) true ;; *) false ;; esac && ok "R1[$lay] row.sh apply: CLI exit 7 = another writer, exit 2, nothing saved" || bad "R1[$lay] (rc $rc)" "$out"
done

# S: gate-check's Stage 6 freshness ignores testflow rows (they run the app, they change no model)
grep -q 'c\[2\].strip().lower() == "test"' "$TK/bin/gate-check.sh" && ok "S1 gate-check.sh: a GATE-LOG test row does not make the Stage 6 proofs stale" || bad "S1 no test-row exclusion in gate-check.sh"

echo "test-cli09-gates: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
