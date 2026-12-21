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
#          writer holds <App>.mpr.lock, e.g. Studio Pro: the CLI would refuse the save with exit 7)
#   body   print the script without its import line, for the MCP tools
#   trailer  print the commit trailers of the row, from the build plan: `Row: <row>` and `Claims: <pointers>` (its
#          claims: block, read by _claims.sh). Commit the row with them, so row -> commit -> claims is a git query:
#          git commit -m "Row 07: capture flows" -m "$(bin/row.sh trailer 07)" -- <paths>
#          A row that is not in the plan: a warning on stderr, exit 1, no trailer.
#          (ported from upstream #948, which tags each exec.sh write with its row; this route has no exec.sh, the commit is the record)
#
# Why (save!) is only ever the last form: a (save!) or (merge! …) earlier in a script stays done when a later form
# fails (verified on 11.16, 2026-11-05: an apply of add-entity!, save!, then a failing form left the entity saved).
# Exit: 0 ok · 1 the script or the gate failed · 2 could not run.
root=$(cd "$(dirname "$0")/.." && pwd)
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
case "${1:-}" in lint|dry|apply) [ -x "$MENDIX" ] && { mendix_cmds 2>/dev/null || L=$(mendix_lang 2>/dev/null || echo lisp); } ;; esac  # MX_RUN/MX_LINT
RUN=${MX_RUN:-run-${L:-lisp}}; LINT=${MX_LINT:-check-${L:-lisp}}
if command -v find_project_mpr >/dev/null 2>&1; then mpr=$(find_project_mpr "$root"); else mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}; fi  # an older, project-edited mendix-bin.sh lacks find_project_mpr
what=${1:-}; r=${2:-}
[ -n "$what" ] && [ -n "$r" ] || { sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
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
    "$MENDIX" $LINT "$f" --mpr-file "$mpr" || exit 1
    "$MENDIX" $RUN "$mpr" "$f" --dry-run --output-limit 72000 || { echo "row: dry run failed; nothing applied" >&2; exit 1; }
    tmp=$(mktemp "${TMPDIR:-/tmp}/row.XXXXXX") || exit 2
    { cat "$f"; echo; echo "(save!)"; } > "$tmp"
    "$MENDIX" $RUN "$mpr" "$tmp" --output-limit 72000; rc=$?; rm -f "$tmp"
    [ $rc -ne 7 ] || { echo "row: another writer holds the app (exit 7: Studio Pro or an MCP server); nothing saved" >&2; exit 2; }
    [ $rc -eq 0 ] || { echo "row: run failed (exit $rc); nothing saved" >&2; exit 1; }
    "$root/bin/mendix-gate.sh" check "$r" || exit 1
    echo "row: commit with the row's trailers: git commit -m \"Row $r: ...\" -m \"\$(bin/row.sh trailer $r)\" -- <paths>" ;;
  *) echo "usage: $0 lint|dry|apply|body|trailer <row>" >&2; exit 2 ;;
esac
