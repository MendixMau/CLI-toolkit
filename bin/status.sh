#!/usr/bin/env bash
# status.sh — one screen: where this project is, what is done, what is overdue, and the ONE next
# action. Facts only, condensed from the instruments that already exist (gate-check.sh, the
# obligation check, coherence-cadence.sh, the doctor receipt, docs/BUILD-LOG.md, PROJECT.md).
#
#   bin/status.sh <project-root>          # the screen
#   bin/status.sh <project-root> --brief  # the three lines an agent posts in chat, plus
#                                         # "Tokens this stage:" from bin/token-burn.sh, plus a
#                                         # WATCH line only when something below is wrong
#
# WHY. gate-check.sh answers "may stage N close?" in ~75 lines, and on a greenfield project at
# Stage 5 it asked for source-sufficiency and a cutover row (greenfield pilot, 2026-09-04).
# A person or agent arriving mid-project asks a different question — "where am I and what do
# I do next?" — and nothing answered it in one place, so sessions re-derived it from memory,
# which the register on a real project (2026-07-24) shows being wrong twice in one day.
#
# JUDGEMENT STAYS IN THE SKILLS (skills-over-scripts.md). The NEXT line is an ordered lookup
# over facts the instruments already emit, listed in next_action() with the skill that owns
# each rule; it never invents a verdict. If two rules fire, the earlier one wins, because it
# is the one that blocks the later.
#
# Exit 0 always — status is read, never gated on. POSIX shell + coreutils; runs gate-check
# once (≈5 s on a small project) to get obligations, artifacts and stage verdicts.
set -u
TOOLKIT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Shared tokeniser (see bin/lib/entry-mode.sh) — this screen used to run its own
# anchored regex, which happened to read entry mode correctly while gate-check.sh's
# old unanchored globs did not: the screen and the verdict disagreed and only the
# screen was read, which is why the verdict bug went unnoticed for as long as it did.
# One parser now, so a display fix and a gating fix can never diverge again.
. "$TOOLKIT_ROOT/bin/lib/entry-mode.sh"
. "$TOOLKIT_ROOT/bin/lib/placeholders.sh"
PROJECT_DIR="${1:-}"; BRIEF=0
for a in "$@"; do case "$a" in --brief) BRIEF=1 ;; esac; done
case "$PROJECT_DIR" in ""|--*) echo "usage: bin/status.sh <project-root> [--brief]" >&2; exit 1 ;; esac
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)" || { echo "not a directory: $1" >&2; exit 1; }
REG="$PROJECT_DIR/PROJECT.md"
[ -f "$REG" ] || { echo "no PROJECT.md in $PROJECT_DIR — run bin/init-project.sh first" >&2; exit 1; }
NAME="$(basename "$PROJECT_DIR")"

# --- session folder (#447) ------------------------------------------------------------------
# Claude Code finds .claude/agents/ (and CLAUDE.md) by walking UP from the folder the session was
# launched in. A lead started in a sibling folder saw no project agents and ran a whole Stage 5
# build (110 execs) on general-purpose agents, with nothing saying why (field 2026-10-17).
# status.sh runs in the session's cwd, so it can say so. Silent at the root or any folder below
# it (two pwd -P builtins); only the warning path asks _common.sh's own walk (mxtk_walk_root, in
# a subshell so its env loading cannot leak) which project the cwd belongs to instead.
CWD_NOTE=""
_pd="$(cd "$PROJECT_DIR" && pwd -P)"; _cw="$(pwd -P)"
case "$_cw/" in "$_pd"/*) ;; *)
  _cr="$(PROJECT_ROOT="$PROJECT_DIR" . "$TOOLKIT_ROOT/project-bin/_common.sh" >/dev/null 2>&1; mxtk_walk_root "$_cw" 2>/dev/null)"
  CWD_NOTE="session cwd $_cw is not the project root${_cr:+ (it belongs to $_cr)}: project agents and CLAUDE.md will not load; restart the session in $PROJECT_DIR" ;;
esac

# --- register facts -------------------------------------------------------------------------
STAGE_LINE="$(awk '/^## Current stage/{f=1;next} f && /^\*\*Stage/{print;exit}' "$REG" | sed -E 's/\*\*//g; s/,? *(in progress)?\.?$//')"
[ -n "$STAGE_LINE" ] || STAGE_LINE="(no Current stage line in PROJECT.md)"

# --- pipeline mode (#4) ---------------------------------------------------------------------
# PROJECT.md `Pipeline mode: high-speed | balanced | high-quality`; env MXTK_PIPELINE_MODE wins;
# no line or an unknown value = balanced (same rule as project-bin/_common.sh mxtk_pipeline_mode).
# Printed so the session sees which restart/LOOK cadence applies: table in skills/mendixcli-build-loop.md.
PMODE="${MXTK_PIPELINE_MODE:-}"
[ -n "$PMODE" ] || PMODE="$(sed -nE 's/^[*_ >-]*[Pp]ipeline mode:[*_ `]*([A-Za-z-]*).*/\1/p' "$REG" | head -1)"
case "$(printf '%s' "$PMODE" | tr 'A-Z' 'a-z')" in
  high-speed) PMODE=high-speed ;; high-quality) PMODE=high-quality ;; *) PMODE=balanced ;;
esac
ENTRY_RAW="$(awk '
  { line = $0
    gsub(/^[ \t>*_-]+/, "", line)
    i = index(line, ":"); if (i == 0) next
    key = tolower(substr(line, 1, i - 1)); gsub(/^[ \t]+|[ \t]+$/, "", key)
    if (key ~ /^\*\*[^*\/ \t]/) key = substr(key, 3)
    if (key ~ /[^*\/ \t]\*\*$/) key = substr(key, 1, length(key) - 2)
    if (key != "entry mode") next
    v = substr(line, i + 1); gsub(/\*/, "", v); gsub(/^[ \t]+|[ \t]+$/, "", v)
    if (v != "") { print v; exit }
  }
' "$REG")"
# ...or the register's Decisions row "| P | Entry mode greenfield; ... |" (both field builds wrote only that).
[ -n "$ENTRY_RAW" ] || ENTRY_RAW="$(entry_mode_decision_row "$REG")"
ENTRY="$(entry_mode_token "$ENTRY_RAW" 2>/dev/null)"
ADOPTED="$(grep -m1 -oE '^Adopted at stage: *[0-9P]+' "$REG" | sed 's/^Adopted at stage: *//')"
SKELETON="$(grep -m1 -oE '^Skeleton proven [0-9-]+' "$REG" | sed 's/^Skeleton proven //')"
UNSYNCED="$(grep -c 'UNSYNCED' "$REG" 2>/dev/null)"; UNSYNCED="${UNSYNCED:-0}"
OPEN_Q="$(awk '/^## Open questions/{f=1;next} /^## /{f=0} f && /^\| *[^|#-]/ && $0 !~ /Question *\|/ {print}' "$REG" | grep -ciE '\| *(OPEN|RAISED|PENDING)')"; OPEN_Q="${OPEN_Q:-0}"
TK_COMMIT_REG="$(grep -m1 -oE '^Toolkit commit: *[0-9a-f]+' "$REG" | sed 's/^Toolkit commit: *//')"
TK_COMMIT_NOW="$(git -C "$TOOLKIT_ROOT" rev-parse --short HEAD 2>/dev/null || echo '?')"

# --- scripts and gates ----------------------------------------------------------------------
MDL_DIR="$PROJECT_DIR/mdlsource"
N_SCRIPTS=0; N_DONE=0
if [ -d "$MDL_DIR" ]; then
  N_SCRIPTS="$(find "$MDL_DIR" -name '*.mdl' -not -path '*/gallery/*' | wc -l | tr -d ' ')"
  N_DONE="$(find "$MDL_DIR" -name 'done-*.mdl' | wc -l | tr -d ' ')"
fi
# Mendix CLI route (stages 5-7 of this fork): row scripts are scripts/<row>.scm, gates log to docs/progress/GATE-LOG.tsv,
# and DONE lives in the build plan's State column; mdlsource/ does not exist there.
CLI_ROUTE=0
if [ "$N_SCRIPTS" = 0 ] && [ -d "$PROJECT_DIR/scripts" ]; then
  N_SCRIPTS="$(find "$PROJECT_DIR/scripts" -name '*.scm' | wc -l | tr -d ' ')"
  [ "$N_SCRIPTS" -gt 0 ] && CLI_ROUTE=1
  if [ -f "$PROJECT_DIR/architecture/build-plan.md" ]; then
    # Same done rule as gate-check's Stage 5 (stage5_cli_check is_done, "N of N BUILD row(s) done"): a numbered
    # BUILD row (10a too), State starting DONE or built. Matching "| DONE" only read build1's 16 built rows as 0 done-.
    # The State cell is the column whose HEADER is State (F2-3, field run build2: a plan with no State column had its
    # Depends-on cell read as State); a table with no State header has no done row.
    N_DONE="$(tr -d '\r' < "$PROJECT_DIR/architecture/build-plan.md" | awk -F'|' '
      /^[[:space:]]*$/ { next }
      !/^[[:space:]]*\|/ { sc = 0; next }
      /^[[:space:]]*\|[[:space:]:|-]*$/ { next }
      /^\|[[:space:]]*[0-9]+[a-z]?[[:space:]]*\|/ {
        kind = 0; for (i = 2; i < NF; i++) { c = $i; gsub(/[ `\t]/, "", c); if (c == "BUILD") kind = 1 }
        if (!sc) next
        st = $sc; gsub(/^[[:space:]`*]+/, "", st)
        if (kind && tolower(st) ~ /^(done|built)([^a-z]|$)/) n++
        next }
      /^[[:space:]]*\|[[:space:]]*[0-9]/ { next }   # another data row (3.1): not a header
      { sc = 0; for (i = 2; i < NF; i++) { c = tolower($i); gsub(/[ \t*`_]/, "", c); if (c == "state") sc = i } }
      END { print n + 0 }')"
  fi
fi
BUILD_LOG="$PROJECT_DIR/docs/BUILD-LOG.md"
LAST_FAIL=""; N_PASS=0
if [ -f "$BUILD_LOG" ]; then
  # latest row per script: `| when | `script` | gate | result | detail |`
  LATEST="$(grep -E '^\| *[0-9]{4}-' "$BUILD_LOG" | awk -F'|' '{gsub(/[` ]/,"",$3); gsub(/ /,"",$4); last[$3]=$4} END{for (s in last) print s, last[s]}')"
  N_PASS="$(printf '%s\n' "$LATEST" | grep -c ' pass$')"; N_PASS="${N_PASS:-0}"
  LAST_FAIL="$(printf '%s\n' "$LATEST" | grep -vE ' pass$' | awk '{print $1}' | head -3 | tr '\n' ' ')"
fi
if [ "$CLI_ROUTE" = 1 ] && [ -f "$PROJECT_DIR/docs/progress/GATE-LOG.tsv" ]; then
  # Scripts with a check PASS, not PASS labels: a label with no scripts/<label>.scm (field run build1: the
  # deliberate-break label break-demo-after-tests) read "16 written, 17 gate-pass" (F-21). A script matches a
  # label that is its basename, or the row number it starts with ("07" for 07-mf-seed.scm).
  N_PASS="$( { find "$PROJECT_DIR/scripts" -name '*.scm' | sed 's#.*/##; s/\.scm$//; s/^/S	/'
               tr -d '\r' < "$PROJECT_DIR/docs/progress/GATE-LOG.tsv" | awk -F'\t' 'NR>1 && $3=="check" && $4=="PASS" {print "P\t" $2}'; } \
             | awk -F'\t' '$1=="S"{s[$2]=1; next} $1=="P"{p[$2]=1}
                 END { n=0; for (k in s) { hit=(k in p); if (!hit) { for (l in p) if (index(k, l "-")==1) { hit=1; break } } if (hit) n++ } print n }')"
fi
# The Mendix CLI route as gate-check.sh tests it (bin/mendix-gate.sh installed), or row scripts already on disk.
# There the gate results are GATE-LOG.tsv lines (time, row, gate, result, seconds: project-bin/mendix-gate.sh),
# never BUILD-LOG.md rows, so a red newest gate used to show nowhere on this screen. File order is time order.
GATE_ROUTE="$CLI_ROUTE"; [ -f "$PROJECT_DIR/bin/mendix-gate.sh" ] && GATE_ROUTE=1
if [ "$GATE_ROUTE" = 1 ] && [ -f "$PROJECT_DIR/docs/progress/GATE-LOG.tsv" ]; then
  LAST_FAIL="$(tr -d '\r' < "$PROJECT_DIR/docs/progress/GATE-LOG.tsv" | awk -F'\t' '
    NR>1 && ($3=="check" || $3=="build") && $4!="" {row[$3]=$2; res[$3]=$4; at[$3]=$1}
    END { n=split("check build", g, " ")
          for (i=1; i<=n; i++) if ((g[i] in res) && res[g[i]]!="PASS") printf "%s %s (row %s, %s) ", g[i], res[g[i]], row[g[i]], at[g[i]] }')"
fi
# Gate-passed scripts still on disk WITHOUT done- (#210). Joined against the files, not read off
# the log alone: a script renamed to done- keeps its old name in the log, and counting those made
# the list point at files that no longer exist.
STALL_LIST=""
if [ -f "$BUILD_LOG" ] && [ -d "$MDL_DIR" ]; then
  STALL_LIST="$( { find "$MDL_DIR" -name '*.mdl' -not -name 'done-*' -not -path '*/gallery/*' | sed 's#.*/##; s/^/F /'
                   printf '%s\n' "$LATEST" | awk '$2=="pass" {print "P " $1}'; } \
                 | awk '$1=="F"{f[$2]=1; next} $1=="P"{p[$2]=1} END{for (k in p) if (k in f) print k}' | sort )"
fi
N_STALL="$(printf '%s' "$STALL_LIST" | grep -c .)"; N_STALL="${N_STALL:-0}"
NOT_DONE_PASS="$(printf '%s\n' "$STALL_LIST" | sed '/^$/d' | head -3 | tr '\n' ' ')"
# done- is gated on the coverage checklist (iterative-build-loop.md). Field case 2026-10-06: 47
# scripts built, 0 done-, progress report empty — the checklist could never pass and nothing said
# so. Several gate-passes and ZERO done- is a stall, not a backlog.
DONE_STALL=""
[ "$N_DONE" -eq 0 ] && [ "$N_STALL" -ge 3 ] && DONE_STALL="done- stalled: $N_STALL gate-pass, 0 done-"
# the progress report (or an older build-plan.html) older than the newest mdlsource/ change reads as a plan nobody is building.
BP_STALE=""
BP_HTML="$PROJECT_DIR/architecture/progress-report.html"
[ -f "$BP_HTML" ] || BP_HTML="$PROJECT_DIR/architecture/build-plan.html"  # pre-progress-report projects
if [ -f "$BP_HTML" ] && [ -d "$MDL_DIR" ] && git -C "$PROJECT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
  _mdl_ts="$(git -C "$PROJECT_DIR" log -1 --format=%ct -- mdlsource 2>/dev/null)"
  # Commit time when the page is tracked (a fresh clone resets every mtime); mtime only for an
  # untracked, locally generated page.
  _bp_ts="$(git -C "$PROJECT_DIR" log -1 --format=%ct -- "${BP_HTML#"$PROJECT_DIR"/}" 2>/dev/null)"
  [ -n "$_bp_ts" ] || _bp_ts="$(stat -c %Y "$BP_HTML" 2>/dev/null || stat -f %m "$BP_HTML" 2>/dev/null)"
  case "$_mdl_ts$_bp_ts" in ''|*[!0-9]*) : ;; *)
    [ "$_bp_ts" -lt "$_mdl_ts" ] && BP_STALE="$(basename "$BP_HTML") STALE (older than the newest mdlsource/ commit — bin/progress-report.py <project-root>)" ;;
  esac
fi
# Agent slots still unfilled (#211) — by design until each agent's stage starts, never invisible.
PH_TOTAL="$(mxtk_placeholder_total "$PROJECT_DIR"/.claude/agents/*.md "$PROJECT_DIR/CLAUDE.local.md")"
PH_FILES="$(mxtk_placeholders "$PROJECT_DIR"/.claude/agents/*.md "$PROJECT_DIR/CLAUDE.local.md" | grep -c .)"

# --- existing-app-change: the delivery round, not the stage (#301) ----------------------------
# A change stream on a live app is delivered as rounds of small stories, and the stage line stood
# still at "Stage 1" through four delivered rounds (field, 2026-10-13). The round is the unit of
# status in that mode: PROJECT.md "## Rounds" (skills/existing-app-change.md), one row per round,
# columns found by header name. The LAST row is the round in flight. Nothing here is read, and
# nothing printed, in the other entry modes.
ROUND_LINE=""; EAC=0
if [ "$ENTRY" = "existing-app-change" ]; then
  EAC=1
  ROUND_LINE="$(awk -F'|' '
    function trim(s) { gsub(/^[ \t*`]+|[ \t*`]+$/, "", s); return s }
    function cell(k) { return (k in col) ? trim($(col[k])) : "" }
    /^## +Rounds *$/ { sec = 1; next }
    sec && /^## / { sec = 0 }
    !sec || !/^\|/ { next }
    !hdr { for (i = 2; i < NF; i++) col[tolower(trim($i))] = i; hdr = 1; next }
    /^\| *:?-/ { next }
    { n++; r = cell("round"); t = cell("title"); s = cell("state"); st = cell("stories")
      if (tolower(s) ~ /^delivered/) d++ }
    END {
      if (!n) { print "none recorded — add a row to PROJECT.md \"## Rounds\" when a round starts (skills/existing-app-change.md)"; exit }
      printf "Round %s: %s — %s%s · %d of %d round(s) delivered\n", r, (t != "" ? t : "(no title)"), (s != "" ? s : "(no state)"), (st != "" ? " · stories: " st : ""), d, n
    }' "$REG")"
fi

# --- targeted manual Studio Pro steps (#298) -------------------------------------------------
# docs/manual-steps.md, from templates/manual-steps.md: one "- [ ] Done" line per step, ticked
# when the step is done (by hand or by patch). Pending = unticked. Fenced blocks are skipped so
# the template's worked example never counts. No file, no output — the screen is unchanged.
MANUAL=""
MS_FILE="$PROJECT_DIR/docs/manual-steps.md"
if [ -f "$MS_FILE" ]; then
  MANUAL="$(awk '
    /^[ \t]*```/ { fence = !fence; next }
    fence { next }
    /^[ \t]*[-*] \[ \] *(\*\*)?Done/ { p++; t++ }
    /^[ \t]*[-*] \[[xX]\] *(\*\*)?Done/ { t++ }
    END { printf "manual steps pending %d of %d", p, t }' "$MS_FILE")"
fi

# --- app map freshness (#297) --------------------------------------------------------------
# The map (skills/app-analysis.md) costs hours on a large model, so how stale it is matters:
# app-facts.sh --freshness compares the .mpr Unit table now with the {UnitID: ContentsHash}
# snapshot the last map stored. No map, no line — the screen is unchanged for projects without one.
APPMAP=""
if [ -f "$PROJECT_DIR/analysis/app-facts/manifest.json" ]; then
  APPMAP="$(PROJECT_ROOT="$PROJECT_DIR" bash "$TOOLKIT_ROOT/project-bin/app-facts.sh" --freshness \
            --facts-dir "$PROJECT_DIR/analysis/app-facts" 2>/dev/null | head -1)"
fi

# --- doctor receipt -------------------------------------------------------------------------
DR="$PROJECT_DIR/.claude/.doctor-receipt"
if [ -f "$DR" ]; then
  DR_VERDICT="$(awk 'NR==1{print $3}' "$DR")"
  DR_MTIME="$(stat -c %Y "$DR" 2>/dev/null)"; [ -n "$DR_MTIME" ] || DR_MTIME="$(stat -f %m "$DR" 2>/dev/null)"
  DR_AGE_MIN=$(( ( $(date +%s) - ${DR_MTIME:-0} ) / 60 )); [ "$DR_AGE_MIN" -lt 0 ] && DR_AGE_MIN=0   # clock skew reads as "just now", never as "days ago"
  if [ "$DR_AGE_MIN" -lt 90 ]; then DR_AGE="${DR_AGE_MIN} min ago"; elif [ "$DR_AGE_MIN" -lt 2880 ]; then DR_AGE="$((DR_AGE_MIN/60)) h ago"; else DR_AGE="$((DR_AGE_MIN/1440)) days ago"; fi
  DOCTOR="doctor $DR_VERDICT, $DR_AGE"
else
  DOCTOR="doctor never run here"
fi

# --- lint gate's last recorded run (project-bin/lint-gate.sh writes this every invocation that
# reaches a verdict; never docs/BUILD-LOG.md's exec table) -----------------------------------
LINT_LAST="$PROJECT_DIR/.claude/loop/lint-last.json"
if [ -f "$LINT_LAST" ]; then
  LINT_VERDICT="$(grep -m1 '"verdict"' "$LINT_LAST" | sed -E 's/.*"verdict": *"([^"]+)".*/\1/')"
  LINT_TS="$(grep -m1 '"timestamp"' "$LINT_LAST" | sed -E 's/.*"timestamp": *"([^"]+)".*/\1/')"
  LINT="lint ${LINT_VERDICT:-?} (${LINT_TS:-unknown time})"
elif [ "$GATE_ROUTE" = 1 ]; then
  LINT=""   # project-bin/lint-gate.sh is cut on the Mendix CLI route: nothing can ever record one, so no notice
else
  LINT="lint gate never recorded here"
fi

# --- instruments: gate-check (once), coherence cadence --------------------------------------
# --no-html: a status READ must not rewrite the project dashboard (merge review 2026-09-08 — a
# probe on a wired project left index.html modified, the same clean-tree trip as doctor receipts).
GC="$("$TOOLKIT_ROOT/bin/gate-check.sh" --no-html "$PROJECT_DIR" 2>/dev/null)"
NEED_ATTN="$(printf '%s\n' "$GC" | awk '/^Needs attention/{f=1;next} /^Next up:|^Approved over a failing gate:/{f=0} f' | sed -E 's/^ +//' | cut -c1-140)"
# #207: a CONFIRMED approval sitting on a red gate. gate-check names it; this repeats it, because
# the approval row is what everyone reads afterwards and the gate is read by nobody.
APPROVED_OVER="$(printf '%s\n' "$GC" | grep -m1 '^Approved over a failing gate:' | sed -E 's/^Approved over a failing gate: *//; s/ — .*$//')"
N_ATTN="$(printf '%s\n' "$GC" | grep -oE '[0-9]+ need attention' | grep -oE '^[0-9]+' || echo 0)"
OB_PENDING="$(printf '%s\n' "$GC" | grep -E '^Obligation ' | grep -E ' (PENDING|FAULT) ' | awk '{print $2": "$3}' | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
# NEXT never sends a project to final-look (the Stage 6 whole-app LOOK) before Stage 6: a Stage 1
# project was told "discharge: final-look" and never saw gate-check's "Next up:" hint behind it
# (review of #303). final-look ONLY, and only when the stage line is gate-check's own derived
# readout — the same rule obligation-check.sh applies once it prints NOT YET DUE (#321), at which
# point final-look never reaches OB_PENDING and this is a no-op. Every other obligation keeps its
# place in NEXT whatever the stage line says: a hand-written or lagging line must not hide the
# module passes a project with an opened module owes (review of #326). The FIRST "Stage N" on the
# line is the stage; the screen's "obligations pending" line still lists final-look.
OB_NEXT="$OB_PENDING"
case "$STAGE_LINE" in *"(derived by gate-check"*)
  CUR_STAGE="$(printf '%s\n' "$STAGE_LINE" | grep -oE 'Stage [0-9P]' | head -1 | sed 's/^Stage //')"
  FL_FROM="$(awk -F'\t' '$1=="final-look"{print $8; exit}' "$TOOLKIT_ROOT/bin/lib/obligations.tsv" 2>/dev/null)"
  case "$CUR_STAGE:$FL_FROM" in
    P:[0-9]*) _behind=1 ;;
    [0-9]:[0-9]*) [ "$CUR_STAGE" -lt "$FL_FROM" ] && _behind=1 || _behind=0 ;;
    *) _behind=0 ;;
  esac
  [ "$_behind" = 1 ] && OB_NEXT="$(printf '%s\n' "$OB_PENDING" | tr ',' '\n' | sed -E 's/^ +//' | grep -v '^final-look:' | paste -s -d, - | sed 's/,/, /g')" ;;
esac
MOD_OPENED="$(printf '%s\n' "$GC" | grep -m1 -E '^Obligation look ' | grep -q 'no module has been opened' && echo 0 || echo '≥1')"
GC_NEXT="$(printf '%s\n' "$GC" | grep -m1 '^Next up:' | sed 's/^Next up: *//')"
TK_UPD="$(printf '%s\n' "$GC" | grep -m1 '^Toolkit updates:' | sed 's/^Toolkit updates: *//; s/\..*$//')"
COH=""
if [ -x "$PROJECT_DIR/bin/coherence-cadence.sh" ]; then
  COH_OUT="$(cd "$PROJECT_DIR" && bash bin/coherence-cadence.sh 2>/dev/null | tail -1 | sed -E 's/^ +//')"
  COH="coherence $COH_OUT"
elif [ "$GATE_ROUTE" != 1 ]; then
  COH="coherence: cadence script not installed"   # cut on the Mendix CLI route, so not a notice there
fi

# existing-app-change: a change stream delivered in rounds does not fill the pipeline agent stubs,
# and "agent slots unfilled: 35 in 6 file(s)" sat in WATCH through four delivered rounds (#301).
# In that mode only, that one WATCH item is dropped; the round line above is the progress readout.
# done- stays: Stage 5-6 run the build loop unchanged in this mode (existing-app-change.md), and
# the stub NEXT rule stays because it still fires only at Stage 5-7. Every other mode prints
# exactly as before (tests/wave2/test-status-existing-app.sh, byte-diff).

# --- NEXT: ordered lookup, earliest wins. Owner skill in the right-hand comment. -------------
next_action() {
  if [ -n "$APPROVED_OVER" ]; then echo "$APPROVED_OVER is approved in PROJECT.md but its gate FAILS — fix the gate, or re-open the approval with the user (bin/gate-check.sh)"; return; fi   # conversion-runbook.md §2
  if [ "$N_ATTN" -gt 0 ]; then echo "fix what gate-check flags: $(printf '%s\n' "$NEED_ATTN" | head -1)"; return; fi   # conversion-runbook.md §2
  case "$STAGE_LINE" in *"Stage 5"*|*"Stage 6"*|*"Stage 7"*)
    if [ -z "$SKELETON" ]; then echo "run the walking skeleton before the first module (skills/walking-skeleton.md)"; return; fi ;;  # walking-skeleton.md
  esac
  case "$STAGE_LINE" in *"Stage 5"*|*"Stage 6"*|*"Stage 7"*)
    if [ "${PH_TOTAL:-0}" -gt 0 ]; then echo "complete the agent stubs: $PH_TOTAL unfilled {{...}} slot(s) in $PH_FILES file(s) — bin/sync-project.sh lists them (agent-roles.md)"; return; fi ;;
  esac
  if [ "$UNSYNCED" -gt 0 ]; then echo "ba-agent flushes $UNSYNCED UNSYNCED marker(s) in PROJECT.md — every gate is blocked until then (conversion-runbook.md §3b)"; return; fi
  case "$COH" in *"DUE"*) echo "run process-coherence-pass.md — the cross-module seam check is due"; return ;; esac   # process-coherence-pass.md
  if [ -n "$LAST_FAIL" ] && [ "$GATE_ROUTE" = 1 ]; then echo "newest gate run is not PASS: ${LAST_FAIL}— fix the errors it printed, (save!), then bin/mendix-gate.sh check <row> again (docs/progress/GATE-LOG.tsv)"; return; fi   # mendixcli-build-loop.md GATE
  if [ -n "$LAST_FAIL" ]; then echo "last gate FAILED for: ${LAST_FAIL}— fix and re-exec (docs/BUILD-LOG.md, .mpr-snapshots/last-mxbuild-errors.json)"; return; fi   # iterative-build-loop.md Gate: BUILD
  if [ -n "$DONE_STALL" ]; then echo "$DONE_STALL — done- needs the coverage checklist; run bin/coverage-preflight.sh to see what blocks it (iterative-build-loop.md)"; return; fi
  if [ -n "$NOT_DONE_PASS" ]; then echo "gate-passed but not done-: ${NOT_DONE_PASS}— walk the happy path + coverage checklist, then write the done- signal, a TIMELOG row plus a Step <n> commit, not a file rename (iterative-build-loop.md 'Marking a row DONE', step 15)"; return; fi
  if [ -n "$OB_NEXT" ]; then echo "discharge: $OB_NEXT (bin/lib/obligations.tsv names the artifact each owes)"; return; fi
  [ -n "$GC_NEXT" ] && { echo "$GC_NEXT"; return; }
  echo "nothing overdue — take the next script in architecture/build-plan.md"
}
NEXT="$(next_action)"

# --- context packs reachable? -------------------------------------------------------------
# A brief with no "### Build steps" table makes context-pack.sh exit 3, and the helper is handed
# the whole reading list instead of one file for its step. Silent by design (old briefs must keep
# working), which is why nobody noticed: two field builds (2026-10-07) ran with packs on and no
# pack ever written, while long-lived build helpers grew to 200k tokens of context.
PACK_GAP=""
case "$STAGE_LINE" in *"Stage 5"*|*"Stage 6"*)
  _pk="$(sed -nE 's/^[*_ -]*Context packs:[*_ ]*[`]?([A-Za-z-]+).*/\1/p' "$REG" 2>/dev/null | head -1 | tr 'A-Z' 'a-z')"
  if [ "${MXTK_CONTEXT_PACKS:-$_pk}" != "off" ]; then
    _nb=0; _nm=0
    for _b in "$PROJECT_DIR"/architecture/modules/*/module-brief.md "$PROJECT_DIR"/architecture/modules/*-brief.md; do
      [ -f "$_b" ] || continue
      _nb=$((_nb + 1)); grep -q '^### Build steps' "$_b" || _nm=$((_nm + 1))
    done
    # F2-17 (field run build2): a lead building every row alone hands no pack to anyone, and read this as a step it
    # had skipped. Packs are for helper agents; say so, and how to silence it when there are none.
    [ "$_nm" -gt 0 ] && PACK_GAP="context packs unused: $_nm of $_nb brief(s) have no '### Build steps' table, so a helper agent would get the full reading list (module-brief.md); a lead building every row itself needs none: 'Context packs: off' in PROJECT.md"
  fi ;;
esac

# --- lint debt versioned? -------------------------------------------------------------------
# The lint ratchet, the acceptance log (who accepted which rise, security tier included) and
# project-local rules live under .claude/. A project .gitignore with `/.claude/` drops all three
# from git, so a fresh clone takes whatever it sees as a new baseline and the acceptances are
# lost, with no other check noticing (#523). Re-including needs `/.claude/*` plus negations —
# git cannot re-include a file whose parent directory is excluded.
LINT_UNVERSIONED=""; _tab="$(printf '\t')"
if git -C "$PROJECT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
  for _lf in .claude/lint-baseline.json .claude/lint-acceptances.tsv .claude/lint-rules; do
    [ -e "$PROJECT_DIR/$_lf" ] || continue
    _probe="$_lf"; [ -d "$PROJECT_DIR/$_lf" ] && _probe="$(cd "$PROJECT_DIR" && ls "$_lf"/*.star 2>/dev/null | head -1)"
    [ -n "$_probe" ] || continue
    # -q decides (a negated `!` match is NOT ignored); -v only names the line, and prints
    # negations too.
    git -C "$PROJECT_DIR" check-ignore -q -- "$_probe" 2>/dev/null || continue
    _ig="$(git -C "$PROJECT_DIR" check-ignore -v -- "$_probe" 2>/dev/null | head -1)" || _ig=""
    _src="${_ig%%"$_tab"*}"; _gf="${_src%%:*}"; _src="${_src#*:}"; _gl="${_src%%:*}"; _gp="${_src#*:}"
    LINT_UNVERSIONED="${LINT_UNVERSIONED:+$LINT_UNVERSIONED, }$_lf (${_gf}:${_gl} '${_gp}')"
  done
  [ -n "$LINT_UNVERSIONED" ] && LINT_UNVERSIONED="lint debt is not versioned: git-ignored $LINT_UNVERSIONED — use '/.claude/*' plus '!/.claude/<file>' lines"
fi

# --- print ----------------------------------------------------------------------------------
TK="toolkit $TK_COMMIT_NOW"; [ -n "$TK_COMMIT_REG" ] && [ "$TK_COMMIT_REG" != "$TK_COMMIT_NOW" ] && TK="$TK (register says $TK_COMMIT_REG)"
[ -n "$TK_UPD" ] && TK="$TK · updates: $TK_UPD"
WATCH=""
for _w in "${APPROVED_OVER:+APPROVED OVER A FAILING GATE: $APPROVED_OVER}" "$DONE_STALL" "${BP_STALE%% (*}" \
          "$( [ "${PH_TOTAL:-0}" -gt 0 ] && [ "$EAC" = 0 ] && echo "agent slots unfilled: $PH_TOTAL in $PH_FILES file(s)" )" "$PACK_GAP" "$LINT_UNVERSIONED"; do
  [ -n "$_w" ] && WATCH="${WATCH:+$WATCH · }$_w"
done
if [ "$BRIEF" = 1 ]; then
  [ -n "$CWD_NOTE" ] && echo "CWD     $CWD_NOTE"
  echo "WHERE   $NAME · $STAGE_LINE${ENTRY:+ · $ENTRY}${ADOPTED:+ · joined at $ADOPTED} · mode $PMODE"
  [ -n "$ROUND_LINE" ] && echo "ROUND   $ROUND_LINE"
  echo "STATE   scripts $N_SCRIPTS written / $N_PASS gate-pass / $N_DONE done- · modules opened $MOD_OPENED${SKELETON:+ · skeleton $SKELETON} · UNSYNCED $UNSYNCED · open questions $OPEN_Q${MANUAL:+ · $MANUAL}${APPMAP:+ · $APPMAP}"
  [ -n "$WATCH" ] && echo "WATCH   $WATCH"
  echo "NEXT    $NEXT"
  "$TOOLKIT_ROOT/bin/token-burn.sh" "$PROJECT_DIR" --brief 2>/dev/null
  exit 0
fi
printf '\n%s — %s%s%s · mode %s\n' "$NAME" "$STAGE_LINE" "${ENTRY:+ · $ENTRY}" "${ADOPTED:+ · joined at stage $ADOPTED}" "$PMODE"
printf '%s\n\n' "$TK"
[ -n "$CWD_NOTE" ] && printf 'CWD       %s\n' "$CWD_NOTE"
[ -n "$ROUND_LINE" ] && printf 'ROUND     %s\n' "$ROUND_LINE"
printf 'DONE      scripts: %s written, %s gate-pass, %s done-  ·  modules opened: %s%s\n' "$N_SCRIPTS" "$N_PASS" "$N_DONE" "$MOD_OPENED" "${SKELETON:+  ·  skeleton proven $SKELETON}"
printf 'OVERDUE   %s%s%s  ·  UNSYNCED markers: %s  ·  open questions: %s\n' "$DOCTOR" "${LINT:+  ·  $LINT}" "${COH:+  ·  $COH}" "$UNSYNCED" "$OPEN_Q"
[ -n "$MANUAL" ] && printf '          %s (docs/manual-steps.md)\n' "$MANUAL"
[ -n "$APPMAP" ] && printf '          %s (refresh: bin/app-facts.sh)\n' "$APPMAP"
[ -n "$OB_PENDING" ] && printf '          obligations pending: %s\n' "$OB_PENDING"
[ -n "$LAST_FAIL" ] && printf '          last gate FAILED: %s\n' "$LAST_FAIL"
[ -n "$WATCH" ] && printf 'WATCH     %s\n' "$WATCH"
[ -n "$BP_STALE" ] && printf '          %s\n' "$BP_STALE"
if [ "$N_ATTN" -gt 0 ]; then printf 'ATTENTION %s\n' "$(printf '%s\n' "$NEED_ATTN" | head -3 | sed '2,$s/^/          /')"; else printf 'ATTENTION none — gate-check: %s\n' "$(printf '%s\n' "$GC" | grep -m1 '^Summary:' | sed 's/^Summary: *//')"; fi
printf '\nNEXT  →   %s\n\n' "$NEXT"
printf '(full detail: bin/gate-check.sh %s · this screen never blocks anything)\n' "$PROJECT_DIR"
