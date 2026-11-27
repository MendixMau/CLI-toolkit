# entry-mode.sh — ONE tokeniser for the register's "Entry mode:" line.
#
# WHY THIS EXISTS. Two parsers (bin/gate-check.sh and bin/lib/artifact-check.sh) each
# carried the same unanchored-glob case:
#
#     *greenfield*) ... ;; *requirement*) ... ;; *migration*) ... ;;
#
# Unanchored globs plus first-arm-wins means the token that appears EARLIEST IN THE
# CASE wins, not the one the line actually declares. "migration (not greenfield)"
# parsed as greenfield. The consumer stage_waiver() then excuses stages on that label
# with `mode` scope, and the manifest consumer marks rows N/A — so a misread here
# silently switches gates off. bin/status.sh used a third, anchored regex and so
# DISPLAYED the right mode while the gate acted on the wrong one, which is why this
# survived: the screen and the verdict disagreed and only the screen was read.
#
# The rule: match the documented multi-word phrase first, else take the FIRST word of
# the value and exact-match it against the known set.
# A value we do not recognise resolves to empty AND says so on stderr. Silence was
# the second half of the bug — a run could not tell you whether the mode had parsed.
#
# Unknown mode means every row applies and no stage is excused: louder, never quieter.

# entry_mode_token <raw> -> canonical token on stdout, "" if unrecognised.
#
# Canonical set: greenfield | requirements-driven | migration | existing-app-change
entry_mode_token() {
  local raw="${1-}" v full
  v="$(printf '%s' "$raw" | tr -d '\r' | tr '[:upper:]' '[:lower:]')"
  # gate-check.sh's intake fallback passes the WHOLE answer line, not just the value —
  # "answered: migration", "decision: requirements-driven", "assumed (2026-09-01):
  # greenfield" — because that same line is re-parsed downstream for its qualifier.
  # Strip the question-answer prefix (and the qualifier's OWN parenthetical, e.g. the
  # date in "assumed (...)") here, before the trailing-parenthetical stripping below —
  # doing it after would let that stripping treat "(2026-09-01)" as if it opened at the
  # start of the value and eat everything from "assumed (" onward, value included. The
  # register's bare value ("migration") has no such prefix and passes through untouched.
  v="$(printf '%s' "$v" | sed -E 's/^[[:blank:]>*_-]*(answered|answer|a|decision|assumed)[[:blank:]]*(\([^)]*\))?[[:blank:]]*:[[:blank:]]*//')"
  v="${v%%(*}"          # drop a trailing parenthetical: "migration (not greenfield)"
  v="${v%%,*}"          # drop anything after the first comma
  v="${v%%;*}"          # ...or semicolon
  # Trim leading/trailing noise, INCLUDING markdown emphasis markers on both ends
  # ("**migration**", "_greenfield_") — the old trailing trim only stripped spaces,
  # tabs and a period, so a bolded or italicised value never matched anything.
  v="$(printf '%s' "$v" | sed 's/^[[:blank:]>*_-]*//; s/[[:blank:].*_-]*$//')"
  full="$v"
  # Documented multi-word phrases resolve on the WHOLE value, before the first-word
  # truncation below: the runbook's own label for the fourth mode is "Change an existing
  # app", whose first word is "change" and matches nothing. Matched as a phrase, not as a
  # bare `*existing*` glob, so "Migration from an existing Oracle Forms system" still reads
  # as migration (its own first word) rather than being waived as an existing-app change.
  case "$full" in
    *"change an existing app"*|*"existing app change"*|*"existing-app change"*)
      echo "existing-app-change"; return ;;
  esac

  # First word only — space, tab, or "/" as a separator ("migration/brownfield" reads
  # as migration, its own leading declaration, not as an unrecognised compound value).
  v="${v%%[ 	/]*}"
  # ...and trim emphasis/punctuation off THAT word too. The whole-value trim above only
  # reaches the value's last character, so "**Migration**. Evidence: 409 .java files"
  # (an auto-mode intake answer, #634) left the first word as "migration**." and the mode
  # silently vanished. Re-trimming after the cut is what makes the header's "bolded
  # values are handled" true for a bolded value with prose after it.
  v="$(printf '%s' "$v" | sed 's/^[*_]*//; s/[.:!*_-]*$//')"

  case "$v" in
    greenfield)                                   echo "greenfield" ;;
    requirements-driven|requirements|requirement) echo "requirements-driven" ;;
    migration)                                    echo "migration" ;;
    existing-app-change|existing-app|existing)    echo "existing-app-change" ;;
    "")                                           echo "" ;;
    *)
      # An unattended intake answer leads with WHY nobody was asked and names the mode after "default
      # taken:" (field run build1, intake.md Q1: "Assumed: unattended field run, question not asked
      # (nobody to ask) — default taken: greenfield (no legacy source, a written brief only)."). Read
      # only when the first word is NOT a mode, so "migration (default: greenfield rejected)" stays
      # migration: the leading declaration always wins. One level deep, never recursive.
      local rest
      rest="$(printf '%s' "$raw" | tr -d '\r' | tr '[:upper:]' '[:lower:]' \
              | sed -nE 's/^.*default[[:blank:]]+(taken|chosen|used)[[:blank:]]*:[[:blank:]]*//p')"
      if [ -n "$rest" ] && [ -z "${_EM_DEFAULT_DEPTH:-}" ]; then
        local tok; tok="$(_EM_DEFAULT_DEPTH=1 entry_mode_token "$rest" 2>/dev/null)"
        if [ -n "$tok" ]; then echo "$tok"; return; fi
      fi
      printf 'entry mode "%s" not recognised; no stage is excused\n' "$raw" >&2
      echo ""
      ;;
  esac
}

# entry_mode_decision_row <register> -> the raw value of a Decisions-table row that records the entry
# mode, "" if none. Both field builds recorded it ONLY as a row, never as an "Entry mode:" line:
#   | P | Entry mode greenfield; spec = run brief (Requisitions) | ASSUMED | ... |                (build2)
#   | P | Entry mode: greenfield, single module Requisitions, from the field-run brief | ASSUMED | ... | (build1)
# so every reader that looked only for the line saw no mode at all. The row's Stage cell must be P (or
# "Stage P") and its Decision cell must START with "Entry mode" (colon optional); the value is the rest of
# that cell, for entry_mode_token to read. Rows inside an HTML comment are skipped (same rule as the
# register's field reader in gate-check.sh). Callers try the "Entry mode:" line first.
entry_mode_decision_row() {
  local reg="${1-}"
  [ -n "$reg" ] && [ -f "$reg" ] || return 0
  tr -d '\r' < "$reg" | awk -F'|' '
    /<!--/ { incomment = 1 }
    incomment { if ($0 ~ /-->/) incomment = 0; next }
    /^[ \t]*\|/ {
      s = $2; gsub(/^[ \t*`]+|[ \t*`]+$/, "", s); sub(/^[Ss]tage[ \t]*/, "", s)
      if (s != "P" && s != "p") next
      d = $3; gsub(/^[ \t*`]+/, "", d)
      if (tolower(substr(d, 1, 10)) != "entry mode") next
      v = substr(d, 11); sub(/^[ \t*`]*:?[ \t*`]*/, "", v); gsub(/[ \t]+$/, "", v)
      if (v != "") { print v; exit }
    }'
}
