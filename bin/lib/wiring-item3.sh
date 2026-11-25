#!/usr/bin/env bash
# wiring-item3.sh — item 3 of wire-agents.sh's "Start here" stamp, in ONE place.
#
# WHY A SEPARATE FILE (2026-09-15). wire-agents.sh writes this item fresh on every run, but
# bin/sync-project.sh has to patch it IN PLACE on projects wired before the text last changed —
# its refresh gate (`wire-agents.sh --check`) only tests whether the marker block EXISTS, never
# whether the text inside it is current, so a project wired under an old wording never sees the
# new one again on its own. Two writers needing the same sentence is exactly the shape that
# already drifted once in this repo (see the header of bin/lib/discover-brds.sh: "that is what
# duplication costs: the fix does not travel") — so it is sourced from here instead of typed
# twice.
#
# Sourced by bin/sync-project.sh (in-place repair of stale ones). Upstream's bin/wire-agents.sh
# (fresh stamps) and bin/exec-approval.sh are cut from the Mendix CLI fork, so the text is now the
# fork's row loop; a project wired upstream gets it on its next sync. Not executable on its own.
# Bash 3.2 compatible: no arrays, no ${var,,}.
#
# wiring_item3_md <toolkit-root>    item 3, markdown numbered-list form (AGENTS.md, CLAUDE.md,
#                                   .github/copilot-instructions.md, .cursorrules, .windsurfrules)
# wiring_item3_hash <toolkit-root>  the same text, "# "-prefixed (.aider.conf.yml, no comment
#                                   syntax for markdown)
#
# <toolkit-root> is an absolute path with no trailing slash, exactly what wire-agents.sh's own
# $TOOLKIT_ROOT and sync-project.sh's own $TOOLKIT_ROOT already resolve to — bin/exec-approval.sh
# is not copied per-project (same as bin/interview-mode.sh), so the stamped instruction has to
# name where it actually lives.

wiring_item3_md() {
  local tk="$1"
  cat <<EOF
3. **Model changes run the Mendix CLI row loop (\`$tk/skills/mendixcli-build-loop.md\`).** A row's
   change is \`scripts/<row>.scm\`: dry-run it with \`mcp__mendix__read\` until clean, then one
   \`mcp__mendix__apply\`; the lead merges, saves (\`(save!)\` alone or last) and runs
   \`bin/mendix-gate.sh check <row>\`. With no server running, \`bin/row.sh apply <row>\` does the
   same. Run them without asking and say in chat what ran. SAY in chat (don't ask) before a change
   that loses data or access — dropping an entity with data, a security level change, a
   cross-module move — and never \`mendix create-portable-package\` into the project or its
   parent: the build gate is \`bin/mendix-gate.sh build\`.
EOF
}

wiring_item3_hash() {
  wiring_item3_md "$1" | sed 's/^/# /' | sed 's/[[:space:]]*$//'
}
