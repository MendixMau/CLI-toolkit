# Retest a learned rule before it costs you a detour

**Applies to:** any Mendix CLI project; also work on this toolkit.
**Purpose:** a rule such as "not supported, do X instead" is a measurement of one version on one day. This is the short probe that
decides whether it still holds, and how to write the answer down so that nobody has to work it out again.

**When:** a rule is about to make your work more complicated than the obvious way (a workaround, "do it by hand in Studio Pro", "not
possible"), **and** its version stamp is older than your CLI, or it has none. Not for every rule in every session: a rule that only
gives the right syntax costs nothing to follow.

## The probe: stop at the first honest answer

1. **`mendix --version` against the stamp of the rule** (`V 0.9.0-beta`, `[A §2]`). Same or older CLI: the rule stands, follow it.
2. **Dry run.** Send the smallest script that does the forbidden thing through `mcp__mendix__read`, or
   `mendix script run <copy>/App.mpr probe.scm --dry-run`. An unknown form is an answer: check it once with `(apropos "word")`, then stop.
3. **Write it in a scratch app and ask the gate.** `mendix app create --app-name Probe --output-dir <scratch>`, run the script with
   `(save!)` last, then `mendix app check`. A blank app has findings of its own: compare with the count before your script. If the rule
   is about building or running, only `bin/mendix-gate.sh build` or the running app can answer it.
4. **Read the element back** with its view. A write that is accepted can still store something else.
5. **Delete the scratch app.** Never probe in the project's own model.

## What does not count

- **A guide or a skill text, also Mendix's own.** A rule here once said "there is no show-message activity". It was made by reading two
  lists of statements. The activity had always existed, and the lists had left it out. Ask the CLI: `(apropos …)`, `(describe '…)`.
- **One clean dry run.** The check and MxBuild do not see the same errors (`mendixcli-gotchas.md`, "misses").
- **Text inside the program file.** `strings` on the CLI's binary shows forms and examples that the CLI itself refuses.
- **Your own memory of an earlier version.**

## Write it down: four things, in the rule itself

Change the rule where it stands. A retest recorded somewhere else is a second truth, and the older one is read first.

1. **The verdict word first:** `STILL HOLDS`, `DOES NOT REPRODUCE` or `RETIRED`.
2. **Both versions and the date:** CLI and Mendix.
3. **The evidence with its number:** what you ran, how many cases, which gate said what. "Retested, fine" is not evidence.
4. **The old rule below it, marked as history,** with the version it was true for. A project on the older CLI still needs it.

**Done when** the rule carries the verdict and both versions, the scratch app is gone, and `grep -ril '<the claim>' skills/ ham/` lists only
files you changed: N found, N corrected. The show-message rule was right in one guide and wrong in another for three weeks.

In a project, where the toolkit's guides are not yours to edit: write the same four things in `docs/progress/FINDINGS.md`.
`bin/harvest-learnings.sh` picks them up at wrap-up.
To compare two versions with each other: `sandbox-ab-tool-defect-probe.md`.
