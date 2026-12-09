#!/bin/sh
# bin/mendix-gate.sh check|build|all [<row>] [--keep] — the mechanical gates of a build row, on the SAVED project.
#
#   check  `mendix check <mpr> --gnu --fail-on error`: must report 0 errors. ~2 s. After EVERY row.
#   build  `mendix create-portable-package <mpr> -o <fresh dir>/app.zip`: MxBuild, the final check (Mendix CLI's
#          own checks do not cover every platform rule: CE0117, CE2729, CE0495 were seen only by MxBuild).
#          ~90 s on a blank app. After each module's last row, before every app start for a test, and at
#          Stage 6/7 close. The output dir is a NEW mktemp dir outside the project: a build whose output sat next to
#          the project once deleted the whole project folder. The ~370 MB zip is deleted afterwards unless --keep.
#   all    check, then build.
#
# Both read the saved files, so they work while bin/mendix-serve.sh holds the project. (save!) first: an unsaved
# change is not gated. Every run appends one line to docs/progress/GATE-LOG.tsv (time, row, gate, result, seconds).
# Exit: 0 pass · 1 gate failed (errors listed) · 2 could not run.
root=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
case "$MENDIX" in *mendix-linux) ;; *) . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 2 ;; esac  # container mode never uses the host JDK
if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
  # newest installed Studio Pro 11.16.x (the glob sorts 11.16.0 before 11.16.1); the CLI 11.16.1 refuses 11.16.0 and says so.
  # MENDIX_TOOLCHAIN (a toolchain folder) wins over this and is never overridden here.
  if [ -z "${MENDIX_TOOLCHAIN:-}" ]; then
    for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done  # portability-ok: Studio Pro .app path; glob is empty off macOS, [ -d ] guard skips it, MENDIX_TOOLCHAIN overrides
  fi
fi
[ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || export MENDIX_STUDIO_PRO_ROOT
if command -v find_project_mpr >/dev/null 2>&1; then mpr=$(find_project_mpr "$root"); else mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}; fi  # an older, project-edited mendix-bin.sh lacks find_project_mpr
what=${1:-}; shift 2>/dev/null
row="-"; keep=0
for a in "$@"; do case "$a" in --keep) keep=1 ;; *) row=$a ;; esac; done
[ -x "$MENDIX" ] || { echo "mendix-gate: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
[ -n "$mpr" ] && [ -f "$mpr" ] || { echo "mendix-gate: no .mpr in $root" >&2; exit 2; }
mkdir -p "$root/docs/progress"; glog="$root/docs/progress/GATE-LOG.tsv"
[ -s "$glog" ] || printf 'time\trow\tgate\tresult\tseconds\n' > "$glog"
note() { printf '%s\t%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$row" "$1" "$2" "$3" >> "$glog"; }

do_check() {
  t0=$(date +%s); out=$("$MENDIX" check "$mpr" --gnu --fail-on error 2>&1); rc=$?; t=$(( $(date +%s) - t0 ))
  sum=$(echo "$out" | grep -E 'mendix check: diagnostics|The app contains' | tail -1)
  if [ $rc -eq 0 ]; then echo "GATE check PASS: $sum"; note check PASS "$t"; return 0; fi
  if [ $rc -eq 1 ]; then echo "GATE check FAIL: $sum"; echo "$out" | grep -E ': error: ' | head -40; note check FAIL "$t"; return 1; fi
  echo "GATE check COULD NOT RUN (exit $rc):"; echo "$out" | tail -20; note check FAULT "$t"; return 2
}

do_build() {
  out_dir=$(mktemp -d "${TMPDIR:-/tmp}/mendix-gate.XXXXXX") || return 2
  case "$out_dir/" in "$root"/*|"$(dirname "$root")/") echo "mendix-gate: refusing an output dir in or next to the project" >&2; return 2 ;; esac
  t0=$(date +%s); "$MENDIX" create-portable-package "$mpr" -o "$out_dir/app.zip" > "$out_dir/build.log" 2>&1; rc=$?
  t=$(( $(date +%s) - t0 ))
  [ -d "$(dirname "$mpr")/mprcontents" ] && [ -f "$mpr" ] || { echo "mendix-gate: PROJECT FILES GONE after the build. Restore from git: git checkout -- ." >&2; note build PROJECT-LOST "$t"; return 2; }
  if [ $rc -eq 0 ] && [ -s "$out_dir/app.zip" ]; then
    echo "GATE build PASS (${t}s)"; note build PASS "$t"
    if [ $keep = 1 ]; then echo "package: $out_dir/app.zip"; else rm -rf "$out_dir"; fi
    return 0
  fi
  echo "GATE build FAIL (exit $rc, ${t}s). Errors:"
  grep -E 'error|Error|CE[0-9]{4}|FAILED' "$out_dir/build.log" | grep -v WebExtensionsRunner | head -40
  grep -qi 'No MxBuild toolchain' "$out_dir/build.log" && echo "hint: no MxBuild yet. On Linux run \`$MENDIX download-toolchain\` once (~820 MB); on macOS install Studio Pro 11.16.1+ or use bin/mendix-container.sh."
  echo "full log: $out_dir/build.log"; note build FAIL "$t"; rm -f "$out_dir/app.zip"; return 1
}

case "$what" in
  check) do_check ;;
  build) do_build ;;
  all) do_check || exit $?; do_build ;;
  *) echo "usage: $0 check|build|all [<row>] [--keep]" >&2; exit 2 ;;
esac
