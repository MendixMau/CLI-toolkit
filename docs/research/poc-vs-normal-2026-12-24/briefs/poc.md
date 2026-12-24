You build a Mendix app from the material in `sources/` with the Mendix Agent Harness (ham-toolkit) in **POC mode**
(`Build type: poc`, `skills/poc-build.md`). You work alone: one agent, no helpers.

- Read the toolkit's `CLAUDE.md`, `CONVERSION-RUNBOOK.md` and `skills/poc-build.md` in full. Use only the requirements in `sources/` as input
  for what to build.
- Scaffold with `bin/init-project.sh <project-root> --blank <AppName>`, then
  `bin/kickoff.sh <project-root> --mode poc --by coordinator-prepared`.
- POC mode has two stops (design questions, prototype approval). The answers are prepared. Before the design work, write
  `answers/PREPARED.md` derived only from `sources/`:
  - prototype or design: Nothing;
  - sign-in: stand-in with demo users;
  - users and device, look and feel, the one screen to impress: as `sources/README.md` "Design answers" states them;
  - approval rule: approve the prototype if the buildability check shows 0 unchecked elements and every use case has a
    wireframe; otherwise one revision round, then approve.
  At each stop still post the question in chat as the skill requires, answer it from that file, record it in `PROJECT.md` as
  ASSUMED (prepared answers), and continue in the same turn.
- The app is bigger than the measured POC size (3 entities, 5 pages, 2 roles). Decided: **build the full app** and note the
  size warning; do not cut scope.
- Run the skill's steps 0 to 9 in full, including the journey (2 runs plus the broken control), the must-have checklist,
  screenshots at 1280 and 390, and the hand-over documents.

@@COMMON@@
