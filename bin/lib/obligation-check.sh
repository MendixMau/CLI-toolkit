#!/usr/bin/env bash
# obligation-check.sh — the forward and reverse checks over bin/lib/obligations.tsv.
#
# WHY THIS EXISTS: read the header of bin/lib/obligations.tsv. In one line — install-manifest.sh
# made a missing FILE impossible to miss, and this does the same for a missing PASS.
#
# WHAT IT IS NOT: a judge. It never decides whether a review was any good, whether a sweep found
# the right things, or whether a page looks right. Those verdicts live in the skills the table's
# ninth column names (skills-over-scripts.md). This script fetches one fact per obligation —
# "is there a mark, and does it state its denominator" — and prints it. It is an instrument: it
# may report FAULT (I could not measure), never FAIL (this is wrong).
#
# Sourced by bin/gate-check.sh. Also runnable directly for a quick read:
#     bin/lib/obligation-check.sh <project-dir>
#
# Verdicts, per obligation × scope unit:
#   PASS     the mark is there and states its denominator
#   PENDING  not yet — the unit is in scope and no mark exists
#   FAULT    a mark exists but cannot be read as evidence (no denominator on a pass that owes one)
#   WAIVED   the register says this one is out of scope, with a reason
#   ADOPTED  the project joined the pipeline above this obligation's stage
#   NOT YET DUE  final-look only: gate-check's derived Current stage has not reached its from-stage
#   N/A      this project is not running the pipeline at all (a-la-carte; existing-app-assurance.md)

set -uo pipefail

_OB_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
OBLIGATIONS_TSV="${OBLIGATIONS_TSV:-$_OB_LIB_DIR/obligations.tsv}"

# Skills in the `verify` group that deliberately owe no per-module artifact. The reverse check
# warns about any verify-group skill NOT named by an obligation; anything listed here is an
# accepted absence WITH ITS REASON, exactly like MXTK_PROJECT_BIN_NOINSTALL in
# install-manifest.sh. Warning-only by design, for the reason that file already documents: a
# check that can brick a run gets commented out within a week, and then it checks nothing.
#
# The scope is the `verify` group specifically, not everything routed at stage 5/6. Every skill
# a build session loads is not a pass — an MDL cookbook owes no report — and a check that warns
# about forty of them is a check nobody reads. Adding a new verify-group skill should cost one
# line here or one row in obligations.tsv; that is the whole point.
MXTK_OBLIGATIONS_NOROUTE="
verify-module          the instrument; the journeys obligation measures its output
testing-shape          vocabulary for the brief's test plan, not a pass
harness-architecture   architecture rules for the instruments, not a pass over the app
report-schema          how a report must read; enforced inside the reports themselves
e2e-evidence-report    the denominator rule; enforced by the denominator column here
e2e-harness-base       setup for the harness, not a pass
fixture-seeding        setup for a pass, not a pass
learned-db-assertions  technique used inside the journeys obligation
journey-proof          the deep form of the journeys obligation, which already owes a mark
conformance-check      a script; runs inside verify-module.sh and lands in its summary
graph-sweep            a script; runs inside verify-module.sh and lands in its summary
lint-gate              lands in the build gate, not in a per-module review artifact
lint-that-actually-runs  same gate as lint-gate
test-stack-up          project-level setup, done once
coherence-cadence      the trigger for the coherence obligation, not a second obligation
process-coherence-pass its coherence obligation row is N/A on the Mendix CLI route (obligations.tsv); the build plan's coherence rows carry it
monkey-test            runs inside verify-module.sh and lands in its summary
existing-app-assurance the a-la-carte entry; by definition owes the pipeline nothing
learned-skill-ux-audit  a technique applied during the LOOK, which already owes a mark
learned-skill-scope-delta  a technique, not a pass
wiring-sweep           the sweep obligation is its mark
"

# ── helpers ─────────────────────────────────────────────────────────────────
# Deliberately self-contained: gate-check.sh's reg_field() is defined after this file is sourced
# in some orders, and a lib that only works at one source position is a wiring bug waiting.
_ob_register_lines() {
  [ -f "$1" ] || return 0
  awk '/<!--/{c=1} c{if($0~/-->/)c=0;next}
       {l=$0; gsub(/^[ \t>*_-]+/,"",l); gsub(/\*/,"",l); print l}' "$1"
}

# _ob_waiver <register> <obligation> <unit>  → prints the reason, exits 0 if waived.
# Spelling, matching the per-stage waivers gate-check.sh already reads:
#     Waived obligation look/Orders: integration module, no pages
#     Waived obligation sweep: this project tests in the client's own suite   (all units)
# --- Register parsing: ONCE per file, not once per lookup ---------------------------------
#
# WHY (2026-08-25). _ob_waiver() is called for every (obligation x unit) pair, and each call
# re-read the whole register, forking `tr` AND `sed` for EVERY LINE. Measured on a one-module
# project: 603 `sed` + 345 `tr` out of 1,127 total forks in a single gate-check run — and it
# scaled at roughly +800 forks per module, so it got worse exactly as a project grew.
#
# That is free on Linux/macOS (~4ms a fork) and ruinous under Git Bash on Windows, where MSYS
# emulates fork() with CreateProcess and a spawn measured 152ms on a training laptop. 1,127
# forks x 152ms = 171s, which is why gate-check "hung" for 5-15 minutes there and got switched
# off. See the same root cause in project-bin/_common.sh's platform note.
#
# The parse is now one awk pass, memoized per register path. Trim + lowercase happen inside
# that pass rather than per line per lookup.
#
# NOTE ON \t: the old `sed 's/^[ \t]*//'` was not portable. BSD sed (macOS) does not read \t as
# tab inside a bracket expression — it read it as the literal characters backslash and 't', so
# a key beginning with 't' had it stripped. GNU sed (Git Bash, Linux) read a real tab. The
# awk below trims real whitespace on every platform, which is what the code always meant.
_OB_REG_NORM=""        # cached "key<TAB>value" lines, key lowercased, both trimmed
_OB_REG_NORM_FILE=""   # which register path _OB_REG_NORM was built from

_ob_register_norm() { # sets _OB_REG_NORM
  local reg="$1"
  [ "$_OB_REG_NORM_FILE" = "$reg" ] && return 0
  _OB_REG_NORM_FILE="$reg"
  _OB_REG_NORM="$(_ob_register_lines "$reg" | awk '
    { i = index($0, ":"); if (i == 0) next
      k = substr($0, 1, i-1); v = substr($0, i+1)
      gsub(/^[ \t]+/, "", k); gsub(/[ \t]+$/, "", k)
      gsub(/^[ \t]+/, "", v); gsub(/[ \t]+$/, "", v)
      if (v == "") next
      print tolower(k) "\t" v }')"
  return 0
}

# _ob_lc <string> — sets _OB_LC to the lowercased string. Sets a global instead of echoing
# because "$(_ob_lc x)" would fork a subshell, which is the cost this whole change removes.
# Hand-rolled because bash 3.2 (macOS's /bin/bash) has no ${var,,}.
_OB_LC=""
_ob_lc() {
  local s="$1" out="" c i=0 n=${#1}
  while [ $i -lt $n ]; do
    c=${s:$i:1}
    case $c in
      A) c=a ;; B) c=b ;; C) c=c ;; D) c=d ;; E) c=e ;; F) c=f ;; G) c=g ;; H) c=h ;;
      I) c=i ;; J) c=j ;; K) c=k ;; L) c=l ;; M) c=m ;; N) c=n ;; O) c=o ;; P) c=p ;;
      Q) c=q ;; R) c=r ;; S) c=s ;; T) c=t ;; U) c=u ;; V) c=v ;; W) c=w ;; X) c=x ;;
      Y) c=y ;; Z) c=z ;;
    esac
    out="$out$c"; i=$((i+1))
  done
  _OB_LC="$out"
}

_ob_waiver() {
  local reg="$1" ob="$2" unit="$3" line key val want_u want_a
  # Compared case-insensitively: reg_field() lowercases the key it reads, and a waiver that
  # silently missed because someone typed "orders" for module "Orders" would be a waiver the
  # author believes is in force and the gate does not — the worst of both.
  _ob_lc "waived obligation $ob/$unit"; want_u="$_OB_LC"
  _ob_lc "waived obligation $ob";       want_a="$_OB_LC"
  _ob_register_norm "$reg"
  local IFS=$'\n'
  for line in $_OB_REG_NORM; do
    key="${line%%$'\t'*}"; val="${line#*$'\t'}"
    if [ "$key" = "$want_u" ] || [ "$key" = "$want_a" ]; then
      printf '%s\n' "$val"; return 0
    fi
  done
  return 1
}

_ob_adopted_stage() {
  local reg="$1" line key val
  _ob_register_norm "$reg"
  local IFS=$'\n'
  for line in $_OB_REG_NORM; do
    key="${line%%$'\t'*}"; val="${line#*$'\t'}"
    [ "$key" = "adopted at stage" ] || continue
    # First whitespace-delimited word, as `awk '{print $1}'` gave. Value is already trimmed,
    # so the leading-blank case awk tolerated cannot arise here.
    printf '%s\n' "${val%%[ 	]*}"
    return 0
  done
  return 1
}

_ob_rank() { case "$1" in P|p) echo 0 ;; [0-7]) echo $(( $1 + 1 )) ;; *) echo 99 ;; esac; }

# _ob_current_stage <register>  → prints P or 0-7 from the register's "## Current stage" line, or
# nothing when it cannot be read (no section, or a hand-written line that names no stage).
#
# Why: the from-stage column was read only against --adopt, so final-look (from-stage 6, the
# whole-app LOOK run LAST) read PENDING on a project still at Stage P (review of #303).
#
# ONLY gate-check's own derived readout counts — a line containing "(derived by gate-check".
# A hand-written line, and the scaffold line init-project.sh writes ("**Stage P — Kickoff**"),
# read as unreadable → empty → owed. Field evidence (review of #321): hand-written lines
# disagreed with the gates in 8 of 12 projects and gate-check never overwrites them; the
# scaffold line often never advances because projects query `gate-check.sh . 5` directly.
# "Could not tell the stage" must never read as "not due yet".
_ob_current_stage() {
  local reg="$1" line
  [ -f "$reg" ] || return 0
  line="$(awk '/^## Current stage/{f=1;next} f && /^## /{exit} f && /^\*\*/{print;exit}' "$reg" 2>/dev/null | tr -d '\r')"
  case "$line" in
    *"(derived by gate-check"*) ;;
    *) return 0 ;;
  esac
  case "$line" in
    "**All gates passed"*) printf '7'; return 0 ;;
  esac
  printf '%s' "$line" | sed -nE 's/^\*\*Stage[[:space:]]+([Pp0-7])([^0-9A-Za-z].*)?$/\1/p' | tr 'p' 'P'
}

# The scope unit set. A module is IN SCOPE once it has been opened for work — a brief directory
# under architecture/modules/, or a verify run. NOT every module in the MPR: an app that predates
# the toolkit owes nothing for modules nobody is building (obligations.tsv header, and
# existing-app-assurance.md's matching rule for coverage).
_ob_modules() {
  local root="$1" d
  { [ -d "$root/architecture/modules" ] && for d in "$root/architecture/modules"/*/; do
      [ -d "$d" ] && basename "$d"; done
    [ -d "$root/.claude/loop/verify" ] && for d in "$root/.claude/loop/verify"/*/; do
      [ -d "$d" ] && basename "$d"; done
  } 2>/dev/null | sed '/^$/d' | sort -u
}

# Does the artifact exist for this unit? Echoes the file that discharges it, or nothing.
_ob_find() {
  local root="$1" match="$2" pattern="$3" unit="$4" resolved f
  if [ "$match" = "path" ]; then
    resolved="${pattern//<Module>/$unit}"
    [ -s "$root/$resolved" ] && printf '%s\n' "$root/$resolved"
    return 0
  fi
  # match=names: any non-empty file matching the glob that MENTIONS the unit — NEWEST FIRST.
  #
  # Glob order is alphabetical, which for `ui-review-<date>.html` means OLDEST first, and this
  # returned the first match. So a project that reviewed its module again — properly, with
  # PROOF-OF-LOOK citations and committed screenshots — still reported
  # `look FAULT: NO PROOF-OF-LOOK`, because a superseded report from an earlier date sorted
  # ahead of it and was the only one ever read. The remedy the message names (add the proof)
  # therefore could not clear the finding, which is the worst shape a guard can take: it points
  # at a fix that does not work.
  #
  # Newest-first is right for every obligation here, not just LOOK. These ask "has this pass
  # been performed on the model as it stands", and the newest evidence is the evidence;
  # `_ob_stale` already refuses a mark the model has been built past, so recency cannot smuggle
  # in a stale one. Sort by the filename's date when it has one (the modern schema names it),
  # falling back to mtime — a dateless file should not outrank a dated one by accident.
  #
  # Found 2026-09-01 on a dashboard-publishing migration: three review reports, the newest with
  # five citations and five committed captures, the oldest with none. The oldest won.
  local sorted f d mt
  sorted="$(for f in $root/$pattern; do
              [ -s "$f" ] || continue
              d="$(basename "$f" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)"
              [ -n "$d" ] || d="0000-00-00"
              # SUB-SECOND mtime, GNU first then BSD — on GNU `stat -f` succeeds with the wrong
              # meaning, so GNU-first is mandatory here (bin/check-portability.sh enforces it).
              # Whole seconds are not enough: two reports written by the same session land in
              # the same second, tie, and fall through to the alphabetical last resort — which
              # is how a same-date pair was decided by a hyphen in the 2026-09-01 field case.
              mt="$(stat -c %.9Y "$f" 2>/dev/null || stat -f %Fm "$f" 2>/dev/null \
                    || stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null || echo 0)"
              printf '%s\t%s\t%s\n' "$d" "${mt:-0}" "$f"
            done | LC_ALL=C sort -k1,1r -k2,2nr -k3,3r | cut -f3)"
  for f in $sorted; do
    if [ "$unit" = "-" ] || grep -qF -- "$unit" "$f" 2>/dev/null; then printf '%s\n' "$f"; fi
  done
  return 0
}

# _ob_journeys_ran <artifact> → 0 if the journeys actually ran. The artifact is tests/results.jsonl on the Mendix
# CLI route (obligations.tsv, F-17), judged by _ob_journeys_results_ran. The summary.tsv rule below is the
# upstream form, kept for a table that still names that file.
#
# Upstream, the journeys obligation's artifact was .claude/loop/verify/<Module>/summary.tsv, and
# verify-module.sh writes that file's header on EVERY run — runtime down, journeys skipped by
# flag, runner faulted. So "the file exists" proved only that verify-module.sh was started, and a
# module whose journeys never ran read as discharged (#709). Evidence is the journeys row itself:
#   PASS / FINDING            the runner ran (whether it went green is the gate's question, not this one)
#   SKIPPED "(N/A: …"         the module has 0 pages in the page scope — nothing to journey
# Anything else — no journeys row, FAULT, SKIPPED by flag / dependency — is no run. The positive
# control row ("journeys (positive control …)") proves the runner can fail, not that the module's
# journeys passed, so it never counts.
_ob_journeys_ran() {
  # tests/results.jsonl (the obligation's artifact on the Mendix CLI route, F-17): its own rule below.
  case "$1" in */tests/results.jsonl) _ob_journeys_results_ran "${1%/tests/results.jsonl}"; return ;; esac
  awk -F'\t' '
    $1 ~ /^journeys( |$)/ && $1 !~ /positive control/ {
      if ($2 == "PASS" || $2 == "FINDING") { ok = 1 }
      else if ($2 == "SKIPPED" && $5 ~ /^\(N\/A/) { ok = 1 }
    }
    END { exit ok ? 0 : 1 }' "$1" 2>/dev/null
}

# _ob_journeys_results_ran <project-root> → 0 if tests/results.jsonl holds a real journeys run.
#
# HAM KIT (Mendix CLI route): there is no verify-module.sh and no summary.tsv. journeys-lib.js record() appends
# one line per STEP to tests/results.jsonl: {t, run, id, status, scenario, step}. Same #709 rule as above: a file
# that only proves the runner started does not count. Note-only lines (login retry, harness notes) carry no id and
# no status, and a bare file or an empty line is nothing. Evidence = at least one step line with a non-empty id
# and status PASS or FAIL (the run executed a step and recorded the verdict; whether it went green is Stage 6's
# question). Project level: the results file is not per module, so it discharges every module unit.
_ob_journeys_results_ran() {
  local f="$1/tests/results.jsonl"
  [ -s "$f" ] || return 1
  awk '
    /"id" *: *"[^"]+"/ && /"status" *: *"(PASS|FAIL)"/ { ok = 1 }
    END { exit ok ? 0 : 1 }' "$f" 2>/dev/null
}

# A denominator is a first line that counts something out of something: "12 of 12 pages reviewed".
# Deliberately loose — the wording belongs to the skill, only the shape is mechanical.
_ob_has_denominator() {
  grep -qiE -- '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+|[0-9]+[[:space:]]*/[[:space:]]*[0-9]+' \
    <<<"$(head -c 4000 "$1" 2>/dev/null | tr -d '\r\0')"
}

# _ob_skeleton_short <skeleton-proof.md> → prints why and returns 0 when the proof's counting line does not say every
# step was proven; returns 1 when proven == total. Field run build4 (2026-11-28): "6 of 7 skeleton steps proven" (step 5,
# demo-user sign-in, never done) passed, because _ob_has_denominator only asks that a denominator be STATED. A walking
# skeleton with a step missing is not a skeleton. Accepts "7 of 7" and "N of N" with N filled in; the literal "N of N"
# placeholder has no digits and is caught by the denominator check first.
_ob_skeleton_short() {
  # Only the first non-blank line is the counting line (review of r15: a "3 of 3 pages" further down, or a heading
  # "(row 2 of 12)", must not be read instead). "7 of 7" and "7/7" both count.
  head -c 4000 "$1" 2>/dev/null | tr -d '\r\0' | awk '
    /^[[:space:]]*$/ { next }
    { if (match($0, /[0-9]+[[:space:]]+of[[:space:]]+[0-9]+|[0-9]+[[:space:]]*\/[[:space:]]*[0-9]+/) == 0) exit
      m = substr($0, RSTART, RLENGTH); gsub(/[[:space:]]*(of|\/)[[:space:]]*/, " ", m)
      split(m, w, " "); n = w[1] + 0; t = w[2] + 0
      found = 1
      if (t < 1) { printf "\"%d of %d\" counts 0 steps", n, t; bad = 1; exit }
      if (n != t) { printf "\"%d of %d\": %d step(s) not proven", n, t, t - n; bad = 1; exit }
      exit }
    END { if (!found) { printf "first line has no \"N of N\" count"; exit 0 } exit bad ? 0 : 1 }'
}

# _ob_sweep_partial_bad <sweep-only-<Page>.md> <Module> → prints why and returns 0 when the file is NOT what
# `wiring-sweep.js <Module> --only <Module>.<Page>` writes (project-bin/wiring-sweep.js write()); returns 1 when it is.
# Line 1 must read "<S> of <N> elements exercised ON ONE PAGE (--only <Module>.<Page>; not the module sweep; module
# <Module>; ...); <n> NOTHING HAPPENED, <e> error, ..." with the module of its folder and the page of its filename,
# N >= 1, N table rows, n and e equal to the "- NOTHING HAPPENED:" / "- error:" rows it lists, and every listed row
# on that page ("<Page> as <role> / ...").
_ob_sweep_partial_bad() {
  local f="$1" mod="$2" page
  page="${f##*/sweep-only-}"; page="${page%.md}"
  tr -d '\r' < "$f" | awk -v mod="$mod" -v page="$page" '
    NR == 1 {
      want = " elements exercised ON ONE PAGE (--only " mod "." page "; not the module sweep; module " mod "; "
      if (!match($0, /^[0-9]+ of [0-9]+ elements exercised/)) { why = "line 1 is not \"<S> of <N> elements exercised ON ONE PAGE ...\""; exit }
      if (index($0, want) == 0) { why = "line 1 does not name --only " mod "." page " and module " mod; exit }
      split($0, w, " "); n = w[3] + 0
      if (n < 1) { why = "line 1 has N = 0 elements"; exit }
      if (!match($0, /\); [0-9]+ NOTHING HAPPENED, [0-9]+ error/)) { why = "line 1 has no NOTHING HAPPENED/error counts"; exit }
      c = substr($0, RSTART + 3, RLENGTH - 3); split(c, k, " "); nh = k[1] + 0; er = k[4] + 0
      next }
    why != "" { next }
    /^\| / && !/^\| Page as role \|/ && !/^\|---/ { rows++ }
    /^- NOTHING HAPPENED:/ { lnh++; if (index($0, ": " page " as ") == 0) off++ }
    /^- error:/ { ler++; if (index($0, ": " page " as ") == 0) off++ }
    END {
      if (why == "" && NR == 0) why = "empty file"
      if (why == "" && rows != n) why = sprintf("line 1 says %d elements, the table has %d rows", n, rows)
      if (why == "" && (lnh != nh || ler != er)) why = sprintf("line 1 counts %d NOTHING HAPPENED, %d error; %d and %d rows listed", nh, er, lnh, ler)
      if (why == "" && off) why = sprintf("%d listed row(s) not on page %s", off, page)
      if (why != "") { printf "%s", why; exit 0 }
      exit 1 }'
}

# _ob_sweep_red <sweep.md> [project-root] → prints "<n> NOTHING HAPPENED, <e> error[, <a> accepted]" and returns 0
# when the sweep found failing elements not disposed of; returns 1 otherwise. Read from what bin/wiring-sweep.js
# writes: line 1's counts and the "- NOTHING HAPPENED:" / "- error:" rows it lists. A sweep with failing rows is a
# pass that found defects, not a discharged pass (independent re-review 2026-11-27: it counted as done). Dispositions:
#   - fix and re-sweep: a new sweep.md with none;
#   - a partial re-sweep, `wiring-sweep.js <M> --only M.Page` → sweep-only-<Page>.md beside sweep.md and NEWER than
#     it: it replaces sweep.md's rows of the states "<Page> as <role>" (menu rows have no page: a full re-sweep).
#     Only a file in the writer's shape counts (_ob_sweep_partial_bad); any other is ignored and named in
#     _OB_SWEEP_IGNORED (review of r7: a one-line hand note named sweep-only-<Page>.md erased 3 NOTHING HAPPENED rows);
#   - a per-row acceptance, docs/progress/SWEEP-ACCEPTED.tsv: `module<TAB>state<TAB>element<TAB>reason`, state as the
#     row prints it (`Customer_Overview as ShopAdmin`) or `*` for every role, element exactly as the row prints it
#     between " / " and " — " (`customerDataGrid > div "Name" "Name"`), reason required. A NOTHING HAPPENED row only:
#     an error row is never accepted. Editing that file asks a person (init-project.sh, install-claude-permissions.sh),
#     as LINT-ACCEPTED.tsv does. Review 2026-11-27: the only remedy was a whole-module --waive, which also hid any
#     later real defect of that module and any agent could run it;
#   - a person's `--waive sweep/<Module> --reason` register line, read before this (_ob_waiver).
# A sweep.md not in that shape (written by hand) is not judged here. Rows listed fewer than line 1 counts are
# counted as not accepted (a deleted list row is not a disposition).
_ob_sweep_red() {
  [ -s "$1" ] || return 1
  local dir mod acc root="${2:-}" tmp f
  local -a parts=()
  dir="$(dirname "$1")"; mod="$(basename "$dir")"
  acc="${root:+$root/docs/progress/SWEEP-ACCEPTED.tsv}"; [ -n "$acc" ] && [ -f "$acc" ] || acc=/dev/null
  local why
  _OB_SWEEP_IGNORED=""
  for f in "$dir"/sweep-only-*.md; do
    [ -f "$f" ] && [ "$f" -nt "$1" ] || continue
    if why="$(_ob_sweep_partial_bad "$f" "$mod")"; then _OB_SWEEP_IGNORED="$_OB_SWEEP_IGNORED ${f##*/}($why)"; continue; fi
    parts+=("$f")
  done
  tmp="$(mktemp "${TMPDIR:-/tmp}/sweep-red.XXXXXX")" || return 1
  tr -d '\r' < "$1" > "$tmp"
  awk -v mod="$mod" -v main="$tmp" -v acc="$acc" '
    function rowparts(line,   rest, i, j) {   # sets R_kind, R_state, R_elem, R_page
      R_kind = (line ~ /^- error:/) ? "error" : "nh"
      rest = line; sub(/^- (NOTHING HAPPENED|error):[ ]*/, "", rest)
      i = index(rest, " / "); R_state = (i ? substr(rest, 1, i - 1) : rest); rest = (i ? substr(rest, i + 3) : "")
      j = index(rest, " — "); R_elem = (j ? substr(rest, 1, j - 1) : rest)
      R_page = R_state; sub(/ as .*$/, "", R_page)
    }
    FILENAME == acc { if (FNR > 1 && NF >= 4 && $4 != "") ok[$1 SUBSEP $2 SUBSEP $3] = 1; next }
    FILENAME != main {
      p = FILENAME; sub(/^.*sweep-only-/, "", p); sub(/\.md$/, "", p); replaced[p] = 1
      if (/^- (NOTHING HAPPENED|error):/) prow[++np] = $0
      next }
    FNR == 1 { if (match($0, /[0-9]+ NOTHING HAPPENED/)) nh1 = substr($0, RSTART, RLENGTH) + 0
               if (match($0, /[0-9]+ error/)) er1 = substr($0, RSTART, RLENGTH) + 0 }
    /^- (NOTHING HAPPENED|error):/ { rowparts($0); if (R_kind == "nh") lnh++; else ler++
                                    if (!(R_page in replaced)) mrow[++nm] = $0 }
    END {
      n = 0; e = 0; a = 0
      for (k = 1; k <= nm; k++) judge(mrow[k])
      for (k = 1; k <= np; k++) judge(prow[k])
      if (nh1 > lnh) n += nh1 - lnh
      if (er1 > ler) e += er1 - ler
      if (n + e > 0) { printf "%d NOTHING HAPPENED, %d error%s", n, e, (a ? sprintf(", %d accepted in docs/progress/SWEEP-ACCEPTED.tsv", a) : ""); exit 0 }
      exit 1 }
    function judge(line) {
      rowparts(line)
      if (R_kind == "error") { e++; return }
      if ((mod SUBSEP R_state SUBSEP R_elem) in ok || (mod SUBSEP "*" SUBSEP R_elem) in ok) { a++; return }
      n++ }
  ' FS='\t' "$acc" ${parts[@]+"${parts[@]}"} "$tmp"
  local rc=$?
  rm -f "$tmp"
  return $rc
}

# _ob_stale <project-root> <artifact>  → prints "<hash>+<n>" and returns 0 if the mark has
# expired; returns 1 if current, unstamped, or unmeasurable.
#
# A review artifact may stamp the commit it was true at: "VALID AT: <short-hash>"
# (module-review.md stage 5 — the LOOK report headline). If commits touching the model (*.mpr,
# mdlsource/) exist after that hash, the artifact describes a model that no longer exists and
# the pass is owed again. Measured consequence, 2026-08-22: a month-old green LOOK report was
# cited for a page several later build sessions had changed underneath it — no page title, an
# unstyled nav bar, a missing field, none of it in the report.
#
# Opt-in by the artifact itself carrying the stamp: reports that predate the rule are left
# alone (this check must never retro-brick a project — the reverse, a stamped report going
# quietly stale, is the failure being retired). Unmeasurable (no git, hash unknown here) also
# returns 1: an instrument reports what it measured, and "could not measure" must not read as
# "expired".
#
# "Newest" is by COMMIT TIME, not by position (#155). A report kept as one dated file with an
# addendum per build row carries several stamps; whether the author appends addenda at the
# bottom or prepends them under the headline, the stamp that says the most recent thing is the
# one whose commit is newest. If ANY stamp does not resolve here (history rewritten by a squash
# or rebase, a shallow clone), the order of the stamps cannot be measured, so the last stamp in
# the file is returned, as before: picking an older resolvable stamp instead would report STALE
# on a report this checker cannot actually date (review of #321).
_ob_valid_at_stamps() {
  tr -d '\r' < "$1" 2>/dev/null \
    | grep -oiE 'VALID[[:space:]]+AT:?[[:space:]]*[0-9a-f]{7,40}' \
    | grep -oiE '[0-9a-f]{7,40}$'
}
_ob_newest_stamp() {
  local root="$1" hit="$2" h t best="" best_t=-1 last="" unresolved=0
  while IFS= read -r h; do
    [ -n "$h" ] || continue
    last="$h"
    t="$(git -C "$root" show -s --format=%ct "${h}^{commit}" 2>/dev/null || true)"
    if [ -z "$t" ]; then unresolved=1; continue; fi
    if [ "$t" -ge "$best_t" ]; then best="$h"; best_t="$t"; fi
  done <<< "$(_ob_valid_at_stamps "$hit")"
  [ "$unresolved" = 1 ] && best=""
  printf '%s' "${best:-$last}"
}
# _ob_model_commits <project-root> <hash> → prints how many commits in <hash>..HEAD change the model's content
# (the rule is in _ob_stale). Returns 1, printing nothing, when it cannot measure (no Python 3).
_OB_PY=""
_ob_model_commits() {
  if [ -z "$_OB_PY" ]; then
    command -v resolve_py >/dev/null 2>&1 || . "$_OB_LIB_DIR/portable.sh"
    _OB_PY="$(resolve_py 2>/dev/null)" || _OB_PY="none"
  fi
  [ "$_OB_PY" != "none" ] || return 1
  "$_OB_PY" - "$1" "$2" <<'PYEOF'
import os, re, subprocess, sys
root, base = sys.argv[1], sys.argv[2]
def git(*a):
    return subprocess.run(["git", "-C", root] + list(a), stdout=subprocess.PIPE, stderr=subprocess.DEVNULL).stdout
WATCH = ["*.mpr", "mdlsource", "*mprcontents/*", "scripts/*.scm"]
# BSON binary field "$ID": type 0x05, name, int32 length 16, subtype byte, 16 bytes. Pointers to other elements
# have other field names and are not masked.
ID = re.compile(rb"\x05\$ID\x00\x10\x00\x00\x00[\x00-\xff]{17}", re.S)
def masked(b):
    return ID.sub(b"\x05$ID\x00", b)
n = 0
for c in git("log", "--format=%H", base + "..HEAD", "--", *WATCH).decode().split():
    rows = [l.split("\t") for l in git("diff-tree", "-r", "--no-commit-id", "--no-renames", "--name-status", c,
                                       "--", *WATCH).decode().splitlines() if l]
    model = not rows                      # nothing listable (a merge): count it
    for r in rows:
        st, p = r[0], r[-1]
        if p.endswith(".mpr") and os.path.isdir(os.path.join(root, os.path.dirname(p), "mprcontents")):
            continue                      # the index of an mprcontents layout: its units say what changed
        if "mprcontents/" in p and st == "M" and masked(git("show", c + "^:" + p)) == masked(git("show", c + ":" + p)):
            continue                      # the same unit with new object ids only
        model = True
        break
    n += model
print(n)
PYEOF
}

_ob_stale() {
  local root="$1" hit="$2" hash n
  hash="$(_ob_newest_stamp "$root" "$hit")"
  [ -n "$hash" ] || return 1
  git -C "$root" cat-file -e "${hash}^{commit}" 2>/dev/null || return 1
  # What a model commit is: the .mpr and mdlsource/ (mxcli), and on the Mendix CLI route the files that route
  # commits instead: mprcontents/ beside the .mpr (root or app/; the .mpr itself is a small index there and a model
  # change often leaves it untouched) and the row scripts scripts/*.scm. init-project.sh gitignores none of them.
  n="$(git -C "$root" log --oneline "${hash}..HEAD" -- '*.mpr' mdlsource '*mprcontents/*' 'scripts/*.scm' 2>/dev/null | wc -l | tr -d ' ')"
  [ "${n:-0}" -gt 0 ] || return 1
  # ...but a commit there is a MODEL change only when the model's content changed (F-18, field run build1). An app
  # start and a configuration toggle rewrote app/<App>.mpr (the index) and the project-settings unit with fresh
  # object ids and nothing else (build1 2178dbb: 16 bytes, one $ID, in the DemoMode constant value), so a commit
  # after a start made the LOOK STALE with no model change. Not counted, on the mprcontents layout only: the .mpr
  # index itself, and a unit whose old and new bytes are equal once each element's own 16-byte $ID is masked. A
  # row script, mdlsource/, an added or deleted unit, and any other byte still count. No Python 3, or a commit git
  # cannot list (a merge): counted, as before; unmeasured is never "not changed".
  local m
  m="$(_ob_model_commits "$root" "$hash")" && [ -n "$m" ] && n="$m"
  [ "${n:-0}" -gt 0 ] || return 1
  printf '%s+%s' "$hash" "$n"
  return 0
}

# _ob_proto_sha <project-root> → prints the SHA-256 of the assembled prototype (CR-stripped), or nothing when
# there is none / no hash tool (unmeasurable, never "expired"). Looked up at design/ then app/design/
# (the two layouts). Memoized: one hash per run, not one per candidate report.
_OB_PROTO_SHA=""; _OB_PROTO_SHA_DONE=""
_ob_proto_sha() {
  local root="$1" f
  if [ "$_OB_PROTO_SHA_DONE" != "$root" ]; then
    _OB_PROTO_SHA_DONE="$root"; _OB_PROTO_SHA=""
    for f in "$root/design/prototype.html" "$root/app/design/prototype.html"; do
      [ -s "$f" ] || continue
      # CR stripped before hashing, as assemble-prototype.js does: a Windows autocrlf checkout of
      # an LF-assembled prototype must not read STALE.
      _OB_PROTO_SHA="$(tr -d '\r' < "$f" | { sha256sum 2>/dev/null || shasum -a 256 2>/dev/null; } | awk '{print $1; exit}')"
      break
    done
  fi
  printf '%s' "$_OB_PROTO_SHA"
}
# _ob_proto_stamp <report> → the report's "PROTOTYPE-SHA: <hex>" stamp (last one wins), or nothing.
_ob_proto_stamp() {
  tr -d '\r' < "$1" 2>/dev/null | grep -oiE 'PROTOTYPE-SHA:?[[:space:]]*[0-9a-f]{8,64}' | tail -1 | grep -oiE '[0-9a-f]{8,64}$' | tr 'A-F' 'a-f'
}
# _ob_proto_stale <project-root> <report> → prints the stamp and returns 0 when the prototype the
# report looked at is not the one on disk now; returns 1 when it matches or cannot be measured.
#
# WHY A CONTENT HASH (#632). The prototype went to the product owner twice, v1 and v2, both
# overflowing at phone width. A LOOK of v1 must not discharge v2. assemble-prototype.js is
# deterministic (same wireframes, same bytes) and prints this hash, so the stamp changes exactly
# when what the user clicks changes, and survives a fresh clone (mtimes do not).
_ob_proto_stale() {
  local root="$1" hit="$2" cur stamp
  cur="$(_ob_proto_sha "$root")"; [ -n "$cur" ] || return 1
  stamp="$(_ob_proto_stamp "$hit")"; [ -n "$stamp" ] || return 1
  case "$cur" in "$stamp"*) return 1 ;; esac
  printf '%s' "$stamp"; return 0
}

# _ob_look_proof_broken <project-root> <report> [module]  → prints WHY the proof is broken and returns 0;
# returns 1 when the proof holds or the report predates the rule.
#
# THE PROOF-OF-LOOK RULE (module-review.md stage 5). A LOOK verdict is only evidence if the
# reviewer actually looked at rendered pixels. The 2026-08-22 escape proved a report can cite
# CSS declarations page after page ("grid-template-columns: repeat(4,1fr) — matches wireframe")
# while the render is ragged, a field is missing and the page has no title. Prose rules did not
# stop it, because nothing mechanical distinguished a pixel review from a CSS read. This does:
#
#   Each reviewed page cites its screenshot, one line, greppable inside the HTML:
#       PROOF-OF-LOOK: <Module.PageName> = <path relative to the report>
#   and the checker verifies what a citation cannot fake:
#     1. at least as many citations as the headline's reviewed-page count;
#     2. every cited file EXISTS on disk and is ≥ 10 KB — a real full-page PNG is hundreds of
#        KB; a blank capture or a placeholder is not (base64 embeds in the report are display,
#        not proof: they cannot be checked for freshness);
#     3. every cited file is NEWER than the VALID AT commit OF ITS OWN SECTION — shots are
#        taken during the review, after the last model commit; citing last month's screenshots
#        fails here. "Its section" = the nearest VALID AT stamp above the citation (a citation
#        above every stamp belongs to the first stamp: the headline's).
#
#   Why per-section and not "one report per pass" (#155, field run 2026-09-26): projects keep
#   one dated review file and append an addendum per build row, each with its own VALID AT and
#   its own PROOF-OF-LOOK lines. Judging every citation against the single newest stamp made the
#   first section's honest proofs "older than VALID AT", so the only way back to green was to
#   re-shoot every page and delete the earlier proof lines — erasing the review history to
#   satisfy the checker. Each section is a pass; each pass is judged by its own stamp. Staleness
#   of the report as a whole is still decided by the newest stamp (_ob_stale).
#   A report that fails is treated exactly like no report (FAULT): a visual verdict with no
#   verifiable screenshot behind it is a CSS review wearing a LOOK report's clothes.
#
# Adoption boundary: reports whose filename date (ui-review-<YYYY-MM-DD>*.html) is on/after
# 2026-08-23 owe the proof; older reports are left alone (never retro-brick, same stance as
# _ob_stale). A dateless filename that matched the artifact glob owes it too — the modern
# schema names its date. Freshness (rule 3) is checked only when VALID AT resolves in git and
# the mtime is measurable; an instrument reports what it measured, and "could not measure"
# must not read as "broken".
_OB_LOOK_PROOF_SINCE="2026-08-23"

# _ob_look_for_module <report> <Module> <modules> → 0 when a per-module look report is THIS module's. _ob_find's
# "names" match is a mention, so build3's ui-review-Orders-*.html (it mentions "Customers") stood in for Customers
# when Customers' own report had an emptied cell (independent review of r7). Exact: a filename that names a module
# (ui-review-<Module>[-<date>].html) is that module's only; otherwise, a report with PROOF-OF-LOOK lines must cite a
# page of this module (PROOF-OF-LOOK: <Module>.<Page>); a report with none keeps the mention rule (older schema).
_ob_look_for_module() {
  local f="$1" m="$2" mods="$3" tok
  tok="$(basename "$f" | sed -E 's/^ui-review-//; s/\.html$//; s/-?[0-9]{4}-[0-9]{2}-[0-9]{2}.*$//')"
  [ "$tok" = "$m" ] && return 0
  case " $(printf '%s' "$mods" | tr '\n' ' ') " in *" $tok "*) [ -n "$tok" ] && return 1 ;; esac
  if grep -q 'PROOF-OF-LOOK:' "$f" 2>/dev/null; then
    grep -qE "PROOF-OF-LOOK:[[:space:]]*$m\." "$f" 2>/dev/null
    return
  fi
  return 0
}

# _ob_saw_due <root> <report> <modules> → 0 when the report owes WHAT-I-SAW cells; 1 (and _OB_LOOK_LEGACY=1 on the
# Mendix CLI route) when it is judged by the earlier contract. The cells are owed when ANY of:
#   1. the report carries look-shots.js's own output: a "LOOK-SKELETON:" line, a data-saw cell, or its sentence
#      "taken by bin/look-shots.js";
#   2. look-shots.js's manifest design/ui-reviews/shots/<Module>/manifest.json exists for the obligation's module
#      or the module of any cited page;
#   3. on the Mendix CLI route (bin/mendix-gate.sh present): the report is dated on/after _OB_SAW_SINCE, the day
#      look-shots.js started writing cells (7ae3688). Its date is the NEWEST of: any VALID AT that resolves in the
#      project's git, the filename date, the commit that first added the file; with none of these (not committed,
#      no stamp, no date) it is new, so owed.
# Why 3 and not "every report on the route" (independent review of r7, 2026-11-27): that made the first two field
# builds' hand-written look reports, stamped 2026-11-26 before any cell existed, FAULT. A generated report cannot
# leave by deleting things: it is named ui-review-<Module>-<today>.html and stamped with the commit it was shot on,
# so it stays owed after the marker, every cell and the manifest are gone; back-dating its VALID AT to a commit before
# _OB_SAW_SINCE makes it stale (_ob_stale: the model was built past it).
_OB_SAW_SINCE="2026-11-27"
_ob_saw_due() {
  local root="$1" hit="$2" mods="$3" m since t newest=0 fdate h
  _OB_LOOK_LEGACY=0
  grep -qE 'LOOK-SKELETON:|data-saw=|taken by bin/look-shots\.js' "$hit" 2>/dev/null && return 0
  for m in $mods; do [ -f "$root/design/ui-reviews/shots/$m/manifest.json" ] && return 0; done
  [ -f "$root/bin/mendix-gate.sh" ] || return 1
  since="$(date -u -d "$_OB_SAW_SINCE" +%s 2>/dev/null || date -u -j -f %Y-%m-%d "$_OB_SAW_SINCE" +%s 2>/dev/null || echo 0)"
  for h in $(tr -d '\r' < "$hit" | grep -oiE 'VALID[[:space:]]+AT:?[[:space:]]*[0-9a-f]{7,40}' | grep -oiE '[0-9a-f]{7,40}$'); do
    t="$(git -C "$root" show -s --format=%ct "${h}^{commit}" 2>/dev/null || true)"
    [ -n "$t" ] && [ "$t" -gt "$newest" ] && newest="$t"
  done
  fdate="$(basename "$hit" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)"
  if [ -n "$fdate" ]; then
    t="$(date -u -d "$fdate" +%s 2>/dev/null || date -u -j -f %Y-%m-%d "$fdate" +%s 2>/dev/null || true)"
    [ -n "$t" ] && [ "$t" -gt "$newest" ] && newest="$t"
  fi
  # The pathspec is absolute: a relative "$hit" already starts with a relative "$root", and git -C "$root" would read
  # it as "$root/$root/..." and find nothing (review of r8: FAULT with an absolute project path, PASS with a relative).
  h="$(cd "$(dirname "$hit")" 2>/dev/null && pwd -P)/${hit##*/}"
  t="$(git -C "$root" log --diff-filter=A --format=%ct -- "$h" 2>/dev/null | tail -1)"
  [ -n "$t" ] && [ "$t" -gt "$newest" ] && newest="$t"
  [ "$newest" -eq 0 ] && return 0
  [ "$newest" -ge "$since" ] && return 0
  _OB_LOOK_LEGACY=1
  return 1
}

_ob_look_proof_broken() {
  local root="$1" hit="$2" fdate reldir entries n_cited=0 missing="" small="" oldshots=""
  _OB_LOOK_LEGACY=0
  fdate="$(basename "$hit" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)"
  if [ -n "$fdate" ] && [[ "$fdate" < "$_OB_LOOK_PROOF_SINCE" ]]; then return 1; fi

  # One ordered token stream of stamps and citations, so each citation knows its section.
  # grep -o emits matches left to right within a line, lines in order: a minified one-line
  # report sections the same way as a pretty-printed one.
  local tokens
  tokens="$(tr -d '\r' < "$hit" | grep -oiE 'VALID[[:space:]]+AT:?[[:space:]]*[0-9a-f]{7,40}|PROOF-OF-LOOK:[[:space:]]*[^=<]+=[[:space:]]*[^<>[:space:]]+')"
  entries="$(printf '%s\n' "$tokens" | grep -E '^PROOF-OF-LOOK:' || true)"
  if [ -z "$entries" ]; then
    printf 'no PROOF-OF-LOOK citations — verdicts with no screenshot on disk are a CSS review'
    return 0
  fi

  # Headline denominator: first number of "N of M pages" is how many pages claim review.
  local claimed
  claimed="$(head -c 4000 "$hit" 2>/dev/null | tr -d '\r' \
    | grep -oiE '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+' | head -1 | awk '{print $1}')"

  # Section stamp for freshness: starts at the FIRST stamp in the file (so citations above
  # every stamp belong to the headline's), then each stamp met in the stream opens a section.
  # Unresolvable stamp → that section's freshness is unmeasured, not failed.
  local vhash="" vtime="" first_stamp
  first_stamp="$(printf '%s\n' "$tokens" | grep -iE '^VALID' | head -1 | grep -oiE '[0-9a-f]{7,40}$')"
  vhash="$first_stamp"
  [ -n "$vhash" ] && vtime="$(git -C "$root" show -s --format=%ct "${vhash}^{commit}" 2>/dev/null || true)"

  reldir="$(dirname "$hit")"
  local line page shot f sz mt mods="${3:-}"
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    case "$line" in
      PROOF-OF-LOOK:*) ;;
      [Vv][Aa][Ll][Ii][Dd]*)
         line="$(printf '%s' "$line" | grep -oiE '[0-9a-f]{7,40}$')"
         if [ "$line" != "$vhash" ]; then
           vhash="$line"; vtime=""
           [ -n "$vhash" ] && vtime="$(git -C "$root" show -s --format=%ct "${vhash}^{commit}" 2>/dev/null || true)"
         fi
         continue ;;
      *) continue ;;   # a lower-case "proof-of-look:" was never a citation (case-sensitive, as before)
    esac
    page="$(printf '%s' "$line" | sed 's/^PROOF-OF-LOOK:[[:space:]]*//;s/[[:space:]]*=.*$//')"
    shot="$(printf '%s' "$line" | sed 's/^.*=[[:space:]]*//')"
    n_cited=$((n_cited+1))
    case " $mods " in *" ${page%%.*} "*) ;; *) mods="$mods ${page%%.*}" ;; esac
    case "$shot" in /*) f="$shot" ;; *) f="$reldir/$shot" ;; esac
    if [ ! -f "$f" ]; then missing="$missing $page"; continue; fi
    sz="$(wc -c < "$f" 2>/dev/null | tr -d ' ')"
    if [ "${sz:-0}" -lt 10240 ]; then small="$small $page"; continue; fi
    if [ -n "$vtime" ]; then
      mt="$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null || true)"
      [ -n "$mt" ] && [ "$mt" -lt "$vtime" ] && oldshots="$oldshots $page"
    fi
  done <<< "$tokens"

  local why=""
  [ -n "$missing" ] && why="cited screenshots not on disk:$missing"
  [ -n "$small" ] && why="${why:+$why; }cited screenshots under 10KB (blank/placeholder):$small"
  # The remedy is named in the message (#357): after a partial re-take, agents read this FAULT as
  # "re-shoot the whole module" or "accept the FAULT", because nothing pointed at the addendum form.
  [ -n "$oldshots" ] && why="${why:+$why; }screenshots older than their section's VALID AT (a previous review's shots):$oldshots — partial re-take? keep the old section and its original stamp (restore it if bumped); append an addendum (VALID AT: <model commit the shots were taken on> + PROOF-OF-LOOK for the re-shot pages) — module-review.md stage 5"
  if [ -n "$claimed" ] && [ "$n_cited" -lt "$claimed" ]; then
    why="${why:+$why; }$n_cited citation(s) for $claimed reviewed page(s)"
  fi
  # WHAT-I-SAW (Mendix CLI route, field run build2 F2-4/F2-5). project-bin/look-shots.js writes the shots, the
  # citations and the VALID AT itself, so on a report it generated the citations prove only that a script ran.
  # What proves a LOOK there is the reviewer's text: every cited page needs its
  # <div class="saw" data-saw="Module.Page"> cell, non-empty once tags are stripped. A cited page with no cell is
  # refused like an empty cell. The cells are owed (_ob_saw_due) when the report is look-shots.js's (any marker,
  # cell or manifest), or, on the Mendix CLI route, when its date is on/after _OB_SAW_SINCE; an older hand-written
  # report there is judged by the earlier contract and gets a WARN (_OB_LOOK_LEGACY).
  if _ob_saw_due "$root" "$hit" "$mods"; then
    local sawbad
    sawbad="$(tr -d '\r' < "$hit" | awk '
      { doc = doc $0 "\n" }
      END {
        s = doc
        while (match(s, /PROOF-OF-LOOK:[ \t]*[^=<]+=/)) {
          p = substr(s, RSTART, RLENGTH); sub(/^PROOF-OF-LOOK:[ \t]*/, "", p); sub(/[ \t]*=$/, "", p)
          cited[p] = 1; s = substr(s, RSTART + RLENGTH)
        }
        s = doc
        while (match(s, /<div class="saw" data-saw="[^"]*">/)) {
          tag = substr(s, RSTART, RLENGTH); p = tag; sub(/^.*data-saw="/, "", p); sub(/".*$/, "", p)
          s = substr(s, RSTART + RLENGTH); e = index(s, "</div>"); body = (e ? substr(s, 1, e - 1) : s)
          gsub(/<[^>]*>/, "", body); gsub(/&nbsp;/, " ", body); gsub(/[ \t\n]/, "", body)
          has[p] = 1; if (body != "") full[p] = 1
        }
        for (p in cited) {
          if (!(p in has)) printf " %s(no WHAT-I-SAW cell)", p
          else if (!(p in full)) printf " %s(empty)", p
        }
      }')"
    [ -n "$sawbad" ] && why="${why:+$why; }WHAT-I-SAW missing or empty:$sawbad — open each PNG and write what you saw (node bin/look-shots.js <Module> --close checks the same)"
  fi
  [ -z "$why" ] && return 1
  printf '%s' "$why"
  return 0
}

# ── the forward check ───────────────────────────────────────────────────────
# mxtk_obligations_report <project-dir> [register-path]
# Prints one line per obligation. Sets MXTK_OB_STATUS to the worst verdict seen.
mxtk_obligations_report() {
  local root="$1" reg="${2:-$1/PROJECT.md}"
  # MXTK_OB_ONLY=<obligation>: evaluate that one row and ADD its verdict to the counters of the run already
  # reported (gate-check re-reads final-look this way, F-19). Unset: a full report, counters reset.
  local only="${MXTK_OB_ONLY:-}"
  if [ -z "$only" ]; then
  MXTK_OB_STATUS="PASS"; MXTK_OB_LINES=""
  # Counts for the run summary. The verdict lines are printed here, far above the
  # summary a reader actually quotes; without these the summary said "0 need
  # attention" over three passes nobody had performed.
  MXTK_OB_N_PENDING=0; MXTK_OB_N_FAULT=0
  MXTK_OB_FAULTED=""   # " look final-look": which rows reported FAULT; gate-check's Stage 6 names them (Mendix CLI route)
  MXTK_OB_FL_DEFERRED=0  # 1 = final-look printed NOT YET DUE on the register's readout; gate-check may re-read it
  fi

  if [ ! -f "$OBLIGATIONS_TSV" ]; then
    # The table is the thing this check IS. Missing table is a fault in the check, and it says so
    # rather than printing a clean sheet — the exact failure mode the table exists to retire.
    printf 'Obligations: FAULT — %s not found; no pass was checked (this is the checker failing, not the project)\n' \
      "$OBLIGATIONS_TSV"
    MXTK_OB_STATUS="FAULT"; return 0
  fi

  # A-la-carte: no register and no module briefs means no pipeline. Say "does not apply" out loud
  # rather than printing nothing; silence is the failure mode this whole file exists to remove.
  if [ ! -f "$reg" ] && [ ! -d "$root/architecture/modules" ]; then
    printf 'Obligations: N/A — no PROJECT.md and no architecture/modules/; this is not a pipeline project (existing-app-assurance.md)\n'
    return 0
  fi

  local adopted; adopted="$(_ob_adopted_stage "$reg" || true)"
  local adopted_rank=0
  [ -n "$adopted" ] && adopted_rank="$(_ob_rank "$adopted")"

  # MXTK_OB_CURRENT_STAGE: the position gate-check derived from THIS run's verdicts (F-19). It wins over the
  # register's readout, which is only as fresh as the last run allowed to rewrite it.
  local current cur_src="the register's Current stage"
  if [ -n "${MXTK_OB_CURRENT_STAGE:-}" ]; then
    current="$MXTK_OB_CURRENT_STAGE"; cur_src="this run's derived stage"
  else
    current="$(_ob_current_stage "$reg")"
  fi
  local current_rank=99
  [ -n "$current" ] && current_rank="$(_ob_rank "$current")"

  local modules; modules="$(_ob_modules "$root")"
  local ob performer scope match artifact denom degradable from_stage skill

  # Stage limit (#583): rows owed from a stage AFTER the one asked about are not evaluated —
  # they cannot change the requested stage's verdict, and each one walks every module's
  # reports. gate-check.sh exports MXTK_ROWS_UPTO (a stage token); unset = every row.
  local limit_rank=99 skipped_n=0 from_rank
  [ -n "${MXTK_ROWS_UPTO:-}" ] && limit_rank="$(_ob_rank "$MXTK_ROWS_UPTO")"

  while IFS=$'\t' read -r ob performer scope match artifact denom degradable from_stage skill; do
    case "$ob" in ''|'#'*|obligation) continue ;; esac
    [ -n "$only" ] && [ "$ob" != "$only" ] && continue

    # _ob_rank inline: it was a command substitution (a fork) three times per row.
    case "$from_stage" in P|p) from_rank=0 ;; [0-7]) from_rank=$(( from_stage + 1 )) ;; *) from_rank=99 ;; esac
    if [ "$from_rank" -gt "$limit_rank" ]; then skipped_n=$((skipped_n+1)); continue; fi

    if [ "$from_rank" -lt "$adopted_rank" ]; then
      printf 'Obligation %-10s ADOPTED — project joined at stage %s, above this pass'"'"'s stage %s (%s)\n' \
        "$ob" "$adopted" "$from_stage" "$skill"
      continue
    fi

    # Not yet due: final-look ONLY, the one row that by definition runs last. Every other row
    # keeps its verdict whatever the readout says — an early stale FAIL holds the derived
    # readout back while the build goes on, and a general rule would hide owed passes behind it
    # (review of #321).
    if [ "$ob" = "final-look" ] && [ "$from_rank" -gt "$current_rank" ]; then
      printf 'Obligation %-10s NOT YET DUE — owed from stage %s; %s is %s (%s)\n' \
        "$ob" "$from_stage" "$cur_src" "$current" "$skill"
      [ -z "${MXTK_OB_CURRENT_STAGE:-}" ] && MXTK_OB_FL_DEFERRED=1
      continue
    fi

    # prototype-look with no assembled prototype in either layout: nothing to look at, so N/A, not
    # PENDING — a Stage 5+ project with no UI must not carry an owed pass it cannot perform.
    if [ "$ob" = "prototype-look" ] && [ ! -s "$root/design/prototype.html" ] && [ ! -s "$root/app/design/prototype.html" ]; then
      printf 'Obligation %-10s N/A — no design/prototype.html assembled (%s)\n' "$ob" "$skill"
      continue
    fi

    # design-reaches-app with Stage 3 adopted and no design system on disk (F2-14, field run build2): the pass asks
    # whether the design system arrived in the built app, and there is none to arrive. Owed from stage 5, so the
    # ADOPTED rule above never excused it, and an adopted-at-4 project had to waive a pass it could not perform.
    # A project that adopted past Stage 3 but did port a design (design/ds.css or design/design-system.html, either
    # layout) still owes it.
    if [ "$ob" = "design-reaches-app" ] && [ "$adopted_rank" -gt 4 ] \
       && [ ! -s "$root/design/ds.css" ] && [ ! -s "$root/design/design-system.html" ] \
       && [ ! -s "$root/app/design/ds.css" ] && [ ! -s "$root/app/design/design-system.html" ]; then
      printf 'Obligation %-10s N/A — Stage 3 adopted (project joined at stage %s) and no design system on disk (design/ds.css, design/design-system.html): nothing to reach the app (%s)\n' \
        "$ob" "$adopted" "$skill"
      continue
    fi

    # Stage-3 passes in a project whose Stage 3 the gate excuses (field run build4): greenfield entry mode waives
    # stages 1-4 automatically (gate-check.sh stage_waiver, scope "mode"), yet workflow-count and design-reaches-app
    # stayed PENDING and needed two hand --waive lines. Same rule as adoption above, and like the mode waiver it
    # excuses an EMPTY stage only: a written workflow-count.md, or a design system on disk, is still checked.
    if [ "$ob" = "workflow-count" ] || [ "$ob" = "design-reaches-app" ]; then
      local s3w=""
      if declare -F stage_waiver >/dev/null 2>&1; then
        s3w="$(stage_waiver 3 2>/dev/null || true)"
        case "$s3w" in noreason\|*) s3w="" ;; esac
      elif [ "${ENTRY_MODE:-}" = "greenfield" ]; then
        s3w="mode|greenfield entry mode"
      fi
      if [ -n "$s3w" ]; then
        local s3empty=0
        if [ "$ob" = "workflow-count" ]; then
          [ ! -s "$root/$artifact" ] && [ ! -s "$root/app/$artifact" ] && s3empty=1
        elif [ ! -s "$root/design/ds.css" ] && [ ! -s "$root/design/design-system.html" ] \
             && [ ! -s "$root/app/design/ds.css" ] && [ ! -s "$root/app/design/design-system.html" ]; then
          s3empty=1
        fi
        if [ "$s3empty" = 1 ]; then
          printf 'Obligation %-10s N/A — Stage 3 waived (%s) and nothing on disk for this pass (%s)\n' \
            "$ob" "$(printf '%s' "${s3w#*|}" | sed 's/ — .*//')" "$skill"
          continue
        fi
      fi
    fi

    local units
    case "$scope" in
      module)  units="$modules" ;;
      cluster|project) units="$scope" ;;
      *) printf 'Obligation %-10s FAULT — unknown scope "%s" in %s\n' "$ob" "$scope" "$OBLIGATIONS_TSV"
         MXTK_OB_STATUS="FAULT"; continue ;;
    esac

    if [ -z "$units" ]; then
      printf 'Obligation %-10s PASS — no module has been opened for work yet; nothing owed (%s)\n' "$ob" "$skill"
      continue
    fi

    # The two LOOK rows share the pixel rule: module-review.md's per-module LOOK and its "final
    # LOOK" both require PROOF-OF-LOOK lines, and the final one must also be stamped (VALID AT is
    # what makes it "final" — an unstamped whole-app report could never go stale, so it would
    # discharge the pass forever after any later change). Review of #303, 2026-10-13.
    # prototype-look (#632) is the third: the same pixel rule, and instead of VALID AT (there is no
    # model yet at Stage 3) a PROTOTYPE-SHA stamp naming the exact assembled page it looked at.
    local is_look=0 needs_stamp=0 needs_proto=0
    case "$ob" in look|final-look|prototype-look) is_look=1 ;; esac
    [ "$ob" = "final-look" ] && needs_stamp=1
    [ "$ob" = "prototype-look" ] && needs_proto=1
    local total=0 done_n=0 waived_n=0 pending="" faulted="" stale="" noproof="" unstamped="" noproto="" norun="" sweepred="" skelshort="" legacy="" ignored="" rc_sw u hit reason stale_at proof_why candidates c newest
    while IFS= read -r u; do
      [ -n "$u" ] || continue
      total=$((total+1))
      if reason="$(_ob_waiver "$reg" "$ob" "$u")"; then
        waived_n=$((waived_n+1)); continue
      fi
      # For cluster/project scope the unit name is the scope word itself; nothing to match on.
      if [ "$scope" = "module" ]; then
        hit="$(_ob_find "$root" "$match" "$artifact" "$u")"
      else
        hit="$(_ob_find "$root" "$match" "$artifact" "-")"
      fi
      # Walk the candidates NEWEST FIRST and take the first that satisfies every rule.
      #
      # Not "judge the newest and stop". The three disqualifiers below (no denominator, broken
      # LOOK proof, stale) each turn one report into no-report, and if only the newest is ever
      # examined then a perfectly good earlier report — one whose denominator IS stated, whose
      # screenshots ARE on disk — is invisible behind it. Trying them in order is also what
      # makes the ordering safe: ties between same-date reports stop mattering, because a tie
      # no longer discards anyone. And an OLD report can only win here if `_ob_stale` clears
      # it, which means the model has not been built past it — in which case it is current
      # evidence whatever its filename says. Nothing is gamed by keeping old reports around.
      candidates="$hit"
      # journeys: tests/results.jsonl first (the table's artifact on this route, F-17); a verify-module.sh
      # summary.tsv an upstream project still has is read after it, so nothing that discharged before stops now.
      if [ "$ob" = "journeys" ] && [ "$scope" = "module" ] && [ -s "$root/.claude/loop/verify/$u/summary.tsv" ]; then
        candidates="${candidates:+$candidates
}$root/.claude/loop/verify/$u/summary.tsv"
      fi
      hit=""; newest=""
      while IFS= read -r c; do
        [ -n "$c" ] || continue
        if [ "$ob" = "look" ] && [ "$scope" = "module" ] && ! _ob_look_for_module "$c" "$u" "$modules"; then continue; fi
        [ -n "$newest" ] || newest="$c"
        if [ "$denom" = "yes" ] && ! _ob_has_denominator "$c"; then continue; fi
        if [ "$ob" = "journeys" ] && ! _ob_journeys_ran "$c"; then continue; fi
        if [ "$ob" = "skeleton" ] && _ob_skeleton_short "$c" >/dev/null; then continue; fi
        if [ "$needs_stamp" = 1 ] && [ -z "$(_ob_valid_at_stamps "$c")" ]; then continue; fi
        if [ "$needs_proto" = 1 ] && [ -z "$(_ob_proto_stamp "$c")" ]; then continue; fi
        if [ "$needs_proto" = 1 ] && _ob_proto_stale "$root" "$c" >/dev/null; then continue; fi
        if [ "$is_look" = 1 ] && _ob_look_proof_broken "$root" "$c" "$u" >/dev/null; then continue; fi
        if [ "$ob" = "sweep" ]; then
          _OB_SWEEP_IGNORED=""; _ob_sweep_red "$c" "$root" >/dev/null; rc_sw=$?
          [ -n "$_OB_SWEEP_IGNORED" ] && ignored="$ignored $u:$_OB_SWEEP_IGNORED"
          [ "$rc_sw" = 0 ] && continue
        fi
        if _ob_stale "$root" "$c" >/dev/null; then continue; fi
        hit="$c"; break
      done <<< "$candidates"

      if [ -n "$hit" ]; then
        done_n=$((done_n+1))
        # _ob_look_proof_broken ran on this hit last (nothing after it in the loop calls it).
        [ "$is_look" = 1 ] && [ "${_OB_LOOK_LEGACY:-0}" = 1 ] && legacy="$legacy $u(${hit##*/})"
      elif [ -z "$newest" ]; then
        pending="$pending $u"
      # Nothing qualified: report why the NEWEST one failed. It is the report the author most
      # recently wrote and the one they will go and fix, so naming an older file's problem
      # would send them to the wrong place.
      elif [ "$denom" = "yes" ] && ! _ob_has_denominator "$newest"; then
        faulted="$faulted $u"
      elif [ "$ob" = "skeleton" ] && proof_why="$(_ob_skeleton_short "$newest")"; then
        skelshort="$skelshort $u($proof_why)"
      elif [ "$needs_stamp" = 1 ] && [ -z "$(_ob_valid_at_stamps "$newest")" ]; then
        unstamped="$unstamped $u"
      elif [ "$needs_proto" = 1 ] && [ -z "$(_ob_proto_stamp "$newest")" ]; then
        noproto="$noproto $u"
      elif [ "$needs_proto" = 1 ] && stale_at="$(_ob_proto_stale "$root" "$newest")"; then
        # The prototype was re-assembled after the LOOK: the user would click a page nobody looked at.
        pending="$pending $u"
        stale="$stale $u(prototype-sha ${stale_at:0:12} is not the current design/prototype.html)"
      elif [ "$is_look" = 1 ] && proof_why="$(_ob_look_proof_broken "$root" "$newest" "$u")"; then
        # A LOOK whose screenshots cannot be verified is a CSS review — treated as no report.
        noproof="$noproof $u($proof_why)"
      elif [ "$ob" = "sweep" ] && proof_why="$(_ob_sweep_red "$newest" "$root")"; then
        sweepred="$sweepred $u($proof_why)"
      elif [ "$ob" = "journeys" ] && ! _ob_journeys_ran "$newest"; then
        # verify-module.sh ran but the journeys did not (#709): owed, with the reason on its own line.
        pending="$pending $u"
        norun="$norun $u"
      elif stale_at="$(_ob_stale "$root" "$newest")"; then
        # A stamped mark the model has been built past is not a mark — the pass is owed again.
        pending="$pending $u"
        stale="$stale $u(valid-at ${stale_at%%+*}, ${stale_at##*+} model commit(s) since)"
      else
        pending="$pending $u"
      fi
    done <<< "$units"

    local scoped=$((total - waived_n)) tail=""
    [ "$waived_n" -gt 0 ] && tail=" ($waived_n waived)"
    if [ -n "$faulted" ] || [ -n "$noproof" ] || [ -n "$unstamped" ] || [ -n "$noproto" ] || [ -n "$sweepred" ] || [ -n "$skelshort" ]; then
      local why_bits=""
      [ -n "$faulted" ] && why_bits="NO DENOMINATOR:$faulted — a pass that cannot say what it covered has not covered it"
      [ -n "$skelshort" ] && why_bits="${why_bits:+$why_bits; }SKELETON NOT COMPLETE:$skelshort — line 1 must read \"N of N skeleton steps proven\"; prove the missing step(s) and update the count"
      [ -n "$unstamped" ] && why_bits="${why_bits:+$why_bits; }NO VALID AT:$unstamped — an unstamped final LOOK can never go stale, so it is treated as no report (stamp it with the commit it was true at)"
      [ -n "$noproto" ] && why_bits="${why_bits:+$why_bits; }NO PROTOTYPE-SHA:$noproto — a prototype LOOK must name the assembled page it looked at (copy the sha256 assemble-prototype.js prints)"
      [ -n "$noproof" ] && why_bits="${why_bits:+$why_bits; }NO PROOF-OF-LOOK — a visual verdict with no verifiable screenshot is a CSS review, treated as no report"
      [ -n "$sweepred" ] && why_bits="${why_bits:+$why_bits; }SWEEP FOUND FAILING ELEMENTS:$sweepred — fix them and re-sweep (the whole module, or one page: wiring-sweep.js <M> --only M.Page, newer than sweep.md; menu rows need the whole module), or a person accepts a by-design NOTHING HAPPENED row in docs/progress/SWEEP-ACCEPTED.tsv (module, state, element, reason; never an error row), or waives the module: gate-check.sh <root> --waive sweep/<Module> --reason \"...\""
      printf 'Obligation %-10s FAULT — %d of %d discharged%s; %s (%s)\n' \
        "$ob" "$done_n" "$scoped" "$tail" "$why_bits" "$skill"
      MXTK_OB_STATUS="FAULT"; MXTK_OB_N_FAULT=$((MXTK_OB_N_FAULT+1)); MXTK_OB_FAULTED="$MXTK_OB_FAULTED $ob"
    elif [ -n "$pending" ]; then
      printf 'Obligation %-10s PENDING — %d of %d discharged%s; NOT DONE:%s — owner: %s-agent, governed by %s\n' \
        "$ob" "$done_n" "$scoped" "$tail" "$pending" "$performer" "$skill"
      MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1))
      [ "$MXTK_OB_STATUS" = "PASS" ] && MXTK_OB_STATUS="PENDING"
    elif [ "$scoped" -eq 0 ] && [ "$waived_n" -gt 0 ]; then
      # F-20 (field run build1): every unit waived printed "PASS — 0 of 0 discharged (1 waived)", though --waive
      # itself promises "It does NOT report PASS — a waived pass is one nobody performed".
      reason="$(_ob_waiver "$reg" "$ob" "$(printf '%s\n' "$units" | sed -n '1p')" || true)"
      printf 'Obligation %-10s WAIVED — %d of %d unit(s) waived in the register, 0 performed%s (%s)\n' \
        "$ob" "$waived_n" "$total" "${reason:+: $reason}" "$skill"
    else
      printf 'Obligation %-10s PASS — %d of %d discharged%s (%s)\n' "$ob" "$done_n" "$scoped" "$tail" "$skill"
    fi
    # Printed under whichever verdict won: a stale unit is counted in NOT DONE above, and this
    # line says WHY it is owed again rather than letting it read as never-reviewed.
    if [ -n "$stale" ] && [ "$needs_proto" = 1 ]; then
      printf 'Obligation %-10s   STALE:%s — the prototype was re-assembled after the LOOK; look again (design-artifacts.md Step 3d)\n' \
        "$ob" "$stale"
    elif [ -n "$stale" ]; then
      printf 'Obligation %-10s   STALE:%s — the model was built past the report; re-run the pass (module-review.md stage 5, VALID AT)\n' \
        "$ob" "$stale"
    fi
    [ -n "$norun" ] && printf 'Obligation %-10s   NOT RUN:%s — tests/results.jsonl has no recorded step (a line with an id and status PASS or FAIL), and an upstream summary.tsv, if any, no journeys PASS/FINDING row: runtime down, skipped, or the runner faulted; run the journeys through tests/lib.js with the app up\n' \
      "$ob" "$norun"
    [ -n "$noproof" ] && printf 'Obligation %-10s   NO PROOF-OF-LOOK:%s — the pixel rule, made mechanical (module-review.md stage 5, PROOF-OF-LOOK)\n' \
      "$ob" "$noproof"
    [ -n "$ignored" ] && printf 'Obligation %-10s   IGNORED partial sweep(s):%s — not the shape wiring-sweep.js <Module> --only <Module>.<Page> writes, so its rows replace nothing; re-sweep that page with it (skills/wiring-sweep.md)\n' \
      "$ob" "$ignored"
    [ -n "$legacy" ] && printf 'Obligation %-10s   WARN, earlier contract:%s — hand-written before look-shots.js wrote WHAT-I-SAW cells (dated before %s), so counted without them; re-LOOK with node bin/look-shots.js <Module> and write each cell (module-review.md stage 5)\n' \
      "$ob" "$legacy" "$_OB_SAW_SINCE"
  done < "$OBLIGATIONS_TSV"

  if [ "$skipped_n" -gt 0 ] && [ -z "$only" ]; then
    printf 'Obligations: %s row(s) owed from stages after %s not evaluated — a stage query reads its own stage and earlier; run without a stage for every row\n' \
      "$skipped_n" "$MXTK_ROWS_UPTO"
  fi
  return 0
}

# ── the reverse check ───────────────────────────────────────────────────────
# Every skill routed per-module that no obligation names is either a pass nobody will notice
# skipping, or a deliberate non-pass that belongs in MXTK_OBLIGATIONS_NOROUTE. WARNING ONLY, for
# the reason install-manifest.sh's own reverse check documents: a check that can brick the run
# gets disabled, and a disabled check is worse than a noisy one.
mxtk_obligations_reverse_check() {
  local tsv="${1:-${SKILL_ROUTING_TSV:-$_OB_LIB_DIR/skill-routing.tsv}}"
  # A check that cannot find its input must SAY so. Caught 2026-08-21 by running this file from
  # a copy in /tmp: the routing table resolved to a path that did not exist, the function
  # returned 0, and a deliberately-unlisted skill produced no warning at all. That is the
  # absence-renders-green bug this whole file exists to retire, sitting inside the retirement.
  if [ ! -f "$tsv" ]; then
    printf '⚠ Obligations reverse check: FAULT — routing table not found at %s; no skill was checked\n' "$tsv" >&2
    return 0
  fi
  [ -f "$OBLIGATIONS_TSV" ] || {
    printf '⚠ Obligations reverse check: FAULT — %s not found; no skill was checked\n' "$OBLIGATIONS_TSV" >&2
    return 0; }
  local named unnamed="" name path when agents stages tier group noroute
  named="$(awk -F'\t' '!/^#/ && NF>=9 && $1!="obligation"{print $9}' "$OBLIGATIONS_TSV")"
  # Both lists once, tested with case below — two grep processes per routing row before (#583).
  noroute="$(awk '{print $1}' <<<"$MXTK_OBLIGATIONS_NOROUTE")"
  named=$'\n'"$named"$'\n'; noroute=$'\n'"$noroute"$'\n'
  while IFS=$'\t' read -r name path when agents stages tier group; do
    case "$name" in ''|'#'*) continue ;; esac
    # Per-module passes live in the `verify` group. Filtering on stage 5/6 alone caught 46
    # skills — an MDL cookbook and a datagrid note among them — and a warning listing 46
    # names is one nobody reads, which is the same as no check at all.
    [ "$group" = "verify" ] || continue
    case "$named" in *$'\n'"$path"$'\n'*) continue ;; esac
    case "$noroute" in *$'\n'"$name"$'\n'*) continue ;; esac
    unnamed="$unnamed $name"
  done < "$tsv"
  if [ -n "$unnamed" ]; then
    printf '⚠ Obligations reverse check: routed per-module but owed by nothing:%s\n' "$unnamed" >&2
    printf '  Either give it an obligation row in %s, or list it in MXTK_OBLIGATIONS_NOROUTE with a reason.\n' \
      "$OBLIGATIONS_TSV" >&2
  fi
  return 0
}

# Direct invocation: run both checks against a project dir.
if [ "${BASH_SOURCE[0]:-$0}" = "${0}" ]; then
  mxtk_obligations_report "${1:-$(pwd)}"
  mxtk_obligations_reverse_check
fi
