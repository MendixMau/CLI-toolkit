#!/usr/bin/env bash
# bin/row-close.sh <row> [--note "<what>"] [-m "<paragraph>"] [--start <time>] [--dry-run] [<path>...]
#
# Closes one build-plan row in one call, after its gate passed. In this order:
#   1. gate   the row's newest result in docs/progress/GATE-LOG.tsv must be PASS. Else: refused, nothing written. A model file
#             newer than the newest check or build in it (demo users taken out before the commit): the check runs here, once,
#             and its result is the row's newest.
#   2. log    one row in docs/progress/TIMELOG.md (row, end, kind, what) and one in docs/progress/METRICS.md (row, start,
#             end, gate, loops). Start is the row's first gate run unless --start says; loops counts its check and build runs.
#   3. plan   the row's State cell in architecture/build-plan.md becomes `built`; no other cell changes.
#   4. commit `Row <row>: <what>` with the trailers of `bin/row.sh trailer <row>`, holding those three files and the paths you
#             name (and the progress report when git tracks it), nothing else: never `git add -A`, and what others have staged stays staged and out of the commit.
# <what> is --note, else the plan's Produces cell. -m adds a paragraph (a CR id, an attribution line); repeat it for more.
#
# <row> is the plan's id, or the name of one of its scripts (refused when more than one row lists that script).
#   bin/row-close.sh 04 scripts/04.scm app/App.mpr app/mprcontents docs/progress/GATE-LOG.tsv
#
# RUN IT AGAIN: a row that is closed and committed changes nothing, exit 0; with a new --note it gets one more TIMELOG line,
# committed alone. A half-closed one (State set by hand, a line
# missing) gets only what is missing. A commit that fails (a hook refused it) puts the three files back, so nothing says
# `built` that is not in git. To close a reopened row again, set its State back to `partial` first.
#
# REFUSED (exit 1, nothing written), each with the command that resolves it:
#   - no PASS in the log for the row, its newest check or build is not PASS, or the model still changes after the check. The
#     log id is the row (`04`, `4`, `Hub:04`) or a script of it (`04-domain`). A row whose Step lists several scripts, gated
#     by script name, needs a PASS for each.
#   - a row that is not in the plan; a State that a person holds (`blocked`, `pending`) or that drops the row (`waived`, ...).
#   - the row's script or the model has changes and is not among the paths: a commit without them is half a row.
# A row that is not BUILD (BRIEF, PROVE, RUN, HARNESS) and has no gate run needs --note with its result instead of a PASS.
# No build plan (a POC, `Waived stage 4`): the log and the commit are done, the plan mark is skipped and said.
# Several apps under apps/: the log does not name the app, so "changed after the last gate" reads them together and is refused;
# bin/commit-guard.sh, git's own hook, checks each app that is in the commit.
#
# WHY (engine audit, 2026-12-23): closing a row was an edit of METRICS.md, one of TIMELOG.md, one of the plan, `git status`,
# `git add` and a commit with a nested trailer call: 6 commands on every row, which add nothing to the row itself. Now 2.
# Reads: GATE-LOG.tsv (bin/mendix-gate.sh and bin/warm-app.sh write it on every gate run), the plan (Stage 4).
# Exit: 0 closed, already closed, or --dry-run · 1 refused · 2 could not run.
set -u
self="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$self/.." && pwd)"; from="$PWD"
usage() { [ $# = 0 ] || echo "row-close: $1" >&2; echo 'usage: bin/row-close.sh <row> [--note "<what>"] [-m "<paragraph>"] [--start <time>] [--dry-run] [<path>...]' >&2; exit 2; }
asked=("$@"); row=""; note=""; start=""; dry=0; extra=(); paths=()
while [ $# -gt 0 ]; do
  case "$1" in
    --note|-m|--start) [ $# -ge 2 ] || usage "$1 needs a value"
      case "$1" in --note) note="$2" ;; --start) start="$2" ;; -m) extra+=("$2") ;; esac; shift ;;
    --dry-run) dry=1 ;;
    --) shift; while [ $# -gt 0 ]; do paths+=("$1"); shift; done; break ;;
    -h|--help) awk 'NR > 1 { if (!/^#/) exit; sub(/^# ?/, ""); print }' "$0"; exit 0 ;;
    -*) usage "unknown option $1" ;;
    *) if [ -z "$row" ]; then row="$1"; else paths+=("$1"); fi ;;
  esac
  shift
done
[ -n "$row" ] || usage "which row?"
[[ "$row" =~ ^[A-Za-z0-9._-]+$ ]] || usage "'$row' is not a row id"
cd "$root" || exit 2
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "row-close: $root is not in a git repository" >&2; exit 2; }
g() { git --literal-pathspecs -c core.quotePath=false "$@"; }
refuse() { echo "row-close: REFUSED, row $row is not closed: $1" >&2; [ -z "${2:-}" ] || echo "  $2" >&2; exit 1; }

plan=architecture/build-plan.md; glog=docs/progress/GATE-LOG.tsv; tlog=docs/progress/TIMELOG.md; mlog=docs/progress/METRICS.md
tmp="$(mktemp -d "${TMPDIR:-/tmp}/row-close.XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

# --- the paths: named one by one, inside the project, relative to it (or to the folder this was called from)
named=()
for p in ${paths[@]+"${paths[@]}"}; do
  q="${p%/}"; q="${q#./}"
  case "$q" in "$root"/*) q="${q#"$root"/}" ;; esac
  if [ ! -e "$q" ] && [ "$from" != "$root" ] && [ -e "$from/$q" ]; then case "$from/" in "$root"/*) q="${from#"$root"/}/$q" ;; esac; fi
  case "/$q/" in //|/./|*/../*) usage "'$p' is not one file or folder of this project; name what the row wrote" ;; esac
  case "$q" in /*|[A-Za-z]:*) usage "'$p' is outside this project" ;; esac
  [ -e "$q" ] || [ "$q" = "$glog" ] || [ -n "$(g ls-files -- "$q" | head -1)" ] || usage "no such path: $p"
  named+=("$q")
done

# --- the plan row: line number, State column, state, kind, what, scripts (the table rules of bin/progress-report.py)
pid=""; line=""; state=""; kind=""; what=""; scripts=""; col=0
if [ -f "$plan" ]; then
  tr -d '\r' < "$plan" | awk -v r="$row" '
    function bare(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
    function same(a, b) { return a == b || (a ~ /^[0-9]+$/ && b ~ /^[0-9]+$/ && a + 0 == b + 0) }
    !/^[ \t]*\|/ { hd = 0; next }
    { l = $0; gsub(/\\\|/, "\001\001", l); n = split(l, c, "|") }
    !hd { hd = 1; id = st = kd = sp = pr = 0
      for (i = 2; i <= n; i++) { h = tolower(bare(c[i]))
        if (!id && h ~ /^(#|no\.?|row|number)$/) id = i
        if (!st && h ~ /^(state|status)/) st = i
        if (!kd && h ~ /^kind/) kd = i
        if (!sp && h ~ /^step/) sp = i
        if (!pr && h ~ /^produce/) pr = i }
      next }
    id && kd && bare(c[id]) != "" {
      hit = same(bare(c[id]), r)
      step = c[sp]; list = ""
      while (match(step, /[A-Za-z0-9._\/-]+\.scm/)) { s = substr(step, RSTART, RLENGTH - 4); sub(/^.*\//, "", s); list = list " " s; step = substr(step, RSTART + RLENGTH) }
      if (!hit && index(list " ", " " r " ") == 0) next   # `01-ticket`, a script of row 01, is that row
      w = bare(c[pr ? pr : sp]); gsub(/\001\001/, "|", w); gsub(/[`*]/, "", w)
      o = bare(c[id]) "\n" NR "\n" (st && st < n ? st : 0) "\n" (st && st < n ? bare(c[st]) : "") "\n" bare(c[kd]) "\n" w "\n" list
      if (hit) { alt = o; many = 0; exit }
      many++; ids = ids (ids == "" ? "" : ", ") bare(c[id]); alt = o }
    END { if (many > 1) print "\n" ids; else if (alt != "") print alt }' > "$tmp/row"
  { IFS= read -r pid; IFS= read -r line; IFS= read -r col; IFS= read -r state; IFS= read -r kind; IFS= read -r what; IFS= read -r scripts; } < "$tmp/row"
  [ -n "$pid" ] || [ -z "$line" ] || refuse "$row is a script of more than one row: $line" "Close it by its row id."
  [ -n "$line" ] || refuse "it is not a row of $plan (| # | Kind | Step | ... | State |)" "Add the row to the plan first."
  row="$pid"   # the plan's spelling: `4` closes row 04
fi
low="$(printf '%s' "$state" | tr '[:upper:]' '[:lower:]')"; built=0
case "$low" in
  built*|done*|complete*|verified*|proven*|passed*) built=1 ;;
  blocked*|pending*|"not needed"*|n/a*|dropped*|skipped*|waived*|deferred*) refuse "its State in $plan is '$state'" "If that no longer holds, set it to 'partial', then close the row." ;;
esac
[ -n "$note" ] && what="$note"
what="$(printf '%s' "$what" | tr '\n\t' '  ')"; [ -n "$what" ] || what="closed"

# --- the gate. One line per log id of this row: id, first time, last time, runs, newest check, newest build, how it matched
if [ -f "$glog" ]; then
  tr -d '\r' < "$glog" | awk -F'\t' -v r="$row" -v list="$scripts" '
    function same(a, b) { return a == b || (a ~ /^[0-9]+$/ && b ~ /^[0-9]+$/ && a + 0 == b + 0) }
    BEGIN { n = split(list, s, " "); for (i = 1; i <= n; i++) mine[s[i]] = 1 }
    ($3 != "check" && $3 != "build") || $1 !~ /^[0-9]+-/ { next }
    { id = $2; sub(/^.*:/, "", id); how = ""; lead = id; sub(/[-_.].*$/, "", lead)
      if (same(id, r)) how = "row"
      else if (id in mine) how = "script"
      else if (!n && (index(id, r "-") == 1 || index(id, r "_") == 1 || same(lead, r))) how = "script"
      if (how == "") next
      if (!(id in runs)) { ids[++k] = id; first[id] = $1 }
      runs[id]++; last[id] = $1; kind[id] = $3; m[id] = how; res[id, $3] = $4 }
    END { for (i = 1; i <= k; i++) { d = ids[i]; print d "\t" first[d] "\t" last[d] "\t" runs[d] "\t" (((d, "check") in res) ? res[d, "check"] : "-") "\t" (((d, "build") in res) ? res[d, "build"] : "-") "\t" m[d] "\t" kind[d] } }' > "$tmp/gate"
else : > "$tmp/gate"; fi
newest="$(cat "$glog" 2>/dev/null | tr -d '\r' | awk -F'\t' '($3 == "check" || $3 == "build") && $1 ~ /^[0-9]+-/ { r = $1 "\t" $2 "\t" $3 "\t" $4 } END { print r }')"
check="bin/warm-app.sh check $row   (no server: bin/mendix-gate.sh check $row)"
gate="-"; loops=0; end="$(date '+%Y-%m-%d %H:%M:%S')"; first=""
if [ -s "$tmp/gate" ]; then
  while IFS=$'\t' read -r id f l n c b _ k; do
    for pair in "check:$c" "build:$b"; do case "${pair#*:}" in -|PASS) ;; *) refuse "its newest ${pair%%:*} (log id $id) is ${pair#*:}" "Fix it and run: $([ "${pair%%:*}" = build ] && echo "bin/mendix-gate.sh build $id" || echo "$check")" ;; esac; done
    loops=$((loops + n)); [ -n "$first" ] && [[ ! "$f" < "$first" ]] || first="$f"
    [ "$gate" != "-" ] && [[ ! "$l" > "$end" ]] || { end="$l"; gate="$k PASS"; }
  done < "$tmp/gate"
  if ! cut -f7 "$tmp/gate" | grep -qx row; then for s in $scripts; do
    cut -f1 "$tmp/gate" | grep -qxF -- "$s" || refuse "its script $s.scm has no gate run in $glog" "Run: bin/warm-app.sh check $s   (no server: bin/mendix-gate.sh check $s)"
  done; fi
else case "$kind" in
  BRIEF*|PROVE*|RUN*|HARNESS*) [ "$built" = 1 ] || [ -n "$note" ] || refuse "a $kind row has no gate run, so its result must be said" "Add: --note \"<result, with its count>\"" ;;
  *) refuse "no gate run of it in $glog" "Run: $check" ;;
esac; fi

inside() { local p; for p in ${named[@]+"${named[@]}"}; do case "$1/" in "$p"/*) return 0 ;; esac; done; return 1; }
dirty() { [ -n "$(g status --porcelain --untracked-files=all -- "$1" 2>/dev/null | head -1)" ]; }
# --- what is missing. A line counts for this close when it has the row and its end time; on a built row, any line of it.
cell() { printf '%s' "$1" | sed 's/|/\\|/g'; }
has_line() { [ -f "$1" ] && tr -d '\r' < "$1" | awk -F'|' -v r="$row" -v e="$end" -v b="$built" '
  function t(s) { gsub(/^[ \t`*]+|[ \t`*]+$/, "", s); return s }
  /^[ \t]*\|/ && (t($2) == r || (t($2) ~ /^[0-9]+$/ && r ~ /^[0-9]+$/ && t($2) + 0 == r + 0)) && (b == 1 || index($0, "| " e " |")) { f = 1; exit }
  END { exit !f }'; }
has_note() { [ -f "$tlog" ] && tr -d '\r' < "$tlog" | N="| $(cell "$what") |" awk -v r="| $row |" 'index($0, r) == 1 && index($0, ENVIRON["N"]) { f = 1; exit } END { exit !f }'; }
TH='| Row | End | Kind | What |'; MH='| Row | Start | End | Gate | Loops |'
write=(); do_t=0; do_m=0; do_p=0; added=0
has_line "$tlog" || { do_t=1; write+=("$tlog"); }
has_line "$mlog" || { do_m=1; write+=("$mlog"); }
if [ -n "$line" ] && [ "$built" = 0 ]; then
  if [ "$col" -gt 0 ]; then do_p=1; write+=("$plan"); else echo "row-close: NOTE: the plan table of row $row has no State cell; the plan is not marked"; fi
fi
[ -n "$line" ] || echo "row-close: NOTE: no $plan, so there is no row to mark"
pend=0; for p in ${named[@]+"${named[@]}"} "$tlog" "$mlog" "$plan"; do [ ! -e "$p" ] && [ -z "$(g ls-files -- "$p" | head -1)" ] || ! dirty "$p" || pend=1; done
if [ "${#write[@]}" = 0 ] && { [ "$pend" = 0 ] || [ -n "$(g log -1 --format=%H --grep="^Row: $row\$" 2>/dev/null)" ]; }; then
  # A new --note on a closed row (the module-done result) is one more line in the time log, committed alone.
  if [ -n "$note" ] && ! has_note; then added=1; do_t=1; write=("$tlog"); named=(); end="$(date '+%Y-%m-%d %H:%M:%S')"; echo "row-close: row $row is already closed; adding the note"
  else echo "row-close: row $row is already closed; nothing changed"; fi
  [ "$pend" = 0 ] || echo "row-close: NOTE: some of these paths have changes that are not committed. Reopening the row? Set its State to 'partial' in $plan, gate it, close it again."
  [ "$added" = 1 ] || exit 0
fi

# --- the model: checked as it is on disk, and in the commit
models() { for m in *.mpr app/*.mpr apps/*/*.mpr; do [ ! -f "$m" ] || echo "$m"; done; }
want=(); left=()
if [ "$gate" != "-" ] && [ "$added" = 0 ]; then
  while IFS= read -r m; do want+=("$m"); [ ! -d "$(dirname "$m")/mprcontents" ] || { d="$(dirname "$m")/mprcontents"; want+=("${d#./}"); }; done < <(models)
  for s in "$row" $scripts $(cut -f1 "$tmp/gate"); do for f in "scripts/$s.scm" scripts/*/"$s.scm"; do [ ! -f "$f" ] || want+=("$f"); done; done
  # A model file newer than the newest gate of any row was never checked (bin/commit-guard.sh reads the log the same way).
  t="$(printf '%s' "$newest" | cut -f1 | tr -d ':-' | tr -d ' ')"
  IFS=$'\t' read -r _ nr ng nv <<< "$newest"
  [ "$nv" = PASS ] || refuse "the newest gate run in $glog ($ng of row $nr) is $nv" "Fix it and run: $check"
  if touch -t "${t%??}.${t#????????????}" "$tmp/ref" 2>/dev/null; then
    for w in "${want[@]}"; do case "$w" in *.scm) continue ;; esac
      n="$(find "$w" -type f -newer "$tmp/ref" -print 2>/dev/null | head -1)"
      [ -n "$n" ] || continue
      why="$n changed after the last gate run (${newest%%$'\t'*})"
      [ "$dry" = 0 ] || { echo "row-close: $why; would run bin/mendix-gate.sh check $row first"; break; }
      [ -z "${ROW_CLOSE_CHECKED:-}" ] && [ "$(models | wc -l)" -eq 1 ] && [ -f "$self/mendix-gate.sh" ] || refuse "$why" "Run: $check"
      echo "row-close: $why, running bin/mendix-gate.sh check $row"
      sh "$self/mendix-gate.sh" check "$row" 2>&1 </dev/null | tail -30
      cd "$from" || exit 2
      ROW_CLOSE_CHECKED=1 exec bash "$self/row-close.sh" "${asked[@]}"
    done
  fi
  seen=" "
  for w in ${want[@]+"${want[@]}"}; do
    case "$seen" in *" $w "*) continue ;; esac; seen="$seen$w "
    inside "$w" || ! dirty "$w" || left+=("$w")
  done
fi
if [ "${#left[@]}" -gt 0 ]; then
  if dirty "$glog" && ! inside "$glog"; then left+=("$glog"); fi
  refuse "changed, and not among the paths to commit: ${left[*]}" "Run: bin/row-close.sh $row$(printf ' %q' ${named[@]+"${named[@]}"} "${left[@]}")   (with your options)"
fi

all=(); for p in "$tlog" "$mlog" "$plan"; do
  [ "$added" = 0 ] || [ "$p" = "$tlog" ] || continue
  if git check-ignore -q -- "$p" 2>/dev/null; then echo "row-close: NOTE: git ignores $p; it is not in the commit"; continue; fi
  case " ${write[*]+"${write[*]}"} " in *" $p "*) all+=("$p") ;; *) [ ! -f "$p" ] || ! dirty "$p" || all+=("$p") ;; esac; done
all+=(${named[@]+"${named[@]}"})
if [ "$added" = 0 ] && dirty "$glog" && ! inside "$glog"; then echo "row-close: NOTE: $glog has the proof of this gate and is not in the commit; name it too"; fi
subject="$(printf 'Row %s: %s' "$row" "$what" | awk '{ if (length($0) > 100) { $0 = substr($0, 1, 97); sub(/ [^ ]*$/, ""); $0 = $0 "..." } print }')"
trailer="Row: $row"
[ -z "$line" ] || [ ! -f "$self/row.sh" ] || trailer="$(sh "$self/row.sh" trailer "$row" 2>/dev/null)" || trailer="Row: $row"
say() { if [ "$dry" = 1 ]; then echo "row-close: would $1"; else echo "row-close: $2"; fi; }
start="${start:-${first:-$end}}"
tl="| $row | $end | $(cell "${kind:--}") | $(cell "$what") |"; ml="| $row | $(cell "$start") | $end | $gate | $loops |"

# append <file> <title> <header> <line>: under our own table when the file ends in it, else a new table below what is there
append() {
  mkdir -p "$(dirname "$1")"
  [ -s "$1" ] || printf '# %s\n' "$2" > "$1"
  if [ -n "$(tail -c 1 "$1")" ]; then echo >> "$1"; fi
  tr -d '\r' < "$1" | awk -v h="$3" '/^[ \t]*$/ { next } !/^[ \t]*\|/ { ours = 0; next } $0 == h { ours = 1 } END { exit !ours }' \
    || { echo; echo "$3"; printf '%s\n' "$3" | sed 's/[^|]\{1,\}/---/g'; } >> "$1"
  printf '%s\n' "$4" >> "$1"
}
if [ "$dry" = 0 ]; then for p in ${write[@]+"${write[@]}"}; do
  [ ! -f "$p" ] || { mkdir -p "$tmp/was/$(dirname "$p")" && cp -p "$p" "$tmp/was/$p"; } || { echo "row-close: cannot copy $p; nothing written" >&2; exit 2; }
done; fi
undo() {
  for p in ${write[@]+"${write[@]}"}; do if [ -f "$tmp/was/$p" ]; then cp -p "$tmp/was/$p" "$p"; else rm -f "$p"; fi; done
  [ ! -s "$tmp/new" ] || each_new reset -q 2>/dev/null
}
each_new() { tr '\n' '\0' < "$tmp/new" | xargs -0 git --literal-pathspecs "$@" --; }
[ "$gate" = "-" ] || echo "row-close: gate: $gate ($loops run(s), last $end)"
if [ "$do_t" = 1 ]; then say "add to $tlog: $tl" "$tlog: line added"; [ "$dry" = 1 ] || append "$tlog" "Time log" "$TH" "$tl"; fi
if [ "$do_m" = 1 ]; then say "add to $mlog: $ml" "$mlog: line added"; [ "$dry" = 1 ] || append "$mlog" "Metrics per row" "$MH" "$ml"; fi
if [ "$do_p" = 1 ]; then
  say "mark row $row in $plan: '$state' -> 'built'" "$plan: row $row is built (was '$state')"
  if [ "$dry" = 0 ]; then
    awk -v at="$line" -v col="$col" '
      NR != at { print; next }
      { l = $0; gsub(/\\\|/, "\001\001", l); n = split(l, c, "|"); out = c[1]
        for (i = 2; i <= n; i++) out = out "|" (i == col ? " built " : c[i])
        gsub(/\001\001/, "\\|", out); print out }' "$plan" > "$tmp/plan" && cat "$tmp/plan" > "$plan" \
      || { undo; echo "row-close: could not write $plan; everything put back" >&2; exit 2; }
  fi
fi
[ "${#all[@]}" -gt 0 ] || { echo "row-close: nothing to commit"; exit 0; }
if [ "$dry" = 1 ]; then
  echo "row-close: would commit \"$subject\" ($(printf '%s' "$trailer" | tr '\n' ' ' | cut -c1-200)) with: ${all[*]}"; echo "row-close: dry run, nothing written"; exit 0
fi
# The progress report counts this row before the commit, so page and plan agree in it. It never stops the close.
# Only a page without session data is added: one made by hand holds cost, hours and sub-agent descriptions.
page=architecture/progress-report.html
if [ "$added" = 0 ] && [ -f "$plan" ] && [ -f "$self/progress-report.py" ] && [ -f "$self/_common.sh" ]; then
  [ ! -f "$page" ] || { mkdir -p "$tmp/was/architecture" && cp -p "$page" "$tmp/was/$page"; }
  write+=("$page")
  ( . "$self/_common.sh" >/dev/null 2>&1; require_py >/dev/null 2>&1; "$PY" -I "$self/progress-report.py" "$root" --refresh ) 2>&1 >/dev/null </dev/null | tail -n 1
  if [ -n "$(g ls-files -- "$page" | head -1)" ] && dirty "$page" && ! inside "$page" \
     && grep -q '^<!-- session-data: none -->' "$page"; then all+=("$page"); fi
fi
if inside "$page" && [ -f "$page" ] && dirty "$page" && ! grep -q '^<!-- session-data: none -->' "$page"; then
  echo "row-close: WARNING: $page is in this commit through a path you named, and it may hold session data (cost, hours, sub-agent descriptions)" >&2
fi
# New files only get an entry (git add -N): the commit below takes the content of these paths and of nothing else.
g ls-files --others --exclude-standard -- "${all[@]}" > "$tmp/new"
lit=(); for p in "${all[@]}"; do lit+=(":(literal)$p"); done   # not --literal-pathspecs: git hands that on to the hooks, whose own globs then match nothing
args=(-m "$subject" -m "$trailer"); for e in ${extra[@]+"${extra[@]}"}; do args+=(-m "$e"); done   # -m last: an attribution line stays a git trailer
if { [ ! -s "$tmp/new" ] || each_new add -N; } > "$tmp/out" 2>&1 && git commit -q "${args[@]}" -- "${lit[@]}" >> "$tmp/out" 2>&1; then
  cat "$tmp/out"; echo "row-close: $([ "$added" = 1 ] && echo "note on row $row added" || echo "row $row closed"), commit $(git rev-parse --short HEAD), $(git show --name-only --format= HEAD | grep -c .) file(s)"; exit 0
fi
undo; cat "$tmp/out" >&2
echo "row-close: git did not commit (above); the log and the plan are back as they were, row $row is not closed. Fix that and run it again." >&2; exit 1
