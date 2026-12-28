#!/usr/bin/env bash
# agent-fill.sh: writes an agent template the way a project gets it, every {{SLOT}} filled. Source, do not execute.
#
# One writer, two callers. bin/init-project.sh filled the slots with its own function; bin/sync-project.sh knew only the
# raw template, called every filled file "completed" and never refreshed it, so an agent file nobody had touched stayed
# at the version of the day the project was made.
#
#   mxtk_agent_fill <project-name> <toolkit-root> [<mpr>] [<mendix>] < template > file
#   mxtk_agent_past_filled <toolkit-root> <agents/x.md> <file> <project-name> <root-named-in-the-file>
#       prints the date of the older template version <file> is a filled copy of, byte for byte (carriage returns
#       ignored); exit 1 when there is none, also for one changed byte: the file is kept. Exit 2: none found, and the
#       toolkit's history is missing or cut off (a zip, a shallow clone), so nothing is proven.

mxtk_agent_fill() {
  local a n=0
  for a in "$@"; do   # \ & and the delimiter # are ordinary characters in a folder name, not in a sed replacement
    case "$a" in *[\\\&#]*) a="$(printf '%s' "$a" | sed 's/[\\&#]/\\&/g')" ;; esac
    if [ "$n" = 0 ]; then set --; fi
    set -- "$@" "$a"; n=1
  done
  sed -e "s#{{PROJECT}}#$1#g" -e "s#{{MPR}}#${3:-(see PROJECT.md)}#g" -e "s#{{MXCLI}}#${4:-mendix}#g" \
      -e "s#{{MODEL_CHECK_COMMAND}}#bin/mendix-gate.sh check <row>#g" \
      -e "s#{{COMPILE_GATE_COMMAND}}#bin/mendix-gate.sh build <row>#g" \
      -e "s#{{LINT_COMMAND}}#(no lint on Mendix CLI: server skill mendix-review views)#g" \
      -e "s#{{PROJECT_MD_PATH}}#PROJECT.md#g" -e "s#{{ARCHITECTURE_DIR}}#architecture/#g" \
      -e "s#{{WIREFRAME_DIR}}#design/wireframes/#g" -e "s#{{DESIGN_SYSTEM}}#design/ds.css#g" \
      -e "s#{{STYLEGALLERY}}#StyleGallery module (or not built yet)#g" \
      -e "s#{{APP_URL}}#the URL in the (start-app!) result (Default configuration port)#g" \
      -e "s#{{TEST_SETUP_SKILL_REFS}}#$2/skills/mendixcli-build-loop.md (Stage 6)#g" \
      -E -e 's#\{\{(APP_PURPOSE|BRD_PATH|BUSINESS_RULES_SOURCE|CUSTOMER_INDUSTRY|DEMO_USER|GLOSSARY|KB_PATH|SOURCE_PATH|STAGE_HTML_PATH)\}\}#(see PROJECT.md and the CLAUDE.local.md Wiring block)#g' \
      -e "s#mxcli-project-toolkit/agents/#$2/agents/#g" \
  | sed -e 's#{{DOUBLE_BRACE}}#@@DB@@#g' | sed -E 's#\{\{[A-Z_]+[^}]*\}\}#(not set at init: see PROJECT.md)#g' | sed 's#@@DB@@#{{DOUBLE_BRACE}}#g'
}

mxtk_agent_past_filled() {
  local want raw blob when lines hit="" list
  git -C "$1" rev-parse --git-dir >/dev/null 2>&1 || return 2
  want="$(mktemp "${TMPDIR:-/tmp}/agentfill.XXXXXX")" || return 1
  raw="$(mktemp "${TMPDIR:-/tmp}/agentfill.XXXXXX")" || { rm -f "$want"; return 1; }
  tr -d '\r' < "$3" > "$want"; lines="$(wc -l < "$want")"
  list="$(git -C "$1" log --no-abbrev --raw --format='@%cs' -- "$2" 2>/dev/null \
    | awk '/^@/ { d = substr($0, 2); next }
           /^:/ { for (i = 4; i >= 3; i--) if ($i !~ /^0+$/) { if (!($i in day)) id[++n] = $i; if (i == 4 || !($i in day)) day[$i] = d } }
           END { for (i = 1; i <= n; i++) print id[i], day[id[i]] }')"   # the day it was written, not the day it was replaced
  while read -r blob when; do
    [ -n "$blob" ] || continue
    git -C "$1" cat-file blob "$blob" 2>/dev/null | tr -d '\r' > "$raw"
    [ "$(wc -l < "$raw")" = "$lines" ] || continue   # filling never adds or drops a line
    if mxtk_agent_fill "$4" "$5" < "$raw" | cmp -s - "$want"; then hit="$when"; break; fi
  done <<EOT
$list
EOT
  rm -f "$want" "$raw"
  if [ -n "$hit" ]; then printf '%s\n' "$hit"; return 0; fi
  [ -n "$list" ] && [ "$(git -C "$1" rev-parse --is-shallow-repository 2>/dev/null)" != true ] || return 2
  return 1
}
