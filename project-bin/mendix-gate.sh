#!/bin/sh
# bin/mendix-gate.sh check|lint|build|all [<row>] [--keep] — the mechanical gates of a build row, on the SAVED project.
#
#   check  `mendix check <mpr> --gnu --fail-on error`: must report 0 errors. ~2 s. After EVERY row.
#   lint   every finding `mendix check` raises in the project's OWN modules, at warning or worse, must be in the
#          accepted baseline docs/progress/LINT-ACCEPTED.tsv. ~3 s. At module close and in `all`. Rules below.
#   build  `mendix create-portable-package <mpr> -o <fresh dir>/app.zip`: MxBuild, the final check (Mendix CLI's
#          own checks do not cover every platform rule: CE0117, CE2729, CE0495 were seen only by MxBuild).
#          ~90 s on a blank app. After each module's last row, before every app start for a test, and at
#          Stage 6/7 close. The output dir is a NEW mktemp dir outside the project: a build whose output sat next to
#          the project once deleted the whole project folder. The ~370 MB zip is deleted afterwards unless --keep.
#   all    check, then lint, then build.
#
# Both read the saved files, so they work while bin/mendix-serve.sh holds the project. (save!) first: an unsaved
# change is not gated. Every run appends one line to docs/progress/GATE-LOG.tsv (time, row, gate, result, seconds).
# Exit: 0 pass · 1 gate failed (errors listed) · 2 could not run.
#
# LINT, the rule (facts from the 11.16.1 probe: the bare exit code of `mendix check` mixes mx's codes and ignores
# the CLI's own; `--fail-on warning` exits 0 unless -w is also given; mx-style text hides the CLI's own codes):
#   1. Runs `mendix check <mpr> --gnu -w -d -b --info` and PARSES it, one finding a line
#      `<location>: <severity>: <message> [CODE]`; the exit code is never read. The parsed counts must equal the
#      CLI's own "mendix check: storage issues/diagnostics: E errors, W warnings, D deprecations, N notes" lines,
#      else COULD NOT RUN (the parser is out of step with the CLI; never a pass).
#   2. Scope = the OWN modules plus app-level findings. Own modules: docs/progress/lint-modules (one name a line;
#      use it when the team owns a module HAM counts as Marketplace), else HAM's `(review-modules)` (every module
#      except System and Marketplace ones, as the server skill mendix-review scopes a review), read with
#      `mendix run-lisp -n` (a dry run, allowed beside a running server). A finding's module is the first name of
#      its location ("DomainModel of M/..." and "ModuleSecurity of M/..." name M); a location that names no module
#      (Project, ProjectSettings, ProjectSecurity, "unit <id>") is app-level and in scope. Findings in other modules
#      are counted and named as "not reviewed", never silent.
#   3. Each in-scope finding at warning or worse must match a baseline line (code, location key or *, reason);
#      the location key is the location with element ids ({guid} and bare unit ids) removed, so a re-created
#      element keeps its line. An ERROR is never accepted, whatever the baseline says. PASS prints "N of N findings accepted"; FAIL prints every new finding. Notes
#      (and info) never fail; they are counted per code and printed. Baseline lines that matched nothing are
#      printed too (stale lines to delete). One line per run goes to docs/progress/LINT-LOG.tsv.
#   lint --accept <code> <location-key|*> --reason "<why>"   appends one baseline line (reason required).
#   lint --accept-current --reason "<why>"   writes every current in-scope finding at warning or worse as the
#          baseline, ONLY when no baseline file exists yet (adopting the gate on an app that already has findings).
#          init does NOT seed it: a blank app's own findings (CW8446 placeholder home page, CW8536 demo users on,
#          CW8305 run-settings custom settings, CW7654/CW7665 storage) fail the first lint until each is fixed or
#          accepted with its reason. Every baseline line is a committed line: review it in the diff like code.
#   lint --from <gnu-file> --modules <A,B> --all-modules <A,B,C>   parses a captured output instead of running the
#          CLI (fixtures: tests/wave2/test-lint-gate.sh).
root=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
need_cli() {  # the CLI, its JDK and the .mpr; only for the steps that run the CLI
  case "$MENDIX" in *mendix-linux) ;; *) . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 2 ;; esac  # container mode never uses the host JDK
  [ -x "$MENDIX" ] || { echo "mendix-gate: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
  [ -n "$mpr" ] && [ -f "$mpr" ] || { echo "mendix-gate: no .mpr in $root" >&2; exit 2; }
}
if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
  # newest installed Studio Pro 11.16.x (the glob sorts 11.16.0 before 11.16.1); the CLI 11.16.1 refuses 11.16.0 and says so.
  # MENDIX_TOOLCHAIN (a toolchain folder) wins over this and is never overridden here.
  if [ -z "${MENDIX_TOOLCHAIN:-}" ]; then
    for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done
  fi
fi
[ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || export MENDIX_STUDIO_PRO_ROOT
mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}
what=${1:-}; shift 2>/dev/null
row="-"; keep=0; l_accept=0; l_current=0; l_reason=""; l_from=""; l_mods=""; l_all=""; l_code=""; l_loc=""
while [ $# -gt 0 ]; do
  case "$1" in
    --keep) keep=1 ;;
    --accept) [ $# -ge 3 ] || { echo "mendix-gate: --accept <code> <location|*> --reason \"...\"" >&2; exit 2; }
              l_accept=1; l_code=$2; l_loc=$3; shift 2 ;;
    --accept-current) l_current=1 ;;
    --reason) l_reason=${2:-}; shift ;;
    --from) l_from=${2:-}; shift ;;
    --modules) l_mods=${2:-}; shift ;;
    --all-modules) l_all=${2:-}; shift ;;
    *) row=$1 ;;
  esac; shift
done
mkdir -p "$root/docs/progress"; glog="$root/docs/progress/GATE-LOG.tsv"
[ -s "$glog" ] || printf 'time\trow\tgate\tresult\tseconds\n' > "$glog"
note() { printf '%s\t%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$row" "$1" "$2" "$3" >> "$glog"; }

do_check() {
  need_cli
  t0=$(date +%s); out=$("$MENDIX" check "$mpr" --gnu --fail-on error 2>&1); rc=$?; t=$(( $(date +%s) - t0 ))
  sum=$(echo "$out" | grep -E 'mendix check: diagnostics|The app contains' | tail -1)
  if [ $rc -eq 0 ]; then echo "GATE check PASS: $sum"; note check PASS "$t"; return 0; fi
  if [ $rc -eq 1 ]; then echo "GATE check FAIL: $sum"; echo "$out" | grep -E ': error: ' | head -40; note check FAIL "$t"; return 1; fi
  echo "GATE check COULD NOT RUN (exit $rc):"; echo "$out" | tail -20; note check FAULT "$t"; return 2
}

# ---------- lint ----------
base="$root/docs/progress/LINT-ACCEPTED.tsv"; llog="$root/docs/progress/LINT-LOG.tsv"
lint_parse() {  # lint_parse <gnu-file> <own,list> <all,list> <baseline> <mode: report|current>; awk is POSIX (mawk-safe)
  awk -v OWN="$2" -v ALL="$3" -v BASE="$4" -v MODE="$5" '
  function key(l) { gsub(/ ?\{[0-9a-fA-F-]+\}/, "", l); gsub(/[0-9a-f]+-[0-9a-f]+-[0-9a-f]+-[0-9a-f]+-[0-9a-f]+/, "<id>", l); return l }
  function modof(l,  s, i, c) { s = l; if (s ~ /^[A-Za-z]+ of /) sub(/^[A-Za-z]+ of /, "", s)
    for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (c == "." || c == "/" || c == ":" || c == " ") break }
    return substr(s, 1, i - 1) }
  BEGIN { n = split(OWN, a, ","); for (i = 1; i <= n; i++) if (a[i] != "") own[a[i]] = 1
          n = split(ALL, a, ","); for (i = 1; i <= n; i++) if (a[i] != "") all[a[i]] = 1
          nb = 0
          if (BASE != "") while ((getline bl < BASE) > 0) { sub(/\r$/, "", bl)
            if (bl ~ /^#/ || bl ~ /^code\t/ || bl == "") continue
            split(bl, f, "\t"); nb++; bc[nb] = f[1]; bk[nb] = f[2]; bhit[nb] = 0 }
          sevs = "error warning deprecation note info"; ns = split(sevs, sv, " ") }
  { sub(/\r$/, "", $0); line = $0 }
  line ~ /^mendix check: (storage issues|diagnostics): / {
    sumseen++; t = line
    if (match(t, /[0-9]+ error/)) se += substr(t, RSTART, RLENGTH) + 0
    if (match(t, /[0-9]+ warning/)) sw += substr(t, RSTART, RLENGTH) + 0
    if (match(t, /[0-9]+ deprecation/)) sd += substr(t, RSTART, RLENGTH) + 0
    if (match(t, /[0-9]+ note/)) sn += substr(t, RSTART, RLENGTH) + 0
    next }
  { if (!match(line, / \[[A-Z]+[0-9]+\]$/)) { hdr++; next }
    code = substr(line, RSTART + 2, RLENGTH - 3); rest = substr(line, 1, RSTART - 1)
    best = 0; sev = ""
    for (i = 1; i <= ns; i++) { p = index(rest, ": " sv[i] ": "); if (p > 0 && (best == 0 || p < best)) { best = p; sev = sv[i] } }
    if (best == 0) { hdr++; next }
    loc = substr(rest, 1, best - 1); msg = substr(rest, best + length(sev) + 4)
    if (sev == "info") sev = "note"
    if (sev == "error") pe++; else if (sev == "warning") pw++; else if (sev == "deprecation") pd++; else pn++
    m = modof(loc); k = key(loc)
    if ((m in all) && !(m in own)) { fo++; fm[m]++; next }
    scope = (m in own) ? m : "(app)"
    acc = 0; if (sev != "error") for (j = 1; j <= nb; j++) if (bc[j] == code && (bk[j] == "*" || bk[j] == k)) { acc = 1; bhit[j]++ }
    if (sev == "note") { notes++; nc[code]++; if (acc) nacc++; next }
    blk++
    if (acc) { bacc++ } else { newn++; newl[newn] = sprintf("  %s %s  %s  %s", code, sev, k, substr(msg, 1, 160)) }
    if (MODE == "current" && !((code SUBSEP k) in cur)) { cur[code SUBSEP k] = 1; curn++; curl[curn] = code "\t" k }
  }
  END {
    if (sumseen < 2) { print "@@FAULT no summary lines (\"mendix check: storage issues/diagnostics: ...\"): not a --gnu output of mendix check"; exit 2 }
    if (pe != se || pw != sw || pd != sd || pn != sn) {
      printf "@@FAULT parsed %d errors, %d warnings, %d deprecations, %d notes; the CLI summary says %d, %d, %d, %d (run with -w -d --info, or the format changed)\n", pe, pw, pd, pn, se, sw, sd, sn; exit 2 }
    if (MODE == "current") { for (i = 1; i <= curn; i++) print curl[i]; exit 0 }
    for (i = 1; i <= newn; i++) print newl[i]
    nl = ""; for (c in nc) nl = nl (nl == "" ? "" : ", ") c " x" nc[c]
    fl = ""; for (c in fm) fl = fl (fl == "" ? "" : ", ") c " " fm[c]
    st = 0; for (j = 1; j <= nb; j++) if (!bhit[j]) { st++; print "@@STALE " bc[j] "\t" bk[j] }
    printf "@@STATS|%d|%d|%d|%d|%d|%d|%s|%s|%d\n", blk + 0, bacc + 0, newn + 0, notes + 0, nacc + 0, fo + 0, nl, fl, st
    exit (newn > 0) ? 1 : 0 }' "$1"
}
lint_modules() {  # sets l_mods / l_all (comma lists); own from docs/progress/lint-modules else (review-modules)
  lm="$root/docs/progress/lint-modules"
  if [ -z "$l_mods" ] && [ -f "$lm" ]; then
    l_mods=$(grep -v '^#' "$lm" | tr -d '\r' | awk 'NF{printf "%s%s", (n++?",":""), $1}'); l_src="docs/progress/lint-modules"
  fi
  [ -n "$l_mods" ] && [ -n "$l_all" ] && return 0
  need_cli
  v=$("$MENDIX" run-lisp "$mpr" -n --value -e "(list (review-modules) (map qualified-name (modules)))" 2>&1) || { echo "GATE lint COULD NOT RUN: (review-modules) failed: $(printf '%s' "$v" | tail -3)"; return 2; }
  v=$(printf '%s\n' "$v" | grep '^((' | tail -1)
  case "$v" in "(("*"))") ;; *) echo "GATE lint COULD NOT RUN: unexpected (review-modules) answer: $v"; return 2 ;; esac
  rm_own=$(printf '%s' "$v" | sed -e 's/^((//' -e 's/) (.*//' | tr ' ' ',')
  [ -n "$l_all" ] || l_all=$(printf '%s' "$v" | sed -e 's/.*) (//' -e 's/))$//' | tr ' ' ',')
  [ -n "$l_mods" ] || { l_mods=$rm_own; l_src="(review-modules)"; }
  return 0
}
do_lint() {
  t0=$(date +%s); l_src=${l_src:-"--modules"}
  if [ $l_accept = 1 ]; then
    printf '%s' "$l_code" | grep -Eq '^[A-Z]+[0-9]+$' || { echo "mendix-gate: --accept needs a code like CW8437, got '$l_code'" >&2; return 2; }
    [ -n "$l_loc" ] && [ -n "$l_reason" ] || { echo "mendix-gate: --accept <code> <location-key|*> --reason \"<why>\" (a reason is required)" >&2; return 2; }
    case "$l_loc$l_reason" in *"	"*) echo "mendix-gate: no tabs in the location or reason" >&2; return 2 ;; esac
    [ -s "$base" ] || printf 'code\tlocation\treason\n' > "$base"
    if awk -F'\t' -v c="$l_code" -v k="$l_loc" '$1==c && $2==k {f=1} END {exit !f}' "$base"; then echo "lint: already accepted: $l_code $l_loc"; return 0; fi
    printf '%s\t%s\t%s\n' "$l_code" "$l_loc" "$l_reason" >> "$base"; echo "lint: accepted $l_code $l_loc ($l_reason) -> docs/progress/LINT-ACCEPTED.tsv"; return 0
  fi
  if [ -n "$l_from" ]; then [ -f "$l_from" ] || { echo "mendix-gate: no file $l_from" >&2; return 2; }; gnu=$l_from
  else
    need_cli
    gnu=$(mktemp "${TMPDIR:-/tmp}/mendix-lint.XXXXXX") || return 2
    "$MENDIX" check "$mpr" --gnu -w -d -b --info > "$gnu" 2>&1  # exit code deliberately not read (rule 1)
  fi
  lint_modules || { note lint FAULT "$(( $(date +%s) - t0 ))"; return 2; }
  if [ $l_current = 1 ]; then
    [ -e "$base" ] && { echo "mendix-gate: $base exists; --accept-current only seeds a missing baseline (use --accept per finding)" >&2; return 2; }
    [ -n "$l_reason" ] || { echo "mendix-gate: --accept-current needs --reason" >&2; return 2; }
    cur=$(lint_parse "$gnu" "$l_mods" "$l_all" "" current); rc=$?
    [ -n "$l_from" ] || rm -f "$gnu"
    [ $rc -eq 0 ] || { echo "GATE lint COULD NOT RUN: $(printf '%s\n' "$cur" | sed -n 's/^@@FAULT //p')"; return 2; }
    { printf 'code\tlocation\treason\n'; printf '%s\n' "$cur" | awk -F'\t' -v r="$l_reason" 'NF{print $1 "\t" $2 "\t" r}'; } > "$base"
    echo "lint: seeded docs/progress/LINT-ACCEPTED.tsv with $(printf '%s\n' "$cur" | grep -c .) line(s) ($l_reason)"; return 0
  fi
  out=$(lint_parse "$gnu" "$l_mods" "$l_all" "$base" report); rc=$?
  [ -n "$l_from" ] || rm -f "$gnu"
  t=$(( $(date +%s) - t0 ))
  [ -s "$llog" ] || printf 'time\trow\tresult\tin_scope\taccepted\tnew\tnotes\tnot_reviewed\town_modules\n' > "$llog"
  if [ $rc -eq 2 ]; then
    echo "GATE lint COULD NOT RUN: $(printf '%s\n' "$out" | sed -n 's/^@@FAULT //p')"
    printf '%s\t%s\tFAULT\t\t\t\t\t\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$row" "$l_mods" >> "$llog"; note lint FAULT "$t"; return 2
  fi
  st=$(printf '%s\n' "$out" | grep '^@@STATS'); IFS='|' read -r _ blk bacc newn notes nacc fo nl fl stale <<EOF
$st
EOF
  res=PASS; [ $rc -eq 1 ] && res=FAIL
  echo "GATE lint $res: $bacc of $blk findings at warning or worse accepted, $newn new (own modules: ${l_mods:-none} [$l_src] + app-level)"
  [ $rc -eq 1 ] && { echo "new findings (not in docs/progress/LINT-ACCEPTED.tsv):"; printf '%s\n' "$out" | grep -v '^@@'
    echo "fix them, or accept one with a reason: bin/mendix-gate.sh lint --accept <code> <location|*> --reason \"...\""; }
  echo "notes: $notes${nl:+ ($nl)}, $nacc in the baseline; notes never fail"
  echo "not reviewed (System/Marketplace): $fo finding(s)${fl:+ in $fl}"
  [ "${stale:-0}" -gt 0 ] && { echo "baseline lines that matched nothing ($stale; delete them if the finding is gone for good):"; printf '%s\n' "$out" | sed -n 's/^@@STALE /  /p'; }
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$row" "$res" "$blk" "$bacc" "$newn" "$notes" "$fo" "$l_mods" >> "$llog"
  note lint "$res" "$t"; return $rc
}

do_build() {
  need_cli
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
  echo "full log: $out_dir/build.log"; note build FAIL "$t"; rm -f "$out_dir/app.zip"; return 1
}

case "$what" in
  check) do_check ;;
  lint) do_lint ;;
  build) do_build ;;
  all) do_check || exit $?; do_lint || exit $?; do_build ;;
  *) echo "usage: $0 check|lint|build|all [<row>] [--keep]" >&2
     echo "       $0 lint --accept <code> <location|*> --reason \"...\" | lint --accept-current --reason \"...\"" >&2; exit 2 ;;
esac
