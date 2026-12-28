#!/usr/bin/env bash
# visual-round.sh — the visual round as a standard module-close step (sourced by obligation-check.sh
# and gate-check.sh; functions only, no output of its own).
#
# FIELD EVIDENCE (10-16 Dec 2026). Four builds that looked good got there through an extra "visual
# round" ordered after release: own shell, pages brought to the wireframes, grid formats, filter bars,
# badges, demo seed, and independent LOOK rounds at 1280/900/390 until 0 P1 / 0 P2 (PurchaseRequests:
# P1 7→2→1→0, P2 16→12→3→0 over 4 rounds). Three ways the look obligation still read green on a
# page that ignored its wireframe:
#   1. THE BUILDER GRADED ITSELF. PurchaseRequests' builder wrote `match` for 7 of 12 pages; the
#      independent reviewer found 9 of 13 diverging. X1 (lean2-nobar): "each screenshot was opened and
#      read by the lead", 11 `match` lines, look PASS; the judge found Detail, ApprovalTask and Edit
#      ignoring their wireframes (P1, ui poor).
#   2. NO EXIT NUMBER. A report could list open P2s and still discharge the module.
#   3. THE YARDSTICK MOVED. EquipmentLoans (x4-lean2) rewrote 14 wireframes to the built app in its
#      release commit ("design sync of wireframes (D-5.6)", ASSUMED by auto-mode), so every page
#      `matched` the build itself (judge J-08).
#
# THE RULES, for LOOK reports dated on/after _VR_SINCE (never retro-brick an older report):
#   independent  a WIREFRAME-MATCH verdict counts only from a reviewer that did not build the pages:
#                a `Reviewer:` line naming it (the canonical form: `Reviewer: review-agent — did not
#                build <Module>`), or the report or its commit saying "independent". A report that
#                says the lead/builder read it is refused whatever else it says.
#   exit         the report states `Open totals P1: <n> · P2: <n>` (the last such line wins); the
#                module closes at 0 P1 (open P2s go to the final LOOK, 2026-12-25: no polish rounds
#                at module close), and every looked-at page has a 390 shot beside its 1280.
#   divergence   `diverges` counts when PROJECT.md accepts it CONFIRMED (a person; ASSUMED is the
#                builder grading itself, PR #85), or when the independent reviewer closed at 0/0 —
#                its written reason is then the reviewer's P3.
#   frozen       the yardstick is the wireframe set signed off at Stage 3: `Wireframes frozen: <commit>`
#                in PROJECT.md, else the set at the first model (.mpr) commit. A wireframe changed
#                after it counts only through a CR-<n> commit with its register row, or
#                `Wireframe change <Page>: <reason> — CONFIRMED`; otherwise the page FAILs with
#                "wireframe changed after sign-off".
# The verdicts themselves stay with the reviewer (module-review.md 4d); this file reads marks.
#
# WHAT IT CANNOT DO. The independence rule checks what a report DECLARES: a `Reviewer:` line, the word
# "independent", a commit subject. It cannot prove who wrote the report. A builder that writes
# "Reviewer: review-agent" over its own verdicts passes it. It is a guard against the honest
# self-review X1 recorded ("read by the lead"), not against a false declaration; the judge
# (skills/build-judge.md), a separate session, is still the check that does not trust the report.

_VR_SINCE="${MXTK_VISUAL_ROUND_SINCE:-2026-12-16}"

# _vr_applies <yyyy-mm-dd or ""> → 0 when the rules apply to a report or file of that date ("" = today).
_vr_applies() {
  local d="${1:-}"
  [ -n "$d" ] || d="$(date +%Y-%m-%d)"
  [[ "$d" < "$_VR_SINCE" ]] && return 1
  return 0
}

# _vr_text <file> → the file as one line of text, tags stripped.
_vr_text() { tr -d '\r' < "$1" 2>/dev/null | sed 's/<[^>]*>/ /g' | tr -s ' \t\n' '   '; }

# _vr_reviewer <root> <report> → prints who reviewed (or why not); 0 = independent, 1 = not.
_vr_reviewer() {
  local root="$1" f="$2" txt who subj
  txt="$(_vr_text "$f")"
  if printf '%s' "$txt" | grep -qiE '(reviewer|reviewed by|read by|looked at by|checked by)[: ]+(the )?(lead|builder|build[- ]agent|same agent|myself|self)([^a-z]|$)|self[- ]review'; then
    printf 'the report says the builder reviewed its own pages'; return 1
  fi
  who="$(printf '%s' "$txt" | grep -oiE '(reviewer|reviewed[- ]by):[[:space:]]*[^.;|]{2,60}' | head -1)"
  if [ -n "$who" ]; then printf '%s' "$who"; return 0; fi
  if printf '%s' "$txt" | grep -qiE 'independent review[- ]agent|built none of|did not build'; then
    printf 'independent review agent (report text)'; return 0
  fi
  subj="$(git -C "$root" log -1 --format=%s -- "${f#"$root"/}" 2>/dev/null)"
  case "$subj" in *[Ii]ndependent*) printf 'commit: %s' "$(printf '%s' "$subj" | cut -c1-60)"; return 0 ;; esac
  printf 'no Reviewer: line'; return 1
}

# _vr_totals <report> → prints "<P1> <P2>" from the last open-totals line; 1 when there is none.
# Accepted: "Open totals P1: 0 · P2: 0", "Open page findings: P1 0 · P2 4", "0 open P1, 0 open P2".
_vr_totals() {
  local t m
  t="$(_vr_text "$1")"
  m="$(printf '%s' "$t" | grep -oiE 'open[^.]{0,40}p1[: =]*[0-9]+[^0-9]{1,12}p2[: =]*[0-9]+|[0-9]+ open p1[^0-9]{1,12}[0-9]+ open p2' | tail -1)"
  [ -n "$m" ] || return 1
  case "$m" in
    [0-9]*) printf '%s %s\n' "$(printf '%s' "$m" | grep -oE '^[0-9]+')" "$(printf '%s' "$m" | grep -oE '[0-9]+ open [Pp]2' | grep -oE '^[0-9]+')" ;;
    *) printf '%s %s\n' "$(printf '%s' "$m" | grep -oiE 'p1[: =]*[0-9]+' | grep -oE '[0-9]+$')" "$(printf '%s' "$m" | grep -oiE 'p2[: =]*[0-9]+' | grep -oE '[0-9]+$')" ;;
  esac
}

# _vr_has_390 <report> <Module.Page> → 0 when the report cites a 390 shot of the page, or a 1280
# citation has its @390 sibling on disk (PurchaseRequests cites @1280 and shot 900/390 beside it).
_VR_CITES=""; _VR_CITES_F=""   # the citations of the last report asked about: read once, not once per page
_vr_has_390() {
  local f="$1" p="$2" dir c n path
  dir="${f%/*}"; [ "$dir" != "$f" ] || dir=.
  if [ "$_VR_CITES_F" != "$f" ]; then
    _VR_CITES_F="$f"; _VR_CITES="$(tr -d '\r' < "$f" | grep -oE "PROOF-OF-LOOK:[[:space:]]*[A-Za-z0-9_.]+(@[0-9]+)?[[:space:]]*=[[:space:]]*[^<>[:space:]]+")"
  fi
  while IFS= read -r c; do
    [ -n "$c" ] || continue
    n="${c#PROOF-OF-LOOK:}"; n="${n%%=*}"; n="${n//[[:space:]]/}"; n="${n%@*}"; [ "$n" = "$p" ] || continue
    case "$c" in *@390*|*-390.*|*_390.*) return 0 ;; esac
    path="${c#*=}"; path="${path#"${path%%[![:space:]]*}"}"
    case "$path" in
      *@1280*) [ -s "$dir/${path/@1280/@390}" ] && return 0 ;;
      *-1280*) [ -s "$dir/${path/-1280/-390}" ] && return 0 ;;
    esac
  done <<< "$_VR_CITES"
  return 1
}

# _vr_wf_dir <root> → the project-relative wireframes folder (either layout), or nothing.
_vr_wf_dir() {
  local r
  for r in design/wireframes app/design/wireframes; do
    [ -d "$1/$r" ] && { printf '%s' "$r"; return 0; }
  done
  return 1
}

# _vr_freeze <root> <register> → prints "<commit> <source>" of the signed-off wireframe set.
_vr_freeze() {
  local root="$1" reg="$2" sha
  sha="$(tr -d '\r' < "$reg" 2>/dev/null | grep -oiE 'wireframes frozen[^0-9a-f]{0,12}[0-9a-f]{7,40}' | grep -oE '[0-9a-f]{7,40}$' | tail -1)"
  if [ -n "$sha" ] && git -C "$root" rev-parse -q --verify "${sha}^{commit}" >/dev/null 2>&1; then
    printf '%s register\n' "$sha"; return 0
  fi
  sha="$(git -C "$root" log --reverse --format=%h -- '*.mpr' 2>/dev/null | head -1)"
  [ -n "$sha" ] && { printf '%s first-model-commit\n' "$sha"; return 0; }
  return 1
}

# _vr_wf_changed <root> <register> <freeze> <rel-file> → prints "<commit>" (or "uncommitted") of the
# first change after the freeze that no CR and no CONFIRMED register line sanctions; 1 when none.
_vr_wf_changed() {
  local root="$1" reg="$2" fz="$3" rel="$4" page line h s cr
  page="$(basename "$rel" .html)"
  tr -d '\r' < "$reg" 2>/dev/null | grep -iE "wireframe change[[:space:]]+${page}[[:space:]]*:.*CONFIRMED" | grep -q . && return 1
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    h="${line%% *}"; s="${line#* }"
    cr="$(printf '%s' "$s" | grep -oE '^CR-[0-9]+')"
    if [ -n "$cr" ] && tr -d '\r' < "$reg" 2>/dev/null | grep -qE "^\|[[:space:]]*${cr}[[:space:]]*\|"; then continue; fi
    printf '%s' "$h"; return 0
  done <<< "$(git -C "$root" log --reverse --format='%h %s' "${fz}..HEAD" -- "$rel" 2>/dev/null)"
  if git -C "$root" ls-files --error-unmatch -- "$rel" >/dev/null 2>&1; then
    git -C "$root" diff --quiet HEAD -- "$rel" 2>/dev/null || { printf 'uncommitted'; return 0; }
  elif [ -e "$root/$rel" ]; then printf 'uncommitted'; return 0
  fi
  return 1
}

# _vr_frozen_changes <root> <register> → prints "<freeze>: <file>(<commit>) ..." for every wireframe
# added, changed or deleted after the freeze that nothing sanctions, by a commit dated on/after
# _VR_SINCE (or uncommitted); 1 when there is none, no wireframes, or no freeze point.
_vr_frozen_changes() {
  local root="$1" reg="$2" wd fz rel ch out="" d
  wd="$(_vr_wf_dir "$root")" || return 1
  fz="$(_vr_freeze "$root" "$reg")" || return 1; fz="${fz%% *}"
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    case "$rel" in *.html) ;; *) continue ;; esac
    ch="$(_vr_wf_changed "$root" "$reg" "$fz" "$rel")" || continue
    d=""; [ "$ch" = uncommitted ] || d="$(git -C "$root" log -1 --format=%cs "$ch" 2>/dev/null)"
    _vr_applies "$d" || continue
    out="$out ${rel##*/}($ch)"
  done <<< "$( { git -C "$root" diff --name-only "$fz" -- "$wd"; git -C "$root" ls-files --others --exclude-standard -- "$wd"; } 2>/dev/null | LC_ALL=C sort -u)"
  [ -n "$out" ] || return 1
  printf '%s:%s\n' "$fz" "$out"
}

# _vr_wf_module <root> <wireframe file name> → the module whose LOOK judged that wireframe: the first
# WIREFRAME-MATCH line (any ui-review report, either layout) that names the file or a page of the same
# name (case, _ and - ignored). Prints nothing when no report ties it to a module.
_vr_wf_module() {
  local root="$1" f="$2" n line pg
  n="$(basename "$f" .html | tr -d '_-' | tr 'A-Z' 'a-z')"
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    pg="$(printf '%s' "$line" | sed -E 's/^WIREFRAME-MATCH:[[:space:]]*//; s/[[:space:]]*=.*$//')"
    case "$line" in *"$(basename "$f")"*) printf '%s' "${pg%%.*}"; return 0 ;; esac
    [ "$(printf '%s' "${pg#*.}" | tr -d '_-' | tr 'A-Z' 'a-z')" = "$n" ] && { printf '%s' "${pg%%.*}"; return 0; }
  done <<< "$(cat "$root"/design/ui-reviews/ui-review-*.html "$root"/app/design/ui-reviews/ui-review-*.html 2>/dev/null \
              | tr -d '\r' | grep -oE 'WIREFRAME-MATCH:[[:space:]]*[A-Za-z0-9_]+\.[A-Za-z0-9_]+[[:space:]]*=[^<]*')"
}
