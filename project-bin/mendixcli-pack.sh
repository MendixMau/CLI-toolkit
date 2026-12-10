#!/usr/bin/env bash
# mendixcli-pack.sh — one file with everything a Mendix CLI build helper needs for ONE build step.
# (Ported from the private ham-pack.sh for Mendix CLI 11.16, 2026-11-05.)
#
# WHY. In the first HAM cook-off arm a helper assembled its own context: read the brief, grep,
# read the model one element at a time. Each read is a round trip that re-sends the whole
# conversation. This script does that assembly once, from two sources that each own one fact:
#
#   the module brief's "### Build steps" row   WHAT this step builds and reads (the plan)
#   HAM views, run now on the saved .mpr        WHAT IS: the model as it stands, never a copy
#
# Plus the folder for each document (brief "Document folder plan"), the wireframe for each page,
# the HAM skills to load for the kinds in the step, and the Scheme read script itself, so the helper
# can re-run it through mcp__mendix__read on its own branch.
#
# Read-only. Runs `mendix run-scheme --dry-run` (run-lisp on 11.16) on the saved project. On 11.16 a --check run opens the project
# read-only, so it works while bin/mendix-serve.sh holds it (verified 2026-11-05); never writes the project.
# Model state is the SAVED .mpr: the lead saves after each merge, so this is main as of that save.
#
# Usage:
#   mendixcli-pack.sh <Module> <step>                  # run in the project root; pack to stdout
#   mendixcli-pack.sh <Module> <step> --out FILE
#   mendixcli-pack.sh <Module> <step> --no-model       # skip the HAM run (script still printed)
#
# Env: MENDIX_BIN (else ${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix, else PATH), MENDIX_PROJECT (default ./*.mpr)
#
# Exit: 0 pack complete · 1 pack written, but a Reads element is not in the model
#       · 2 instrument fault (no brief, no row for <step>, no ham, no .mpr, mendix run failed)
#
# Bash 3.2 compatible.

set -u
MODULE="" STEP="" OUT="" MODEL=1
while [ $# -gt 0 ]; do
  case "$1" in
    --out) OUT="$2"; shift 2 ;;
    --no-model) MODEL=0; shift ;;
    -h|--help) sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "mendixcli-pack: unknown flag $1" >&2; exit 2 ;;
    *) if [ -z "$MODULE" ]; then MODULE="$1"; elif [ -z "$STEP" ]; then STEP="$1"; else echo "mendixcli-pack: extra argument $1" >&2; exit 2; fi; shift ;;
  esac
done
[ -n "$MODULE" ] && [ -n "$STEP" ] || { echo "usage: mendixcli-pack.sh <Module> <step> [--out FILE] [--no-model]" >&2; exit 2; }

. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true; HAM=$MENDIX; L=$(mendix_lang 2>/dev/null || echo lisp)
# No brief, no pack, no script (mendixcli-build-loop.md "Before a module's first row"): field round 4,
# packtrack built 5 of 6 modules with no brief and the operator could write status/decision fields (QA B2).
# The brief is architecture/modules/<M>/module-brief.md, else a `## Module brief — <M>` section of the build
# plan (single-module form; the same two forms the gate's brief obligation accepts, bin/lib/obligation-check.sh).
BRIEF=""; BRIEF_LABEL=""
for _b in "architecture/modules/$MODULE/module-brief.md" "app/architecture/modules/$MODULE/module-brief.md"; do
  [ -s "$_b" ] && { BRIEF=$_b; BRIEF_LABEL=$_b; break; }
done
if [ -z "$BRIEF" ]; then
  for _p in architecture/build-plan.md app/architecture/build-plan.md; do
    [ -s "$_p" ] || continue
    _sec=$(tr -d '\r' < "$_p" | awk -v m="$MODULE" '
      function lvl(l) { match(l, /^#+/); return RLENGTH }
      on && /^#+[ \t]/ && lvl($0) <= L { exit }
      !on && tolower($0) ~ /^#+[ \t]+module brief[ \t]+(—|–|-|:)/ && $0 ~ ("[^A-Za-z0-9_]" m "([^A-Za-z0-9_]|$)") { on = 1; L = lvl($0); next }
      on { print }')
    if [ -n "$_sec" ]; then
      BRIEF=$(mktemp "${TMPDIR:-/tmp}/pack-brief.XXXXXX") || exit 2
      trap 'rm -f "$BRIEF"' EXIT
      printf '%s\n' "$_sec" > "$BRIEF"; BRIEF_LABEL="$_p (## Module brief — $MODULE)"; break
    fi
  done
fi
[ -n "$BRIEF" ] || { echo "mendixcli-pack: REFUSED — no module brief for $MODULE: neither architecture/modules/$MODULE/module-brief.md nor a '## Module brief — $MODULE' section in architecture/build-plan.md. Have ba-agent write it per skills/module-brief.md (every Ready-check box ticked, the pack box excepted) before $MODULE's first row; no brief, no script." >&2; exit 2; }
# Unticked Ready-check boxes: named, not refused. The pack's own box is excepted: it can only be ticked
# after a pack ran (as the gate's brief obligation excepts it).
_open=$(awk '/^#+[ \t]+Ready-check/{t=1;next} t&&(/^#/||/^```/){exit} t&&/^[ \t]*[-*][ \t]*\[ \]/ && !/mendixcli-pack\.sh/{sub(/^[ \t]*[-*][ \t]*\[ \] */,"");print "  - " substr($0,1,100)}' "$BRIEF")
[ -n "$_open" ] && printf 'mendixcli-pack: %s Ready-check has unticked box(es); resolve each that touches step %s before building it:\n%s\n' "$BRIEF_LABEL" "$STEP" "$_open" >&2
MPR="${MENDIX_PROJECT:-$(/bin/ls ./*.mpr ./app/*.mpr 2>/dev/null | /usr/bin/head -1)}"
if [ "$MODEL" = 1 ]; then
  [ -x "$HAM" ] || { echo "mendixcli-pack: no mendix at $HAM (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
  [ -n "$MPR" ] && [ -f "$MPR" ] || { echo "mendixcli-pack: no .mpr in $(pwd)" >&2; exit 2; }
fi

# --- the row -------------------------------------------------------------------------------
ROW=$(awk -v s="$STEP" '
  /^#+ Build steps/ {t=1; next}
  t && /^#/ {exit}
  t && /^\|/ { n=split($0,c,"|"); g=c[2]; gsub(/ /,"",g); if (g==s) {print; exit} }' "$BRIEF")
[ -n "$ROW" ] || { echo "mendixcli-pack: no row $STEP in $BRIEF_LABEL Build steps" >&2; exit 2; }
col() { echo "$ROW" | awk -F'|' -v i="$1" '{x=$i; gsub(/^ +| +$/,"",x); print x}'; }
names() { echo "$1" | tr ',' '\n' | sed 's/^ *//;s/ *$//' | grep -v '^—$' | grep -v '^$'; }
BUILDS=$(names "$(col 3)"); READS=$(names "$(col 4)"); EXAMPLE=$(col 5); SLICE=$(col 6)

folder_of() { awk -v n="$1" '/^#+ Document folder plan/{t=1;next} t&&/^#/{exit}
  t && /^\|/ { split($0,c,"|"); d=c[2]; gsub(/ /,"",d); if (d==n) { f=c[3]; gsub(/^ +| +$|`/,"",f); print f; exit } }' "$BRIEF"; }

# --- kinds -> HAM skills (folder decides; no folder = domain/security/resources) -------------
PAGES=0 FLOWS=0 OTHER=0
for n in $BUILDS; do
  f=$(folder_of "$n")
  case "$f" in
    */Pages*|*/Snippets*|*/Layouts*) PAGES=1 ;;
    */Microflows*|*/Services*|*/Nanoflows*) FLOWS=1 ;;
    *) OTHER=1 ;;
  esac
done

emit() {
  echo "# Context pack — $MODULE step $STEP"
  echo
  echo "Generated $(date '+%Y-%m-%d %H:%M') from $BRIEF_LABEL and the saved model. Do not edit; regenerate."
  echo
  echo "## Builds"
  for n in $BUILDS; do f=$(folder_of "$n"); echo "- $n${f:+  →  folder \`$f\`}"; done
  echo
  echo "## Reads (must exist before you start)"
  if [ -n "$READS" ]; then for n in $READS; do echo "- $n"; done; else echo "- none"; fi
  [ -n "$EXAMPLE" ] && [ "$EXAMPLE" != "—" ] && { echo; echo "## Copy the shape of"; echo "- $EXAMPLE (view it in the model state below)"; }
  [ -n "$SLICE" ] && [ "$SLICE" != "—" ] && { echo; echo "## Slice"; echo "- $SLICE"; }

  # Spec rows: table rows whose first column names a built element (definition.md, then the brief
  # minus its plan tables). This is the "why"; the plan tables are already above.
  local shorts="" spec=""
  for n in $BUILDS; do shorts="$shorts ${n#*.}"; done
  for f in "architecture/modules/$MODULE/definition.md" "$BRIEF"; do
    [ -f "$f" ] || continue
    spec="$spec$(awk -v s="$shorts" '
      BEGIN { k=split(s,a," "); for(i=1;i<=k;i++) want[a[i]]=1 }
      /^#+ (Build steps|Document folder plan)/ {skip=1; next}
      /^#/ {skip=0}
      skip || !/^\|/ {next}
      { split($0,c,"|"); h=c[2]; gsub(/\*|`/,"",h); m=split(h,t,/[ ,\/()+]+/);
        for(i=1;i<=m;i++) if (t[i] in want) { print; break } }' "$f" | sed "s|^|$(basename "$f"): |")
"
  done
  spec=$(echo "$spec" | grep -v '^$')
  if [ -n "$spec" ]; then echo; echo "## Spec rows"; echo "$spec" | sed 's/^/- /'; fi

  local wf=""
  for n in $BUILDS; do s=${n#*.}; [ -f "design/wireframes/$s.html" ] && wf="$wf design/wireframes/$s.html"; done
  if [ -n "$wf" ]; then echo; echo "## Wireframes"; for w in $wf; do echo "- $w"; done; fi

  echo
  echo "## Server skills to load (through mcp__mendix__read: (skill 'name)); once per conversation"
  echo "- mendix (always first)"
  [ "$OTHER" = 1 ] && echo "- mendix-domain-model, mendix-security, mendix-resources"
  [ "$FLOWS" = 1 ] && echo "- mendix-microflows, mendix-expressions"
  [ "$PAGES" = 1 ] && echo "- mendix-pages, mendix-ui-design"
  echo "- mendix-project (branch rules: pass project and branch on every call)"

  # The toolkit: $MXTK_ROOT, else beside this script (run from the toolkit), else the PROJECT.md `Toolkit:` path.
  # Installed verbatim (no machine path baked in), so a clone on another machine does not rewrite it (field round 4).
  idioms=""
  for _tk in "${MXTK_ROOT:-}" "$(dirname "$0")/.." "$(sed -n 's/^Toolkit: //p' PROJECT.md 2>/dev/null | head -1 | tr -d '\r' | sed 's/ ([^()]*)[[:space:]]*$//')"; do
    [ -n "$_tk" ] && [ -f "$_tk/skills/mendixcli-idioms.md" ] && { idioms="$_tk/skills/mendixcli-idioms.md"; break; }
  done     # forms agents guess wrong; inlined so every helper has them
  [ -n "$idioms" ] || echo "mendixcli-pack: idioms not found (set MXTK_ROOT to the toolkit clone); pack has no idioms section" >&2
  [ -f "$idioms" ] && { echo; echo "## Mendix CLI idioms (from mendixcli-idioms.md)"; sed -e '1,/^# Mendix CLI idioms/d' "$idioms"; }

  echo
  echo "## Model state script"
  echo "Run as is through the MCP \`read\` tool on your branch to refresh. Output below is from the saved .mpr."
  echo
  echo '```scheme'
  cat "$SCM"
  echo '```'
  if [ "$MODEL" = 1 ]; then
    echo
    echo "## Model state (saved .mpr)"
    echo
    echo '```scheme'
    echo "$STATE"
    echo '```'
  fi
  if [ -n "$MISSING" ]; then
    echo
    echo "## Not found"
    echo "Reads elements not in the saved model. A typo in the brief, or a step that has not been merged yet. Stop and tell the lead."
    for n in $MISSING; do echo "- $n"; done
  fi
}

# --- the Scheme read script ------------------------------------------------------------------
TMPD=$(mktemp -d); SCM="$TMPD/pack.scm"
quoted() { for n in $1; do printf "%s " "$n"; done; }
cat > "$SCM" <<EOF
(import (scheme base) (mendix))
(define (pack-view n)
  (if (not (exists? n))
      (list 'not-found n)
      (let ((t (element-type n)))
        (cond ((eq? t 'Entity) (entity-view n))
              ((eq? t 'Page) (page-view n))
              ((memq t '(Microflow Nanoflow Rule)) (microflow-view n))
              ((eq? t 'Enumeration) (enumeration-view n))
              ((eq? t 'Constant) (constant-view n))
              ((eq? t 'Workflow) (workflow-view n))
              (else (list t n (element n 1)))))))
(list (cons 'builds-already-there
            (let loop ((ns '($(quoted "$BUILDS"))) (acc '()))
              (cond ((null? ns) (reverse acc))
                    ((exists? (car ns)) (loop (cdr ns) (cons (car ns) acc)))
                    (else (loop (cdr ns) acc)))))
      (list 'reads (map pack-view '($(quoted "$READS"))))
      $( [ -n "$EXAMPLE" ] && [ "$EXAMPLE" != "—" ] && echo "(cons 'example (map pack-view '($(quoted "$(names "$EXAMPLE")"))))" ))
EOF

STATE="" MISSING=""
if [ "$MODEL" = 1 ]; then
  STATE=$("$HAM" "run-$L" "$MPR" "$SCM" --dry-run --value --output-limit 72000 --time 120 </dev/null 2>&1) || {
    echo "mendixcli-pack: mendix run failed:" >&2; echo "$STATE" >&2; rm -rf "$TMPD"; exit 2; }
  for n in $READS; do
    echo "$STATE" | grep -q "(not-found $n)" && MISSING="$MISSING $n"
  done
fi

if [ -n "$OUT" ]; then mkdir -p "$(dirname "$OUT")" && emit > "$OUT" || { echo "mendixcli-pack: cannot write $OUT" >&2; rm -rf "$TMPD"; exit 2; }; SZ=$(wc -c < "$OUT"); else emit; SZ="?"; fi
rm -rf "$TMPD"
echo "mendixcli-pack: $MODULE step $STEP — $(echo $BUILDS | wc -w | tr -d ' ') builds, $(echo $READS | wc -w | tr -d ' ') reads, ${SZ} bytes${MISSING:+, NOT FOUND:$MISSING}" >&2
[ -n "$MISSING" ] && exit 1
exit 0
