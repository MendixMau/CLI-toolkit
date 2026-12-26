# Agent instructions

<!-- mxtk:wiring:start: written by the toolkit's bin/wire-agents.sh; it replaces everything up to the end marker, so write outside it -->
## Start here (any coding tool, every session)

This file is the one entry point; every other instruction file here points to it. `<toolkit>` below is the "Toolkit root"
path in `CLAUDE.local.md`: open that file too, whatever tool you are. No such file, or the path does not exist on this
machine? Run `bin/sync-project.sh <this project>` from a clone of the toolkit, or ask where the clone is.

1. **Read `docs/progress/RESUME.md` first**: where the project is and what comes next. `PROJECT.md` is the decision
   register, not an orientation document.
2. **Stages P to 4** (intake to build plan): `<toolkit>/skills/conversion-runbook.md` §1b plus your stage's section
   (`<toolkit>/bin/runbook-slice.sh <stage>` prints both).
3. **Stages 5 to 7** (build, test, release): `<toolkit>/skills/mendixcli-build-loop.md`; route every other skill with
   `<toolkit>/ROUTING-MENDIXCLI.md`.

## Rules that hold in every tool

- **Model writes** go only through the `mendix` MCP server's `read` / `apply` tools; `python3 bin/mcp-call.py read|apply
  '<forms>'` (after `bin/mendix-serve.sh start`) when your tool has no MCP or did not load the server; or
  `bin/row.sh apply <row>` when no server runs. Never edit a `.mpr` or `mprcontents/` file directly.
- **One server per app.** Never start a second one on the same `.mpr`; stop it (`bin/mendix-serve.sh stop`, after a save)
  before you open the app in Studio Pro.
- **No local MCP servers in your tool** (Perplexity takes remote ones only; Aider has none): the shell route above does the
  same work.
- **After every row**: `bin/mendix-gate.sh check <row>`. Not 0 errors: fix it before the next row.
- **Before you call a stage done**: `<toolkit>/bin/gate-check.sh . <stage>` and `<toolkit>/bin/open-questions.sh .`. A
  PENDING or FAIL means stop and say so; it is never "done except for".
- **Gate questions go to the user in the chat**: with your tool's question picker if it has one (`AskUserQuestion` in
  Claude Code), otherwise as numbered markdown options with "something else" last. End with
  `⏸ Waiting for you — <the question in one line>`, then end your turn and wait. Never answer your own question (`<toolkit>/skills/interview-protocol.md` §3).
- **No subagents in your tool?** Play the roles yourself, one at a time: read `<toolkit>/agents/<role>-agent.md` before
  you act in that role. Do the review in a fresh session, not in the one that built.
- **No new `.md` or `.html` in the project root**: use `docs/`, `architecture/`, `analysis/` or `design/`.
- **Name your files when you commit**: `git add -- <paths> && git commit -m "..." -- <paths>`. Never `git add -A`: another
  session may have work in this folder.
- **Never** force-push, commit with `--no-verify`, print the MCP token or a password, or edit the toolkit.
  Your tool's own deny list does not catch every spelling of these; the rule holds anyway.
<!-- mxtk:wiring:end -->
