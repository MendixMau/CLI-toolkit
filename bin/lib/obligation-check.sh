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
# may report FAULT (I could not measure). It reports FAIL (there and wrong) in exactly one case:
# the mark states its OWN verdict and the verdict is no — a skeleton proof that says NOT MET, a
# journeys run whose positive control went red. It reads that sentence; it still judges nothing.
#
# Sourced by bin/gate-check.sh. Also runnable directly for a quick read:
#     bin/lib/obligation-check.sh <project-dir>
#
# Verdicts, per obligation × scope unit:
#   PASS     the mark is there and states its denominator
#   PENDING  not yet — the unit is in scope and no mark exists
#   FAULT    a mark exists but cannot be read as evidence (no denominator on a pass that owes one)
#   FAIL     a mark exists and says no itself (skeleton-proof "NOT MET"/"NOT proven"; journeys'
#            positive control row FINDING). Counted in the roll-up; never changes an exit code.
#   WAIVED   the register says this one is out of scope, with a reason
#   ADOPTED  the project joined the pipeline above this obligation's stage
#   NOT YET DUE  final-look and resume (demo-coverage and integrity when the register requires them) only: gate-check's derived Current stage has not reached its from-stage
#   ON DEMAND  column 11 of the table says `on-demand`: not required, never counted, never PENDING or FAULT. A current mark
#            that records a failure still reads FAIL on a project-scope row only; `Required obligation <id>: <reason>` in PROJECT.md makes the row owed
#   N/A      this project is not running the pipeline at all (a-la-carte; existing-app-assurance.md)
#   ADVISORY independent-check without the register line `Independent check: bound`: shown, never counted. Also
#            must-haves and acceptance: the register says `Must-haves: advisory` / `Acceptance claims: advisory`
#            (written once by sync-project.sh, e.g. for a project already past Stage 5); shown, never counted

set -uo pipefail

_OB_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
OBLIGATIONS_TSV="${OBLIGATIONS_TSV:-$_OB_LIB_DIR/obligations.tsv}"
# Entry mode: artifact-check.sh's _art_entry_mode() — its register read, entry_mode_token, and its
# requirements-driven → requirements translation at the boundary. Called, never copied: a second
# copy of that mapping is how the two tables would drift apart. Sourcing it only defines
# functions (its direct-invocation block is guarded), and gate-check.sh sources it anyway.
# shellcheck source=artifact-check.sh
[ -r "$_OB_LIB_DIR/artifact-check.sh" ] && . "$_OB_LIB_DIR/artifact-check.sh"
. "$_OB_LIB_DIR/test-plan.sh"
# shellcheck source=visual-round.sh
[ -r "$_OB_LIB_DIR/visual-round.sh" ] && . "$_OB_LIB_DIR/visual-round.sh"

# Not when it is already loaded: acceptance-check.sh run directly sources this file, and sourcing it back would recurse.
# shellcheck source=acceptance-check.sh
type mxtk_acceptance_row >/dev/null 2>&1 || [ ! -r "$_OB_LIB_DIR/acceptance-check.sh" ] || . "$_OB_LIB_DIR/acceptance-check.sh"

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
record-demo-video      a film for people, made when somebody asks; proves nothing about a module
demo-recording-polish  how that film moves
live-demo-autopilot    a demo in a room, on request
share-demo-package     sending files to an outsider, on request
verify-module          the instrument; the journeys obligation measures its output
testing-shape          vocabulary for the plan's test shape and TEST-PLAN.md, not a pass
harness-architecture   architecture rules for the instruments, not a pass over the app
report-schema          how a report must read; enforced inside the reports themselves
e2e-evidence-report    the denominator rule; enforced by the denominator column here
e2e-harness-base       setup for the harness, not a pass
fixture-seeding        setup for a pass, not a pass
learned-db-assertions  technique used inside the journeys obligation
unit-test              how to write a testflow; the module's gate runs them, no mark of its own
journey-proof          the deep form of the journeys obligation, which already owes a mark
conformance-check      a script of the mxcli route, owes no mark here
graph-sweep            a script of the mxcli route, owes no mark here
lint-gate              lands in the build gate, not in a per-module review artifact
lint-that-actually-runs  same gate as lint-gate
test-stack-up          project-level setup, done once
coherence-cadence      the trigger for the coherence obligation, not a second obligation
process-coherence-pass the coherence obligation is its mark
monkey-test            on demand (monkey-test.md); its run output is the evidence
existing-app-assurance the a-la-carte entry; by definition owes the pipeline nothing
learned-skill-ux-audit  a technique applied during the LOOK, which already owes a mark
fast-look              a way to run the LOOK; its report is the look obligation's mark
learned-skill-scope-delta  a technique, not a pass
wiring-sweep           the sweep obligation is its mark
unhappy-path-testing   the fault classes are planned as journeys; the journeys obligation measures them
unhappy-path-reference reference for wording a case, not a pass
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

# _ob_required <register> <obligation> → 0 when the register makes an on-demand row owed again:
#     Required obligation integrity: stock balances, audited
_ob_required() {
  _ob_register_norm "$1"
  case $'\n'"$_OB_REG_NORM" in *$'\n'"required obligation $2"$'\t'*) return 0 ;; esac
  return 1
}

# _ob_check_bound <register> → 0 when the register says `Independent check: bound`. init-project.sh writes it; a project from
# before the row has no line and is never counted, only told.
_ob_check_bound() {
  _ob_register_norm "$1"
  case $'\n'"$_OB_REG_NORM"$'\n' in *$'\n'"independent check"$'\t'[Bb][Oo][Uu][Nn][Dd]$'\n'*|*$'\n'"independent check"$'\t'[Bb][Oo][Uu][Nn][Dd][!A-Za-z0-9_-]*) return 0 ;; esac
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

# _ob_must_haves_advisory <register> → prints the reason and returns 0 when the register says
# `Must-haves: advisory — <reason>`. sync-project.sh writes that line ONCE, for a project already
# past Stage 5 when the must-haves row arrived (it could not have owed the mark while it built);
# every other project gets `Must-haves: bound`, from init-project.sh or that same first sync.
# Keyed on a written line, never on the project's position: "advisory once past Stage 5" would
# also silence a NEW project the moment it reached Stage 6 without the marks — absence-renders-green.
_ob_must_haves_advisory() {
  local reg="$1" line key val
  _ob_register_norm "$reg"
  local IFS=$'\n'
  for line in $_OB_REG_NORM; do
    key="${line%%$'\t'*}"; val="${line#*$'\t'}"
    [ "$key" = "must-haves" ] || continue
    case "$val" in [Aa][Dd][Vv][Ii][Ss][Oo][Rr][Yy]*) printf '%s\n' "$val"; return 0 ;; esac
    return 1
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
  # gate-check's own stage gates of THIS run, when it passes them in (round 4, composition review):
  # the register line is the readout of an EARLIER run, rewritten only at the end of a full run, so a
  # --no-html or stage-query run kept reading "Stage 5" while the same output said "Stage 6".
  case "${MXTK_CURRENT_STAGE:-}" in P|[0-7]) printf '%s' "$MXTK_CURRENT_STAGE"; return 0 ;; esac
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

# ── the floor: owed by what was BUILT when nothing was planned ──────────────
#
# WHY (two field runs, 2026-11). Both were unattended requirements-driven builds with a full spec,
# clickable prototypes and a design system supplied. Run 1 skipped stages 1-4 outright: no BRDs,
# no blueprint, no build plan, no module briefs. It built about 78 pages across several apps,
# wrote 0 UI review reports, never ran page-fidelity.js, and the gate printed
#     Obligation look  PASS — no module has been opened for work yet; nothing owed
# for look, fidelity, sweep and journeys alike, because _ob_modules() keys scope to briefs and
# verify runs — artifacts of exactly the stages the run skipped. The screens missed whole sections
# the prototypes show. Run 2, another kit, the same: one glance at the prototypes, no per-screen
# look. The more stages a project skips, the quieter this check got; that inversion is the bug.
#
# So when the planned scope is EMPTY, the built scope is owed: every module that holds a page.
# A planned scope, when there is one, is left exactly as it was (a project with briefs keeps
# today's verdicts; an app that predates the toolkit still owes nothing for unbriefed modules).
#
# Where built pages are read from, first source that yields any page wins:
#   1. the look ledger  .claude/loop/look/owed.tsv, column 3 (Module.Page) — written by exec.sh
#   2. page statements in the project's *.mdl scripts (CREATE / CREATE OR REPLACE|MODIFY / ALTER
#      PAGE, the shapes look-ledger.sh's look_pages_in() was captured from; *.test.mdl skipped)
#   3. the model, via .claude/loop/page-scope.json "inScope" — written by bin/page-scope.sh
# Each is looked for at <root>, <root>/app and <root>/apps/* — single-tree, two-tree and the
# several-apps-in-one-repo layout of the field run. (When the multi-app resolver lands in
# bin/lib/_common.sh, this list should defer to it.) No mxcli call: the gate stays read-only and
# fork-cheap; page-scope.sh is the remedy named when nothing can be read.
#
# Entry mode existing-app-change ($2): source 3 is never read. page-scope.json lists the WHOLE
# model, so it would make every legacy module owe every row — against this table's own rule that
# an app owes nothing for modules nobody is building. The ledger and the scripts name only pages
# this change wrote (review of #787).
#
# HAM KIT (#40): the Mendix CLI route writes neither of the first two. Its build scripts are the row
# scripts scripts/*.scm, so `(create-page! ...)` there is read before the *.mdl statements
# (_ob_scm_pages). Those pages also count when a planned scope exists: a module this build gave a page
# and no brief is owed by name (_ob_modules only sees briefs).
#
# Sets _OB_BUILT_PAGES (Module.Page lines, unique) and _OB_BUILT_SRC (where they came from), or
# _OB_BUILT_SRC="" with _OB_BUILT_MPR=1 when a model exists but no source could count its pages.
# _OB_BUILT_SCRIPTS is the number of *.mdl build scripts found (build evidence, see below).
# _ob_scm_pages <root> → sets _OB_SCM_PAGES (Module.Page lines) from the row scripts in scripts/*.scm (root,
# app/, apps/*/). The last statement on a page decides, in script order (9-x before 10-x), so a removed page is
# not owed; text in a string or a comment (; and #| |#) is no statement. What it saw and could not place is said
# out loud, never dropped:
#   _OB_SCM_UNRES   words for a page whose module, name or document type the script computes
#   _OB_SCM_SUB     scripts under scripts/<dir>/ that create pages; those folders held drafts in the field builds
# Forms, from the field builds' scripts (names invented; tests/wave2/fixtures/scm-pages/):
#   (create-page! 'Shop 'Home …)                       (create-page! (folder 'Catalog "…") 'Item_Edit …)
#   (define fp (create-folder! f "Pages")) … (create-page! fp 'Line_Edit …)
#   (create-page! cpg '(page ItemOverview …))          (create-list-page! 'Catalog.Item … '(name Item_Overview))
#   (copy-document! 'Catalog.Item_Overview (car (filter (lambda (m) (eq? (qualified-name m) 'Shop)) (modules))) "Items")
#   (create-document! fp '(Pages$Page (name "Home") …))
#   (remove-element! 'Shop.Home), (remove-element! 'MyFirstModule), (rename! (ref 'Shop.Home 'Page) "Start")
# A copied document counts as a page when its source is one, its source is named like one, or a script uses the
# copy as one; else it is a word in _OB_SCM_UNRES.
# Cost: linear in the script text. No statement is searched for further than 12 lines past its first.
_OB_SCM_PAGES=""; _OB_SCM_UNRES=""; _OB_SCM_SUB=""; _OB_SCM_DONE=""
_ob_scm_pages() {
  local root="$1" t f out
  [ "$_OB_SCM_DONE" = "$root" ] && return 0
  _OB_SCM_DONE="$root"; _OB_SCM_PAGES=""; _OB_SCM_UNRES=""; _OB_SCM_SUB=""
  local files=()
  for t in "$root" "$root/app" "$root"/apps/*; do
    [ -d "$t/scripts" ] || continue
    while IFS= read -r f; do [ -s "$f" ] && files+=("$f"); done <<< "$(
      for f in "$t"/scripts/*.scm; do printf '%s\n' "$f"; done | LC_ALL=C awk '
        { n = $0; sub(/^.*\//, "", n); k = ""
          while (match(n, /[0-9]+/)) { d = substr(n, RSTART, RLENGTH); while (length(d) < 12) d = "0" d
            k = k substr(n, 1, RSTART - 1) d; n = substr(n, RSTART + RLENGTH) }
          print k n "\t" $0 }' | LC_ALL=C sort | cut -f2-)"
    f="$(find "$t/scripts" -mindepth 2 -name '*.scm' -type f -exec grep -lE '^[^;]*\((create-page!|create-list-page!|copy-document!|create-document!)' {} + 2>/dev/null | sed "s#^$t/##" | LC_ALL=C sort)"
    [ -n "$f" ] && _OB_SCM_SUB="$_OB_SCM_SUB${_OB_SCM_SUB:+$'\n'}$f"
  done
  [ "${#files[@]}" -gt 0 ] || return 0
  out="$(LC_ALL=C awk '
    function trim(s) { sub(/^[ \t]+/, "", s); return s }
    function word(s) { return match(s, /^[A-Za-z0-9_]+/) ? substr(s, 1, RLENGTH) : "" }
    # the rest of s after its first expression (a token or a balanced list; strings hold no parens here)
    function after(s,   d, p) {
      if (substr(s, 1, 1) != "(") { sub(/^[^ \t()]+/, "", s); return trim(s) }
      while (match(s, /[()]/)) { p = substr(s, RSTART, 1); s = substr(s, RSTART + 1); if (p == "(") d++; else if (--d == 0) return trim(s) }
      return ""
    }
    # (… (qualified-name m) (quote X) …): the module picked by name out of (modules)
    function picked(s,   e) {
      e = substr(s, 1, length(s) - length(after(s)))
      return match(e, /\(qualified-name [^ ()]+\)[ \t]+\047[A-Za-z0-9_]+/) ? substr(e, RSTART + index(substr(e, RSTART), "\047"), RSTART + RLENGTH - RSTART - index(substr(e, RSTART), "\047")) : ""
    }
    # the module a container expression names: a quoted module, a folder in it, or a variable holding one
    function container(s,   v) {
      s = trim(s)
      while (match(s, /^\((create-folder!|folder|ref)[ \t]+/)) s = trim(substr(s, RLENGTH + 1))
      if (substr(s, 1, 1) == "\047") return word(substr(s, 2))
      if (substr(s, 1, 1) == "(") return picked(s)
      if (match(s, /^[^ \t()]+/)) { v = substr(s, 1, RLENGTH); if (v in V) return V[v] }
      return ""
    }
    # a name argument: a quoted symbol or a string
    function named(s) { return s ~ /^[\047"]/ ? word(substr(s, 2)) : "" }
    function more(i, rest,   j) { for (j = i + 1; j <= i + 12 && j <= nl; j++) { if (RAW[j]) { T[j] = code(T[j]); RAW[j] = 0 } rest = rest " " T[j] } return trim(rest) }
    function put(m, n, what) { if (m != "" && n != "") st[m "." n] = "owe"; else unres[n != "" ? n : what ":" short] = 1 }
    function flush(   i, s, rest, m, n, k, a, src, carry) {
      split("", V); short = file; sub(/^.*\//, "", short); carry = ""
      for (i = 1; i <= nl; i++) {
        if (carry == "" && RAW[i]) continue
        s = carry T[i]; carry = ""
        if (!any(s)) continue
        if (s ~ /\(define[ \t]+[^ \t()]+[ \t]*$/) { carry = s " "; continue }
        while (match(s, KW)) {
          k = substr(s, RSTART, RLENGTH); rest = substr(s, RSTART + RLENGTH); s = rest
          if (k ~ /^\(create-page!/) {
            rest = more(i, rest); m = container(rest); rest = after(rest)
            if (match(rest, /^[\047\140]\(page[ \t]+/)) n = word(substr(rest, RLENGTH + 1)); else n = named(rest)
            put(m, n, "computed-name")
          } else if (k ~ /^\(create-list-page!/) {
            rest = more(i, rest); if (substr(rest, 1, 1) != "\047") { put("", "", "list-page"); continue }
            m = word(substr(rest, 2)); n = word(substr(rest, length(m) + 3))
            if (match(rest, /\(name[ \t]+/)) n = word(substr(rest, RSTART + RLENGTH)); else n = n "_list_page"
            put(m, n, "list-page")
          } else if (k ~ /^\(copy-document!/) {
            rest = more(i, rest); src = ""; if (match(rest, /^\047[A-Za-z0-9_]+\.[A-Za-z0-9_]+/)) src = substr(rest, 2, RLENGTH - 1)
            rest = after(rest); m = container(rest); n = named(after(rest))
            if (m == "" || n == "") put(m, n, "copy-document!")
            else if (st[src] == "owe" || src ~ /_(Overview|NewEdit|New|Edit|View|Details?|List|Select|Home|Page)$/) put(m, n)
            else copy[m "." n] = 1
          } else if (k ~ /^\(create-document!/) {
            rest = more(i, rest); m = container(rest); rest = after(rest)
            if (rest !~ /^[\047\140]\(/) { put("", "", "create-document!"); continue }
            if (rest !~ /^[\047\140]\(Pages\$Page[ \t]/) continue
            n = ""; if (match(rest, /\(name[ \t]+"?/)) n = word(substr(rest, RSTART + RLENGTH))
            put(m, n, "create-document!")
          } else if (k ~ /^\(remove-element!/ || k ~ /^\(rename!/) {
            rest = more(i, rest); sub(/^\(ref[ \t]+/, "", rest)
            if (k ~ /remove/ && substr(rest, 1, 1) == "(") { m = picked(rest); rest = "" }
            else { if (substr(rest, 1, 1) != "\047") continue; m = word(substr(rest, 2)); rest = substr(rest, length(m) + 2) }
            if (m == "") continue
            if (k ~ /remove/ && rest !~ /^\./) { for (a in st) if (index(a, m ".") == 1) st[a] = "drop"; continue }
            n = word(substr(rest, 2)); if (!((m "." n) in st) || st[m "." n] != "owe") continue
            if (k ~ /remove/) { st[m "." n] = "drop"; continue }
            if (match(rest, /^[^"]*"[A-Za-z0-9_]+"/)) { a = substr(rest, 1, RLENGTH - 1); sub(/^[^"]*"/, "", a); st[m "." n] = "drop"; st[m "." a] = "owe" }
          } else if (k ~ /^\(define[ \t]/) {
            n = k; sub(/^\(define[ \t]+/, "", n); m = n; sub(/[ \t].*$/, "", n)
            if (k ~ /\(car$/) { m = picked("(car" more(i, rest)); if (m != "") V[n] = m; else delete V[n] }
            else { sub(/^.*\047/, "", m); V[n] = m }
          } else { n = k; sub(/[ \t].*$/, "", n); m = container(more(i, rest)); if (m != "") V[n] = m; else delete V[n] }
        }
      }
      nl = 0; str = 0; blk = 0; split("", RAW)
    }
    # may the line hold a statement? index(), because every regex pass costs seconds per 10 MB on macOS awk
    function any(l) { return index(l, "(create-") || index(l, "folder") || index(l, "(define") || index(l, "copy-document!") || index(l, "remove-element!") || index(l, "(rename!") }
    # the line as code: comments out, strings kept without parens and quotes
    function code(l,   o, c, x) {
      o = ""
      while (l != "") {
        if (blk) { if (!match(l, /\|#|#\|/)) return o; if (substr(l, RSTART, 1) == "|") blk--; else blk++; l = substr(l, RSTART + 2); continue }
        if (str) { if (match(l, /^([^"\\]|\\.)*"/)) { x = substr(l, 1, RLENGTH); l = substr(l, RLENGTH + 1); str = 0 } else { x = l; l = "" }
          gsub(/[()\047\140]/, " ", x); o = o x; continue }
        if (!match(l, /[";]|#\||#\\/)) return o l
        c = substr(l, RSTART, 1); o = o substr(l, 1, RSTART - 1)
        if (c == ";") return o
        if (c == "\"") { o = o "\""; str = 1; l = substr(l, RSTART + 1); continue }
        if (substr(l, RSTART + 1, 1) == "|") blk = 1; else { l = substr(l, RSTART + 3); continue }
        l = substr(l, RSTART + 2)
      }
      return o
    }
    BEGIN { KW = "[^ \t()]+[ \t]+\\((create-folder!|folder)[ \t]|\\(define[ \t]+[^ \t()]+[ \t]+(\047[A-Za-z0-9_]+|\\(car)|\\((create-page!|create-list-page!|copy-document!|create-document!|remove-element!|rename!)([ \t]|$)" }
    FNR == 1 { flush(); file = FILENAME }
    { l = $0; nl++; RAW[nl] = 0; if (substr(l, length(l)) == "\r") l = substr(l, 1, length(l) - 1)
      # a line that names no statement and leaves no string or comment open is only cleaned when a statement above reads on into it
      if (str || blk || any(l) || index(l, ";") || index(l, "\\") || index(l, "#|")) l = code(l)
      else if (index(l, "\"")) { if (split(l, Q, "\"") % 2) RAW[nl] = 1; else l = code(l) }
      T[nl] = l
      if (index(l, "\047")) R[++nr] = l }
    END { flush()
      for (n in unres) left += (n !~ /:/)
      for (n in copy) left++
      # a computed container still says its module where a script names Module.Page; a copy its type where one uses it as a page
      if (left) for (i = 1; i <= nr; i++) { s = R[i]
        while (match(s, /[^ \t(]*[ \t]*\047[A-Za-z0-9_]+\.[A-Za-z0-9_]+/)) { a = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
          k = a; sub(/[ \t]*\047.*$/, "", k); sub(/^[^\047]*\047/, "", a); n = a; sub(/^[^.]*\./, "", n)
          if (n in unres) { st[a] = "owe"; gone[n] = 1 }
          if ((a in copy) && k ~ /^(allow-page!|show-page-action|set-home-page!)$/) { st[a] = "owe"; delete copy[a] } } }
      for (n in unres) if (!(n in gone)) print "?\t" n
      for (n in copy) print "?\t" n "(copy)"
      for (a in st) if (st[a] == "owe") print a }' "${files[@]}" 2>/dev/null | LC_ALL=C sort -u)"
  _OB_SCM_PAGES="$(printf '%s\n' "$out" | grep -v '^?' | sed '/^$/d')"
  _OB_SCM_UNRES="$(printf '%s\n' "$out" | sed -n 's/^?[[:space:]]*//p' | tr '\n' ' ' | sed 's/ $//')"
  return 0
}

_OB_BUILT_PAGES=""; _OB_BUILT_SRC=""; _OB_BUILT_MPR=0; _OB_BUILT_DONE=""; _OB_BUILT_SCRIPTS=0; _OB_BUILT_ROOTS=""
_ob_built_pages() {
  local root="$1" mode="${2:-}" t f roots
  [ "$_OB_BUILT_DONE" = "$root|$mode" ] && return 0
  _OB_BUILT_DONE="$root|$mode"; _OB_BUILT_PAGES=""; _OB_BUILT_SRC=""; _OB_BUILT_MPR=0; _OB_BUILT_SCRIPTS=0
  roots="$root"$'\n'"$root/app"
  for t in "$root"/apps/*/; do [ -d "$t" ] && roots="$roots"$'\n'"${t%/}"; done
  _OB_BUILT_ROOTS="$roots"

  # 1. look ledger
  local IFS=$'\n'
  for t in $roots; do
    f="$t/.claude/loop/look/owed.tsv"
    [ -s "$f" ] && _OB_BUILT_PAGES="$_OB_BUILT_PAGES$(awk -F'\t' '$3 ~ /^[A-Za-z0-9_]+\.[A-Za-z0-9_]+$/ {print $3}' "$f" 2>/dev/null)"$'\n'
  done
  _OB_BUILT_PAGES="$(printf '%s' "$_OB_BUILT_PAGES" | sed '/^$/d' | LC_ALL=C sort -u)"
  if [ -n "$_OB_BUILT_PAGES" ]; then _OB_BUILT_SRC=".claude/loop/look/owed.tsv"; return 0; fi

  # HAM KIT (#40): the pages the row scripts create
  _ob_scm_pages "$root"
  if [ -n "$_OB_SCM_PAGES" ]; then _OB_BUILT_PAGES="$_OB_SCM_PAGES"; _OB_BUILT_SRC="create-page! in scripts/*.scm"; return 0; fi

  # 2. page statements in *.mdl scripts. Pruned: VCS, dependencies, Mendix build output and the
  # toolkit's own loop state — none of them is a build script, and deployment/ can be huge.
  local scripts
  scripts="$(find -H "$root" -maxdepth 7 \( -name .git -o -name node_modules -o -name deployment \
      -o -name .claude -o -name javasource -o -name vendorlib -o -name widgets -o -name themesource \
      -o -name theme -o -name resources \) -prune -o -type f -name '*.mdl' ! -name '*.test.mdl' -print 2>/dev/null \
      | LC_ALL=C sort)"
  [ -n "$scripts" ] && _OB_BUILT_SCRIPTS="$(printf '%s\n' "$scripts" | wc -l | tr -d ' ')"
  if [ -n "$scripts" ]; then
    # Same statement shapes and comment rules as look_pages_in() (project-bin/look-ledger.sh);
    # the last statement on a page across the scripts, in path order, decides (DROP removes).
    _OB_BUILT_PAGES="$(printf '%s\n' "$scripts" | tr '\n' '\0' | xargs -0 awk '
      FNR == 1 { inc = 0 }
      /^[[:space:]]*\/\*/ { inc=1 }
      inc { if ($0 ~ /\*\//) inc=0; next }
      /^[[:space:]]*--/ { next }
      { l=toupper($0); act="" }
      l ~ /^[[:space:]]*(CREATE([[:space:]]+OR[[:space:]]+(REPLACE|MODIFY))?|ALTER)[[:space:]]+PAGE[[:space:]]/ { act="owe" }
      l ~ /^[[:space:]]*DROP[[:space:]]+PAGE[[:space:]]/ { act="drop" }
      act != "" {
        s=$0; sub(/^[[:space:]]*/, "", s)
        n=split(s, w, /[[:space:]]+/); j=0
        for (i=1; i<=n; i++) if (toupper(w[i])=="PAGE") { j=i+1; break }
        if (act=="drop" && toupper(w[j])=="IF" && toupper(w[j+1])=="EXISTS") j+=2
        name=w[j]; sub(/[(;{].*$/, "", name); gsub(/"/, "", name)
        if (name ~ /^[A-Za-z0-9_]+\.[A-Za-z0-9_]+$/) last[name]=act
      }
      END { for (p in last) if (last[p]=="owe") print p }' 2>/dev/null | LC_ALL=C sort -u)"
    if [ -n "$_OB_BUILT_PAGES" ]; then _OB_BUILT_SRC="page statements in *.mdl scripts"; return 0; fi
  fi

  # 3. the model, as page-scope.sh recorded it — never for existing-app-change (header above)
  [ "$mode" = "existing-app-change" ] && roots=""
  for t in $roots; do
    f="$t/.claude/loop/page-scope.json"
    [ -s "$f" ] || continue
    _OB_BUILT_PAGES="$_OB_BUILT_PAGES$(tr -d '\r' < "$f" | awk '
      /"inScope"[[:space:]]*:/ { on=1 }
      on { s=$0; while (match(s, /"[A-Za-z0-9_]+\.[A-Za-z0-9_]+"/)) { print substr(s, RSTART+1, RLENGTH-2); s=substr(s, RSTART+RLENGTH) }
           if ($0 ~ /\]/) exit }')"$'\n'
  done
  _OB_BUILT_PAGES="$(printf '%s' "$_OB_BUILT_PAGES" | sed '/^$/d' | LC_ALL=C sort -u)"
  if [ -n "$_OB_BUILT_PAGES" ]; then _OB_BUILT_SRC=".claude/loop/page-scope.json (the model)"; return 0; fi

  # Nothing readable. A model on disk means pages may exist uncounted: say so, never "0 pages".
  for t in $_OB_BUILT_ROOTS; do
    for f in "$t"/*.mpr; do [ -f "$f" ] && { _OB_BUILT_MPR=1; break 2; }; done
  done
  return 0
}

# "<n> pages in <m> modules (A 30, B 12, ...)" for the built scope; modules on stdout via _OB_BUILT_MODS.
_OB_BUILT_MODS=""; _OB_BUILT_SUMMARY=""
_ob_built_scope() {
  _ob_built_pages "$1" "${2:-}"
  _OB_BUILT_MODS=""; _OB_BUILT_SUMMARY=""
  [ -n "$_OB_BUILT_PAGES" ] || return 0
  _OB_BUILT_MODS="$(printf '%s\n' "$_OB_BUILT_PAGES" | awk -F. '{print $1}' | LC_ALL=C sort -u)"
  # Sorted by module name before the count, so the line is the same on every run and platform.
  _OB_BUILT_SUMMARY="$(printf '%s\n' "$_OB_BUILT_PAGES" | awk -F. '{print $1}' | LC_ALL=C sort | uniq -c | awk '
    { t += $1; m++; o = o (m > 1 ? ", " : "") $2 " " $1 }
    END { printf "%d page(s) built in %d module(s) (%s)", t, m, o }')"
}

# _ob_first <n> — stdin lines as "a, b, c", at most n of them, then "+k more".
_ob_first() { awk -v n="$1" 'NR <= n { o = o (NR > 1 ? ", " : "") $0 } END { if (NR > n) o = o ", +" (NR - n) " more"; print o }'; }
# _ob_pages_in <pages> <modules> → the Module.Page lines whose module is in the list.
_ob_pages_in() { printf '%s\n' "$1" | awk -F. -v u="$(printf '%s' "$2" | tr '\n' ' ')" 'BEGIN { n = split(u, a, " "); for (i = 1; i <= n; i++) M[a[i]] = 1 } $1 in M'; }

# _ob_get <table> <key> → 0 and _OB_V, the rest of the line "<key><TAB>..." of a table that starts and ends with a newline.
# %% and an offset, not ${1#*key}: bash tries that one on every prefix, seconds on a table of a few kB.
_OB_V=""
_ob_get() {
  local p=${1%%$'\n'"$2"$'\t'*}
  [ "${#p}" -lt "${#1}" ] || return 1
  p=${1:$((${#p} + ${#2} + 2))}; _OB_V=${p%%$'\n'*}
}
# _ob_memo <function> <file> [arg] → its output in _OB_V and its return code; each one runs once per gate run.
# Never call it in $( ): the answer would be lost with that shell.
_OB_MEMO=$'\n'
_ob_memo() {
  local o r k="$*"
  if _ob_get "$_OB_MEMO" "$k"; then r=${_OB_V%% *}; _OB_V=${_OB_V#* }; return "$r"; fi
  o="$("$@")"; r=$?; _OB_MEMO="$_OB_MEMO$k"$'\t'"$r $o"$'\n'; _OB_V="$o"; return "$r"
}
# _ob_sorted <root> <glob> → _OB_LIST, the non-empty files, newest first (why: _ob_find). The last glob is kept, so that a row
# with twelve modules sorts its reports once.
_OB_LIST=""; _OB_LIST_K=""
_ob_sorted() {
  local f files=() mt
  [ "$_OB_LIST_K" != "$1|$2" ] || return 0
  _OB_LIST_K="$1|$2"; _OB_LIST=""
  # "$1" quoted, $2 left bare so it still globs: a root holding a space ("My Project")
  # split into two words that are not files, and every report read as missing (#919).
  for f in "$1"/$2; do [ -s "$f" ] && files+=("$f"); done
  [ "${#files[@]}" -gt 0 ] || return 0
  # SUB-SECOND mtime, GNU first then BSD — on GNU `stat -f` succeeds with the wrong
  # meaning, so GNU-first is mandatory here (bin/check-portability.sh enforces it).
  # Whole seconds are not enough: two reports written by the same session land in
  # the same second, tie, and fall through to the alphabetical last resort — which
  # is how a same-date pair was decided by a hyphen in the 2026-09-01 field case.
  mt="$(stat -c $'%.9Y\t%n' "${files[@]}" 2>/dev/null || stat -f $'%Fm\t%N' "${files[@]}" 2>/dev/null \
        || stat -c $'%Y\t%n' "${files[@]}" 2>/dev/null || stat -f $'%m\t%N' "${files[@]}" 2>/dev/null || printf '0\t%s\n' "${files[@]}")"
  _OB_LIST="$(printf '%s\n' "$mt" | awk '{ f = $0; sub(/^[^\t]*\t/, "", f); b = f; sub(/.*\//, "", b)
      print (match(b, /[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/) ? substr(b, RSTART, 10) : "0000-00-00") "\t" $0 }' \
    | LC_ALL=C sort -t "$(printf '\t')" -k1,1r -k2,2nr -k3,3r | cut -f3-)"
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
  # Reports of the same day: _ob_order puts the ones that count for a unit in their order.
  local files=()
  _ob_sorted "$root" "$pattern"
  [ -n "$_OB_LIST" ] || return 0
  if [ "$unit" = "-" ]; then printf '%s\n' "$_OB_LIST"; return 0; fi
  while IFS= read -r f; do files+=("$f"); done <<< "$_OB_LIST"
  grep -lF -- "$unit" "${files[@]}" 2>/dev/null
  return 0
}

# _ob_journeys_ran <summary.tsv> → 0 if verify-module.sh recorded that the journeys actually ran.
#
# The journeys obligation's artifact is .claude/loop/verify/<Module>/summary.tsv, and
# verify-module.sh writes that file's header on EVERY run — runtime down, journeys skipped by
# flag, runner faulted. So "the file exists" proved only that verify-module.sh was started, and a
# module whose journeys never ran read as discharged (#709). Evidence is the journeys row itself:
#   PASS / FINDING            the runner ran (whether it went green is the gate's question, not this one)
#   SKIPPED "(N/A: …"         the module has 0 pages in the page scope — nothing to journey
# Anything else — no journeys row, FAULT, SKIPPED by flag / dependency — is no run. The positive
# control row ("journeys (positive control …)") proves the runner can fail, not that the module's
# journeys passed, so it never counts.
_ob_journeys_ran() {
  awk -F'\t' '
    $1 ~ /^journeys( |$)/ && $1 !~ /positive control/ {
      if ($2 == "PASS" || $2 == "FINDING") { ok = 1 }
      else if ($2 == "SKIPPED" && $5 ~ /^\(N\/A/) { ok = 1 }
    }
    END { exit ok ? 0 : 1 }' "$1" 2>/dev/null
}

# _ob_journeys_results_ran <project-root> <Module> → 0 if tests/results.jsonl holds a run of a test that
# belongs to <Module>; otherwise 1, with the reason printed (one phrase, for the MODULE NOT RUN line).
#
# HAM KIT (Mendix CLI route): there is no verify-module.sh and no summary.tsv. journeys-lib.js record() appends
# one line per STEP to tests/results.jsonl: {t, run, id, status, scenario, step}. Same #709 rule as above: a file
# that only proves the runner started does not count, and note-only lines (no id, no status) are nothing.
# The module map is the plan's own: the table in docs/progress/TEST-PLAN.md (an old path: test-plan.sh) whose header has a `Module` column
# (cell may list several: `Packing, Approval`); the test id is the `Id` column, else the first. A module is
# discharged when at least one of ITS test ids has a step line with status PASS or FAIL. Whether it went green
# is Stage 6's question (stage6_proof_check), not this one.
# Why per module (field round 2, 3 builds): the old reading took ANY step line as a run of EVERY module, so
#   `Obligation journeys PASS — 6 of 6 discharged` printed while two modules had no journey of their own yet.
# A plan table with a `Kind` column (journey, testflow, restart, lock, health, ...) is held to its own denominator:
# every id it gives the module has run, and a module-close run (`node bin/journeys-run.js --module <M>`, or `all`; it
# writes the {module_run} line) exists. Else the reason starts "short:" and names what did not run. Field: a "full"
# run left out the restart, row-lock and health proofs, and nothing said so. A table without Kind reads as before.
# A line {scenario "harness", step "crash"} is journeys-run.js saying the journey threw, not a step of the app: it is no run.
# An older runner counted it as one and wrote "ran":19,"not_run":[] over 19 crashes (SafePlate re-trial, 2026-12-26: no seed
# snapshot). So a {module_run} line is read with the crash lines of its own `run`: an id that only crashed there is owed again,
# also when an EARLIER run was good, exactly as if the line named it in not_run; a later PASS or FAIL step pays it. A crash
# behind a PASS or FAIL step of the same run is an ordinary red (ran), and a crash outside a module close takes nothing back.
_ob_journeys_results_ran() {
  local f="$1/tests/results.jsonl" plan
  [ -s "$f" ] || { printf 'no step in tests/results.jsonl'; return 1; }
  plan="$(mxtk_test_plan_file "$1")" || { printf 'no docs/progress/TEST-PLAN.md to map tests to modules'; return 1; }
  plan="$1/$plan"
  awk -v mod="$2" '
    function trim(s) { gsub(/^[[:space:]`*]+|[[:space:]`*]+$/, "", s); return s }
    FNR == NR {
      rk = ""; if (match($0, /"run" *: *"[^"]*"/)) rk = substr($0, RSTART, RLENGTH)
      if (match($0, /"id" *: *"[^"]+"/)) {
        id = substr($0, RSTART, RLENGTH); sub(/^"id" *: *"/, "", id); sub(/"$/, "", id)
        if ($0 ~ /"scenario" *: *"harness"/ && $0 ~ /"step" *: *"crash"/) { crash[id] = 1; q = ++nc[rk]; cid[rk, q] = id }
        else if ($0 ~ /"status" *: *"(PASS|FAIL)"/) { ran[id] = 1; app[rk, id] = 1 }
      }
      if (match($0, /"module_run" *: *"[^"]+"/)) {
        id = substr($0, RSTART, RLENGTH); sub(/^"module_run" *: *"/, "", id); sub(/"$/, "", id); closed[tolower(id)] = 1
        q = nc[rk] + 0; for (i = 1; i <= q; i++) { id = cid[rk, i]; if (!((rk, id) in app)) delete ran[id] }
        # The newest close counts: what it could not run is owed again, whatever an older run did; a later re-run pays it.
        if (match($0, /"not_run" *: *\[[^]]*\]/)) {
          s = substr($0, RSTART, RLENGTH); sub(/^[^[]*\[/, "", s); gsub(/[]" ]/, "", s)
          q = split(s, nrun, ","); for (i = 1; i <= q; i++) delete ran[nrun[i]]
        }
      }
      next
    }
    !/^[[:space:]]*\|/ { mc = 0; ic = 0; kc = 0; next }
    {
      gsub(/\\\|/, "/")   # an escaped pipe inside a cell (a Run command) is not a column
      n = split($0, c, "|")
      if (!mc) {
        for (i = 2; i < n; i++) {
          h = tolower(trim(c[i]))
          if (h == "module" || h == "modules") mc = i
          if (h == "id") ic = i
          if (h == "kind") kc = i
        }
        if (!mc) kc = 0
        if (mc) { seen = 1; if (!ic) ic = 2 }
        next
      }
      if (trim(c[mc]) ~ /^:?-+:?$/) next
      tid = trim(c[ic]); m = c[mc]; gsub(/[,;\/]/, " ", m)
      k = split(m, ms, /[[:space:]]+/)
      # Tokens compared without markdown (`Packing`, **Packing**) and case-insensitively.
      for (j = 1; j <= k; j++) {
        t = ms[j]; gsub(/[`*]/, "", t)
        if (t != "" && tolower(t) == tolower(mod)) {
          planned = planned " " tid; if (tid in ran) ok = 1; else if (tid in crash) ncr++
          if (kc && !((tid, "k") in cnt)) {
            cnt[tid, "k"] = 1; np++; kind = tolower(trim(c[kc]))
            if (tid in ran) nr++; else miss = miss " " tid (kind == "" ? "" : "/" kind) (tid in crash ? "(crashed before its first step)" : "")
          }
        }
      }
    }
    END {
      if (np && ok) {
        if (nr < np) printf "short: %d of %d planned proofs ran; NOT RUN:%s", nr, np, miss
        else if (!(tolower(mod) in closed) && !("all" in closed)) printf "short: %d of %d planned proofs ran, but one by one: no module-close run", nr, np
        else exit 0
        exit 1
      }
      if (ok) exit 0
      if (!seen) printf "TEST-PLAN.md has no table with a Module column: add a `Module` column to the journeys table (`| Id | Module | ... |`)"
      else if (planned == "") printf "no TEST-PLAN row names this module"
      else if (ncr) printf "planned%s, none ran: %d crashed in the harness before the first step", planned, ncr
      else printf "planned%s, none in tests/results.jsonl", planned
      exit 1
    }' "$f" "$plan" 2>/dev/null
}

# _ob_integrity_note <report> → what a passing integrity report still leaves out: pages exempted by name, and the weaker
# measurement chosen with INTEGRITY_DB=off. Empty when there is nothing to say.
_ob_integrity_note() {
  local x
  x="$(grep -c '^not opened: ' "$1" 2>/dev/null)"
  [ "${x:-0}" -gt 0 ] && printf '; %s page(s) not opened, exempted by name, first: %s' "$x" "$(grep -m1 '^not opened: ' "$1" | tr -d '\r' | cut -c13-110)"
  grep -q '^pages: .*commits and lists only (INTEGRITY_DB=off)' "$1" 2>/dev/null \
    && printf '; pages measured by commits and lists only, not by database rows (INTEGRITY_DB=off was chosen)'
  return 0
}

# _ob_negative_verdict <obligation> <mark> → prints "FAIL:<why>" or "INCOMPLETE:<why>" and returns 0
# when the mark discharges the row by presence but states a negative verdict itself; returns 1
# otherwise. Field regression run, 2026-11-17: `skeleton` read "PASS — 1 of 1 discharged" over a
# docs/skeleton-proof.md that said "3 of 6 rows - row 2 NOT MET ... Skeleton NOT proven", and
# `journeys` read PASS over a summary.tsv whose positive-control row was FINDING.
#   skeleton  the line that states the denominator (walking-skeleton.md completion 6): an explicit
#             NOT MET / NOT proven / unproven is FAIL; a plain "N of M" with N<M is INCOMPLETE (the
#             skill's own `4 of 5 — <row> NOT RUN`: honest, but the skeleton is not proven).
#             Deliberately NOT keyed on the word "fail": the prescribed line contains "fail-control".
#   journeys  the positive-control row of summary.tsv: FINDING is FAIL. PASS passes. No row (--quick,
#             a summary from before the row existed) or a FAULT/SKIPPED row is no verdict: NOT
#             negative; _ob_control_unrecorded says so out loud instead.
_ob_negative_verdict() {
  case "$1" in
    skeleton)
      local line frag n m
      # The verdict line is the one walking-skeleton.md prescribes ("Skeleton proven …" / "Skeleton
      # NOT proven …"); only without one, the first line that states a denominator.
      # LC_ALL=C: the 4 KB cut can split a multibyte character; a UTF-8 grep/sed then drops the line.
      local txt; txt="$(LC_ALL=C head -c 4000 "$2" 2>/dev/null | LC_ALL=C tr -d '\r\0')"
      line="$(printf '%s\n' "$txt" | LC_ALL=C grep -iE -m1 -- 'skeleton[[:space:]]+(not[[:space:]]+)?proven')"
      [ -n "$line" ] || line="$(printf '%s\n' "$txt" \
        | LC_ALL=C grep -iE -m1 -- '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+|[0-9]+[[:space:]]*/[[:space:]]*[0-9]+')" || return 1
      if grep -qiE -- 'not[[:space:]]+met|not[[:space:]]+proven|unproven' <<<"$line"; then
        printf 'FAIL:%s' "$(printf '%s' "$line" | cut -c1-120)"; return 0
      fi
      # "N of M" first: a slash form can be a date (2026/11/17).
      frag="$(printf '%s' "$line" | grep -oiE -m1 '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+' | head -1)"
      [ -n "$frag" ] || frag="$(printf '%s' "$line" | grep -oE -m1 '[0-9]+[[:space:]]*/[[:space:]]*[0-9]+' | head -1)"
      n="${frag%%[!0-9]*}"; m="${frag##*[!0-9]}"
      # "0 of 0" proves nothing: it passed as N = M (field run build4 on 11.16.1, 2026-11-28, re-checked here).
      if [ -n "$m" ] && [ "$m" -lt 1 ] 2>/dev/null; then
        printf 'FAIL:"%s" counts 0 skeleton steps' "$frag"; return 0
      fi
      if [ -n "$n" ] && [ -n "$m" ] && [ "$n" -lt "$m" ]; then
        printf 'INCOMPLETE:%s of %s rows' "$n" "$m"; return 0
      fi
      return 1 ;;
    demo-coverage)  # project-bin/demo-coverage.js: `empty: <role> <page> (<lists>)` per empty list; its own verdict line
      local e; e="$(grep -c '^empty: ' "$2" 2>/dev/null)"
      if [ "${e:-0}" -gt 0 ]; then
        printf 'FAIL:%s empty list line(s), first: %s' "$e" "$(grep -m1 '^empty: ' "$2" | cut -c8-100)"; return 0
      fi
      # No empty list, but the report itself says FAIL (a page or role NOT DONE, a start not proven fresh): the mark says no.
      grep -q '^RESULT: FAIL' "$2" 2>/dev/null || return 1
      printf 'FAIL:RESULT: FAIL with no empty list, first: %s' "$(grep -m1 -E '^(NOT DONE: |fresh start: NOT PROVEN)' "$2" | sed 's/^NOT DONE: //' | cut -c1-100)"
      return 0 ;;
    integrity)  # project-bin/integrity-lib.js: `fail: <action> <case> — <why>` per failed case; line 1 also counts invariants
      local f k n
      f="$(grep -c '^fail: ' "$2" 2>/dev/null)"
      if [ "${f:-0}" -gt 0 ]; then
        printf 'FAIL:%s failed case(s), first: %s' "$f" "$(grep -m1 '^fail: ' "$2" | cut -c7-110)"; return 0
      fi
      if grep -q '^stopped: ' "$2" 2>/dev/null; then   # the run broke off: no later line speaks for all of it
        printf 'INCOMPLETE:the run stopped before its end: %s' "$(grep -m1 '^stopped: ' "$2" | tr -d '\r' | cut -c10-250)"; return 0
      fi
      # A page the pack planned and could not open or measure is no pass (`owed page:`; a plan without pages writes none).
      f="$(grep -c '^owed page: ' "$2" 2>/dev/null)"
      if [ "${f:-0}" -gt 0 ]; then
        printf 'INCOMPLETE:%s page(s) not opened or not measured, first: %s' "$f" "$(grep -m1 '^owed page: ' "$2" | cut -c12-120)"; return 0
      fi
      # Exempting a page by name is not a way round the page case: every planned page is opened or exempted, and at least one opened.
      local x po pn
      x="$(grep -c '^not opened: ' "$2" 2>/dev/null)"
      po="$(grep -oE -m1 '^pages: [0-9]+ of [0-9]+ opened' "$2" | grep -oE '[0-9]+ of [0-9]+')"; pn="${po#* of }"; po="${po%% *}"
      if [ "${pn:-0}" -gt 0 ] && { [ "$po" -eq 0 ] || [ $((po + x)) -lt "$pn" ]; }; then
        printf 'INCOMPLETE:%s of %s pages opened, %s not opened by exemption' "$po" "$pn" "$x"; return 0
      fi
      # The first read of the database rows failed and nobody chose to go without them.
      if grep -q '^owed measurement: ' "$2" 2>/dev/null; then
        printf 'INCOMPLETE:%s' "$(grep -m1 '^owed measurement: ' "$2" | tr -d '\r' | cut -c19-420)"; return 0
      fi
      # The write-action denominator is the obligation's; the invariant one is read here: K of L with K < L, or 0 of 0
      # (a BRD with no invariants), is not a pass.
      k="$(head -1 "$2" | grep -oE '[0-9]+ of [0-9]+ invariants' | head -1)"
      n="${k%% *}"; k="${k#* of }"; k="${k%% *}"
      # One invariant exempted by name: `Waived obligation integrity/INV-5: <reason>` (exact key, as look/<Module.Page>),
      # counted only for an invariant the report itself lists as owed. ${reg} is the caller's register (dynamic scope).
      local w=0 id
      for id in $(grep -oE '^owed: invariant [^ ]+' "$2" | awk '{print $3}'); do
        [ -n "$(_ob_waiver "${reg:-}" integrity "$id" 2>/dev/null)" ] && w=$((w+1))
      done
      [ -n "$n" ] && n=$((n + w))
      if [ -z "$n" ] || [ "${k:-0}" -lt 1 ] || [ "$n" -lt "$k" ]; then
        printf 'INCOMPLETE:%s invariants asserted or waived by name (businessInvariants in the BRDs, skills/data-integrity-pack.md)' "${n:-?} of ${k:-?}"; return 0
      fi
      return 1 ;;
    journeys)
      [ "$(_ob_control_row "$2")" = FINDING ] || return 1
      printf 'FAIL:positive control FINDING — the runner could not prove every rung able to go red (21-journeys-control.log)'
      return 0 ;;
  esac
  return 1
}

# _ob_control_row <summary.tsv> → the verdict cell of the journeys positive-control row, or empty.
_ob_control_row() {
  awk -F'\t' '$1 ~ /^journeys/ && $1 ~ /positive control/ { v = $2 } END { print v }' "$1" 2>/dev/null
}

# _ob_control_unrecorded <summary.tsv> → 0 when no control verdict was recorded (PASS/FINDING absent).
_ob_control_unrecorded() {
  case "$(_ob_control_row "$1")" in PASS|FINDING) return 1 ;; *) return 0 ;; esac
}

# A denominator is a first line that counts something out of something: "12 of 12 pages reviewed".
# Deliberately loose — the wording belongs to the skill, only the shape is mechanical.
# _ob_norubric (filter): drops the UX rubric counts (design-artifacts.md Step 3d item 5): "RUBRIC: 1 of 2 screens
# pass" counts screens that passed, never what the pass covered. Text is dropped, not the line, so a one-line report
# keeps its headline. LC_ALL=C: a split or non-UTF-8 byte must neither stop `[^<]*` nor abort BSD sed.
_OB_RUBRIC_MK='(</?[A-Za-z][^>]*>|[*_`[:space:]])*'   # markup allowed before the colon: **RUBRIC**: , <b>RUBRIC</b>:
_ob_norubric() {
  LC_ALL=C sed -E "s#RUBRIC-FAIL$_OB_RUBRIC_MK:[^<]*##g; s#RUBRIC$_OB_RUBRIC_MK:[^0-9]{0,40}[0-9]+[[:space:]]*([Oo][Ff]|/)[[:space:]]*[0-9]+##g"
}
_ob_has_denominator() {
  case "$1" in */docs/progress/independent-check.md) _ob_moments "$1" >/dev/null; return ;; esac
  grep -qiE -- '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+|[0-9]+[[:space:]]*/[[:space:]]*[0-9]+' \
    <<<"$(LC_ALL=C head -c 4000 "$1" 2>/dev/null | LC_ALL=C tr -d '\r\0' | _ob_norubric)"
}

# _ob_moments <mark> → "N of M" from the mark's own count line, `independent-check: N of M moments` (N/M too), M at least 1.
# Only that line counts: a moment line holds counts of its own ("controls 46 of 46"), which read as a finished mark.
_ob_moments() {
  local l
  l="$(LC_ALL=C tr -d '\r\0*\140' < "$1" 2>/dev/null \
    | LC_ALL=C sed -nE 's,^[[:space:]>#-]*[Ii]ndependent-check:[[:space:]]*([0-9]+)[[:space:]]*(of|/)[[:space:]]*([1-9][0-9]*)[[:space:]]+moments?.*,\1 of \3,p' | sed -n 1p)"
  [ -n "$l" ] && printf '%s\n' "$l"
}

# _ob_denom_shortfall <artifact> → prints "N of M — K short" and returns 0 when the FIRST denominator the
# artifact states counts fewer than it owes and the shortfall is not accounted for; returns 1 when N = M,
# when no denominator can be read (that is _ob_has_denominator's NO DENOMINATOR, not this), or when the
# artifact lists exactly M − N `NOT DONE: <reason>` (or `NOT DONE — <reason>`, must-haves.md's form) lines.
#
# WHY (upstream #898, round 4 field run 2026-12). _ob_has_denominator only asks that SOME "N of M" is
# there, so "3 of 8 pages" discharged look and "5 of 40" discharged sweep. SampleAppB's sweeps
# read "10 of 30 interactive elements swept" (20 NOT SWEPT) and its final LOOK "20 of 24 pages", and
# every one discharged. A denominator is a promise about coverage; a shortfall nobody named is a pass
# not performed on the rest.
# The first denominator is read from the text with <style>/<script> blocks and tags removed, and only
# in the "N of M" form: a slash is too often not a count ("Widths 390/1280", "Reviewed on 10/12",
# "Row 3/41" all read as shortfalls in the review of 9d456c04). _ob_has_denominator still accepts
# "N/M" as a stated denominator; it just never counts as a shortfall here.
#
# Merged with upstream #898 (catch-up 2026-12-15), one implementation: also a shortfall when N > M (a
# count that cannot be read is not a covered one); must-haves is N = M only (its N already counts the
# `NOT DONE` rows, skills/must-haves.md), so NOT DONE lines never excuse a gap there; for
# design-reaches-app an "N of M framework knobs" figure is a measurement (check-design-reaches-app.sh
# pass 1; upstream's capture "31 of 46 framework knobs bound") and is skipped, so its token or class
# count is the denominator ("7 of 14 brand tokens" stays short). Kept from HAM against upstream: the
# "N/M" form is never a shortfall, and a shortfall is FAULT here, not PENDING (round 4 field run).
_ob_denom_shortfall() {
  local f="$1" ob="${2:-}" line frag n m k
  line="$(LC_ALL=C tr -d '\r\0' < "$f" 2>/dev/null | _ob_norubric | awk '
      { l = $0 }
      skip { if (l ~ /<\/(style|script)>/) { sub(/.*<\/(style|script)>/, "", l); skip = 0 } else next }
      { while (match(l, /<(style|script)[^>]*>/)) {
          pre = substr(l, 1, RSTART - 1); rest = substr(l, RSTART + RLENGTH)
          if (match(rest, /<\/(style|script)>/)) l = pre " " substr(rest, RSTART + RLENGTH)
          else { l = pre; skip = 1; break } }
        gsub(/<[^>]*>/, " ", l); print l }' \
    | { if [ "$ob" = design-reaches-app ]; then sed -E 's/[0-9]+[[:space:]]+of[[:space:]]+[0-9]+[[:space:]]+(framework[[:space:]]+)?knobs//g'; else cat; fi; } \
    | grep -iE -m1 -- '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+')"
  # Not `|| return 1` on the assignment: grep -m1 closes the pipe early, awk takes SIGPIPE, and under
  # pipefail a long report would read "no denominator" (found on SampleAppB's Committee review).
  [ "$ob" = independent-check ] && line="$(_ob_moments "$f")"
  [ -n "$line" ] || return 1
  frag="$(printf '%s' "$line" | grep -oiE -m1 '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+' | head -1)"
  n="${frag%%[!0-9]*}"; m="${frag##*[!0-9]}"
  [ -n "$n" ] && [ -n "$m" ] || return 1
  n=$((10#$n)); m=$((10#$m))
  [ "$n" -eq "$m" ] && return 1
  if [ "$n" -gt "$m" ]; then printf '%s of %s — the count exceeds its total' "$n" "$m"; return 0; fi
  if [ "$ob" != must-haves ]; then
    k="$(tr -d '\r' < "$f" | sed 's/<[^>]*>/ /g' | grep -oE 'NOT DONE[[:space:]]*(:|—|–|-)[[:space:]]*[^[:space:]]' | wc -l | tr -d ' ')"
    [ "$k" -eq $((m - n)) ] && return 1
  fi
  printf '%s of %s — %s short' "$n" "$m" "$((m - n))"
  return 0
}

# _ob_stale <project-root> <artifact>  → prints "<hash>+<n>+<newest sha>" and returns 0 if the mark has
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
#
# A STAMP, NOT A MENTION (L19). Reports also talk about stamps: "<h2>Resolved since VALID AT 1a2b3c4</h2>",
# "Replaces the round-2 report (VALID AT 1a2b3c4)", "was valid at 1a2b3c4". Every one was read as a stamp and
# the newest hash won, so an old review quoting a newer commit read as current. A stamp (forms measured over the
# field builds' reports) is one of:
#   VALID AT: <hash>   with the colon, at the start of a line, after a tag, or after a separator (· . , | *)
#   VALID AT <hash>    without it, in the same places, and nothing after the hash on that line or in that tag
#                      (what integrity-lib.js and demo-coverage.js write)
# In a report that holds a stamp, _ob_stamped prints the mentions as "VALID-AT", which no reader below matches.
# A report with only mentions is left as it is: unread, it would never go stale, which is quieter, not stricter.
# final-look, which must be stamped, asks _ob_has_stamp.
_ob_mark_stamps() {
  tr -d '\r' < "$1" 2>/dev/null | LC_ALL=C sed -E \
    -e 's/(^|[^[:alnum:][:space:](`"'"'"'])([[:space:]]*)VALID[[:space:]]+AT:[[:space:]]*([0-9a-fA-F]{7,40})([^[:alnum:]]|$)/\1\2@@STAMP@@\3\4/g' \
    -e 's/(^|>)([[:space:]]*)[Vv][Aa][Ll][Ii][Dd][[:space:]]+[Aa][Tt]:[[:space:]]*([0-9a-fA-F]{7,40})([^[:alnum:]]|$)/\1\2@@STAMP@@\3\4/g' \
    -e 's/(^|[^[:alnum:][:space:](`"'"'"'])([[:space:]]*)VALID[[:space:]]+AT[[:space:]]+([0-9a-fA-F]{7,40})([[:space:]]*(<|$))/\1\2@@STAMP@@\3\4/g'
}
_ob_has_stamp() { [ "$(_ob_mark_stamps "$1" | grep -c '@@STAMP@@')" -gt 0 ]; }
_ob_stamped() {
  if _ob_has_stamp "$1"; then
    _ob_mark_stamps "$1" | LC_ALL=C sed -E -e 's/([Vv][Aa][Ll][Ii][Dd])[[:space:]]+([Aa][Tt])/\1-\2/g' -e 's/@@STAMP@@/VALID AT: /g'
  else tr -d '\r' < "$1" 2>/dev/null; fi
}
_ob_valid_at_stamps() {
  _ob_stamped "$1" \
    | grep -oiE 'VALID[[:space:]]+AT:?[[:space:]]*[0-9a-f]{7,40}' \
    | grep -oiE '[0-9a-f]{7,40}$'
}
# _ob_look_facts <root> → every look report's stamps and their commit times, read once per run (two git calls):
#   _OB_CTS   "<hash as written> <commit time>" per stamp, empty when git does not know it
#   _OB_FACT  "<report> <time of its newest stamp, 0 when it has none or git does not know one> <that stamp>"
_OB_CTS=$'\n'; _OB_FACT=$'\n'
_ob_look_facts() {
  local f files=() st hs full ct
  _OB_CTS=$'\n'; _OB_FACT=$'\n'
  for f in "$1"/design/ui-reviews/*.html; do [ -s "$f" ] && files+=("$f"); done
  [ "${#files[@]}" -gt 0 ] || return 0
  # What _ob_valid_at_stamps prints per file, for all files in one pass: "<file><TAB><hash> <hash> ".
  st="$(LC_ALL=C awk 'FNR == 1 { print "@@FILE@@" FILENAME } { print }' "${files[@]}" 2>/dev/null | _ob_mark_stamps /dev/stdin \
    | LC_ALL=C grep -aoiE '^@@FILE@@.*|@@STAMP@@[0-9a-f]{7,40}|VALID[[:space:]]+AT:?[[:space:]]*[0-9a-f]{7,40}' | LC_ALL=C awk '
      function out() { if (f != "") print f "\t" (s != "" ? s : m) }
      /^@@FILE@@/ { out(); f = substr($0, 9); s = m = ""; next }
      /^@@STAMP@@/ { s = s substr($0, 10) " "; next }
      { sub(/^.*[^0-9a-fA-F]/, ""); m = m $0 " " } END { out() }')"
  hs="$(printf '%s\n' "$st" | cut -f2 | tr ' ' '\n' | sed '/^$/d' | LC_ALL=C sort -u)"
  [ -n "$hs" ] || { _OB_FACT=$'\n'"$(printf '%s\n' "$st" | awk '{ print $0 "0\t" }')"$'\n'; return 0; }
  # A name git log does not know would fail its whole call, so cat-file first says which ones are commits.
  full="$(paste -d' ' <(printf '%s\n' "$hs") <(printf '%s\n' "$hs" | sed 's/$/^{commit}/' | git -C "$1" cat-file --batch-check='%(objectname) %(objecttype)' 2>/dev/null) | awk '{ print "H\t" $1 "\t" ($3 == "commit" ? $2 : "") }')"
  ct="$(printf '%s\n' "$full" | cut -f3 | sed '/^$/d' | git -C "$1" log --no-walk --stdin --format='T%x09%H%x09%ct' 2>/dev/null)"
  st="$(printf '%s\n' "$ct" "$full" "$st" | awk -F'\t' '
    $1 == "T" { ct[$2] = $3; next } $1 == "H" { T[$2] = ct[$3]; print "C\t" $2 "\t" T[$2]; next } $1 == "" { next }
    { m = split($2, a, " "); best = -1; bad = !m; h = ""
      for (i = 1; i <= m; i++) { if (T[a[i]] == "") bad = 1; else if (T[a[i]] + 0 >= best) { best = T[a[i]] + 0; h = a[i] } }
      print "F\t" $1 "\t" (bad ? 0 : best) "\t" (bad ? a[m] : h) }')"
  _OB_CTS=$'\n'"$(printf '%s\n' "$st" | awk 'sub(/^C\t/, "")')"$'\n'
  _OB_FACT=$'\n'"$(printf '%s\n' "$st" | awk 'sub(/^F\t/, "")')"$'\n'
}
# _ob_commit_time <root> <hash> → _OB_V, the commit time, empty when git does not know it.
_ob_commit_time() { _ob_get "$_OB_CTS" "$2" || _OB_V="$(git -C "$1" show -s --format=%ct "${2}^{commit}" 2>/dev/null || true)"; }
_ob_newest_stamp() {
  local root="$1" hit="$2" h t best="" best_t=-1 last="" unresolved=0
  if _ob_get "$_OB_FACT" "$hit"; then printf '%s' "${_OB_V#*$'\t'}"; return 0; fi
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
#
# WHAT COUNTS AS A CHANGE (round 4, 2026-12-10). The model is *.mpr, mdlsource/ and, on an MPR v2
# app, mprcontents/ (the units live there; a commit can change one without the .mpr). For the
# VISUAL passes — look and final-look, the third argument — a theme commit counts too
# (theme/ and themesource/ of the app: root, app/, apps/<App>/; never a theme SOURCE kept elsewhere,
# such as scripts/theme/, until it is applied): a theme change re-owes the LOOK, and nothing else. Field
# evidence for the rule: SampleAppB branded its sign-in page (app/theme only) and the look
# stayed current; SampleAppA's CSS-only row 41 read STALE only because the same commit also carried
# a constants re-sync of the .mpr. A theme change never re-owes journeys: that row is not stamped.
#
# STALE BY IMPACT, NOT BY DATE (2026-12-25). For final-look, a commit that a `re-run:` line of docs/progress/STAGE6-CLOSE.md
# names as its fix does not re-owe the whole LOOK when that line says what it means for the LOOK: `LOOK <page>` (looked at
# again) or `LOOK none: <why>`. gate-check.sh stage6_proof_check judges the line. A commit no such line names counts as before.
_ob_look_fixes() {   # <root> → the fix commits of those lines, one per line
  tr -d '\r' < "$1/docs/progress/STAGE6-CLOSE.md" 2>/dev/null \
    | sed -nE 's/^[[:space:]]*([-*][[:space:]]*)?re-run[[:space:]]*:[[:space:]]*full [0-9a-f]{7,40}, fix (([0-9a-f]{7,40}[ ,+]+)+)\((local|shared): .+\), ran (.*[^[:alnum:]])?LOOK .*, commit [0-9a-f]{7,40}.*/\2/p' \
    | tr ' ,+' '\n\n\n' | sed '/^$/d'
}
_ob_stale() {
  local root="$1" hit="$2" ob="${3:-}" hash n set fixes
  hash="$(_ob_newest_stamp "$root" "$hit")"
  [ -n "$hash" ] || return 1
  git -C "$root" cat-file -e "${hash}^{commit}" 2>/dev/null || return 1
  case "$ob" in
    look|final-look)
      # A theme commit that also writes this report is the review's own fix, shot for the report
      # (SampleAppB's LOOK-addenda commit carried a main.scss fix): not counted.
      # A commit whose theme changes are only the sign-in page (theme/web/login.html, logo.png)
      # re-owes no LOOK: that page is a look unit of its own (theme.login).
      local mc tc rc rel="${hit#"$root"/}"
      mc="$(git -C "$root" log --format=%H "${hash}..HEAD" -- '*.mpr' mdlsource mprcontents '*/mprcontents/*' 2>/dev/null)"
      tc="$(git -C "$root" log --format='@%H' --name-only "${hash}..HEAD" -- theme themesource app/theme app/themesource 'apps/*/theme/*' 'apps/*/themesource/*' 2>/dev/null \
            | awk '
                /^@/ { if (h != "" && other) print h; h = substr($0, 2); other = 0; next }
                NF { if ($0 !~ /(^|\/)theme\/web\/(login\.html|logo\.png)$/) other = 1 }
                END { if (h != "" && other) print h }')"
      rc="$(git -C "$root" log --format=%H "${hash}..HEAD" -- "$rel" 2>/dev/null)"
      [ -n "$rc" ] && tc="$(printf '%s\n' "$tc" | grep -vxF -f <(printf '%s\n' "$rc"))"
      set="$(printf '%s\n%s\n' "$mc" "$tc" | sed '/^$/d' | LC_ALL=C sort -u)"
      if [ -n "$set" ] && [ "$ob" = final-look ]; then
        fixes="$(_ob_look_fixes "$root")"
        [ -n "$fixes" ] && set="$(printf '%s\n' "$set" | F="$fixes" awk '
          BEGIN { n = split(ENVIRON["F"], a, "\n") } { for (i = 1; i <= n; i++) if (index($0, a[i]) == 1) next; print }')"
      fi ;;
    *)
      set="$(git -C "$root" log --format=%H "${hash}..HEAD" -- '*.mpr' mdlsource mprcontents '*/mprcontents/*' 2>/dev/null)" ;;
  esac
  [ -n "$set" ] || return 1
  n="$(printf '%s\n' "$set" | wc -l | tr -d ' ')"
  printf '%s+%s+%s' "$hash" "$n" "$(git -C "$root" rev-list "${hash}..HEAD" 2>/dev/null | grep -m1 -xF -f <(printf '%s\n' "$set"))"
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
# _ob_commit_name <project-root> <sha> → "<short sha> <subject>": which commit made a mark stale (upstream #995). Cut to
# 60 characters and to printable ones, so a subject cannot break the one-line verdict.
_ob_commit_name() { git -C "$1" log -1 --format='%h %s' "$2" 2>/dev/null | LC_ALL=C tr -cd '[:print:]' | cut -c1-60; }

# _ob_proto_stamp <report> → the report's "PROTOTYPE-SHA: <hex>" stamp (the FIRST one — the headline, right after the first line per design-artifacts.md Step 3 — wins; a later sentence quoting the LOOK it replaces never decides, #922), or nothing.
_ob_proto_stamp() {
  tr -d '\r' < "$1" 2>/dev/null | grep -oiE 'PROTOTYPE-SHA:?[[:space:]]*[0-9a-f]{8,64}' | head -1 | grep -oiE '[0-9a-f]{8,64}$' | tr 'A-F' 'a-f'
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

# _ob_look_proof_broken <project-root> <report>  → prints WHY the proof is broken and returns 0;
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
_ob_look_proof_broken() {
  local root="$1" hit="$2" fdate reldir entries n_cited=0 missing="" small="" oldshots=""
  fdate="$(basename "$hit" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)"
  if [ -n "$fdate" ] && [[ "$fdate" < "$_OB_LOOK_PROOF_SINCE" ]]; then return 1; fi

  # One ordered token stream of stamps and citations, so each citation knows its section.
  # grep -o emits matches left to right within a line, lines in order: a minified one-line
  # report sections the same way as a pretty-printed one.
  local tokens
  tokens="$(_ob_stamped "$hit" | grep -oiE 'VALID[[:space:]]+AT:?[[:space:]]*[0-9a-f]{7,40}|PROOF-OF-LOOK:[[:space:]]*[^=<]+=[[:space:]]*[^<>[:space:]]+')"
  entries="$(printf '%s\n' "$tokens" | grep -E '^PROOF-OF-LOOK:' || true)"
  if [ -z "$entries" ]; then
    printf 'no PROOF-OF-LOOK citations — verdicts with no screenshot on disk are a CSS review'
    return 0
  fi

  # Headline denominator: first number of "N of M pages" is how many pages claim review.
  local claimed
  claimed="$(LC_ALL=C head -c 4000 "$hit" 2>/dev/null | LC_ALL=C tr -d '\r' | _ob_norubric \
    | grep -oiE '[0-9]+[[:space:]]+of[[:space:]]+[0-9]+' | head -1 | awk '{print $1}')"

  # Section stamp for freshness: starts at the FIRST stamp in the file (so citations above
  # every stamp belong to the headline's), then each stamp met in the stream opens a section.
  # Unresolvable stamp → that section's freshness is unmeasured, not failed.
  local vhash="" vtime="" first_stamp
  first_stamp="$(printf '%s\n' "$tokens" | grep -iE '^VALID' | head -1 | grep -oiE '[0-9a-f]{7,40}$')"
  vhash="$first_stamp"
  [ -n "$vhash" ] && { _ob_commit_time "$root" "$vhash"; vtime="$_OB_V"; }

  reldir="$(dirname "$hit")"
  local line page shot f sz mt shots=() stats=$'\n'
  # One stat over every cited file, so that no page costs a process.
  while IFS= read -r line; do
    case "$line" in PROOF-OF-LOOK:*) ;; *) continue ;; esac
    shot="${line##*=}"; shot="${shot#"${shot%%[![:space:]]*}"}"
    case "$shot" in /*) f="$shot" ;; *) f="$reldir/$shot" ;; esac
    [ ! -f "$f" ] || shots+=("$f")
  done <<< "$tokens"
  [ "${#shots[@]}" -eq 0 ] || stats=$'\n'"$(stat -L -c $'%n\t%s %Y' "${shots[@]}" 2>/dev/null || stat -L -f $'%N\t%z %m' "${shots[@]}" 2>/dev/null)"$'\n'
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    case "$line" in
      PROOF-OF-LOOK:*) ;;
      [Vv][Aa][Ll][Ii][Dd]*)
         line="${line##*[!0-9a-fA-F]}"
         if [ "$line" != "$vhash" ]; then
           vhash="$line"; vtime=""
           [ -n "$vhash" ] && { _ob_commit_time "$root" "$vhash"; vtime="$_OB_V"; }
         fi
         continue ;;
      *) continue ;;   # a lower-case "proof-of-look:" was never a citation (case-sensitive, as before)
    esac
    page="${line#PROOF-OF-LOOK:}"; page="${page%%=*}"; page="${page#"${page%%[![:space:]]*}"}"; page="${page%"${page##*[![:space:]]}"}"
    shot="${line##*=}"; shot="${shot#"${shot%%[![:space:]]*}"}"
    n_cited=$((n_cited+1))
    case "$shot" in /*) f="$shot" ;; *) f="$reldir/$shot" ;; esac
    if [ ! -f "$f" ]; then missing="$missing $page($shot)"; continue; fi
    if _ob_get "$stats" "$f"; then sz="${_OB_V%% *}"; mt="${_OB_V#* }"; else sz="$(wc -c < "$f" 2>/dev/null | tr -d ' ')"; mt=""; fi
    if [ "${sz:-0}" -lt 10240 ]; then small="$small $page"; continue; fi
    if [ -n "$vtime" ]; then
      [ -n "$mt" ] || mt="$(stat -c %Y "$f" 2>/dev/null || stat -f %m "$f" 2>/dev/null || true)"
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
  [ -z "$why" ] && return 1
  printf '%s' "$why"
  return 0
}

# _ob_build_evidence <current-stage-rank> → prints what shows the model has been BUILT ON, or
# nothing. A .mpr alone is not that: init-project.sh scaffolds projects that have one from day
# one, and an existing app arrives with one. The "pages could not be counted" FAULT fires only
# with this evidence; with none, the honest reading is "no module has been opened" (review of
# #787: every Stage P project with a .mpr read FAULT on six rows, and bin/status.sh's
# "modules opened: 0" turned into "≥1"). Evidence, any of:
#   - an exec row in docs/BUILD-LOG.md (exec.sh's "| <ISO date> | `script` |" table rows)
#   - *.mdl build scripts on disk (counted by _ob_built_pages)
#   - gate-check's derived Current stage at 5 or later
# Not the register's stage alone as the switch: the field run had no Current stage line at all.
_OB_EXEC_ROW='^\| [0-9]{4}-[0-9]{2}-[0-9]{2}T[^|]*\| `'
_ob_build_evidence() {
  local cur_rank="$1" t f
  local IFS=$'\n'
  for t in $_OB_BUILT_ROOTS; do
    f="$t/docs/BUILD-LOG.md"
    [ -s "$f" ] && grep -qE "$_OB_EXEC_ROW" "$f" 2>/dev/null \
      && { printf 'exec rows in %s' "${f#"$t"/}"; return 0; }
  done
  [ "${_OB_BUILT_SCRIPTS:-0}" -gt 0 ] && { printf '%s *.mdl script(s) with no page statement' "$_OB_BUILT_SCRIPTS"; return 0; }
  # HAM KIT (#40): gated rows of an app whose changes left no script. A row id has a digit; `baseline` or `-` is no row.
  for t in $_OB_BUILT_ROOTS; do
    [ -f "$t/docs/progress/GATE-LOG.tsv" ] || continue   # a new project has none: nothing to read, nothing to say
    f="$(tr -d '\r' < "$t/docs/progress/GATE-LOG.tsv" 2>/dev/null | awk -F'\t' '$4 == "PASS" && $3 != "test" && $2 ~ /[0-9]/ && !s[$2]++ { n++ } END { print n+0 }')"
    [ "$f" = 0 ] || { printf '%s gated row(s) in docs/progress/GATE-LOG.tsv' "$f"; return 0; }
  done
  [ "$cur_rank" -ge 6 ] && [ "$cur_rank" -lt 99 ] && { printf 'derived Current stage is 5 or later'; return 0; }
  return 1
}

# ── round 4 (2026-12-10): the wireframe yardstick, the sign-in page, the module brief ────────
#
# FIELD EVIDENCE. Four unattended builds reached RELEASE CANDIDATE. The user found SampleAppA
# "barely styled": its Home wireframe draws a hero, four KPI tiles, action cards and four lists;
# the built Home had seven plain-text KPI lines. The LOOK saw it and wrote, pass after pass,
#   "P2 Home still diverges from the wireframe: plain text KPIs, no KPI tiles, no maintenance/
#    packing/activity lists"
# and the look obligation discharged, because a P2 is prose and this file reads marks. So the
# review writes one mark per page and this reads it (module-review.md stage 5):
#   WIREFRAME-MATCH: <Module>.<Page> = match (sections 7 of 7) | diverges: <what> | no wireframe
# `sections K of N`: the wireframe's sections found on the page. K below N is a divergence, whatever the word before it says;
# a `match` without the count is said in a NOTE, never held (reports dated on/after _OB_WFM_SEC_SINCE).
# `diverges` is a STRUCTURAL divergence (a missing region or container, KPIs not as tiles, an
# inverted hierarchy, a missing field). It holds the module's look until a later section of the
# report says `match`, or the register accepts it:
#   Accepted divergence <Module>/<Page>: <reason> — CONFIRMED   (ASSUMED counts under Interview mode: auto)
# Owed when the project has wireframes, by reports dated on/after _OB_WFM_SINCE or dateless
# (the same adoption rule as PROOF-OF-LOOK: never retro-brick an older dated report).
_OB_WFM_SINCE="2026-12-10"
_OB_WFM_SEC_SINCE="2026-12-29"

# SUPPLIED PROTOTYPES (#42). A spec can arrive with its own clickable prototypes; design-artifacts.md Step 2a
# makes that folder the wireframe set through design/wireframes/PAGE-MAP.tsv (<Page><TAB><path>, the path
# relative to design/wireframes/, an optional #/route). Nothing looked for the folder, so the row read N/A and
# a field build made 65 pages without opening one supplied file.
# _ob_supplied_protos <root> → "<dir relative to root>/ (<n> html)" per folder, comma-separated, that holds html
# and is named prototype(s) or mockup(s), a suffix allowed (prototypes-v2): at the root, in app/, design/ or docs/,
# or anywhere two levels into sources/; nothing when there is none.
# -mindepth 1: a project root that is itself named prototype-x is not a supplied folder.
_OB_PROTO_RE='([Pp]rototypes?|[Mm]ockups?)([-_ ][^/]*)?'
_ob_proto_dirs() {
  local d a
  for a in "$1" "$1/app"; do
    for d in "$a" "$a/design" "$a/docs"; do [ -d "$d" ] && find -L "$d" -mindepth 1 -maxdepth 1 -type d \( -iname 'prototype*' -o -iname 'mockup*' \); done
    [ -d "$a/sources" ] && find -L "$a/sources" -mindepth 1 -maxdepth 3 -type d \( -iname 'prototype*' -o -iname 'mockup*' \)
  done | grep -iE "/$_OB_PROTO_RE\$"
}
_ob_supplied_protos() {
  local root="$1" d n dirs out=""
  dirs="$(_ob_proto_dirs "$root" 2>/dev/null)"
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    n="$(find -L "$d" -type f -iname '*.htm*' -size +0c 2>/dev/null | wc -l | tr -d ' ')"
    [ "${n:-0}" -gt 0 ] && out="$out${out:+, }${d#"$root"/}/ ($n html)"
  done <<< "$dirs"
  printf '%s' "$out"
}
# _ob_proto_mapped <root> → "N of M supplied html file(s) have a page in PAGE-MAP.tsv; none for: a, b". A file is
# its path inside the prototype folder, so one linked or versioned in a second folder counts once. Stated, never
# owed: an index or a descoped screen has no page.
_ob_proto_mapped() {
  local root="$1" d all map none m k
  all="$(_ob_proto_dirs "$root" 2>/dev/null | while IFS= read -r d; do (cd "$d" && find -L . -type f -iname '*.htm*' -size +0c); done | sed 's#^\./##' | LC_ALL=C sort -u)"
  map="$(cat "$root/design/wireframes/PAGE-MAP.tsv" "$root/app/design/wireframes/PAGE-MAP.tsv" 2>/dev/null | tr -d '\r' | grep -v '^#' | cut -f2 \
    | sed -E -e 's/#.*$//' -e 's/^[[:space:]]+//' -e 's/[[:space:]]+$//' | grep -E "(^|/)$_OB_PROTO_RE/" | sed -E "s#^(.*/)?$_OB_PROTO_RE/##" | LC_ALL=C sort -u)"
  none="$(printf '%s\n' "$all" | grep -vxF -- "$map" || true)"
  m="$(printf '%s\n' "$all" | sed '/^$/d' | wc -l | tr -d ' ')"; k="$(printf '%s\n' "$none" | sed '/^$/d' | wc -l | tr -d ' ')"
  printf '%s of %s supplied html file(s) have a page in PAGE-MAP.tsv' "$((m - k))" "$m"
  [ "$k" -gt 0 ] && printf '; none for: %s' "$(printf '%s\n' "$none" | _ob_first 10)"
  return 0
}
# _ob_page_map <root> → _OB_PM_N rows whose file is on disk, _OB_PM_SUP of those inside a supplied folder (_OB_PROTO_RE),
# _OB_PM_ONLY of those with no drawn design/wireframes/<Page>.html beside them,
# _OB_PM_BAD " <Page>(<path>)" per row whose file is not there.
_OB_PM_N=0; _OB_PM_SUP=0; _OB_PM_ONLY=0; _OB_PM_BAD=""
_ob_page_map() {
  local root="$1" d page path rest rows re="(^|/)$_OB_PROTO_RE/"
  _OB_PM_N=0; _OB_PM_SUP=0; _OB_PM_ONLY=0; _OB_PM_BAD=""
  for d in "$root/design/wireframes" "$root/app/design/wireframes"; do
    [ -s "$d/PAGE-MAP.tsv" ] || continue
    rows="$(tr -d '\r' < "$d/PAGE-MAP.tsv")"
    while IFS=$'\t' read -r page path rest; do
      path="${path%%#*}"; path="${path#"${path%%[![:space:]]*}"}"; path="${path%"${path##*[![:space:]]}"}"
      case "$page" in ''|'#'*|[Pp]age|[Pp]age[Nn]ame) continue ;; esac
      if [ -n "$path" ] && [ -s "$d/$path" ]; then
        _OB_PM_N=$((_OB_PM_N+1))
        if [[ "$path" =~ $re ]]; then _OB_PM_SUP=$((_OB_PM_SUP+1))
          [ -s "$d/$page.html" ] || _OB_PM_ONLY=$((_OB_PM_ONLY+1)); fi
      else _OB_PM_BAD="$_OB_PM_BAD $page(${path:-no file})"; fi
    done <<< "$rows"
    return 0
  done
  return 0
}

# _ob_has_wireframes <root> → 0 when design/wireframes/*.html exists in either layout, or PAGE-MAP.tsv maps
# at least one page to a supplied prototype on disk (then that file is the page's wireframe).
_ob_has_wireframes() {
  local f
  for f in "$1"/design/wireframes/*.html "$1"/app/design/wireframes/*.html; do
    [ -s "$f" ] && return 0
  done
  _ob_page_map "$1"; [ "$_OB_PM_SUP" -gt 0 ]
}

# _ob_interview_auto <register> → 0 when `Interview mode: auto` (alias unattended).
_ob_interview_auto() {
  local line key val
  _ob_register_norm "$1"
  local IFS=$'\n'
  for line in $_OB_REG_NORM; do
    key="${line%%$'\t'*}"; val="${line#*$'\t'}"
    [ "$key" = "interview mode" ] || continue
    case "$val" in [Aa][Uu][Tt][Oo]*|[Uu][Nn][Aa][Tt][Tt][Ee][Nn][Dd][Ee][Dd]*) return 0 ;; esac
    return 1
  done
  return 1
}

# _ob_divergence_accepted <register> <Module> <Page> → 0 when a register line accepts it with a
# reason and a status: CONFIRMED, or ASSUMED under Interview mode: auto.
_OB_ACC_ASSUMED=0
_ob_divergence_accepted() {
  local reg="$1" line key val w1 w2
  _OB_ACC_ASSUMED=0
  _ob_lc "accepted divergence $2/$3"; w1="$_OB_LC"
  _ob_lc "accepted divergence $2.$3"; w2="$_OB_LC"
  _ob_register_norm "$reg"
  local IFS=$'\n'
  for line in $_OB_REG_NORM; do
    key="${line%%$'\t'*}"; val="${line#*$'\t'}"
    [ "$key" = "$w1" ] || [ "$key" = "$w2" ] || continue
    case "$val" in *CONFIRMED*) return 0 ;; esac
    # ASSUMED releases the module close but not the release: the caller lists it as awaiting a person.
    case "$val" in *ASSUMED*) _ob_interview_auto "$reg" && { _OB_ACC_ASSUMED=1; return 0; } ;; esac
  done
  return 1
}

# HTML entities in a reason quoted from a report, as text (L20: `KPI&#x27;s &amp; tiles` was printed raw).
_ob_unescape() {
  sed -e 's/&nbsp;/ /g; s/&quot;/"/g; s/&#34;/"/g; s/&apos;/'"'"'/g; s/&#0*39;/'"'"'/g; s/&#[xX]27;/'"'"'/g' \
      -e 's/&mdash;/—/g; s/&ndash;/–/g; s/&middot;/·/g; s/&times;/×/g; s/&rarr;/→/g; s/&hellip;/…/g' \
      -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g'
}

# _ob_wfm <root> <register> <report> <Module> → sets
#   _OB_WFM_M      pages of the module the report looked at (distinct PROOF-OF-LOOK pages)
#   _OB_WFM_N      of those, match / no wireframe / accepted divergence
#   _OB_WFM_BAD    " Module.Page(what)" per structural divergence nobody fixed or accepted
#   _OB_WFM_NOMARK " Module.Page" per looked-at page with no WIREFRAME-MATCH line
#   _OB_WFM_NOSEC  " Module.Page" per `match` that does not count its sections (a NOTE)
# Returns 1 (sets nothing owed) when the rule does not apply to this report. Per page, the line
# in the NEWEST VALID AT section wins (by commit time; file order breaks ties and stands in when
# a stamp does not resolve) — so a later pass that fixed the page clears it, whichever end of the
# file its addendum was written at.
_OB_WFM_M=0; _OB_WFM_N=0; _OB_WFM_BAD=""; _OB_WFM_NOMARK=""; _OB_WFM_NOSEC=""; _OB_WFM_ASSUMED=""; _OB_VR_BAD=""
_OB_SEC_RE='^match[^[:alnum:]]*(sections[[:space:]:(]+[0-9]+[[:space:]]*(of|/)[[:space:]]*[0-9]+|[0-9]+[[:space:]]*(of|/)[[:space:]]*[0-9]+[[:space:]]+(wireframe[[:space:]]+)?sections)[[:space:]]*([),;.]|$)'
_ob_wfm() {
  local root="$1" reg="$2" hit="$3" mod="$4" fdate tokens pages stamps h tmap="" p v what
  local vr=0 indep=1 who="" tot="" self="" no390="" sec sec_n
  _OB_WFM_M=0; _OB_WFM_N=0; _OB_WFM_BAD=""; _OB_WFM_NOMARK=""; _OB_WFM_NOSEC=""; _OB_WFM_ASSUMED=""; _OB_VR_BAD=""
  _ob_has_wireframes "$root" || return 1
  fdate="$(basename "$hit" | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)"
  # A report is dated by its last commit, so one written before the rule is left alone until its next
  # re-LOOK (never retro-brick); undated and uncommitted = written now, so it owes the marks.
  # Dated or not, the LATER of the filename date and the last commit date decides: SampleAppB
  # appends every re-LOOK to ui-review-2026-12-09-Committee.html, and the filename date alone would
  # exempt it forever (re-review of 9d456c04).
  local cdate; cdate="$(git -C "$root" log -1 --format=%cs -- "${hit#"$root"/}" 2>/dev/null)"
  if [ -z "$fdate" ] || { [ -n "$cdate" ] && [[ "$fdate" < "$cdate" ]]; }; then fdate="$cdate"; fi
  if [ -n "$fdate" ] && [[ "$fdate" < "$_OB_WFM_SINCE" ]]; then return 1; fi
  tokens="$(_ob_stamped "$hit" | grep -oiE 'VALID[[:space:]]+AT:?[[:space:]]*[0-9a-f]{7,40}|PROOF-OF-LOOK:[[:space:]]*[A-Za-z0-9_]+\.[A-Za-z0-9_]+|WIREFRAME-MATCH:[[:space:]]*[A-Za-z0-9_]+\.[A-Za-z0-9_]+[[:space:]]*=[^<]*')"
  pages="$(printf '%s\n' "$tokens" | sed -n 's/^PROOF-OF-LOOK:[[:space:]]*//p' | awk -F. -v m="$mod" '$1==m' | LC_ALL=C sort -u)"
  [ -n "$pages" ] || return 1
  # The visual round (bin/lib/visual-round.sh): independent verdicts, 0/0 exit, the frozen yardstick.
  if command -v _vr_applies >/dev/null 2>&1 && _vr_applies "$fdate"; then
    vr=1; who="$(_vr_reviewer "$root" "$hit")" || indep=0; tot="$(_vr_totals "$hit")"
  fi
  stamps="$(printf '%s\n' "$tokens" | grep -iE '^VALID' | grep -oiE '[0-9a-f]{7,40}$' | LC_ALL=C sort -u)"
  for h in $stamps; do
    _ob_commit_time "$root" "$h"; tmap="$tmap$h=${_OB_V:-0} "
  done
  local verdicts
  verdicts="$(printf '%s\n' "$tokens" | awk -v tm="$tmap" '
    BEGIN { n = split(tm, a, " "); for (i = 1; i <= n; i++) { split(a[i], kv, "="); T[kv[1]] = kv[2] + 0 } }
    /^[Vv][Aa][Ll][Ii][Dd]/ { s = $0; sub(/^.*[^0-9a-fA-F]/, "", s); cur = T[s] + 0; next }
    toupper(substr($0, 1, 16)) == "WIREFRAME-MATCH:" {
      ord++; l = substr($0, 17); sub(/^[[:space:]]*/, "", l)
      pg = l; sub(/[[:space:]]*=.*$/, "", pg); v = l; sub(/^[^=]*=[[:space:]]*/, "", v); sub(/[[:space:]]+$/, "", v)
      # Newest VALID AT wins; on the SAME stamp a `match` wins over `diverges` (a prepended addendum at
      # the same stamp clears an old divergence), then file order.
      m = (tolower(v) ~ /^match/) ? 1 : 0
      if (!(pg in bt) || cur > bt[pg] || (cur == bt[pg] && (m > bm[pg] || (m == bm[pg] && ord > bo[pg])))) {
        bt[pg] = cur; bo[pg] = ord; bv[pg] = v; bm[pg] = m }
    }
    END { for (p in bv) print p "\t" bv[p] }')"
  verdicts=$'\n'"$verdicts"$'\n'
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    _OB_WFM_M=$((_OB_WFM_M+1))
    v=""; _ob_get "$verdicts" "$p" && v="${_OB_V%%$'\t'*}"
    if [ "$vr" = 1 ] && [ -n "$v" ]; then
      _vr_has_390 "$hit" "$p" || no390="$no390 $p"
      case "$v" in [Nn][Oo][[:space:]][Ww][Ii][Rr][Ee]*) ;; *)
        [ "$indep" = 1 ] || { self="$self $p"; continue; } ;; esac
    fi
    case "$v" in
      '') _OB_WFM_NOMARK="$_OB_WFM_NOMARK $p" ;;
      [Mm][Aa][Tt][Cc][Hh]*)
        # The count decides, not the word: "match (sections 5 of 7)" is two sections short. It is a count only directly after
        # `match`, "sections" in the plural and closed off; "match; section 3 of 7 is taller" is prose, and gets the note.
        sec="" sec_n=""; shopt -q nocasematch || { shopt -s nocasematch; sec_n=1; }
        if [[ "$v" =~ $_OB_SEC_RE ]] && [[ "${BASH_REMATCH[0]}" =~ ([0-9]+)[^0-9]+([0-9]+) ]]; then sec="${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"; fi
        [ -z "$sec_n" ] || shopt -u nocasematch
        if [ -n "$sec" ] && [ "$((10#${sec% *}))" -lt "$((10#${sec#* }))" ]; then
          _OB_WFM_BAD="$_OB_WFM_BAD $p(match, but sections ${sec% *} of ${sec#* })"
        else
          _OB_WFM_N=$((_OB_WFM_N+1))
          [ -n "$sec" ] || { [ -n "$fdate" ] && [[ "$fdate" < "$_OB_WFM_SEC_SINCE" ]]; } || _OB_WFM_NOSEC="$_OB_WFM_NOSEC $p"
        fi ;;
      [Nn][Oo][[:space:]][Ww][Ii][Rr][Ee]*) _OB_WFM_N=$((_OB_WFM_N+1)) ;;
      [Dd][Ii][Vv][Ee][Rr][Gg][Ee]*)
        # Visual round: an ASSUMED acceptance is the builder grading itself (PR #85); the independent
        # reviewer's 0/0 close takes the written divergence as its P3.
        if [ "$vr" = 1 ] && [ "$tot" = "0 0" ]; then _OB_WFM_N=$((_OB_WFM_N+1))
        elif _ob_divergence_accepted "$reg" "${p%%.*}" "${p#*.}" && { [ "$vr" = 0 ] || [ "$_OB_ACC_ASSUMED" = 0 ]; }; then _OB_WFM_N=$((_OB_WFM_N+1))
          [ "$_OB_ACC_ASSUMED" = 1 ] && _OB_WFM_ASSUMED="$_OB_WFM_ASSUMED $p"
        else what="${v#*:}"; what="$(printf '%s' "$what" | _ob_unescape | sed 's/^[[:space:]]*//' | cut -c1-80)"
             _OB_WFM_BAD="$_OB_WFM_BAD $p(${what:-diverges})"; fi ;;
      *) _OB_WFM_NOMARK="$_OB_WFM_NOMARK $p" ;;   # an unreadable value is no mark
    esac
  done <<< "$pages"
  if [ "$vr" = 1 ]; then
    [ -n "$self" ] && _OB_VR_BAD="$_OB_VR_BAD NOT INDEPENDENT ($who):$self;"
    if [ -z "$tot" ]; then _OB_VR_BAD="$_OB_VR_BAD NO OPEN TOTALS (write 'Open totals P1: n · P2: n');"
    elif [ "${tot% *}" != 0 ]; then _OB_VR_BAD="$_OB_VR_BAD OPEN P1 ${tot% *} · P2 ${tot#* } (closes at 0 P1, the last totals line counts; open P2s go to the final LOOK);"; fi
    [ -n "$no390" ] && _OB_VR_BAD="$_OB_VR_BAD NO 390 SHOT:$no390;"
  fi
  return 0
}

# _ob_wfm_any <root> <register> <hit> <candidates> <Module> → _ob_wfm on the discharging report, or,
# when that one cites no page of the module (a report on another module that merely names this one
# matched the glob), on the newest candidate that does. Returns 1 when none applies.
_ob_wfm_any() {
  local c
  _ob_wfm "$1" "$2" "$3" "$5" && return 0
  while IFS= read -r c; do
    [ -n "$c" ] && [ "$c" != "$3" ] || continue
    _ob_wfm "$1" "$2" "$c" "$5" && return 0
  done <<< "$4"
  return 1
}

# WHOSE REPORT IS IT, AND WHAT DOES IT LEAVE OPEN (2026-12-28, review of PR #218). _ob_find takes the newest ui-review-*
# file that mentions a module, so an Alpha report that cites one Beta page was read as Beta's review: look PASS 2 of 2, and
# the open P1 in Beta's own report gone. Now a report counts for a module when its file name names that module, or when it
# names no module and cites every page of it that the scripts had created at VALID AT (or lists it as NOT DONE).
# Only for reports dated on/after _OB_COVER_SINCE; an older report keeps its verdict, with a NOTE. Field run on six builds
# (12 project copies): 5 modules in 3 of them were read from another module's report; 0 verdicts changed.
_OB_COVER_SINCE="${MXTK_LOOK_COVER_SINCE:-2026-12-29}"
# _ob_report_new <root> <report> → 0 when the rule applies: by the date in its name, else its last commit, else written now.
# The name first: in a shallow clone (CI) every file's last commit is today's.
# There an undated report counts as old, and _OB_UNDATED is 1: git cannot say when it was written.
_OB_UNDATED=0; _OB_SHALLOW=""
_ob_report_new() {
  local d=""; _OB_UNDATED=0
  [[ "${2##*/}" =~ [0-9]{4}-[0-9]{2}-[0-9]{2} ]] && d="${BASH_REMATCH[0]}"
  if [ -z "$d" ]; then
    [ -n "$_OB_SHALLOW" ] || _OB_SHALLOW="$(git -C "$1" rev-parse --is-shallow-repository 2>/dev/null || echo none)"
    [ "$_OB_SHALLOW" = true ] && { _OB_UNDATED=1; return 1; }
    _ob_memo git -C "$1" log -1 --format=%cs -- "${2#"$1"/}" 2>/dev/null; d="$_OB_V"
  fi
  [ -z "$d" ] || [[ ! "$d" < "$_OB_COVER_SINCE" ]]
}
# _ob_look_names <report file> <Module> → 0 when the file name holds the module as a whole word (Order is not Order_Lines).
_ob_look_names() {
  local b="${1##*/}"; b="${b#ui-review}"; b="${b%.html}"
  [[ "$b" =~ ^(.*)[0-9]{4}-[0-9]{2}-[0-9]{2}_?(.*)$ ]] && b="${BASH_REMATCH[1]}-${BASH_REMATCH[2]}"
  [[ "$b" =~ (^|[^A-Za-z0-9_])"$2"($|[^A-Za-z0-9_]) ]]
}
# _ob_look_cites <report> <Module> → 0 when it cites a page of the module. No pipe: grep -q would break it under pipefail.
_ob_look_cites() { grep -qE "PROOF-OF-LOOK:[[:space:]]*$2\.[A-Za-z0-9_]" "$1" 2>/dev/null; }
# _ob_pages_at <root> <commit> → _OB_AT_PAGES: the pages the scripts had created at that commit, read by _ob_scm_pages from the
# scripts as they were then. Once per commit: run it in this shell, never in $( ).
_OB_AT_CACHE=""; _OB_AT_PAGES=""
_ob_pages_at() {
  local k="$2" tmp f
  f="${_OB_AT_CACHE%%"|$k:"*}"
  if [ "${#f}" -lt "${#_OB_AT_CACHE}" ]; then _OB_AT_PAGES="${_OB_AT_CACHE:$((${#f} + ${#k} + 2))}"; _OB_AT_PAGES="${_OB_AT_PAGES%%|*}"; return 0; fi
  _OB_AT_PAGES=""
  if [ -n "$k" ] && tmp="$(mktemp -d "${TMPDIR:-/tmp}/ob-at.XXXXXX")"; then
    local files=()
    while IFS= read -r f; do [ -n "$f" ] && files+=("$f"); done <<< "$(git -C "$1" ls-tree -r --name-only "$k" 2>/dev/null | grep -E '^((app|apps/[^/]+)/)?scripts/[^/]+\.scm$')"
    if [ "${#files[@]}" -gt 0 ] && git -C "$1" archive --format=tar "$k" -- "${files[@]}" 2>/dev/null | tar -xf - -C "$tmp" 2>/dev/null; then
      _OB_AT_PAGES="$(_OB_SCM_DONE=""; _ob_scm_pages "$tmp"; printf '%s' "$_OB_SCM_PAGES")"
    fi
    rm -rf "$tmp"
  fi
  _OB_AT_CACHE="$_OB_AT_CACHE|$k:$_OB_AT_PAGES|"
}
# _ob_look_skipped <root> <register> <report> <Module> → _OB_SK " Module.Page" per page a script had created at the report's
# commit that it neither cites nor lists as NOT DONE nor the register waives. A page made later (also when another module had
# one of that name), or a stamp git does not know: not named.
_OB_SK=""
_ob_look_skipped() {
  local p at="" missing
  _OB_SK=""
  missing="$(printf '%s\n' "$_OB_SCM_PAGES" | awk -F. -v m="$4" -v f="$3" '
    BEGIN { while ((getline l < f) > 0) while (match(l, /(PROOF-OF-LOOK|NOT DONE):[^<]*/)) {
        t = substr(l, RSTART, RLENGTH); l = substr(l, RSTART + RLENGTH)
        if (match(substr(t, 2), /(PROOF-OF-LOOK|NOT DONE):/)) { l = substr(t, RSTART + 1) l; t = substr(t, 1, RSTART) }
        if (t ~ /^PROOF/) sub(/=.*/, "", t)
        n = split(t, a, /[^A-Za-z0-9_.]+/); for (i = 1; i <= n; i++) { sub(/\.+$/, "", a[i]); seen[a[i]] = 1 } } }
    $1 == m && !($0 in seen) && !($2 in seen)')"
  [ -n "$missing" ] || return 0
  at="$(_ob_newest_stamp "$1" "$3")"; [ -n "$at" ] || return 0
  _ob_pages_at "$1" "$at"
  while IFS= read -r p; do
    case $'\n'"$_OB_AT_PAGES"$'\n' in *$'\n'"$p"$'\n'*) ;; *) continue ;; esac
    _ob_waiver "$2" look "$p" >/dev/null || _OB_SK="$_OB_SK $p"
  done <<< "$missing"
}
# _ob_look_foreign <root> <register> <report> <Module> <modules> → 0 and _OB_FW, why the report is not this module's review; 1 when it is.
_OB_FW=""
_ob_look_foreign() {
  local m
  _OB_FW=""
  _ob_look_names "$3" "$4" && return 1
  while IFS= read -r m; do
    [ -n "$m" ] && [ "$m" != "$4" ] && _ob_look_names "$3" "$m" && { _OB_FW="it is the report of $m"; return 0; }
  done <<< "$5"
  [[ "${3##*/}" =~ (^|[^A-Za-z0-9])[Ss]hell($|[^A-Za-z0-9]) ]] && { _OB_FW="it is a shell report"; return 0; }
  _ob_look_cites "$3" "$4" || { _OB_FW="it cites no page of this module"; return 0; }
  _ob_look_skipped "$1" "$2" "$3" "$4"
  [ -n "$_OB_SK" ] && { _OB_FW="it does not cover$_OB_SK"; return 0; }
  return 1
}
# _ob_order <reports, newest first> → _OB_ORDERED, the same reports with those of one day in the order that a clone keeps: the later
# VALID AT commit, the higher -rN, then the one with an open P1, and only then the file time. The list holds only the reports that
# count for one unit (a module, an app's shell, the final look): when one of a day has no VALID AT that git knows, that day of
# that unit does without. Only dated reports the rule applies to; older ones keep their order.
# _OB_TIED: "<rank> <open P1 0|1> <report>" per report that VALID AT and -rN do not tell from another one.
_OB_ORDERED=""; _OB_TIED=""
_ob_order() {
  local rows k t f p i out="" tab=$'\t'
  _OB_ORDERED="$1"; _OB_TIED=""
  case "$1" in *$'\n'*) ;; *) return 0 ;; esac
  rows="$(printf '%s\n' "$_OB_FACT" @@LIST@@ "$1" | awk -F'\t' -v since="$_OB_COVER_SINCE" '
    $0 == "@@LIST@@" { s = 1; next } $0 == "" { next } !s { T[$1] = $2; next }
    { n++; F[n] = $0; b = $0; sub(/.*\//, "", b); sub(/\.html$/, "", b); D[n] = "0000-00-00"; V[n] = R[n] = 0
      if (match(b, /[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/)) D[n] = substr(b, RSTART, 10)
      if (D[n] < since) { old[D[n]] = 1; next }
      if (!T[$0]) none[D[n]] = 1
      V[n] = T[$0] + 0; if (match(b, /[-_](r|round[-_]?)[0-9]+($|[^A-Za-z0-9])/)) { r = substr(b, RSTART, RLENGTH); gsub(/[^0-9]/, "", r); R[n] = r + 0 } }
    END { for (i = 1; i <= n; i++) { if (D[i] in none) V[i] = 0; K[i] = D[i] "\t" V[i] "\t" R[i]; C[K[i]]++ }
      for (i = 1; i <= n; i++) print ((C[K[i]] > 1 && !(D[i] in old)) ? 1 : 0) "\t" i "\t" K[i] "\t" F[i] }')"
  while IFS=$'\t' read -r t i k p f; do
    # k is the day, p the VALID AT time, f "<rN> <report>".
    k="$k$tab$p$tab${f%%$tab*}"; f="${f#*$tab}"; p=0
    if [ "$t" = 1 ]; then
      command -v _vr_totals >/dev/null 2>&1 && _ob_memo _vr_totals "$f" && [ "${_OB_V%% *}" -gt 0 ] 2>/dev/null && p=1
      _OB_TIED="$_OB_TIED${k//$tab/|}$tab$p$tab$f"$'\n'
    fi
    out="$out$k$tab$p$tab$i$tab$f"$'\n'
  done <<< "$rows"
  _OB_ORDERED="$(printf '%s' "$out" | LC_ALL=C sort -t "$tab" -k1,1r -k2,2nr -k3,3nr -k4,4nr -k5,5n | cut -f6-)"
}
# When this one is clean and that one has an open P1, that one was skipped (the P1 goes first in _ob_order): the clause says why.
# _ob_tie <report> → prints a clause naming a report that VALID AT and -rN do not tell from this one (after _ob_order); else nothing.
_ob_tie() {
  local k p f k0="" p0=0 o=""
  while IFS=$'\t' read -r k p f; do [ "$f" != "$1" ] || { k0="$k"; p0="$p"; }; done <<< "$_OB_TIED"
  [ -n "$k0" ] || return 0
  while IFS=$'\t' read -r k p f; do
    [ "$k" = "$k0" ] && [ "$f" != "$1" ] || continue
    if [ "$p" != "$p0" ]; then o="$f"; k0=P1; break; fi
    [ -n "$o" ] || o="$f"
  done <<< "$_OB_TIED"
  if [ "$k0" = P1 ] && [ "$p0" = 0 ]; then
    k=${skipped:-}; k="${k#*"$o"$'\t'}"
    printf '; %s has the same day and an open P1, but was skipped: %s' "${o##*/}" "${k%%$'\n'*}"; return 0
  fi
  printf '; %s has the same day, and VALID AT is missing or equal, so %s: end the later name in -r2' "${o##*/}" \
    "$([ "$k0" = P1 ] && printf 'the one with the open P1 counts' || printf 'only the file time decides, which a clone loses')"
}
_OB_CLOSE_HOW="fix it, look at it again, then an addendum in it whose last totals line reads 'Open totals P1: 0 · P2: n' (the last one counts), or a newer report (same day: -r2)"
# _ob_shell_app <root> <shell report> → the apps/<App> its name ends in (-rN aside), or "-".
_ob_shell_app() {
  local a b="${2##*/}"; b="${b%.html}"
  [[ "$b" =~ ^(.*)[-_](r|round[-_]?)[0-9]+$ ]] && b="${BASH_REMATCH[1]}"
  for a in "$1"/apps/*/; do [ -d "$a" ] || continue; a="${a%/}"; a="${a##*/}"; case "$b" in *[-_]"$a") printf '%s' "$a"; return 0 ;; esac; done
  printf '%s' -
}
# _ob_shell_check <root> <register> → _OB_SH_FAIL and _OB_SH_STALE: what the shell reports leave open. It is no module's review, so
# it holds the look row itself, also when no module is open. Nothing older can flip: the name is new.
# The newest report per app (a name that ends in an apps/<App> name), or the newest one. _OB_SH_NOTE: it passes, but only the
# file time put it before another one.
_OB_SH_FAIL=""; _OB_SH_STALE=""; _OB_SH_NOTE=""
_ob_shell_check() {
  local c own at all="" apps="" a
  _OB_SH_FAIL=""; _OB_SH_STALE=""; _OB_SH_NOTE=""
  command -v _vr_totals >/dev/null 2>&1 && ! _ob_waiver "$2" look shell >/dev/null || return 0
  while IFS= read -r c; do
    [ -n "$c" ] || continue
    a="$(_ob_shell_app "$1" "$c")"; all="$all$a"$'\t'"$c"$'\n'
    case "|$apps" in *"|$a|"*) ;; *) apps="$apps$a|" ;; esac
  done <<< "$(_ob_find "$1" names 'design/ui-reviews/shell-review-*.html' -)"
  while [ -n "$apps" ]; do
    a="${apps%%|*}"; apps="${apps#*|}"
    _ob_order "$(printf '%s' "$all" | awk -v a="$a" 'index($0, a "\t") == 1 { print substr($0, length(a) + 2) }')"; c="${_OB_ORDERED%%$'\n'*}"
    own="$(_vr_totals "$c")"
    if [ -z "$own" ]; then _OB_SH_FAIL="$_OB_SH_FAIL shell(${c##*/}: NO OPEN TOTALS, end it with 'Open totals P1: n · P2: n')"
    elif [ "${own%% *}" = 0 ]; then own="$(_ob_tie "$c")"; [ -z "$own" ] || _OB_SH_NOTE="$_OB_SH_NOTE shell(${c##*/} was read$own)"
    elif at="$(_ob_stale "$1" "$c" look)"; then
      _OB_SH_STALE="$_OB_SH_STALE shell(${c##*/} has OPEN P1 ${own%% *}, valid-at ${at%%+*}, $(cut -d+ -f2 <<<"$at") model/theme commit(s) since)"
    else _OB_SH_FAIL="$_OB_SH_FAIL shell(${c##*/}: OPEN P1 ${own%% *} — $_OB_CLOSE_HOW; or --waive look/shell --reason \"...\"$(_ob_tie "$c"))"; fi
  done
}

# THE SIGN-IN PAGE. theme/web/login.html is a static file, not a model page, so a LOOK scoped to
# `(documents 'Page '<Module>)` never reached it: it stayed the stock Atlas template in all four
# field builds (SampleAppA's report even named "the login page's stock image"). When the file
# exists the look scope gets a unit for it, shot signed out at 1280 and 390.
# _ob_login_units <root> → "unit<TAB>file" per sign-in page: theme.login for the single-app
# layouts (root, app/), <App>.theme.login per apps/<App>/.
_ob_login_na() {  # <units> — the line that says out loud that a change to an existing app does not owe the sign-in page
  [ -z "$1" ] || printf 'Obligation look         SIGN-IN PAGE N/A — %snot owed when changing an existing app: it was there before; a change to it is proven by its CR row\n' "$1"
}
_ob_login_units() {
  local root="$1" f a
  for f in "$root/theme/web/login.html" "$root/app/theme/web/login.html"; do
    [ -s "$f" ] && { printf 'theme.login\t%s\n' "$f"; break; }
  done
  for f in "$root"/apps/*/theme/web/login.html; do
    [ -s "$f" ] || continue
    a="${f%/theme/web/login.html}"; a="${a##*/}"
    printf '%s.theme.login\t%s\n' "$a" "$f"
  done
}

# _ob_login_stock <login.html> → prints which stock markers remain and returns 0 while the page is
# still the stock Atlas template. Markers taken from the real stock file (captured from
# ham-build-sampleappa@fc288f6, byte-identical in all four field builds; golden copy in
# tests/wave2/fixtures/login-stock/): the template itself, its `loginpage-image` block when no
# theme stylesheet restyles it (the stock picture), and `logo.png` when that file is still the
# stock "mx" logo.
_OB_LOGIN_STOCK_SHA="8fbcf6d8c90f0c736297dd58b678b16fcb3f8301a820aa9c0287a994d2305c0e"
_OB_LOGO_STOCK_SHA="afed788afa393742354fb035d1f6d81c6659bb6d6b5ec904953eda787b4887a9"
_ob_sha256() { { sha256sum "$1" 2>/dev/null || shasum -a 256 "$1" 2>/dev/null; } | awk '{print $1; exit}'; }
_ob_login_stock() {
  local f="$1" d why=""
  d="$(dirname "$f")"
  if [ "$(_ob_sha256 "$f")" = "$_OB_LOGIN_STOCK_SHA" ]; then
    printf 'the unedited stock template'; return 0
  fi
  # The restyle may live in an inline <style> of login.html, any stylesheet under theme/web/ (sub-
  # folders too), or a project themesource/<module>/web/ (the Atlas modules themselves excluded).
  if grep -q 'class="loginpage-image"' "$f" 2>/dev/null \
     && ! grep -qE '\.loginpage-image' "$f" 2>/dev/null \
     && ! grep -rqs --include='*.scss' --include='*.css' 'loginpage-image' "$d" \
     && ! { [ -d "$d/../../themesource" ] && [ -n "$(find "$d/../../themesource" -path '*/web/*' \( -name '*.scss' -o -name '*.css' \) \
              ! -path '*/themesource/atlas_*' -exec grep -ls 'loginpage-image' {} + 2>/dev/null)" ]; }; then
    why="stock Atlas image (loginpage-image, not restyled in login.html, theme/web or a project themesource module)"
  fi
  if grep -qE 'src="(\./)?logo\.png"' "$f" 2>/dev/null && [ -s "$d/logo.png" ] \
     && [ "$(_ob_sha256 "$d/logo.png")" = "$_OB_LOGO_STOCK_SHA" ]; then
    why="${why:+$why, }stock \"mx\" logo.png"
  fi
  [ -n "$why" ] || return 1
  printf '%s' "$why"; return 0
}

# _ob_model_work <root> → 0 when the project shows work: a .scm or .mdl under scripts/ (scripts/<module>/ too), any file under
# mdlsource/, an exec row in docs/BUILD-LOG.md, a row in GATE-LOG.tsv other than `baseline` (whatever its result; `-` and an id
# without a digit count), or a test result; the three layouts. Shared with gate-check.sh's kickoff_not_begun.
# NOT seen: work that exists only as commits to the .mpr. Reading the model here would cost every run.
_ob_model_work() {
  local t g
  for t in "$1" "$1/app" "$1"/apps/*; do
    # any entry first, by glob: an empty scripts/ (every new project) starts no process
    for g in "$t"/scripts/*; do break; done
    [ -e "$g" ] && [ -n "$(find -H "$t/scripts" -type f \( -name '*.scm' -o -name '*.mdl' \) -print -quit 2>/dev/null)" ] && return 0
    [ -d "$t/mdlsource" ] && [ -n "$(find -H "$t/mdlsource" -type f ! -name '.*' -print -quit 2>/dev/null)" ] && return 0
    [ -s "$t/tests/results.jsonl" ] && return 0
    [ -s "$t/docs/progress/GATE-LOG.tsv" ] && awk -F'\t' '$1 != "time" && NF > 1 && $2 != "baseline" { hit = 1; exit } END { exit !hit }' \
      "$t/docs/progress/GATE-LOG.tsv" 2>/dev/null && return 0
    [ -s "$t/docs/BUILD-LOG.md" ] && grep -qE "$_OB_EXEC_ROW" "$t/docs/BUILD-LOG.md" 2>/dev/null && return 0
  done
  return 1
}
# _ob_login_untouched <root> <login.html> <current rank> <register> → 0 when the page is the shipped template byte for byte AND
# nothing was built yet: no model work (above), Stage 5 (_ob_build_evidence), no review report, and no adoption or
# stage waiver, which say the app was there before. Then it is "nothing there yet" (PENDING). An edited page that still shows
# stock parts, or any work in the app, keeps the FAIL.
_ob_login_untouched() {
  local g
  [ "$(_ob_sha256 "$2")" = "$_OB_LOGIN_STOCK_SHA" ] || return 1
  _ob_register_norm "$4"
  case $'\n'"$_OB_REG_NORM" in *$'\n'"adopted at stage"$'\t'*|*$'\n'"waived stage"*) return 1 ;; esac
  ! _ob_model_work "$1" || return 1
  for g in "$1"/design/ui-reviews/ui-review-*.html "$1"/app/design/ui-reviews/ui-review-*.html; do
    [ ! -f "$g" ] || return 1
  done
  ! _ob_build_evidence "$3" >/dev/null
}

# _ob_login_shots <unit> <report> → 0 when the report cites the sign-in page at 1280 AND 390:
#   PROOF-OF-LOOK: theme.login@1280 = shots/.../login-1280.png   (the width in the name or the file)
_ob_login_shots() {
  local unit="$1" hit="$2" cites
  cites="$(tr -d '\r' < "$hit" | grep -oE "PROOF-OF-LOOK:[[:space:]]*${unit//./\\.}[^=<]*=[[:space:]]*[^<>[:space:]]+")"
  grep -q '1280' <<<"$cites" && grep -q '390' <<<"$cites"
}

# THE MODULE BRIEF (round 4). Stage 4 owes the FIRST module's brief; the rest are written just in
# time. In 3 of 4 field builds only the first one was ever written (SampleAppA 1 of 6,
# SampleAppB 1 of 6, Purchase Requests 1 of 2; SampleAppE 5 of 5), and the QA's worst findings
# (no four-eyes approval, operators writing status, swap integrity) sat in exactly the modules with
# no brief. The brief now holds what nothing else does: validation, golden-path data effects, the
# folder plan and build steps (access lives in the plan, journeys in TEST-PLAN.md).
# _ob_brief_file <root> <Module> → the brief that discharges the module: its module-brief.md, else
# the build plan when it carries a `## Module brief — <Module>` section.
_ob_brief_file() {
  local root="$1" m="$2" f
  for f in "$root/architecture/modules/$m/module-brief.md" "$root/app/architecture/modules/$m/module-brief.md"; do
    [ -s "$f" ] && { printf '%s' "$f"; return 0; }
  done
  for f in "$root/architecture/build-plan.md" "$root/app/architecture/build-plan.md"; do
    [ -s "$f" ] && grep -qE "^#+[[:space:]]+Module brief[[:space:]]+(—|–|-|:)[[:space:]]*$m([^A-Za-z0-9_]|$)" "$f" \
      && { printf '%s' "$f"; return 0; }
  done
  return 1
}
# _ob_brief_ready <file> <Module> → prints "k of n" ticked; returns 0 when ready. The Ready-check
# section (module-brief.md's template) ends at the next heading or code fence. An unticked box is
# accepted only on the Build steps item (continuation lines included; briefs written before lean-2
# name the since-cut `mendixcli-pack.sh` there): every captured field brief left that one box open.
_ob_brief_ready() {
  local f="$1" m="$2" out
  out="$(tr -d '\r' < "$f" | awk -v m="$m" '
    { lc = tolower($0) }
    lc ~ /^#+[[:space:]]+module brief/ { inb = ($0 ~ ("[^A-Za-z0-9_]" m "([^A-Za-z0-9_]|$)")) }
    lc ~ /^#+[[:space:]]+ready-check/ { if (!seen_brief || inb) { on = 1; next } }
    function close_item() { if (item) { if (tick) k++; else if (txt ~ /mendixcli-pack\.sh/ || txt ~ /^[^a-z]*build steps/) waived++; else open++ } item = 0 }
    on && (/^#/ || /^```/) { close_item(); on = 0 }
    on && /^[[:space:]]*[-*][[:space:]]*\[[ xX]\]/ {
      close_item(); item = 1; n++; tick = ($0 ~ /\[[xX]\]/); txt = lc; sub(/^[[:space:]]*[-*][[:space:]]*\[[ xX]\][[:space:]]*/, "", txt); next }
    # A continuation line (indented, no box) belongs to the item above it: the template puts the
    # the (since-cut) pack script name on the second line of the Build steps item.
    on && item && /^[[:space:]]+[^[:space:]-]/ { txt = txt " " lc; next }
    on && item && !/^[[:space:]]+/ { close_item() }
    lc ~ /^#+[[:space:]]+module brief/ { seen_brief = 1 }
    END { close_item(); printf "%d %d %d %d", k, n, waived, open }')"
  set -- $out
  [ "${2:-0}" -gt 0 ] || { printf 'no Ready-check boxes'; return 1; }
  printf '%s of %s Ready-check boxes ticked%s' "$1" "$2" "$([ "$3" -gt 0 ] && printf ' (Build steps box open)')"
  [ "$4" -eq 0 ]
}
# _ob_module_applied <root> <Module> → prints the scripts that wrote the module (row scripts that
# name it as a word), oldest-added first; nothing when no model row was applied.
_ob_module_applied() {
  local root="$1" m="$2" t
  for t in "$root" "$root/app" "$root"/apps/*; do
    [ -d "$t/scripts" ] || continue
    grep -lw -- "$m" "$t"/scripts/*.scm 2>/dev/null
  done
  return 0
}

# _ob_scm_modules <root> → the modules the project's row scripts (scripts/*.scm) create or give a domain:
# `(create-module! 'M)`, `(add-entity! 'M …)`, `(domain M`. Not any `(<form>! 'M.Name`: a row that sets a
# Marketplace constant or grants a Marketplace page (`(set-constant! 'Email_Connector.Host …)`,
# `(grant! 'SAML20.Login …)`) does not make that module the build's (independent review of f1e3d570:
# false BUILT WITHOUT A BRIEF FAULT). Upstream #896 reads mdlsource/*.mdl
# through BUILD-LOG.md; this route has neither. Template and Marketplace modules are left out (upstream's
# list): writing a demo user or a home page there does not make them the build's modules.
# Golden input: the scripts/ folders of sampleappa, purchase-requests and sampleappe (2026-12).
_OB_TEMPLATE_MODULES='System|Administration|Atlas_Core|Atlas_Web_Content|Atlas_UI_Resources|MxModelReflection|CommunityCommons|Encryption|NanoflowCommons|WebActions|DeepLink|MxTest|StyleGallery|MyFirstModule|DataWidgets|FeedbackModule'
_ob_scm_modules() {
  local root="$1" t
  for t in "$root" "$root/app" "$root"/apps/*; do
    [ -d "$t/scripts" ] || continue
    cat "$t"/scripts/*.scm 2>/dev/null
  done | sed 's/;.*//' | grep -oE "\((create-module!|add-entity!)[[:space:]]+'[A-Za-z_][A-Za-z0-9_]*|\(domain[[:space:]]+[A-Za-z_][A-Za-z0-9_]*" \
    | sed -E "s/^\(((create-module!|add-entity!)[[:space:]]+'|domain[[:space:]]+)//" \
    | grep -vxE "$_OB_TEMPLATE_MODULES" \
    | LC_ALL=C sort -u
  return 0
}

# _ob_written_modules <root> → the modules this build has written or run, one per line: row scripts, their pages (or the
# floor's), a verify run, a --module journeys run ("all" = every module). Call after _ob_scm_pages.
_ob_written_modules() {
  local root="$1" t
  { _ob_scm_modules "$root"
    printf '%s\n%s\n' "$(printf '%s\n' "$_OB_SCM_PAGES" | cut -d. -f1)" "$_OB_BUILT_MODS"
    for t in "$root/.claude/loop/verify"/*/; do [ -d "$t" ] && basename "$t"; done
    for t in "$root/tests/results.jsonl" "$root/app/tests/results.jsonl"; do
      [ -s "$t" ] && sed -n 's/.*"module_run" *: *"\([^"]*\)".*/\1/p' "$t"
    done
  } | sed '/^$/d' | LC_ALL=C sort -u
  return 0
}

# ── the forward check ───────────────────────────────────────────────────────
# mxtk_obligations_report <project-dir> [register-path]
# Prints one line per obligation. Sets MXTK_OB_STATUS to the worst verdict seen.
mxtk_obligations_report() {
  local root="$1" reg
  case "$root" in [!/.]*=*) [ ! -d "./$root" ] || root="./$root" ;; esac   # awk reads the operand a=b/PROJECT.md as an assignment, and waits for stdin
  reg="${2:-$root/PROJECT.md}"
  MXTK_OB_STATUS="PASS"; MXTK_OB_LINES=""
  # Counts for the run summary. The verdict lines are printed here, far above the
  # summary a reader actually quotes; without these the summary said "0 need
  # attention" over three passes nobody had performed.
  MXTK_OB_LOOK_OK=""; MXTK_OB_LOOK_READ=""   # look: " <Module> ..." reviewed or waived, and 1 once the row was judged (gate-check's Stage 5)
  MXTK_OB_N_PENDING=0; MXTK_OB_N_FAULT=0; MXTK_OB_N_FAIL=0
  # Round 4: what is still open, for gate-check's RELEASE CANDIDATE line ("<row> <VERDICT>" per row
  # that is PENDING (STALE included), FAULT, FAIL or NOT YET DUE), and the structural wireframe
  # divergences nobody fixed or accepted, for its Stage 5 module close.
  MXTK_OB_OPEN=""; MXTK_OB_DIVERGE=""; MXTK_OB_FINAL_NYD=""; MXTK_OB_RESUME_NYD=""; MXTK_OB_ACCEPT=""

  # Rows whose scope could not be counted, for gate-check's small-app hand-over line. Not in MXTK_OB_OPEN: a full build's
  # Stage 6 line reads that one.
  MXTK_OB_UNMEASURED=""

  if [ ! -f "$OBLIGATIONS_TSV" ]; then
    MXTK_OB_UNMEASURED="must-haves"
    # The table is the thing this check IS. Missing table is a fault in the check, and it says so
    # rather than printing a clean sheet — the exact failure mode the table exists to retire.
    printf 'Obligations: FAULT — %s not found; no pass was checked (this is the checker failing, not the project)\n' \
      "$OBLIGATIONS_TSV"
    MXTK_OB_STATUS="FAULT"; return 0
  fi

  # A-la-carte: no register and no module briefs means no pipeline. Say "does not apply" out loud
  # rather than printing nothing; silence is the failure mode this whole file exists to remove.
  if [ ! -f "$reg" ] && [ ! -d "$root/architecture/modules" ]; then
    printf 'Obligations: N/A — no PROJECT.md and no architecture/modules/; this is not a pipeline project (skills/existing-app-assurance.md)\n'
    return 0
  fi

  local adopted; adopted="$(_ob_adopted_stage "$reg" || true)"
  local adopted_rank=0
  [ -n "$adopted" ] && adopted_rank="$(_ob_rank "$adopted")"

  # Entry mode, in the manifest's tokens, via artifact-check.sh's own reader (see the source line
  # at the top). Unknown or absent = every row owed; reader missing = every row owed, never N/A.
  local mode=""
  if command -v _art_entry_mode >/dev/null 2>&1; then
    mode="$(_art_entry_mode "$reg" 2>/dev/null || true)"
  fi

  local current; current="$(_ob_current_stage "$reg")"
  local current_rank=99
  [ -n "$current" ] && current_rank="$(_ob_rank "$current")"

  _OB_MEMO=$'\n'; _OB_LIST_K=""; _OB_AT_CACHE=""; _OB_SHALLOW=""
  _ob_look_facts "$root"
  local modules; modules="$(_ob_modules "$root")"
  # The floor (see _ob_built_pages): an empty planned scope falls back to the built one.
  local floor=0 floor_fault_counted=0 build_ev=""
  if [ -z "$modules" ]; then
    _ob_built_scope "$root" "$mode"
    if [ -n "$_OB_BUILT_MODS" ]; then modules="$_OB_BUILT_MODS"; floor=1
    # existing-app-change never takes the FAULT: its sources are this change's own writes, so
    # "none found" is a measured zero for the change, and page-scope.sh would not be the remedy.
    elif [ "$_OB_BUILT_MPR" = 1 ] && [ "$mode" != "existing-app-change" ]; then
      build_ev="$(_ob_build_evidence "$current_rank" || true)"
    fi
  fi
  # HAM KIT (#40): a module the row scripts gave a page is owed whatever was planned; _ob_modules only
  # sees briefs. No page scripts, or every page module planned: nothing changes.
  local unplanned="" unplanned_said="" page_mods
  _ob_scm_pages "$root"
  if [ -n "$_OB_SCM_PAGES" ] && [ "$floor" = 0 ]; then
    page_mods="$(printf '%s\n' "$_OB_SCM_PAGES" | cut -d. -f1 | LC_ALL=C sort -u)"
    unplanned="$(printf '%s\n' "$page_mods" | grep -vxF -- "$modules" || true)"
    [ -n "$unplanned" ] && modules="$(printf '%s\n%s\n' "$modules" "$unplanned" | LC_ALL=C sort -u)"
  fi
  # What the count cannot see, on the line that rests on it.
  local unseen="a page applied without a script (through MCP) is not seen here" unread=""
  [ -n "$_OB_SCM_UNRES" ] && unread="the script computes the module, name or type of: $_OB_SCM_UNRES"
  [ -n "$_OB_SCM_SUB" ] && unread="${unread:+$unread; }only scripts/*.scm is read, page statements also in: $(printf '%s\n' "$_OB_SCM_SUB" | _ob_first 10)"
  # existing-app-change never takes the FAULT (above): the NOTE line says what was not read.
  [ -z "$modules" ] && [ -n "$_OB_SCM_UNRES" ] && [ "$mode" != "existing-app-change" ] && build_ev="create-page! with a module the script computes: $_OB_SCM_UNRES"
  local ob performer scope match artifact denom degradable from_stage skill reason
  local _ob_fh=""   # format-hint ids owed by a FAULT (#821 point 1, bin/lib/format-hints.sh)

  # Stage limit (#583): rows owed from a stage AFTER the one asked about are not evaluated —
  # they cannot change the requested stage's verdict, and each one walks every module's
  # reports. gate-check.sh exports MXTK_ROWS_UPTO (a stage token); unset = every row.
  local limit_rank=99 skipped_n=0 from_rank
  [ -n "${MXTK_ROWS_UPTO:-}" ] && limit_rank="$(_ob_rank "$MXTK_ROWS_UPTO")"

  local modes owed od_mark od_neg login_na=""
  while IFS=$'\t' read -r ob performer scope match artifact denom degradable from_stage skill modes owed; do
    case "$ob" in ''|'#'*|obligation) continue ;; esac

    # _ob_rank inline: it was a command substitution (a fork) three times per row.
    case "$from_stage" in P|p) from_rank=0 ;; [0-7]) from_rank=$(( from_stage + 1 )) ;; *) from_rank=99 ;; esac
    if [ "$from_rank" -gt "$limit_rank" ]; then skipped_n=$((skipped_n+1)); continue; fi

    # Entry mode (column 10): a row the declared mode does not owe is said out loud, never PASS.
    if [ -n "$mode" ] && [ -n "$modes" ]; then
      case ",$modes," in
        *",$mode,"*) ;;
        *) printf 'Obligation %-10s N/A — not owed (entry mode %s; row modes: %s) (%s)\n' "$ob" "$mode" "$modes" "$skill"
           continue ;;
      esac
    fi

    if [ "$from_rank" -lt "$adopted_rank" ]; then
      printf 'Obligation %-10s ADOPTED — project joined at stage %s, above this pass'"'"'s stage %s (%s)\n' \
        "$ob" "$adopted" "$from_stage" "$skill"
      continue
    fi

    # On demand (column 11): not required, so no mark is no verdict. One case still counts, as it did before: a current,
    # complete mark that itself records a failure falls through to the reading below and prints FAIL. A stale or partial
    # one is only mentioned (never the words PENDING, FAULT or FAIL: bin/status.sh reads those as owed).
    local ob_note=""
    if [ "$owed" = on-demand ] && ! _ob_required "$reg" "$ob"; then
      od_mark=""; od_neg=""
      if [ "$scope" = project ] && [ "$from_rank" -le "$current_rank" ] && ! _ob_waiver "$reg" "$ob" project >/dev/null; then
        od_mark="$(_ob_find "$root" "$match" "$artifact" "-" | head -1)"
        [ -n "$od_mark" ] && od_neg="$(_ob_negative_verdict "$ob" "$od_mark")"
      fi
      case "$od_neg" in FAIL:*) ;; *) od_neg="" ;; esac
      if [ -z "$od_neg" ] || ! _ob_has_denominator "$od_mark" || _ob_denom_shortfall "$od_mark" "$ob" >/dev/null || _ob_stale "$root" "$od_mark" "$ob" >/dev/null; then
        printf 'Obligation %-10s ON DEMAND — not required%s (%s)\n' "$ob" \
          "${od_neg:+; an older or partial run in $artifact recorded $(printf '%s' "${od_neg#FAIL:}" | sed 's/FAIL/failed/g')}" "$skill"
        continue
      fi
    fi

    if [ "$ob" = independent-check ] && ! _ob_check_bound "$reg" && ! _ob_waiver "$reg" "$ob" project >/dev/null; then
      od_mark="$root/$artifact"
      if [ ! -s "$od_mark" ] || ! _ob_has_denominator "$od_mark" || _ob_denom_shortfall "$od_mark" "$ob" >/dev/null; then
        printf 'Obligation %-10s ADVISORY — not checked (completely) by someone outside the build; shown, not counted. `Independent check: bound` in PROJECT.md makes it owed (%s)\n' "$ob" "$skill"
        continue
      fi
    fi

    # Not yet due: final-look ONLY, the one row that by definition runs last. Every other row
    # keeps its verdict whatever the readout says — an early stale FAIL holds the derived
    # readout back while the build goes on, and a general rule would hide owed passes behind it
    # (review of #321).
    # demo-coverage (2026-12-16) is the second such row: it is run on the release package, so it is due at Stage 6 only.
    # integrity (2026-12-21) is the third: the data-integrity pack runs on the final build (skills/data-integrity-pack.md).
    # resume (#44) does not wait for the readout once a Stage 6 close file exists: the build was closed, and an
    # earlier stage left red keeps the readout at 5 for good, so the empty handoff was never named.
    if { [ "$ob" = "final-look" ] || [ "$ob" = "demo-coverage" ] || [ "$ob" = "integrity" ] \
         || { [ "$ob" = "resume" ] && [ ! -s "$root/docs/progress/STAGE6-CLOSE.md" ]; }; } && [ "$from_rank" -gt "$current_rank" ]; then
      if [ "${MXTK_OB_DEFER_FINAL:-}" = 1 ]; then
        # gate-check re-reads this row once its own stage gates have run (MXTK_OB_FINAL_NYD).
        printf 'Obligation %-10s NOT YET DUE by the register'"'"'s Current stage (%s) — re-read below against this run'"'"'s stage gates (%s)\n' \
          "$ob" "${current:-unreadable}" "$skill"
      else
        printf 'Obligation %-10s NOT YET DUE — owed from stage %s; the register'"'"'s Current stage is %s (%s)\n' \
          "$ob" "$from_stage" "$current" "$skill"
      fi
      MXTK_OB_FINAL_NYD=1; [ "$ob" = "resume" ] && MXTK_OB_RESUME_NYD=1
      _ob_waiver "$reg" "$ob" project >/dev/null || MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }$ob NOT-YET-DUE"
      continue
    fi

    # resume (#44): the handoff the next session reads first. Presence proves nothing, init-project.sh writes the
    # file, so the scaffold's own sentence (resume-template.sh) is the test. No file: the project removed it, which
    # the template allows. A stage the register does not say, on a project with no row script yet, is no close.
    if [ "$ob" = "resume" ]; then
      local rf="$root/$artifact" rw=""
      if rw="$(_ob_waiver "$reg" "$ob" project)"; then
        printf 'Obligation %-10s WAIVED — %s (%s)\n' "$ob" "$rw" "$skill"
      elif [ ! -f "$rf" ]; then
        printf 'Obligation %-10s N/A — no %s in this project (%s)\n' "$ob" "$artifact" "$skill"
      elif [ -s "$rf" ] && ! grep -q 'No session has closed the loop in this project yet' "$rf"; then
        printf 'Obligation %-10s PASS — %s was written by a session (%s)\n' "$ob" "$artifact" "$skill"
      elif [ "$current_rank" = 99 ] && [ -z "$(ls "$root"/scripts/*.scm "$root"/app/scripts/*.scm "$root"/apps/*/scripts/*.scm 2>/dev/null | head -1)" ]; then
        printf 'Obligation %-10s NOT YET DUE — owed from stage %s; no row script exists yet (%s)\n' "$ob" "$from_stage" "$skill"
      else
        printf 'Obligation %-10s PENDING — %s is still the empty scaffold: the next session starts with no handoff. Overwrite it at close: where we are, next actions, open items (%s)\n' "$ob" "$artifact" "$skill"
        MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1)); [ "$MXTK_OB_STATUS" = "PASS" ] && MXTK_OB_STATUS="PENDING"
        MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }$ob PENDING"
      fi
      continue
    fi

    # acceptance: judged per criterion, not per mark file (bin/lib/acceptance-check.sh holds the rule).
    if [ "$ob" = "acceptance" ]; then
      if ! type mxtk_acceptance_row >/dev/null 2>&1; then
        printf 'Obligation %-10s FAULT — bin/lib/acceptance-check.sh is missing: cannot evaluate, which is not a pass (%s)\n' "$ob" "$skill"
        MXTK_AC_VERDICT=FAULT; MXTK_AC_FAIL=""
      else
        _ob_register_norm "$reg"
        mxtk_acceptance_row "$root" "$_OB_REG_NORM" "$(_ob_written_modules "$root")" "$skill" "$(_ob_current_stage "$reg")"
      fi
      case "$MXTK_AC_VERDICT" in
        FAIL)    MXTK_OB_N_FAIL=$((MXTK_OB_N_FAIL+1)); MXTK_OB_STATUS="FAIL"; MXTK_OB_ACCEPT="$MXTK_AC_FAIL" ;;
        FAULT)   MXTK_OB_N_FAULT=$((MXTK_OB_N_FAULT+1)); MXTK_OB_STATUS="FAULT" ;;
        PENDING) MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1)); [ "$MXTK_OB_STATUS" = "PASS" ] && MXTK_OB_STATUS="PENDING" ;;
        *) continue ;;
      esac
      MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }$ob $MXTK_AC_VERDICT"
      continue
    fi

    # prototype-look with no wireframes at all: nothing was designed to look at, so N/A — a Stage 5+
    # project with no UI must not carry an owed pass it cannot perform. Wireframes but no assembled
    # prototype is OWED, not N/A (round 4): all four field builds drew wireframes, none assembled
    # them, the row read N/A, and the wireframes themselves were never judged.
    # Supplied prototypes come first (#42): their page map is owed whatever else was drawn; with the map there
    # and nothing assembled, the row is the LOOK over the supplied files (Step 2a.5), with no PROTOTYPE-SHA to state.
    local sup="" sup_only=0
    if [ "$ob" = "prototype-look" ]; then
      sup="$(_ob_supplied_protos "$root")"
      if [ -n "$sup" ] && ! _ob_waiver "$reg" "$ob" page-map >/dev/null; then
        _ob_page_map "$root"
        if [ "$_OB_PM_SUP" -eq 0 ] || [ -n "$_OB_PM_BAD" ]; then
          printf 'Obligation %-10s PENDING — supplied prototypes in %s, %s; NOT DONE: page-map — they are the design target: one row <Page><TAB><path> per page in design/wireframes/PAGE-MAP.tsv (design-artifacts.md Step 2a), or --waive prototype-look/page-map --reason "..." (%s)\n' \
            "$ob" "$sup" "$( [ -n "$_OB_PM_BAD" ] && printf 'PAGE-MAP.tsv rows with no such file:%s' "$_OB_PM_BAD" || printf 'no page mapped to them')" "$skill"
          MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1)); [ "$MXTK_OB_STATUS" = "PASS" ] && MXTK_OB_STATUS="PENDING"
          MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }$ob PENDING"
          continue
        fi
        printf 'Obligation %-10s   PAGE MAP: %s (%s)\n' "$ob" "$(_ob_proto_mapped "$root")" "$skill"
        [ -s "$root/design/prototype.html" ] || [ -s "$root/app/design/prototype.html" ] || sup_only=1
      fi
    fi
    if [ "$ob" = "prototype-look" ] && [ "$sup_only" = 0 ] && [ ! -s "$root/design/prototype.html" ] && [ ! -s "$root/app/design/prototype.html" ]; then
      if _ob_has_wireframes "$root" && ! _ob_waiver "$reg" "$ob" project >/dev/null; then
        printf 'Obligation %-10s PENDING — 0 of 1 discharged; NOT DONE: project — design/wireframes/ holds wireframes but no design/prototype.html was assembled: run node project-bin/assemble-prototype.js design, then LOOK at it (design-artifacts.md Step 3d) — owner: %s-agent, governed by %s\n' \
          "$ob" "$performer" "$skill"
        MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1)); [ "$MXTK_OB_STATUS" = "PASS" ] && MXTK_OB_STATUS="PENDING"
        MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }$ob PENDING"
      elif _ob_has_wireframes "$root"; then
        printf 'Obligation %-10s WAIVED — %s (%s)\n' "$ob" "$(_ob_waiver "$reg" "$ob" project)" "$skill"
      else
        printf 'Obligation %-10s N/A — no wireframes under design/wireframes/ and no design/prototype.html (%s)\n' "$ob" "$skill"
      fi
      continue
    fi

    local units
    case "$scope" in
      module)  units="$modules"
               # brief (upstream #896): also every module a row script wrote, briefed or not; a module
               # with no architecture/modules/<M>/ directory was otherwise never owed one.
               # A page put in a template module owes its LOOK, not a brief for that module.
               [ "$ob" = brief ] && units="$(printf '%s\n%s\n%s\n' "$(_ob_modules "$root")" \
                 "$(printf '%s\n' "$modules" | grep -vxE "$_OB_TEMPLATE_MODULES")" "$(_ob_scm_modules "$root")" | sed '/^$/d' | LC_ALL=C sort -u)"
               # The sign-in page joins the LOOK scope (round 4): one unit per theme/web/login.html. Not when changing
               # an existing app: its sign-in page was there before the change (skills/existing-app-change.md).
               local _ob_login=""
               if [ "$ob" = "look" ]; then
                 _ob_login="$(_ob_login_units "$root")"
                 if [ "$mode" = "existing-app-change" ]; then [ -z "$_ob_login" ] || login_na="$(printf '%s\n' "$_ob_login" | cut -f1 | tr '\n' ' ')"
                 elif [ -n "$_ob_login" ]; then units="$units"$'\n'"$(printf '%s\n' "$_ob_login" | cut -f1)"; fi
               fi ;;
      cluster) units="$scope"
               # No cluster of one (L10): gate-check's closing-rows rule and brd-to-build-plan.md owe a coherence
               # row from two modules up. A mark that exists, or a waiver, is read as before; 0 modules counted
               # is "could not count", so it stays owed.
               local n_mod; n_mod="$(printf '%s\n%s\n' "$modules" "$(_ob_scm_modules "$root")" | sed '/^$/d' | LC_ALL=C sort -u | wc -l | tr -d ' ')"
               if [ "$n_mod" = 1 ] && [ ! -s "$root/$artifact" ] && ! _ob_waiver "$reg" "$ob" cluster >/dev/null; then
                 printf 'Obligation %-10s N/A — one module (%s): owed from two modules up (%s)\n' "$ob" "$(printf '%s\n%s\n' "$modules" "$(_ob_scm_modules "$root")" | sed '/^$/d' | head -1)" "$skill"
                 continue
               fi ;;
      project) units="$scope" ;;
      *) printf 'Obligation %-10s FAULT — unknown scope "%s" in %s\n' "$ob" "$scope" "$OBLIGATIONS_TSV"
         MXTK_OB_STATUS="FAULT"; continue ;;
    esac

    if [ -z "$units" ]; then
      [ "$ob" != look ] || _ob_shell_check "$root" "$reg"
      if [ "$ob" = look ] && [ -n "$_OB_SH_FAIL$_OB_SH_STALE" ]; then
        # "no module has been opened" is parsed by bin/status.sh, as below.
        local sh_v=PENDING; [ -n "$_OB_SH_FAIL" ] && sh_v=FAIL
        printf 'Obligation %-10s %s — no module has been opened for work yet, but the shell report is open:%s%s (%s)\n' "$ob" "$sh_v" "$_OB_SH_FAIL" "$_OB_SH_STALE" "$skill"
        if [ "$sh_v" = FAIL ]; then MXTK_OB_STATUS="FAIL"; MXTK_OB_N_FAIL=$((MXTK_OB_N_FAIL+1))
        else MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1)); [ "$MXTK_OB_STATUS" = "PASS" ] && MXTK_OB_STATUS="PENDING"; fi
        MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }$ob $sh_v"
      elif [ "$scope" = "module" ] && [ -n "$build_ev" ] && reason="$(_ob_waiver "$reg" "$ob" -)"; then
        printf 'Obligation %-10s WAIVED — %s (%s)\n' "$ob" "$reason" "$skill"
      elif [ "$scope" = "module" ] && [ -n "$build_ev" ]; then
        # The model has been built on (build_ev) and nothing could count its pages: "could not
        # measure" is FAULT, never "0 pages built". Counted once for all module rows, not per row.
        printf 'Obligation %-10s FAULT — no module brief or verify run, and the built pages could not be counted (no readable create-page! in scripts/*.scm, no look ledger, no page statements in *.mdl, no .claude/loop/page-scope.json) though the model has been built on (%s); write architecture/modules/<Module>/module-brief.md for each module that holds pages, or --waive the row (%s)\n' "$ob" "$build_ev" "$skill"
        [ "$ob" != must-haves ] || _ob_must_haves_advisory "$reg" >/dev/null || MXTK_OB_UNMEASURED="must-haves"
        if [ "$floor_fault_counted" = 0 ]; then
          MXTK_OB_STATUS="FAULT"; MXTK_OB_N_FAULT=$((MXTK_OB_N_FAULT+1)); floor_fault_counted=1
        fi
      elif [ "$scope" = "module" ] && [ "$mode" = "existing-app-change" ]; then
        # Not PASS: an edit to a page that was there leaves no brief and no create-page!, so this row cannot see it.
        printf 'Obligation %-10s N/A — no module has been opened for work by a brief or a new page; edits to existing pages are not counted here, their proof is the CR row and the baseline (skills/existing-app-change.md; %s)\n' "$ob" "$skill"
        [ "$ob" != look ] || _ob_login_na "$login_na"
      else
        # "no module has been opened" is parsed by bin/status.sh (MOD_OPENED): keep that phrase.
        printf 'Obligation %-10s PASS — no module has been opened for work yet; nothing owed (%s)\n' "$ob" "$skill"
        if [ -z "$unplanned_said" ] && [ "$_OB_BUILT_MPR" = 1 ]; then
          unplanned_said=1; printf 'Obligation %-10s   NOTE — counted from briefs and scripts: %s%s\n' "$ob" "$unseen" "${unread:+; $unread}"
        fi
      fi
      if [ -n "$unread" ] && [ -z "$unplanned_said" ]; then
        unplanned_said=1; printf 'Obligation %-10s   NOTE — page(s) not counted: %s\n' "$ob" "$unread"
      fi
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
    [ "$ob" = "prototype-look" ] && [ "$sup_only" = 0 ] && needs_proto=1
    [ "$ob" = look ] && MXTK_OB_LOOK_READ=1
    local total=0 done_n=0 waived_n=0 failed="" incomplete="" noctl="" negv pending="" faulted="" stale="" noproof="" unstamped="" noproto="" norun="" nomap="" nomap_all="" kshort="" why="" u hit="" reason stale_at proof_why candidates c newest=""
    local foreign="" oldnote="" totnote="" tienote="" undnote="" skipnote="" skipped held own fw
    local short="" assumed_acc="" nosec="" is_login=0 login_file="" nologin="" newlogin="" nowfm="" wfm_n=0 wfm_m=0 diverge="" brief_note="" bf rdy applied
    [ "$match" != names ] || _ob_sorted "$root" "$artifact"   # here, not in the $( ) below: then it is kept
    while IFS= read -r u; do
      [ -n "$u" ] || continue
      total=$((total+1))
      if reason="$(_ob_waiver "$reg" "$ob" "$u")"; then
        waived_n=$((waived_n+1)); [ "$ob" = look ] && MXTK_OB_LOOK_OK="$MXTK_OB_LOOK_OK $u"; continue
      fi
      # brief (round 4): a module-brief.md, or a `## Module brief — <M>` section in the build plan,
      # with its Ready-check ticked. No brief while row scripts already wrote the module = FAULT:
      # the module was built without its validation rules, data effects and build steps.
      if [ "$ob" = "brief" ]; then
        applied="$(_ob_module_applied "$root" "$u")"
        if bf="$(_ob_brief_file "$root" "$u")"; then
          # Written after the build began? A note, not a verdict: a late brief still carries the access
          # table and the test plan (SampleAppE's four later briefs say "written after the build").
          if [ -n "$applied" ] && [ "${bf##*/}" = module-brief.md ] && git -C "$root" rev-parse --git-dir >/dev/null 2>&1; then
            local _bt _at _f
            _bt="$(git -C "$root" log --diff-filter=A --format=%ct -1 -- "${bf#"$root"/}" 2>/dev/null)"
            _at=""
            for _f in $applied; do
              _f="$(git -C "$root" log --diff-filter=A --format=%ct -- "${_f#"$root"/}" 2>/dev/null | tail -1)"
              [ -n "$_f" ] && { [ -z "$_at" ] || [ "$_f" -lt "$_at" ]; } && _at="$_f"
            done
            [ -n "$_bt" ] && [ -n "$_at" ] && [ "$_bt" -gt "$_at" ] && brief_note="$brief_note $u"
          fi
          if rdy="$(_ob_brief_ready "$bf" "$u")"; then
            done_n=$((done_n+1))
          else
            pending="$pending $u"; incomplete="$incomplete $u($rdy)"
          fi
        elif [ -n "$applied" ]; then
          faulted="$faulted $u($(printf '%s\n' "$applied" | wc -l | tr -d ' ') row script(s) applied, no brief)"
        else
          pending="$pending $u"
        fi
        continue
      fi
      # The sign-in page unit: FAIL while it is still the stock Atlas template, whatever a report says.
      is_login=0; login_file=""
      if [ "$ob" = "look" ] && [ -n "$_ob_login" ]; then
        login_file="$(printf '%s\n' "$_ob_login" | awk -F'\t' -v u="$u" '$1==u {print $2; exit}')"
        if [ -n "$login_file" ]; then
          is_login=1
          if why="$(_ob_login_stock "$login_file")"; then
            if [ -z "$modules$build_ev" ] && _ob_login_untouched "$root" "$login_file" "$current_rank" "$reg"; then
              pending="$pending $u"
              newlogin="$newlogin $u(${login_file#"$root"/})"
              continue
            fi
            failed="$failed $u(${login_file#"$root"/} is still the stock Atlas sign-in page: $why — brand it, then shoot it signed out at 1280 and 390 into a ui-review report; or --waive look/$u --reason \"...\")"
            continue
          fi
        fi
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
      if [ "$ob" = look ] && [ "$is_login" = 0 ] && [ -n "$hit" ]; then
        candidates=""; own=""
        while IFS= read -r c; do
          if _ob_report_new "$root" "$c" && _ob_look_foreign "$root" "$reg" "$c" "$u" "$modules"; then
            [ -n "$own" ] || own=" $u(${c##*/}: $_OB_FW)"
          else candidates="$candidates${candidates:+$'\n'}$c"; fi
        done <<< "$hit"
        [ -n "$candidates" ] || foreign="$foreign$own"
      fi
      case "$ob" in look|final-look) _ob_order "$candidates"; candidates="$_OB_ORDERED" ;; esac
      hit=""; newest=""; skipped=""   # skipped: "<report><TAB><why>" per report passed over, newest first
      while IFS= read -r c; do
        [ -n "$c" ] || continue
        [ -n "$newest" ] || newest="$c"
        if [ "$denom" = "yes" ] && ! _ob_memo _ob_has_denominator "$c"; then skipped="$skipped$c"$'\t'"no 'N of M' in its headline"$'\n'; continue; fi
        # skeleton keeps its own reading of N < M (INCOMPLETE, _ob_negative_verdict).
        if [ "$denom" = "yes" ] && [ "$ob" != skeleton ] && _ob_memo _ob_denom_shortfall "$c" "$ob"; then skipped="$skipped$c"$'\t'"$_OB_V"$'\n'; continue; fi
        if [ "$ob" = "journeys" ] && ! _ob_journeys_ran "$c"; then continue; fi
        if [ "$needs_stamp" = 1 ] && ! _ob_has_stamp "$c"; then skipped="$skipped$c"$'\t'"no VALID AT"$'\n'; continue; fi
        if [ "$needs_proto" = 1 ] && [ -z "$(_ob_proto_stamp "$c")" ]; then continue; fi
        if [ "$needs_proto" = 1 ] && _ob_proto_stale "$root" "$c" >/dev/null; then continue; fi
        if [ "$is_look" = 1 ] && _ob_memo _ob_look_proof_broken "$root" "$c"; then skipped="$skipped$c"$'\t'"$_OB_V"$'\n'; continue; fi
        if [ "$is_login" = 1 ] && ! _ob_login_shots "$u" "$c"; then continue; fi
        # A look that closed clean has no expiry (2026-12-25): one LOOK per module at build time; what changes later is
        # the final LOOK's. One with open findings is owed again once the model moved (below).
        if [ "$ob" != look ] && _ob_stale "$root" "$c" "$ob" >/dev/null; then skipped="$skipped$c"$'\t'"the model or theme moved on since its VALID AT"$'\n'; continue; fi
        hit="$c"; break
      done <<< "$candidates"
      # A newer report that was passed over for its form, with an open P1: the older one must not close the row over it.
      # Not a final look that only expired: the one read is valid at a later commit.
      held=0
      if [ -n "$hit" ] && [ -n "$skipped" ] && [ "$is_login" = 0 ] && command -v _vr_totals >/dev/null 2>&1; then
        case "$ob" in look|final-look)
          while IFS=$'\t' read -r c why; do
            case "$why" in ''|"the model or theme moved on"*) continue ;; esac
            _ob_memo _vr_totals "$c" && own="${_OB_V%% *}" && [ "$own" -gt 0 ] 2>/dev/null || continue
            why="${c##*/} has OPEN P1 $own and was skipped: $why"
            if _ob_report_new "$root" "$c"; then
              held=1
              if stale_at="$(_ob_stale "$root" "$c" "$ob")"; then
                pending="$pending $u"; stale="$stale $u($why; valid-at ${stale_at%%+*}, $(cut -d+ -f2 <<<"$stale_at") model/theme commit(s) since)"
              else failed="$failed $u($why; the older ${hit##*/} does not close it — repair it (a missing shot: commit the file or take it again); the P1: $_OB_CLOSE_HOW)"; fi
            elif [ "$ob" = final-look ] || ! _ob_look_foreign "$root" "$reg" "$c" "$u" "$modules"; then
              skipnote="$skipnote $u($why; the older ${hit##*/} was read)"
            else continue; fi
            break
          done <<< "$skipped" ;;
        esac
      fi
      [ "$held" = 0 ] || continue
      if [ "$ob" = look ] && [ "$is_login" = 0 ] && [ -n "$hit" ]; then
        if ! _ob_report_new "$root" "$hit"; then
          if _ob_look_foreign "$root" "$reg" "$hit" "$u" "$modules"; then
            own=""; fw="$_OB_FW"
            while IFS= read -r c; do
              [ -n "$c" ] && ! _ob_look_foreign "$root" "$reg" "$c" "$u" "$modules" || continue
              own="$(_vr_totals "$c" 2>/dev/null)"; own="${own%% *}"
              [ "${own:-0}" -gt 0 ] 2>/dev/null && own="; its own ${c##*/} has OPEN P1 $own" || own=""
              break
            done <<< "$candidates"
            oldnote="$oldnote $u(${hit##*/}: $fw$own)"
          fi
        elif _ob_look_cites "$hit" "$u" && _ob_look_skipped "$root" "$reg" "$hit" "$u" && [ -n "$_OB_SK" ]; then oldnote="$oldnote $u(${hit##*/}: it does not cover$_OB_SK)"; fi
      elif [ "$ob" = final-look ] && [ -n "$hit" ] && command -v _vr_totals >/dev/null 2>&1; then
        own="$(_vr_totals "$hit")"
        if [ -z "$own" ]; then totnote="${hit##*/} has no 'Open totals P1: n · P2: n' line, so an open P1 in it is not seen here"
        elif [ "${own%% *}" -gt 0 ] 2>/dev/null; then
          if _ob_report_new "$root" "$hit"; then
            failed="$failed $u(${hit##*/}: OPEN P1 ${own%% *} — $_OB_CLOSE_HOW$(_ob_tie "$hit"))"
            continue
          fi
          if [ "$_OB_UNDATED" = 1 ]; then undnote=" ${hit##*/} has OPEN P1 ${own%% *}"
          else totnote="${hit##*/} has OPEN P1 ${own%% *}; not held, because it is dated before $_OB_COVER_SINCE"; fi
        else own="$(_ob_tie "$hit")"; [ -z "$own" ] || tienote=" ${hit##*/} was read$own"
        fi
      fi

      # HAM KIT: a recorded journeys run in tests/results.jsonl discharges the journeys obligation.
      # Per module: the TEST-PLAN.md Module column maps test ids to modules (field round 2).
      if [ -z "$hit" ] && [ "$ob" = "journeys" ] && [ -s "$root/tests/results.jsonl" ]; then
        if why="$(_ob_journeys_results_ran "$root" "$u")"; then
          hit="$root/tests/results.jsonl"
        elif [ -z "$newest" ]; then
          case "$why" in
            short:*) kshort="$kshort $u(${why#short: })" ;;
            planned*|"no TEST-PLAN row"*) nomap="$nomap $u($why)" ;;
            *) nomap="$nomap $u"; nomap_all=" — $why" ;;   # plan-level: said once, not per module
          esac
        fi
      fi
      if [ -n "$hit" ]; then
        if negv="$(_ob_negative_verdict "$ob" "$hit")"; then
          # Present and states a negative verdict itself: not discharged (#835, #836).
          case "$negv" in
            FAIL:*)       failed="$failed $u(${negv#FAIL:})" ;;
            INCOMPLETE:*) pending="$pending $u"; incomplete="$incomplete $u(${negv#INCOMPLETE:})" ;;
          esac
        elif [ "$ob" = "look" ] && [ "$is_login" = 0 ] && _ob_wfm_any "$root" "$reg" "$hit" "$candidates" "$u" \
             && { [ -n "$_OB_WFM_BAD" ] || [ -n "$_OB_WFM_NOMARK" ] || [ -n "$_OB_VR_BAD" ]; }; then
          # The report looked and recorded a structural divergence (or recorded no yardstick verdict):
          # not discharged, whatever severity the prose gave it (module-review.md 4d, WIREFRAME-MATCH).
          # Built past since (the fix is in, or the page changed): owed again, as before, not FAIL.
          if stale_at="$(_ob_stale "$root" "$hit" look)"; then
            pending="$pending $u"
            stale="$stale $u(valid-at ${stale_at%%+*}, $(cut -d+ -f2 <<<"$stale_at") model/theme commit(s) since, newest $(_ob_commit_name "$root" "${stale_at##*+}"))"
            continue
          fi
          wfm_n=$((wfm_n+_OB_WFM_N)); wfm_m=$((wfm_m+_OB_WFM_M)); assumed_acc="$assumed_acc$_OB_WFM_ASSUMED"; nosec="$nosec$_OB_WFM_NOSEC"
          if [ -n "$_OB_WFM_BAD" ]; then
            failed="$failed $u(structural divergence from the wireframe:$_OB_WFM_BAD)"
            diverge="$diverge$_OB_WFM_BAD"
          fi
          [ -n "$_OB_VR_BAD" ] && failed="$failed $u(visual round, bin/lib/visual-round.sh:${_OB_VR_BAD%;}$(_ob_tie "$hit"))"
          [ -n "$_OB_WFM_NOMARK" ] && nowfm="$nowfm$_OB_WFM_NOMARK"
        elif [ "$ob" = look ] && [ "$is_login" = 0 ] && _ob_report_new "$root" "$hit" && command -v _vr_totals >/dev/null 2>&1 \
             && own="$(_vr_totals "$hit")" && [ "${own%% *}" -gt 0 ] 2>/dev/null; then
          # Without wireframes the visual round above reads nothing, and an open P1 closed the module.
          if stale_at="$(_ob_stale "$root" "$hit" look)"; then
            pending="$pending $u"; stale="$stale $u(${hit##*/} has OPEN P1 ${own%% *}, valid-at ${stale_at%%+*}, $(cut -d+ -f2 <<<"$stale_at") model/theme commit(s) since)"
          else failed="$failed $u(${hit##*/}: OPEN P1 ${own%% *} — $_OB_CLOSE_HOW$(_ob_tie "$hit"))"; fi
        else
          [ "$ob" = "look" ] && [ "$is_login" = 0 ] && [ "$_OB_WFM_M" -gt 0 ] 2>/dev/null \
            && { wfm_n=$((wfm_n+_OB_WFM_N)); wfm_m=$((wfm_m+_OB_WFM_M)); assumed_acc="$assumed_acc$_OB_WFM_ASSUMED"; nosec="$nosec$_OB_WFM_NOSEC"; }
          if [ "$ob" = look ] && [ "$is_login" = 0 ]; then
            own="$(_ob_tie "$hit")"; [ -z "$own" ] || tienote="$tienote $u(${hit##*/} was read$own)"
            _ob_report_new "$root" "$hit" || [ "$_OB_UNDATED" = 0 ] || ! command -v _vr_totals >/dev/null 2>&1 || {
              own="$(_vr_totals "$hit")"; [ "${own%% *}" -gt 0 ] 2>/dev/null && undnote="$undnote $u(${hit##*/} has OPEN P1 ${own%% *})"; }
          fi
          [ "$ob" = integrity ] && ob_note="$(_ob_integrity_note "$hit")"
          done_n=$((done_n+1)); [ "$ob" = look ] && MXTK_OB_LOOK_OK="$MXTK_OB_LOOK_OK $u"
          # HAM KIT: tests/results.jsonl has no positive-control row; the control check reads summary.tsv only.
          [ "$ob" = "journeys" ] && [ "${hit##*/}" != results.jsonl ] && _ob_control_unrecorded "$hit" && noctl="$noctl $u"
        fi
      elif [ -z "$newest" ]; then
        pending="$pending $u"
        [ "$is_login" = 1 ] && nologin="$nologin $u"
      # Nothing qualified: report why the NEWEST one failed. It is the report the author most
      # recently wrote and the one they will go and fix, so naming an older file's problem
      # would send them to the wrong place.
      elif [ "$denom" = "yes" ] && ! _ob_has_denominator "$newest"; then
        faulted="$faulted $u"
      elif [ "$denom" = "yes" ] && [ "$ob" != skeleton ] && why="$(_ob_denom_shortfall "$newest" "$ob")"; then
        # integrity: the shortfall is read before the negative verdict, so a real failed case would hide behind it.
        if [ "$ob" = integrity ] && grep -q '^fail: ' "$newest" 2>/dev/null; then
          why="$why; and $(grep -c '^fail: ' "$newest" | tr -d ' ') FAIL, first: $(grep -m1 '^fail: ' "$newest" | cut -c7-110)"
        fi
        [ "$ob" = integrity ] && grep -q '^stopped: ' "$newest" 2>/dev/null && why="$why; the run stopped before its end: $(grep -m1 '^stopped: ' "$newest" | tr -d '\r' | cut -c10-250)"
        # independent-check counts moments of the build: short is "still to come", not a broken mark. More done than there are is one.
        if [ "$ob" = independent-check ] && [[ "$why" != *exceeds* ]]; then pending="$pending $u"; incomplete="$incomplete $why"
        else short="$short $u($why)"; fi
      elif [ "$needs_stamp" = 1 ] && ! _ob_has_stamp "$newest"; then
        unstamped="$unstamped $u"
      elif [ "$needs_proto" = 1 ] && [ -z "$(_ob_proto_stamp "$newest")" ]; then
        noproto="$noproto $u"
      elif [ "$needs_proto" = 1 ] && stale_at="$(_ob_proto_stale "$root" "$newest")"; then
        # The prototype was re-assembled after the LOOK: the user would click a page nobody looked at.
        pending="$pending $u"
        stale="$stale $u(prototype-sha ${stale_at:0:12} is not the current design/prototype.html)"
      elif [ "$is_look" = 1 ] && proof_why="$(_ob_look_proof_broken "$root" "$newest")"; then
        # A LOOK whose screenshots cannot be verified is a CSS review — treated as no report.
        noproof="$noproof $u($proof_why)"
      elif [ "$is_login" = 1 ] && ! _ob_login_shots "$u" "$newest"; then
        # A report names the sign-in page but shows no signed-out shot of it at both widths.
        pending="$pending $u"; nologin="$nologin $u"
      elif [ "$ob" = "journeys" ] && ! _ob_journeys_ran "$newest"; then
        # verify-module.sh ran but the journeys did not (#709): owed, with the reason on its own line.
        pending="$pending $u"
        norun="$norun $u"
      elif [ "$ob" != look ] && stale_at="$(_ob_stale "$root" "$newest" "$ob")"; then
        # A stamped mark the model has been built past is not a mark — the pass is owed again.
        pending="$pending $u"
        case "$ob" in final-look) _ob_what="model/theme" ;; *) _ob_what="model" ;; esac
        stale="$stale $u(valid-at ${stale_at%%+*}, $(cut -d+ -f2 <<<"$stale_at") $_ob_what commit(s) since, newest $(_ob_commit_name "$root" "${stale_at##*+}"))"
      else
        pending="$pending $u"
      fi
    done <<< "$units"
    # The yardstick is the Stage 3 set, whatever the reports say (bin/lib/visual-round.sh, frozen).
    # A wireframe whose module's look is waived is not owed (its module by the WIREFRAME-MATCH lines;
    # one no report ties to a module is owed unless every look unit is waived).
    if [ "$ob" = look ] && command -v _vr_frozen_changes >/dev/null 2>&1 && _vrc="$(_vr_frozen_changes "$root" "$reg")"; then
      local _vrk="" _it _vm
      for _it in ${_vrc#*:}; do
        _vm="$(_vr_wf_module "$root" "${_it%%(*}")"
        if [ -n "$_vm" ]; then _ob_waiver "$reg" look "$_vm" >/dev/null && continue
        elif [ "$total" -gt 0 ] && [ "$waived_n" -ge "$total" ]; then continue; fi
        _vrk="$_vrk $_it"
      done
      [ -n "$_vrk" ] && failed="$failed wireframes(WIREFRAME CHANGED AFTER SIGN-OFF vs ${_vrc%%:*}:$_vrk — a CR-<n> commit with its register row, or 'Wireframe change <Page>: <reason> — CONFIRMED')"
    fi

    if [ "$ob" = look ]; then
      _ob_shell_check "$root" "$reg"; failed="$failed$_OB_SH_FAIL"; stale="$stale$_OB_SH_STALE"
      [ -n "$_OB_SH_STALE" ] && pending="$pending shell"; tienote="$tienote$_OB_SH_NOTE"
    fi

    local scoped=$((total - waived_n)) tail="" _ob_v=""
    [ "$waived_n" -gt 0 ] && tail=" ($waived_n waived)"
    local advisory=""
    if [ "$ob" = "must-haves" ] && { [ -n "$pending" ] || [ -n "$faulted" ]; } \
       && advisory="$(_ob_must_haves_advisory "$reg")"; then
      # Reported, not counted: the module list stays visible, the pending total does not move.
      printf 'Obligation %-10s ADVISORY — %d of %d discharged%s; NOT DONE:%s%s — register: Must-haves: %s (%s)\n' \
        "$ob" "$done_n" "$scoped" "$tail" "$pending" "${faulted:+; NO DENOMINATOR:$faulted}" "$advisory" "$skill"
    elif [ -n "$failed" ]; then
      printf 'Obligation %-10s FAIL — %d of %d discharged%s; THE MARK SAYS NO:%s — present and wrong, not absent (%s)\n' \
        "$ob" "$done_n" "$scoped" "$tail" "$failed" "$skill"
      MXTK_OB_STATUS="FAIL"; MXTK_OB_N_FAIL=$((MXTK_OB_N_FAIL+1)); _ob_v=FAIL
      # Other units still owed must not vanish behind the FAIL.
      if [ -n "$pending" ]; then
        printf 'Obligation %-10s   ALSO NOT DONE:%s\n' "$ob" "$pending"
        MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1))
      fi
    elif [ -n "$faulted" ] || [ -n "$noproof" ] || [ -n "$unstamped" ] || [ -n "$noproto" ] || [ -n "$nowfm" ] || [ -n "$short" ]; then
      local why_bits=""
      if [ "$ob" = "brief" ]; then
        [ -n "$faulted" ] && why_bits="BUILT WITHOUT A BRIEF:$faulted — write architecture/modules/<Module>/module-brief.md (skills/module-brief.md), or a '## Module brief — <Module>' section of build-plan.md: its validation rules, golden-path data effects and build steps are what the build reads"
      else
        [ -n "$faulted" ] && why_bits="NO DENOMINATOR:$faulted — a pass that cannot say what it covered has not covered it"
      fi
      [ -n "$short" ] && why_bits="${why_bits:+$why_bits; }DENOMINATOR SHORT:$short — the first N of M the mark states must be M of M, or list each missing item as a 'NOT DONE: <reason>' line (upstream #898)"
      [ -n "$nowfm" ] && why_bits="${why_bits:+$why_bits; }NO WIREFRAME-MATCH:$nowfm — the project has wireframes; each looked-at page owes one line 'WIREFRAME-MATCH: <Module>.<Page> = match (sections N of N) | diverges: <what> | no wireframe' (module-review.md 4d)"
      [ -n "$unstamped" ] && why_bits="${why_bits:+$why_bits; }NO VALID AT:$unstamped — an unstamped final LOOK can never go stale, so it is treated as no report (stamp it with the commit it was true at)"
      [ -n "$noproto" ] && why_bits="${why_bits:+$why_bits; }NO PROTOTYPE-SHA:$noproto — a prototype LOOK must name the assembled page it looked at (copy the sha256 assemble-prototype.js prints)"
      [ -n "$noproof" ] && why_bits="${why_bits:+$why_bits; }NO PROOF-OF-LOOK — a visual verdict with no verifiable screenshot is a CSS review, treated as no report"
      printf 'Obligation %-10s FAULT — %d of %d discharged%s; %s (%s)\n' \
        "$ob" "$done_n" "$scoped" "$tail" "$why_bits" "$skill"
      MXTK_OB_STATUS="FAULT"; MXTK_OB_N_FAULT=$((MXTK_OB_N_FAULT+1)); _ob_v=FAULT
      # Units still owed must not vanish behind the FAULT either (SampleAppE read "0 of 10" naming none).
      if [ -n "$pending" ]; then
        printf 'Obligation %-10s   ALSO NOT DONE:%s\n' "$ob" "$pending"
        MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1))
      fi
      # The whole accepted report shape, once per run (#821 point 1, bin/lib/format-hints.sh): a
      # prototype LOOK took five gate runs to learn one requirement at a time.
      # Printed after the obligation lines (below), not between a row and its detail lines.
      case "$ob" in
        prototype-look) _ob_fh="$_ob_fh prototype-look" ;;
        look|final-look) _ob_fh="$_ob_fh look-report" ;;
      esac
    elif [ -n "$pending" ]; then
      printf 'Obligation %-10s PENDING — %d of %d discharged%s; NOT DONE:%s — owner: %s-agent, governed by %s\n' \
        "$ob" "$done_n" "$scoped" "$tail" "$pending" "$performer" "$skill"
      MXTK_OB_N_PENDING=$((MXTK_OB_N_PENDING+1)); _ob_v=PENDING
      [ -n "$stale" ] && _ob_v=STALE
      [ "$MXTK_OB_STATUS" = "PASS" ] && MXTK_OB_STATUS="PENDING"
    else
      printf 'Obligation %-10s PASS — %d of %d discharged%s (%s)\n' "$ob" "$done_n" "$scoped" "$tail$ob_note" "$skill"
    fi
    # The floor's denominator, under whichever verdict won: what the scope was taken from.
    if [ "$floor" = 1 ] && [ "$scope" = "module" ]; then
      printf 'Obligation %-10s   OWED BY WHAT WAS BUILT: %s, %d of %d module(s) discharged — no module brief or verify run exists, so the scope is the modules that hold pages (source: %s)\n' \
        "$ob" "$_OB_BUILT_SUMMARY" "$done_n" "$scoped" "$_OB_BUILT_SRC"
    fi
    # The pages themselves, by name, once per run (#40): under the first module row.
    if [ "$scope" = module ] && [ -z "$unplanned_said" ]; then
      unplanned_said=1
      if [ "$floor" = 1 ]; then
        printf 'Obligation %-10s   PAGES: %s (%s)\n' "$ob" "$(printf '%s\n' "$_OB_BUILT_PAGES" | _ob_first 40)" "$unseen"
      elif [ -n "$unplanned" ]; then
        # A template module's page (Administration.Account_Overview) owes the module rows, never a brief.
        local un_own un_tpl
        un_own="$(printf '%s\n' "$unplanned" | grep -vxE "$_OB_TEMPLATE_MODULES" || true)"
        un_tpl="$(printf '%s\n' "$unplanned" | grep -xE "$_OB_TEMPLATE_MODULES" || true)"
        [ -n "$un_own" ] && printf 'Obligation %-10s   PAGES WITHOUT A MODULE BRIEF: %s — created by scripts/*.scm in a module with no architecture/modules/<Module>/ folder, so it owes every module row: write its brief (skills/module-brief.md), or --waive <row>/<Module> --reason "..." (%s)\n' \
          "$ob" "$(_ob_pages_in "$_OB_SCM_PAGES" "$un_own" | _ob_first 40)" "$unseen"
        [ -n "$un_tpl" ] && printf 'Obligation %-10s   PAGES IN A TEMPLATE MODULE: %s — created by scripts/*.scm: LOOK/journeys owed; no brief owed; or --waive <row>/<Module> --reason "..." (%s)\n' \
          "$ob" "$(_ob_pages_in "$_OB_SCM_PAGES" "$un_tpl" | _ob_first 40)" "$unseen"
      fi
      [ -n "$unread" ] && printf 'Obligation %-10s   NOTE — page(s) not counted: %s\n' "$ob" "$unread"
    fi
    # Printed under whichever verdict won: a stale unit is counted in NOT DONE above, and this
    # line says WHY it is owed again rather than letting it read as never-reviewed.
    if [ -n "$stale" ] && [ "$needs_proto" = 1 ]; then
      printf 'Obligation %-10s   STALE:%s — the prototype was re-assembled after the LOOK; look again (design-artifacts.md Step 3d)\n' \
        "$ob" "$stale"
    elif [ -n "$stale" ] && [ "$ob" = look ]; then
      printf 'Obligation %-10s   STALE:%s — the report left findings open and the model or the app theme changed after it; LOOK again at those pages (module-review.md stage 5)\n' \
        "$ob" "$stale"
    elif [ -n "$stale" ] && [ "$is_look" = 1 ]; then
      printf 'Obligation %-10s   STALE:%s — the model or the app theme changed after the report; LOOK again at what the change touched, with a re-run line in STAGE6-CLOSE.md that says so (LOOK <page>, or LOOK none: <why>; build-judge.md "The release chain runs once")\n' \
        "$ob" "$stale"
    elif [ -n "$stale" ]; then
      printf 'Obligation %-10s   STALE:%s — the model was built past the report; re-run the pass (module-review.md stage 5, VALID AT)\n' \
        "$ob" "$stale"
    fi
    if [ "$ob" = "brief" ]; then
      [ -n "$incomplete" ] && printf 'Obligation %-10s   READY-CHECK OPEN:%s — tick every box, or fix what it names; only the Build steps box may stay open (%s)\n' \
        "$ob" "$incomplete" "$skill"
      [ -n "$brief_note" ] && printf 'Obligation %-10s   NOTE — brief first committed after the module'"'"'s first row script:%s (written after the build began; not a verdict)\n' \
        "$ob" "$brief_note"
    elif [ "$ob" = "independent-check" ]; then
      [ -n "$incomplete" ] && printf 'Obligation %-10s   MOMENTS DONE:%s — see "The three moments"; one that will never run is a NOT DONE: <reason> line (%s)\n' \
        "$ob" "$incomplete" "$skill"
    elif [ "$ob" = "integrity" ]; then
      case "$incomplete" in
        "") ;;
        *"invariants asserted or waived"*) printf 'Obligation %-10s   INCOMPLETE:%s — every BRD invariant owes an assertion; 0 invariants is a Stage 2 gap, not a pass (%s)\n' "$ob" "$incomplete" "$skill" ;;
        *) printf 'Obligation %-10s   INCOMPLETE:%s — see docs/progress/integrity.txt (%s)\n' "$ob" "$incomplete" "$skill" ;;
      esac
    else
      [ -n "$incomplete" ] && printf 'Obligation %-10s   INCOMPLETE:%s — the proof states fewer rows proven than rows owed; a skeleton with a NOT RUN row is not proven (%s)\n' \
        "$ob" "$incomplete" "$skill"
    fi
    [ -n "$foreign" ] && printf 'Obligation %-10s   NOT THIS MODULE'"'"'S REVIEW:%s — name a report after its module (ui-review-<date>-<Module>.html), or cover all its pages; a module without pages: --waive look/<Module> --reason "no pages" (module-review.md stage 5)\n' "$ob" "$foreign"
    [ -n "$oldnote" ] && printf 'Obligation %-10s   NOTE — counted, but not a full review of the module:%s — not held; the next LOOK needs one (from %s only a report with the module in its name, or one that cites all its pages, counts)\n' "$ob" "$oldnote" "$_OB_COVER_SINCE"
    [ -n "$totnote" ] && printf 'Obligation %-10s   NOTE — %s\n' "$ob" "$totnote"
    [ -n "$tienote" ] && printf 'Obligation %-10s   NOTE —%s\n' "$ob" "$tienote"
    [ -n "$skipnote" ] && printf 'Obligation %-10s   NOTE —%s — not held, because the skipped report is from before %s or has no date a shallow clone can read\n' "$ob" "$skipnote" "$_OB_COVER_SINCE"
    [ -n "$undnote" ] && printf 'Obligation %-10s   NOTE —%s — not held: the report has no date in its name and a shallow clone cannot tell its age; a full clone may say FAIL (fetch the whole history, or put the date in the name)\n' "$ob" "$undnote"
    if [ "$ob" = "look" ]; then
      # The wireframe denominator (round 4): N of M looked-at pages match, have no wireframe, or
      # carry an accepted divergence. Said whenever any report wrote the marks.
      [ "$wfm_m" -gt 0 ] && printf 'Obligation %-10s   WIREFRAME: %d of %d looked-at page(s) match or are accepted (WIREFRAME-MATCH lines, module-review.md 4d)\n' \
        "$ob" "$wfm_n" "$wfm_m"
      [ -n "$nosec" ] && printf 'Obligation %-10s   NOTE: `match` without its section count:%s — go through the wireframe section by section and write `match (sections 7 of 7)` (module-review.md 4d)\n' "$ob" "$nosec"
      [ -n "$diverge" ] && printf 'Obligation %-10s   DIVERGES FROM WIREFRAME:%s — structural; blocks the module close until a later pass says match, or PROJECT.md carries '"'"'Accepted divergence <Module>/<Page>: <reason>'"'"' (CONFIRMED; ASSUMED under Interview mode: auto)\n' \
        "$ob" "$diverge"
      [ -n "$failed" ] && [ -n "$nowfm" ] && printf 'Obligation %-10s   NO WIREFRAME-MATCH:%s — each looked-at page owes one WIREFRAME-MATCH line (module-review.md 4d)\n' "$ob" "$nowfm"
      MXTK_OB_DIVERGE="$MXTK_OB_DIVERGE$diverge"
      # An ASSUMED acceptance (auto mode) releases the module close, not the release: a person has to
      # confirm it, so it stays open for the RELEASE CANDIDATE line (review of 88b8de28).
      if [ -n "$assumed_acc" ]; then
        printf 'Obligation %-10s   ACCEPTED DIVERGENCE AWAITING A PERSON:%s — ASSUMED under auto mode; the module may close, nothing ships until a person writes CONFIRMED on the register line\n' "$ob" "$assumed_acc"
        MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }accepted divergence awaiting a person:$assumed_acc"
      fi
    fi
    [ "$ob" != look ] || _ob_login_na "$login_na"
    [ -n "$newlogin" ] && printf 'Obligation %-10s   SIGN-IN PAGE NOT STARTED:%s — still the template a new app comes with, and no build row, gate run or test result found. Once the build begins this is a FAIL until the page is branded (module-review.md 4a)\n' "$ob" "$newlogin"
    [ -n "$nologin" ] && printf 'Obligation %-10s   SIGN-IN PAGE OWED:%s — shoot theme/web/login.html signed out at 1280 and 390 and cite PROOF-OF-LOOK: <unit>@1280 = … and <unit>@390 = … in a ui-review-*.html report (a final-look report does not count; module-review.md 4a)\n' "$ob" "$nologin"
    [ -n "$failed" ] && [ -n "$short" ] && printf 'Obligation %-10s   DENOMINATOR SHORT:%s — M of M, or one NOT DONE: <reason> line per missing item (upstream #898)\n' "$ob" "$short"
    [ -n "$_ob_v" ] && MXTK_OB_OPEN="$MXTK_OB_OPEN${MXTK_OB_OPEN:+, }$ob $_ob_v"
    [ -n "$noctl" ] && printf 'Obligation %-10s   NO CONTROL VERDICT RECORDED:%s — summary.tsv has no positive-control PASS/FINDING row (--quick, or the control rung did not run); the journeys ran, but nothing shows they can fail\n' \
      "$ob" "$noctl"
    [ -n "$norun" ] && printf 'Obligation %-10s   NOT RUN:%s — summary.tsv has no journeys PASS/FINDING row and tests/results.jsonl has no recorded step (runtime down, skipped, or the runner faulted); run the journeys through tests/lib.js with the app up\n' \
      "$ob" "$norun"
    [ -n "$nomap" ] && printf 'Obligation %-10s   NO RUN OF THIS MODULE:%s%s — tests/results.jsonl counts for a module only through a test id the TEST-PLAN.md Module column gives it (mendixcli-build-loop.md, Stage 6)\n' \
      "$ob" "$nomap" "$nomap_all"
    [ -n "$kshort" ] && printf 'Obligation %-10s   MODULE CLOSE SHORT:%s — run node bin/journeys-run.js --module <Module> once at module close: it runs every proof TEST-PLAN.md plans, the ones outside tests/journeys.js too (mendixcli-build-loop.md, Module close)\n' \
      "$ob" "$kshort"
    # prototype-look only: a report with no UX rubric line is warned about. Never part of the verdict; reports
    # written before the rule stay valid.
    if [ "$needs_proto" = 1 ] && [ -n "${hit:-$newest}" ] && ! LC_ALL=C grep -qE "RUBRIC$_OB_RUBRIC_MK:" "${hit:-$newest}" 2>/dev/null; then
      why="${hit:-$newest}"
      printf 'Obligation %-10s   WARN: %s has no "RUBRIC: N of M screens pass" line — score each screen against its brief (design-artifacts.md Step 3d); warn only\n' \
        "$ob" "${why##*/}"
    fi
    [ -n "$noproof" ] && printf 'Obligation %-10s   NO PROOF-OF-LOOK:%s — the pixel rule, made mechanical (module-review.md stage 5, PROOF-OF-LOOK)\n' \
      "$ob" "$noproof"
  done < "$OBLIGATIONS_TSV"
  if [ -n "$_ob_fh" ] && type mxtk_format_hint_once >/dev/null 2>&1; then
    local _h; for _h in $_ob_fh; do mxtk_format_hint_once "$_h"; done
  fi

  if [ "$skipped_n" -gt 0 ]; then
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
