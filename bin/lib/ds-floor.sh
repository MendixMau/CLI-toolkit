#!/usr/bin/env bash
# ds-floor.sh — the design-system floor at Stage 3: does the design system define the token groups the
# UI kit, the wireframes and the pages draw on? Coverage of groups, never line count.
#
#   bin/lib/ds-floor.sh <design-dir> [<register>]   (design/ or app/design/: ds.css + <style> in design-system.html)
#   exit 0 = every group present, or not owed · 1 = groups missing (printed) · 2 = nothing to read
#
# OWED BY THE SIGN-OFF, NOT THE FILE. A project owes the floor when its Stage 3 is signed off on/after
# DS_FLOOR_SINCE (default 2026-12-16), or not signed off yet. The sign-off date is the earliest date in
# the register's decision rows for Stage 3 or later (`| 3 | … | consentAt: 2026-12-09…`); no dated row
# = Stage 3 is being decided now = owed. A token edited in Stage 5, or an uncommitted ds.css, changes
# nothing about which projects owe it: the file's own date is never read.
#
# FIELD EVIDENCE (Dec 2026, 13 builds measured). The judge rated KYB and SampleAppD UI good; the fast
# builds whose pages ignored their wireframes (X1, EquipmentLoans) had a design system of 51-77 lines.
# Lines are not the point; what was missing was: status colours as fg/bg pairs (X1 had one colour per
# status, so badges were text), and any rule for numbers in a grid (no right-aligned amounts anywhere,
# so every grid read 30000 left-aligned). Measured with this script's groups (colours, status tokens,
# spacing, type, table rules, numeric alignment) on the committed ds.css of 13 builds: kyb, sampleappd,
# sampleappc, pr-lean2, purchase-requests (its Stage 3 file, unchanged since) and purchase-requests-lean
# pass; x1-nobar fails status; x4-lean, x4-lean2, x3-uikit, sampleappa, sampleappe and sampleappb
# fail numeric alignment (tests/wave2/fixtures/ds-floor/CAPTURE.md).
#
# Groups and floors (a token counts by its value or by its use, so a project's own naming is free):
#   colours   >= 8 custom properties whose value is a colour
#   status    >= 6 colour tokens named for a status or tone (success|ok|warn|danger|error|critical|info|
#             status|st-|green|amber|red|orange|yellow|blue): three tones, each a foreground and a background
#   spacing   >= 4 spacing tokens (named space/spacing/s-N/gap, or used in padding/margin/gap)
#   type      >= 4 type-scale tokens (named fs/font-size/text-xs..xl, or used in font-size/font)
#   table     a rule for table/th/td or a grid, and a numeric rule: text-align: right or tabular-nums
#             on a th/td/num/amount/grid/cell selector
set -uo pipefail

DS_FLOOR_SINCE="${MXTK_VISUAL_ROUND_SINCE:-2026-12-16}"

# ds_floor_owed <register> → 0 when the project owes the floor (see the header), 1 when it signed off
# Stage 3 before DS_FLOOR_SINCE. Prints the sign-off date it used, or nothing.
ds_floor_owed() {
  local d
  d="$(tr -d '\r' < "$1" 2>/dev/null | grep -E '^\|[[:space:]]*([Ss]tage[[:space:]]*)?[3-7][[:space:]]*\|' \
       | grep -oE '20[0-9]{2}-[0-9]{2}-[0-9]{2}' | LC_ALL=C sort | head -1)"
  printf '%s' "$d"
  [ -n "$d" ] && [[ "$d" < "$DS_FLOOR_SINCE" ]] && return 1
  return 0
}

ds_floor() {
  local d="$1" css decl defs colour nc ns sp spn ty tyn rules tbl num miss=""
  [ -s "$d/ds.css" ] || [ -s "$d/design-system.html" ] || return 2
  css="$( { cat "$d/ds.css" 2>/dev/null; sed -n '/<style/,/<\/style>/p' "$d/design-system.html" 2>/dev/null; } \
          | tr -d '\r' | tr 'A-Z' 'a-z' | sed 's#/\*[^*]*\*/##g')"
  decl="$(printf '%s\n' "$css" | tr '\n' ' ' | tr ';{}' '\n\n\n')"
  defs="$(printf '%s\n' "$decl" | grep -E '^[[:space:]]*--[a-z0-9_-]+[[:space:]]*:' | sed 's/^[[:space:]]*//')"
  colour="$(printf '%s\n' "$defs" | grep -E ':[[:space:]]*(#[0-9a-f]{3,8}|rgba?\(|hsla?\(|oklch\()' | sed 's/[[:space:]]*:.*//' | LC_ALL=C sort -u)"
  nc=$(printf '%s\n' "$colour" | grep -c .)
  ns=$(printf '%s\n' "$colour" | grep -cE '(success|ok|warn|danger|error|critical|info|status|st-|green|amber|red|orange|yellow|blue)')
  _dsf_used()  { printf '%s\n' "$decl" | grep -E "^[[:space:]]*($1)[[:space:]]*:" | grep -oE 'var\(--[a-z0-9_-]+' | LC_ALL=C sort -u | grep -c .; }
  _dsf_named() { printf '%s\n' "$defs" | sed 's/[[:space:]]*:.*//' | LC_ALL=C sort -u | grep -cE "$1"; }
  sp=$(_dsf_used 'padding[a-z-]*|margin[a-z-]*|gap|row-gap|column-gap'); spn=$(_dsf_named '(space|spacing|^--([a-z]+-)?s-[0-9]|gap)')
  ty=$(_dsf_used 'font-size|font'); tyn=$(_dsf_named '(fs|font-size|text-(xs|sm|md|lg|xl|base))')
  [ "$spn" -gt "$sp" ] && sp=$spn; [ "$tyn" -gt "$ty" ] && ty=$tyn
  rules="$(printf '%s\n' "$css" | tr '\n' ' ' | sed 's/}/}\n/g')"
  tbl=$(printf '%s\n' "$rules" | grep -cE '(^|[ ,>.])(table|th|td)([ ,.:{>\[]|$)|grid|datagrid')
  num=$(printf '%s\n' "$rules" | grep -E 'text-align:[[:space:]]*right|tabular-nums|justify-content:[[:space:]]*flex-end' | grep -cE '(th|td|num|amount|money|grid|cell|right)[^{]*\{')
  [ "$nc" -ge 8 ] || miss="$miss colours($nc of 8)"
  [ "$ns" -ge 6 ] || miss="$miss status-colours($ns of 6: three tones, fg and bg each)"
  [ "$sp" -ge 4 ] || miss="$miss spacing-scale($sp of 4)"
  [ "$ty" -ge 4 ] || miss="$miss type-scale($ty of 4)"
  [ "$tbl" -ge 1 ] || miss="$miss table-rules(none)"
  [ "$num" -ge 1 ] || miss="$miss numeric-alignment(no right-aligned or tabular-nums rule for amounts)"
  # Prints the counts (0) or what is missing (1).
  [ -z "$miss" ] && { printf 'colours %s, status %s, spacing %s, type %s, table rules %s, numeric %s' "$nc" "$ns" "$sp" "$ty" "$tbl" "$num"; return 0; }
  printf '%s' "${miss# }"; return 1
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  [ $# -ge 1 ] || { echo "usage: ds-floor.sh <design-dir> [<register>]" >&2; exit 2; }
  if [ -n "${2:-}" ] && ! when="$(ds_floor_owed "$2")"; then
    echo "NOT OWED — Stage 3 signed off $when, before $DS_FLOOR_SINCE"; exit 0
  fi
  out="$(ds_floor "$1")"; rc=$?
  case $rc in
    0) echo "PASS — $out" ;;
    1) echo "FAIL — missing: $out" ;;
    *) echo "no ds.css or design-system.html in $1" ;;
  esac
  exit $rc
fi
