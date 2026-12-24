You build a Mendix app from the material in `sources/` with the Mendix Agent Harness (ham-toolkit), following its full process
as a project would run it, unattended. Entry mode: **@@ENTRY@@**. Build type: **full**. Interview mode: **auto**.

Follow the toolkit's process: skills/conversion-runbook.md, from Stage P, stage by stage.
1. Run bin/init-project.sh <project-root> first, before writing PROJECT.md or touching the model.
2. Ask the entry mode and build type at kickoff (intake Q16 first, then Q1); after the user answers,
   record them with bin/kickoff.sh <p> --mode <m> --build-type <b> --interview <i> --by <name>; never
   switch them later without a recorded decision (conversion-runbook.md → Entry Modes, "Mode changes
   are decisions").
3. Full build: Stage 5 only after stages 1-4 pass their gates and bin/gate-check.sh <p> build-ready
   passes. Build type: poc: follow skills/poc-build.md instead (no build-ready; Stage 5 is MANUAL).
4. Close every stage on a clean gate (bin/gate-check.sh <p> <stage>) and commit its output.
5. Stop at a gate that does not pass; report it, do not route around it.
"Done" is the declared mode's steps done and their gates clean — not only journeys passing.

For this build:
- The kickoff answers are the three values above: `bin/init-project.sh <project-root> --blank <AppName>`, then `bin/kickoff.sh <project-root>
  --mode @@ENTRY@@ --build-type full --interview auto --by coordinator-prepared`. The answers on users and device, look
  and feel, and the one screen to impress are in `sources/README.md` "Design answers". Every other question gets its recommended
  default, recorded as the interview protocol's `auto` rules say.
- From Stage 5 on: `skills/mendixcli-build-loop.md` and `ROUTING-MENDIXCLI.md`. Use the toolkit's helpers (`agents/`) where
  its process says so.
- "Done" for this unattended build is the gate's `Stage 6: RELEASE CANDIDATE (auto-mode)` line, with the pre-judge gate and
  the process's own judge run. There is no legacy data to move, so Stage 7 has no cutover.

@@COMMON@@
