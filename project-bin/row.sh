#!/bin/sh
# bin/row.sh lint|dry|apply|body <row> — the per-row Scheme script, scripts/<row>.scm, through the shell.
#
# Every build row's model change is kept in the repo as scripts/<row>.scm (the row id from the build plan, e.g.
# scripts/12.scm or scripts/Procurement-07.scm). Line 1 is `(import (scheme base) (mendix))` (a file script needs
# it, MML1005); the rest is what the MCP tools run. The script holds NO (save!): saving is the lead's step.
#
# Two ways to run it; pick by whether bin/mendix-serve.sh is running (`bin/mendix-serve.sh status`, exit 0 = yes):
#   server running (the normal case in a session): send `bin/row.sh body <row>` as the script of
#       mcp__mendix__read (dry run, on the helper's branch) until clean, then mcp__mendix__apply. The lead merges,
#       then saves with an apply whose LAST form is (save!), then runs bin/mendix-gate.sh check <row>.
#   no server (a script-only fix, a replay on a fresh copy): `bin/row.sh apply <row>` = lint, dry run, then one
#       `mendix script run` (run-scheme before 0.0.11) with (save!) appended as the last form, then the check gate. Refused while a server
#       holds the project (the run cannot open it for writing).
#
#   lint   mendix script check (check-scheme before 0.0.11) scripts/<row>.scm --mpr-file <mpr>: syntax and metamodel problems
#   dry    mendix script run --dry-run: runs on a dropped branch against the SAVED model; exit 64 = would add errors.
#          Exit 0 is not "clean": a change that opens a security gap is only a warning there (CW8437) while app check
#          finds the CE2729 errors it causes; the check gate after apply is the verdict (0.9.0-beta, SPIKE-118).
#   apply  lint + dry + run with (save!) last + bin/mendix-gate.sh check <row>   (no server only; refused while another
#          writer holds <App>.mpr.lock, e.g. Studio Pro: the CLI would refuse the save with exit 7).
#          A failed check puts the .mpr and mprcontents/ back as they were before the save, from a copy, never from git
#          (other uncommitted work stays); a check that could not run (2) keeps the save. ROW_KEEP=1 keeps a failed row
#          too: a repair of several rows on a model that already had errors. Not done under a live server, which keeps
#          its own model in memory: a restore beneath it splits the two (0.9.0-beta: the next (save!) is MML5011).
#          Prints one line per step, and for a step that fails its errors (40 at most, new warnings too); the CLI's full
#          output is in .mendix-serve/row-<row>.log (git-ignored, one run). So it needs no `| tail`, which hides the exit
#          code (issue #45: 52 of 54 applies in one build were piped; one dry run printed 74,719 characters on one line).
#   body   print the script without its import line, for the MCP tools
#   trailer  print the commit trailers of the row, from the build plan: `Row: <row>` and `Claims: <pointers>` (its
#          claims: block, read by _claims.sh). Commit the row with them, so row -> commit -> claims is a git query:
#          git commit -m "Row 07: capture flows" -m "$(bin/row.sh trailer 07)" -- <paths>
#          A row that is not in the plan: a warning on stderr, exit 1, no trailer.
#          (ported from upstream #948, which tags each exec.sh write with its row; this route has no exec.sh, the commit is the record)
#
# Why (save!) is only ever the last form: a (save!) or (merge! …) earlier in a script stays done when a later form
# fails (verified on 11.16, 2026-11-05: an apply of add-entity!, save!, then a failing form left the entity saved).
# PLAN BEFORE BUILD (issue #41: a build of four apps went from init to the first model code with no plan, design or brief):
# `apply` and `body` refuse the FIRST model script (exit 2, nothing on stdout) until `gate-check.sh <p> build-ready`
# passes. That gate runs live here, so files written by hand count; its last PASS (.mpr-snapshots/.build-ready-pass) is
# reused until a file or folder in the project, or the gate itself, is newer (plan_stamp_ok). Never refused: a project with an applied row (a PASS
# in GATE-LOG.tsv that names a script in scripts/, or a commit that changed the .mpr together with one), PROJECT.md with
# `Adopted at stage: 5` or later, `Waived stage 4: <reason>`, `Build type: poc`, or an existing-app or a-la-carte entry
# mode. `lint` and `dry` write nothing and always run. No toolkit clone found, or no verdict from it: one warning, and it
# goes on. `plan` (no row) runs this guard alone: bin/mcp-call.py asks it before a raw apply that changes the model, so
# mcp__mendix__apply is covered too when .mcp.json starts `mendix-serve.sh mcp`. Not covered, no script of ours is in between:
# a client on the HTTP server itself, `mendix script run` by hand, Studio Pro. gate-check.sh names those afterwards (brief).
# Exit: 0 ok · 1 the script or the gate failed · 2 could not run, or refused.
root=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
case "${1:-}" in lint|dry|apply) [ -x "$MENDIX" ] && { mendix_cmds 2>/dev/null || L=$(mendix_lang 2>/dev/null || echo lisp); } ;; esac  # MX_RUN/MX_LINT
# save_model/restore_model: the .mpr and its mprcontents/ (absent in the one-file format), to and from $keep.
save_model() {
  keep=$(mktemp -d "${TMPDIR:-/tmp}/row-before.XXXXXX") && cp -p "$mpr" "$keep/model.mpr" || return 1
  [ ! -d "$(dirname "$mpr")/mprcontents" ] || cp -pR "$(dirname "$mpr")/mprcontents" "$keep/mprcontents"
}
restore_model() {
  _mc="$(dirname "$mpr")/mprcontents"
  if [ -d "$keep/mprcontents" ]; then  # copy beside it first, so a full disk leaves the model whole
    cp -pR "$keep/mprcontents" "$_mc.row$$" && rm -rf "$_mc" && mv "$_mc.row$$" "$_mc" || return 1
  fi
  cp -p "$keep/model.mpr" "$mpr"
}
# step <name> <command>...: run it with the output in $log, and print the short form (header, apply). Returns its exit code.
step() {
  _n=$1; shift; _o=$(mktemp "${TMPDIR:-/tmp}/row-out.XXXXXX") || return 2
  "$@" > "$_o" 2>&1; _rc=$?
  { echo "== $_n: exit $_rc"; cat "$_o"; echo; } >> "$log" 2>/dev/null || { cat "$_o"; rm -f "$_o"; return $_rc; }  # no log: print it all
  # a run answers on one line: (run ... (errors (error MML…)) (diagnostic warning CW… …)); a lint prints `error MML…  file:line`
  _d=$(tr -d '\r' < "$_o" | awk '{ gsub(/\((diagnostic|error) /, "\n&"); print }' | grep -E '^\((diagnostic (error|warning)|error) |^(error|warning)[: ]')
  _e=$(printf '%s\n' "$_d" | grep -E '^\((diagnostic error|error) |^error[: ]')  # errors first: 40 warnings must not push one out
  [ -z "$_e" ] || _d=$(printf '%s\n' "$_e"; printf '%s\n' "$_d" | grep -vE '^\((diagnostic error|error) |^error[: ]')
  echo "row: $_n: $([ $_rc -eq 0 ] && echo ok || echo "FAILED (exit $_rc)")"
  if [ -n "$_d" ]; then
    printf '%s\n' "$_d" | cut -c1-300 | head -40; _k=$(printf '%s\n' "$_d" | wc -l | tr -d ' ')
    [ "$_k" -le 40 ] || echo "row: ... and $((_k - 40)) more"
  fi
  [ $_rc -eq 0 ] || [ -n "$_e" ] || tail -c 2000 "$_o"  # failed with no error line of a known form, e.g. a Java exception after a warning
  rm -f "$_o"; return $_rc
}
# rows_applied: 0 when this project already has an applied row (header, PLAN BEFORE BUILD).
rows_applied() {
  _gl="$root/docs/progress/GATE-LOG.tsv"
  if [ -f "$_gl" ]; then  # field logs: `Hub:hub-01-module` for hub-01-module.scm, `01` and `core-04` for 01-core.scm, 04-pages.scm
    for _id in $(awk -F'\t' 'NR > 1 && $3 != "test" && $4 == "PASS" { sub(/^.*:/, "", $2); if ($2 !~ /^[A-Za-z0-9._-]+$/ || s[$2]++) next
      print $2; if (sub(/^.*-/, "", $2) && $2 ~ /^[0-9]/) print $2 }' "$_gl"); do
      for _d in "$root/scripts" "$root"/scripts/*/; do for _p in "" done-; do  # done-: the rename done-drift-check.sh asks for
        [ -f "$_d/$_p$_id.scm" ] && return 0
        case "$_id" in *[0-9]*) for _sf in "$_d/$_p$_id"[!A-Za-z0-9]*.scm; do [ -f "$_sf" ] && return 0; done ;; esac
      done; done
    done
  fi
  git -C "$root" log --name-status --format=tformat:@ -- '*.mpr' '*.scm' 2>/dev/null | awk '
    /^@/ { m = s = 0; next }
    /^M.*\.mpr"?$/ { m = 1 }  /^[AMR].*scripts\/.*\.scm"?$/ { s = 1 }
    m && s { f = 1 }
    END { exit !f }'
}
# plan_stamp_ok: 0 when gate-check.sh's last build-ready PASS still holds: nothing it could read (every file and folder but
# git, the model, build output, row scripts and gate logs) nor the gate itself is newer than its stamp. A folder's time
# moves when a file in it is added or deleted. An unrelated newer file only costs one more gate run.
plan_stamp_ok() {
  _st="$root/.mpr-snapshots/.build-ready-pass"; [ -f "$_st" ] || return 1
  [ -z "$(find "$tk/bin/gate-check.sh" "$tk/bin/lib" -newer "$_st" -print 2>/dev/null | head -1)" ] || return 1
  [ -z "$(find "$root" \( -name .git -o -name .mpr-snapshots -o -name .mendix-serve -o -name node_modules -o -name mprcontents -o -name .mendix-cache \
    -o -name theme-cache -o -name deployment -o -path "$root/scripts" -o -path "$root/docs/progress" \) -prune \
    -o ! -name '*.mpr' ! -name '*.lock' -newer "$_st" -print 2>/dev/null | head -1)" ]
}
# plan_guard: 0 = go on; 1 = refused, with one message on stderr.
plan_guard() {
  rows_applied && return 0
  tk=${MXTK_ROOT:-}
  [ -d "$tk/project-bin" ] || tk=$(sed -n 's/^| *Toolkit root *| *`\([^`]*\)`.*/\1/p' "$root/CLAUDE.local.md" 2>/dev/null | head -1)
  if [ ! -f "$tk/bin/gate-check.sh" ] || [ ! -f "$tk/project-bin/_position.sh" ]; then
    echo "row: warning: plan not checked, no toolkit clone found (set MXTK_ROOT, or the 'Toolkit root' row in CLAUDE.local.md)" >&2; return 0
  fi
  # the register gate-check.sh would write to: PROJECT.md, or analysis/<name>/PROJECT.md in a project without one
  pos=$(bash -c '. "$1/project-bin/_position.sh"; d=$2; [ -f "$d/PROJECT.md" ] || { . "$1/bin/lib/decision-register.sh"; mxtk_register_locate "$d"; case "$REGISTER" in */PROJECT.md) d=${REGISTER%/*} ;; esac; }
    mxtk_pos_read "$d" && echo "$POS_BUILD ${POS_ENTRY:-none} ${POS_ADOPTED:-none} $POS_WAIVED4 $POS_REG"' _ "$tk" "$root" 2>/dev/null)
  set -- $pos  # $1 build type, $2 entry mode, $3 adopted at, $4 stage 4 waived, $5 a register exists
  case "${1:-}|${2:-}|${3:-}|${4:-}" in "poc|"*|*"|existing-app-change|"*|*"|a-la-carte|"*|*"|"[567]"|"*|*"|1") return 0 ;; esac
  [ "${5:-}" = 1 ] && plan_stamp_ok && return 0
  bro=$(bash "$tk/bin/gate-check.sh" --no-html "$root" build-ready 2>&1); brc=$?
  case "$bro" in *"BUILD-READY: "*) ;; *) echo "row: warning: plan not checked, gate-check.sh gave no build-ready verdict (exit $brc)" >&2; return 0 ;; esac
  [ $brc -ne 0 ] || return 0
  {
    echo "row: REFUSED: no applied row found in this project ('$r' would be the first), and it is not build-ready. Missing:"
    printf '%s\n' "$bro" | grep -E '^ *✗|^Gate (BLOCKED|NOT EVALUATED)'
    if [ "${5:-}" = 0 ]; then
      echo "There is no PROJECT.md. Run this first; the commands below write to it:"
      echo "  \"$tk/bin/init-project.sh\" \"$root\""
    fi
    echo "Fix: do Stages 0-4 (skills/conversion-runbook.md in the toolkit), run this until it passes, then try again:"
    echo "  \"$tk/bin/gate-check.sh\" \"$root\" build-ready"
    if [ "${2:-}|${3:-}" = "none|none" ]; then
      echo "No entry mode is declared yet. Ask the user, then (a demo is --mode poc, which owes no plan):"
      echo "  \"$tk/bin/kickoff.sh\" \"$root\" --mode <poc|requirements-driven|migration|change> --by <name>"
    fi
    echo "Or, when this build is already under way (rows applied that the logs and git do not show), record that:"
    echo "  \"$tk/bin/gate-check.sh\" \"$root\" --adopt 5 --reason \"<what is built>\""
    echo "Or, when the user decides to build without a plan, record that in PROJECT.md:"
    echo "  \"$tk/bin/gate-check.sh\" \"$root\" --waive 4 --reason \"<why>\""
  } >&2
  return 1
}
[ "${1:-}" != plan ] || { r="an apply without a row"; plan_guard || exit 2; exit 0; }
RUN=${MX_RUN:-run-${L:-lisp}}; LINT=${MX_LINT:-check-${L:-lisp}}
if command -v find_project_mpr >/dev/null 2>&1; then mpr=$(find_project_mpr "$root"); else mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}; fi  # an older, project-edited mendix-bin.sh lacks find_project_mpr
what=${1:-}; r=${2:-}
[ -n "$what" ] && [ -n "$r" ] || { sed -n '2,46p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
if [ "$what" = trailer ]; then
  plan="$root/architecture/build-plan.md"
  [ -f "$plan" ] || { echo "row: no $plan; no trailer" >&2; exit 1; }
  # The row must be a row of the plan (first cell = the id, second an upper-case Kind), or the trailer tags nothing.
  awk -F'|' -v r="$r" '
    /^[ \t]*\|/ { c1 = $2; c2 = $3; gsub(/[` *\t\r]/, "", c1); gsub(/[` *\t\r]/, "", c2)
      if (c2 ~ /^[A-Z][A-Z-]*$/ && (c1 == r || (c1 ~ /^[0-9]+$/ && r ~ /^[0-9]+$/ && c1 + 0 == r + 0))) { f = 1; exit } }
    END { exit !f }' "$plan" || { echo "row: '$r' is not a row of $plan (| <id> | <KIND> | ... |); no trailer" >&2; exit 1; }
  echo "Row: $r"
  [ -f "$(dirname "$0")/_claims.sh" ] || exit 0
  . "$(dirname "$0")/_claims.sh"
  mxtk_extract_claims_tsv "$plan" 2>/dev/null | awk -F'\t' -v r="$r" '
    { t = $4; gsub(/[`*]/, "", t); if (t ~ /^\|/) { split(t, c, "|"); t = c[2] }
      sub(/^[ \t]+/, "", t); sub(/^[Rr][Oo][Ww][Ss]?[ \t:#]*/, "", t); split(t, w, /[^A-Za-z0-9._-]/); t = w[1]
      if (t == r || (t ~ /^[0-9]+$/ && r ~ /^[0-9]+$/ && t + 0 == r + 0)) out = out (out == "" ? "" : ", ") $5 ($6 != "-" ? " (" $6 ")" : "") }
    END { if (out != "") print "Claims: " out }'
  exit 0
fi
f="$root/scripts/$r.scm"
[ -f "$f" ] || { echo "row: no script $f" >&2; exit 2; }
head -1 "$f" | grep -q '^(import' || { echo "row: $f must start with (import (scheme base) (mendix))" >&2; exit 2; }
grep -q '(save!)' "$f" && { echo "row: $f holds (save!); remove it, saving is the lead's last-form step" >&2; exit 2; }

case "$what" in body|apply) plan_guard || exit 2 ;; esac
[ "$what" = body ] || [ -x "$MENDIX" ] || { echo "row: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
case "$what" in
  body) sed '1d' "$f" ;;
  lint) "$MENDIX" $LINT "$f" --mpr-file "$mpr" ;;
  dry)  "$MENDIX" $RUN "$mpr" "$f" --dry-run --output-limit 72000 ;;
  apply)
    if "$root/bin/mendix-serve.sh" status >/dev/null 2>&1; then
      echo "row: the MCP server holds the project; run 'bin/row.sh body $r' through mcp__mendix__apply instead" >&2; exit 2
    fi
    if command -v mendix_lock_check >/dev/null 2>&1 && ! mendix_lock_check "$mpr"; then echo "row: nothing applied" >&2; exit 2; fi
    log="$root/.mendix-serve/row-$(printf '%s' "$r" | tr '/' '-').log"; mkdir -p "$root/.mendix-serve"; (: > "$log") 2>/dev/null
    echo "row: full output: ${log#"$root"/}"
    step lint "$MENDIX" $LINT "$f" --mpr-file "$mpr" || exit 1
    step "dry run" "$MENDIX" $RUN "$mpr" "$f" --dry-run --output-limit 72000 || { echo "row: dry run failed; nothing applied" >&2; exit 1; }
    save_model || { echo "row: cannot copy the model before the save; nothing applied" >&2; rm -rf "$keep"; exit 2; }
    tmp=$(mktemp "${TMPDIR:-/tmp}/row.XXXXXX") || { rm -rf "$keep"; exit 2; }
    { cat "$f"; echo; echo "(save!)"; } > "$tmp"
    step "apply and save" "$MENDIX" $RUN "$mpr" "$tmp" --output-limit 72000; rc=$?; rm -f "$tmp"
    [ $rc -eq 0 ] || rm -rf "$keep"
    [ $rc -ne 7 ] || { echo "row: another writer holds the app (exit 7: Studio Pro or an MCP server); nothing saved" >&2; exit 2; }
    [ $rc -eq 0 ] || { echo "row: run failed (exit $rc); nothing saved" >&2; exit 1; }
    "$root/bin/mendix-gate.sh" check "$r"; rc=$?
    if [ $rc -eq 1 ] && [ "${ROW_KEEP:-0}" != 1 ]; then
      if "$root/bin/mendix-serve.sh" status >/dev/null 2>&1 || { command -v mendix_lock_check >/dev/null 2>&1 && ! mendix_lock_check "$mpr"; }; then
        echo "row: check failed, and the app was opened meanwhile: NOT put back. Close it, then copy model.mpr and mprcontents/ back from $keep" >&2; exit 1
      fi
      restore_model || { echo "row: check failed and the model could not be put back; the copy from before the save is $keep" >&2; exit 1; }
      rm -rf "$keep"; echo "row: check failed; the model is back as it was before this row (ROW_KEEP=1 keeps a failed row)" >&2; exit 1
    fi
    rm -rf "$keep"
    [ $rc -ne 1 ] || { echo "row: check failed; the row stays saved (ROW_KEEP=1)" >&2; exit 1; }
    [ $rc -eq 0 ] || { echo "row: the check could not run; the row is saved, not checked: run bin/mendix-gate.sh check $r" >&2; exit 2; }
    echo "row: commit with the row's trailers: git commit -m \"Row $r: ...\" -m \"\$(bin/row.sh trailer $r)\" -- <paths>" ;;
  *) echo "usage: $0 lint|dry|apply|body|trailer <row>" >&2; exit 2 ;;
esac
