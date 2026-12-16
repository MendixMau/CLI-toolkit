#!/bin/sh
# bin/mendix-gate.sh check|build|all [<row>] [--keep] — the mechanical gates of a build row, on the SAVED project.
#
#   check  `mendix app check <mpr> --gnu --fail-on error` (`mendix check` before 0.0.11-beta): must report 0 errors. ~2 s.
#          After EVERY row. The command words come from mendix_cmds (bin/mendix-bin.sh), so 0.0.7 and 0.0.11 both work.
#   build  `mendix app build <mpr> -o <fresh dir>/app.zip` (create-portable-package before 0.0.11): MxBuild, the final check (Mendix CLI's
#          own checks do not cover every platform rule: CE0117, CE2729, CE0495 were seen only by MxBuild).
#          ~90 s on a blank app. After each module's last row, before every app start for a test, and at
#          Stage 6/7 close. The output dir is a NEW mktemp dir outside the project: a build whose output sat next to
#          the project once deleted the whole project folder. The ~370 MB zip is deleted afterwards unless --keep.
#   all    check, then build.
#   layout [--domain-models]  Studio Pro's auto layout (bin/layout-app.scm) on every microflow/nanoflow/rule of the app's own
#          modules, then (save!) and check. A WRITE: the lead only, at module close and at Stage 6 start; refused on check
#          errors and while bin/mendix-serve.sh holds the project (then: layout --body through apply, (save!), check).
#          No change: no GATE-LOG row (Stage 6 proofs stay fresh). No layout-microflow! in this CLI: SKIP, exit 0.
#   build release | build <App>:release | build ... --run   also START the package once (unzipped in the same temp dir, its own free ports,
#          a random admin password): PASS only when the runtime logs "successfully started", / answers, and the log
#          has no "Could not find value for constant"; then it is stopped. No Java or no Python: says
#          "package start NOT RUN: <why>" and the gate result stands on the build alone. MXTK_PKG_WAIT (240) seconds.
#
# A build with --keep or --run (so `build release`) strips the dev-only MicroflowConstants custom setting from the
# package; a plain build deletes its zip anyway (field round 3, a build whose
# release package started with every constant empty while this gate read PASS): bin/run-settings.scm writes it into
# the Default configuration for the dev runtime (B-2), create-portable-package copies it into
# etc/configurations/Default.conf, and there the JSON string replaces the runtime.params.MicroflowConstants object
# that etc/constants/defaults.conf supplies -> "Could not find value for constant '<M.C>'". Without it the package
# reads defaults.conf and the CONSTANTS_* environment overrides (etc/constants/variables.conf), as Mendix intends.
#
# Both read the saved files, so they work while bin/mendix-serve.sh holds the project. (save!) first: an unsaved
# change is not gated. Every run appends one line to docs/progress/GATE-LOG.tsv (time, row, gate, result, seconds).
# Exit: 0 pass · 1 gate failed (errors listed) · 2 could not run.
# MERGE MARKER: check and build FAIL, before the CLI runs, while a `modeler-merge-marker` file sits beside the .mpr
# the gate resolved (find_project_mpr: ./, app/, apps/<App>/ or MENDIX_PROJECT). `mendix legacy merge` (0.0.7: `merge`) writes that 0-byte
# file on a conflict it cannot resolve (exit 2, "1 conflict left in MINE, which keeps mine's side"); `mendix check`
# still says 0 errors and a CLI (save!) keeps the file, so without this a PASS was recorded on an unfinished merge
# (PR #47 probe 3 on 11.16.1; re-run on 0.0.7-beta, 2026-12-11: same). Only the PASS is refused: resolve in Studio
# Pro (marker removal there UNVERIFIED), or restore the .mpr from git AND delete the untracked marker, then re-run.
# `all` stops at the check FAIL. STOP row: skills/mendixcli-existing-app.md.
root=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
[ -x "$MENDIX" ] && { mendix_cmds 2>/dev/null || true; }  # MX_CHECK...; absent in an edited older mendix-bin.sh: ${MX_CHECK:-check}
case "$MENDIX" in *mendix-linux) ;; *) . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 2 ;; esac  # container mode never uses the host JDK
if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
  # newest installed Studio Pro 11.16.x (the glob sorts 11.16.0 before 11.16.1); the CLI 11.16.1 refuses 11.16.0 and says so.
  # MENDIX_TOOLCHAIN (a toolchain folder) wins over this and is never overridden here.
  if [ -z "${MENDIX_TOOLCHAIN:-}" ] && [ "$(uname -s)" = Darwin ]; then
    for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done  # portability-ok: macOS Studio Pro lookup, Darwin only; elsewhere set MENDIX_TOOLCHAIN or MENDIX_STUDIO_PRO_ROOT
  fi
fi
[ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || export MENDIX_STUDIO_PRO_ROOT
if command -v find_project_mpr >/dev/null 2>&1; then mpr=$(find_project_mpr "$root"); else mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}; fi  # an older, project-edited mendix-bin.sh lacks find_project_mpr
what=${1:-}; shift 2>/dev/null
row="-"; keep=0; run=0; dms="#f"; body=0
for a in "$@"; do case "$a" in --keep) keep=1 ;; --run) run=1 ;; --domain-models) dms="#t" ;; --body) body=1 ;; *) row=$a ;; esac; done
command -v mendix_scm >/dev/null 2>&1 || mendix_scm() { sed 's/(diagnostics /(diagnostics-of /g'; }  # an older mendix-bin.sh: 0.0.7
layout_scm() { sed "s|@@DOMAIN_MODELS@@|$dms|" "$(dirname "$0")/layout-app.scm" | mendix_scm; }
if [ "$what" = layout ] && [ $body = 1 ]; then layout_scm | grep -v '^(import'; exit $?; fi  # the script for MCP apply
# Any row ending in "release" starts the package: a multi-app GATE-LOG names `Hub:release` (field round 4, dispute
# build: the start silently did not run and "GATE build PASS" read like a full release gate).
case "$row" in *release) run=1 ;; esac
[ -x "$MENDIX" ] || { echo "mendix-gate: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
[ -n "$mpr" ] && [ -f "$mpr" ] || { echo "mendix-gate: no .mpr in $root" >&2; exit 2; }
mkdir -p "$root/docs/progress"; glog="$root/docs/progress/GATE-LOG.tsv"
[ -s "$glog" ] || printf 'time\trow\tgate\tresult\tseconds\n' > "$glog"
note() { printf '%s\t%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$row" "$1" "$2" "$3" >> "$glog"; }

merge_marker() {  # merge_marker <gate>: FAIL (one line + a GATE-LOG note) while the .mpr's dir holds the marker
  [ -e "$(dirname "$mpr")/modeler-merge-marker" ] || return 0
  echo "GATE $1 FAIL: unresolved merge: $(dirname "$mpr")/modeler-merge-marker exists (mendix merge left a conflict that mendix check cannot see). Resolve it in Studio Pro, or restore the .mpr from git and delete modeler-merge-marker, then re-run: skills/mendixcli-existing-app.md"
  note "$1" FAIL 0; return 1
}

do_check() {
  merge_marker check || return 1
  t0=$(date +%s); out=$("$MENDIX" ${MX_CHECK:-check} "$mpr" --gnu --fail-on error 2>&1); rc=$?; t=$(( $(date +%s) - t0 ))
  sum=$(echo "$out" | grep -E 'mendix (app )?check: diagnostics|The app contains' | tail -1)
  if [ $rc -eq 0 ]; then echo "GATE check PASS: $sum"; note check PASS "$t"; return 0; fi
  if [ $rc -eq 1 ]; then echo "GATE check FAIL: $sum"; echo "$out" | grep -E ': error: ' | head -40; note check FAIL "$t"; return 1; fi
  echo "GATE check COULD NOT RUN (exit $rc):"; echo "$out" | tail -20; note check FAULT "$t"; return 2
}

find_py() {  # a Python 3, probed by running it (the Store alias stub on Windows answers `command -v` too)
  for _c in "${PYTHON:-}" python3 python py; do  # portability-ok: this IS the interpreter probe
    [ -n "$_c" ] || continue
    case "$(command -v "$_c" 2>/dev/null)" in *WindowsApps*|*windowsapps*) continue ;; esac
    "$_c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { echo "$_c"; return 0; }
  done; return 1
}

# strip_dev_constants <app.zip> → removes the `MicroflowConstants = "..."` custom-setting line from the package's
# etc/configurations/Default.conf (see the header). Prints what it did; returns 1 when it could not run.
strip_dev_constants() {
  py=$(find_py) || { echo "package: dev MicroflowConstants setting NOT stripped (no Python 3): delete the 'MicroflowConstants = \"...\"' line from etc/configurations/Default.conf before running it"; return 1; }
  "$py" - "$1" <<'PYEOF'
import re, shutil, sys, zipfile
z = sys.argv[1]; tmp = z + '.tmp'; n = 0
with zipfile.ZipFile(z) as zin, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zout:
    for info in zin.infolist():
        data = zin.read(info.filename)
        if info.filename.replace('\\', '/').endswith('etc/configurations/Default.conf'):
            text = data.decode('utf-8')
            new, k = re.subn(r'(?m)^[ \t]*MicroflowConstants[ \t]*=[ \t]*".*"[ \t]*\r?\n', '', text)
            n += k; data = new.encode('utf-8')
        zout.writestr(info, data)
shutil.move(tmp, z)
print('package: dev-only MicroflowConstants custom setting stripped from etc/configurations/Default.conf (%d line)' % n if n
      else 'package: no dev MicroflowConstants custom setting in etc/configurations/Default.conf')
PYEOF
}

# pkg_stop: stop the package runtime started by run_package (TERM, then KILL after 20 s). Safe to call twice.
pkg_stop() {
  [ -n "${pid:-}" ] || pid=$(cat "${out_dir:-/nonexistent}/package.pid" 2>/dev/null)
  [ -n "${pid:-}" ] || return 0
  kill "$pid" 2>/dev/null; j=0; while kill -0 "$pid" 2>/dev/null && [ $j -lt 20 ]; do sleep 1; j=$((j+1)); done
  kill -9 "$pid" 2>/dev/null; pid=""
}
# pkg_abort: the gate was interrupted (or died) while a package was unzipped or running: stop the runtime, remove the
# unzipped package, and the whole temp dir unless --keep. A JVM left with its admin port open is the failure this
# prevents (review of field round 3: SIGTERM during the wait loop left both behind).
pkg_abort() {
  pkg_stop
  [ -n "${out_dir:-}" ] && case "$out_dir" in "${TMPDIR:-/tmp}"/mendix-gate.*)
    rm -rf "$out_dir/run"; [ "$keep" = 1 ] || rm -rf "$out_dir" ;; esac
}

# run_package <out_dir> → unzip <out_dir>/app.zip into <out_dir>/run, start it once, report, stop. 0 PASS, 1 FAIL, 3 NOT RUN.
run_package() {
  d="$1/run"; pid=""; py=$(find_py) || { echo "package start NOT RUN: no Python 3 (needed for free ports)"; return 3; }
  [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ] || { echo "package start NOT RUN: no JAVA_HOME for this project's Java (bin/mendix-java.sh)"; return 3; }
  case "$MENDIX" in *mendix-linux)  # container mode: the host JDK was never resolved; the package needs the PROJECT's major
    # (an 11.12 app runs on 21; comparing with a fixed 25 wrongly said NOT RUN, review of #56/#57).
    . "$(dirname "$0")/mendix-java.sh"; jmaj=$(_mxj_major)
    _mxj_is "$JAVA_HOME" "$jmaj" || { echo "package start NOT RUN: \$JAVA_HOME/bin/java is not Java $jmaj, the project's Java (container mode)"; return 3; } ;;
  esac
  command -v unzip >/dev/null 2>&1 || { echo "package start NOT RUN: no unzip"; return 3; }
  command -v curl >/dev/null 2>&1 || { echo "package start NOT RUN: no curl"; return 3; }
  trap 'pkg_abort' EXIT; trap 'pkg_abort; trap - EXIT; exit 130' INT; trap 'pkg_abort; trap - EXIT; exit 143' TERM
  mkdir -p "$d" && unzip -q "$1/app.zip" -d "$d" || { echo "package start NOT RUN: unzip failed"; trap - EXIT INT TERM; return 3; }
  ports=$("$py" -c 'import socket
ss=[socket.socket() for _ in range(2)]
[s.bind(("127.0.0.1",0)) for s in ss]
print(" ".join(str(s.getsockname()[1]) for s in ss))') || { echo "package start NOT RUN: no free port"; trap - EXIT INT TERM; return 3; }
  hp=${ports% *}; ap=${ports#* }; pw="Gate-$("$py" -c 'import secrets; print(secrets.token_urlsafe(18))')"
  # Inline lines appended to the package's own Default.conf (an include of a separate file is ignored, L-20).
  printf '\n# >>> mendix-gate package start\nruntime.http.port = %s\nadmin.port = %s\nadmin.adminPassword = "%s"\nruntime.params.ApplicationRootUrl = "http://localhost:%s/"\n# <<< mendix-gate package start\n' \
    "$hp" "$ap" "$pw" "$hp" >> "$d/etc/configurations/Default.conf"
  log="$1/package-start.log"; : > "$log"
  ( cd "$d" && M2EE_ADMIN_PASS="$pw" nohup bin/start </dev/null >>"$log" 2>&1 & echo $! > "$1/package.pid" )
  pid=$(cat "$1/package.pid"); i=0; verdict=""
  while [ $i -lt "${MXTK_PKG_WAIT:-240}" ]; do
    grep -q "successfully started" "$log" && { verdict=started; break; }
    grep -q "CRITICAL" "$log" && { verdict=critical; break; }
    kill -0 "$pid" 2>/dev/null || { verdict=exited; break; }
    sleep 2; i=$((i+2))
  done
  code=000; [ "$verdict" = started ] && { sleep 3; code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$hp/" 2>/dev/null); }
  pkg_stop; trap - EXIT INT TERM
  miss=$(grep -o "Could not find value for constant '[^']*'" "$log" | sort -u | head -5 | tr '\n' ' ')
  if [ "$verdict" = started ] && [ "$code" = 200 ] && [ -z "$miss" ]; then
    echo "GATE package start PASS (runtime started on $hp, / answered 200, every constant resolved; stopped)"; return 0
  fi
  echo "GATE package start FAIL (${verdict:-no start line in ${MXTK_PKG_WAIT:-240}s}, / HTTP $code${miss:+, $miss})"
  grep -E "CRITICAL|ERROR" "$log" | head -5 | cut -c1-240; echo "package log: $log"; return 1
}

do_build() {
  merge_marker build || return 1
  out_dir=$(mktemp -d "${TMPDIR:-/tmp}/mendix-gate.XXXXXX") || return 2
  case "$out_dir/" in "$root"/*|"$(dirname "$root")/") echo "mendix-gate: refusing an output dir in or next to the project" >&2; return 2 ;; esac
  t0=$(date +%s); "$MENDIX" ${MX_BUILD:-create-portable-package} "$mpr" -o "$out_dir/app.zip" > "$out_dir/build.log" 2>&1; rc=$?
  t=$(( $(date +%s) - t0 ))
  [ -d "$(dirname "$mpr")/mprcontents" ] && [ -f "$mpr" ] || { echo "mendix-gate: PROJECT FILES GONE after the build. Restore from git: git checkout -- ." >&2; note build PROJECT-LOST "$t"; return 2; }
  if [ $rc -eq 0 ] && [ -s "$out_dir/app.zip" ]; then
    echo "GATE build PASS (${t}s)"; note build PASS "$t"
    prc=0
    if [ $keep = 1 ] || [ $run = 1 ]; then strip_dev_constants "$out_dir/app.zip"; fi
    if [ $run = 1 ]; then
      t0=$(date +%s); run_package "$out_dir"; prc=$?; t=$(( $(date +%s) - t0 ))
      case $prc in 0) note package-start PASS "$t" ;; 1) note package-start FAIL "$t" ;; *) note package-start NOT-RUN "$t"; prc=0 ;; esac
      rm -rf "$out_dir/run"
    fi
    [ $run = 1 ] || [ $keep = 0 ] || echo "package start NOT RUN: row '$row' does not end in release (add --run to start it)"
    if [ $keep = 1 ]; then echo "package: $out_dir/app.zip"; elif [ $prc = 0 ]; then rm -rf "$out_dir"; else rm -f "$out_dir/app.zip"; fi
    return $prc
  fi
  echo "GATE build FAIL (exit $rc, ${t}s). Errors:"
  grep -E 'error|Error|CE[0-9]{4}|FAILED' "$out_dir/build.log" | grep -v WebExtensionsRunner | head -40
  if grep -qi 'No MxBuild toolchain' "$out_dir/build.log"; then
    if [ "${MX_FORM:-}" = groups ]; then  # 0.0.11-beta (2026-12-16): no MxBuild 11.18.0 on the CDN (404); 11.17 apps are 11.17.1
      echo "hint: no MxBuild yet. On Linux run \`$MENDIX toolchain download 11.17.1\` once (~820 MB): this CLI writes 11.17 apps as 11.17.1 and refuses an 11.17.0 MxBuild. Its default engine 11.18 has no MxBuild 11.18.0 on the Mendix CDN yet: make the app with MENDIX_ENGINE=11.17. On macOS install Studio Pro or use bin/mendix-container.sh."
    else
      echo "hint: no MxBuild yet. On Linux run \`$MENDIX toolchain download\` once (~820 MB); on macOS install Studio Pro 11.16.1+ or use bin/mendix-container.sh."
    fi
  fi
  echo "full log: $out_dir/build.log"; note build FAIL "$t"; rm -f "$out_dir/app.zip"; return 1
}

# do_layout: bin/layout-app.scm through one script run (run-scheme before 0.0.11) with (save!) last, only from a 0-error check and only when the run
# left no error in the app's own modules; then the check gate. The script's own header says why Marketplace modules are left out.
# A run that moved nothing ((revisions 0 0): its (save!) writes no project file, V 0.0.7-beta) prints "layout: PASS (no
# change)" and writes NO GATE-LOG row and runs no check: gate-check.sh treats any newer GATE-LOG row as a model change
# that makes the Stage 6 proofs stale. A CLI without layout-microflow! (the 11.16 run-lisp builds): SKIP, exit 0.
do_layout() {
  merge_marker layout || return 1
  [ -f "$(dirname "$0")/layout-app.scm" ] || { echo "mendix-gate: no bin/layout-app.scm (run the toolkit's sync-project.sh)" >&2; return 2; }
  if "$(dirname "$0")/mendix-serve.sh" status >/dev/null 2>&1; then
    echo "mendix-gate: the MCP server holds the project; (save!), then apply 'bin/mendix-gate.sh layout --body', then (save!) alone when its (errors) is (), then bin/mendix-gate.sh check $row" >&2; return 2
  fi
  cout=$("$MENDIX" ${MX_CHECK:-check} "$mpr" --gnu --fail-on error 2>&1); crc=$?
  # exit 1 is "errors found" only with a diagnostics summary: an .mpr check cannot open also exits 1 (SqliteFailure, 0.0.7-beta)
  [ $crc = 1 ] && ! echo "$cout" | grep -qE 'mendix (app )?check: diagnostics: [1-9][0-9]* error' && crc=2
  case $crc in
    0) ;;
    1) echo "GATE layout REFUSED: mendix check is not at 0 errors before the layout; fix those first, nothing applied"; note layout REFUSED 0; return 1 ;;
    *) echo "GATE layout COULD NOT RUN: mendix check exit $crc; nothing applied"; echo "$cout" | tail -10; note layout FAULT 0; return 2 ;;
  esac
  t0=$(date +%s)
  out=$( { layout_scm; printf '(list la-result (if (null? la-errors) (save!) (quote not-saved)))\n'; } | "$MENDIX" ${MX_RUN:-run-$(mendix_lang)} "$mpr" - 2>&1 | grep -v '^Picked up'); t=$(( $(date +%s) - t0 ))
  if echo "$out" | grep -qE "'layout-(microflow|domain-model)[^' ]*' isn't bound|[Uu]nbound[^(]*layout-(microflow|domain-model)"; then
    echo "layout: SKIP (needs Mendix CLI 0.0.7-beta+: this CLI has no layout-microflow!)"; return 0
  fi
  # the result before the save's value: " #<unspecified>" on 0.0.7-beta, " (app-saved <App>)" on 0.0.11-beta
  res=$(echo "$out" | grep -oE '\(flows [0-9]*\) \(domain-models [0-9]*\) \(errors .*\)\) (#|\(app-saved)' | sed -E 's/\) (#|\(app-saved)$//' | tail -1)
  case "$out" in
    # the save trailer: (saved saved) on 0.0.7-beta, (saved #t) on 0.0.11-beta
    *"(revisions 0 0)"*"(saved saved)"*|*"(revisions 0 0)"*"(saved #t)"*) echo "layout: PASS (no change): ${res:-nothing moved} (${t}s); nothing written, no check, no GATE-LOG row" ;;
    *"(saved saved)"*|*"(saved #t)"*) echo "GATE layout PASS: ${res:-laid out} (${t}s); saved"; note layout PASS "$t"; do_check ;;
    *) echo "$out" | tail -20; echo "GATE layout FAIL: the run failed or left errors; nothing saved"; note layout FAIL "$t"; return 1 ;;
  esac
}

case "$what" in
  check) do_check ;;
  build) do_build ;;
  all) do_check || exit $?; do_build ;;
  layout) do_layout ;;
  *) echo "usage: $0 check|build|all|layout [<row>] [--keep] [--run] [--domain-models] [--body]" >&2; exit 2 ;;
esac
