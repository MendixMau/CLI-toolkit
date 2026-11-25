---
name: mendixcli-lisp-rules
description: Sixteen working rules for writing Mendix Model Lisp through the Mendix CLI MCP tools (read = dry run, apply = one transaction). Read before your first row script; each rule names the failure it prevents and where this repo recorded it.
---

# Mendix CLI Lisp working rules

**Applies to:** any Mendix CLI (11.16.1) project, Stages 5 to 7: the lead and every build helper.
**Purpose:** how to work a row script from first read to commit. The forms themselves are in `mendixcli-idioms.md`,
the traps in `mendixcli-gotchas.md`; this page is the order of work, with the evidence for each rule.

Tags, as defined at the top of `mendixcli-gotchas.md`: **V 11.16.1** seen on 11.16.1 · **V 11.16** seen on 11.16.0,
not re-checked · **rc.10** seen on HAM rc.10 · **UNVERIFIED** recorded, never run. Sources are `file:line` in this toolkit.

## Before you write

1. **Find a name with `(apropos "part")`, then `(describe 'name)` only on a name it returned, in one `read`.**
   Prevents: a guessed name. `(describe 'guessed-name!)` answers "no type is named X", which says nothing; a guessed
   call answers `'project-info' isn't bound; did you mean project-of?`.
   `skills/mendixcli-idioms.md:15,48`, `ham/SMOKE-LINUX-11.16.1.md:38,89-93`. V 11.16.1
2. **Gather what the row needs in ONE `read` that returns a list; do the row in ONE `apply`.**
   Prevents: one probe per guess, a model turn each (270 of 1,707 reads failed in the measured runs, mostly guessed syntax).
   `skills/mendixcli-build-loop.md:65`, `skills/mendixcli-idioms.md:9,104-105`. rc.10
3. **Change an existing microflow from its CURRENT `(microflow-view 'M.F)`; the lead compares step counts with the
   last commit before the merge.** Prevents: "`replace-microflow!` drops every step the notation leaves out, silently"
   (an after-startup flow lost its timers; check, build and five journeys stayed green).
   `skills/mendixcli-gotchas.md:197-203`. V 11.16

## Writing the script

4. **A file script starts with `(import (scheme base) (mendix))`; the body sent to `read`/`apply` has no import
   (`bin/row.sh body <row>` strips it).** Prevents: MML1005 on a file script without it.
   `skills/mendixcli-idioms.md:22`, `project-bin/row.sh:31,36`. V 11.16
5. **A checked name (entity, page, widget, a name test in a selector) is a symbol; a plain-string property
   (`outputVariableName`, a caption, `text`) is a string.** Prevents: MML5009 "a checked name is a symbol" for
   `"Name"`; MML5002 "takes a string" for a bare symbol.
   `skills/mendixcli-idioms.md:20,63,73,77-79`. V 11.16 (line 20); the rest rc.10
6. **Define every helper inside the script that uses it, with a per-row prefix.** Never count on a
   `define` from an earlier call, and never assume a short name is free: the MCP connection is shared. Prevents: MML1011 "a run that failed defined it"; MML1007
   "defined twice". `skills/mendixcli-idioms.md:46,82`, `skills/mendixcli-gotchas.md:62-63,155-156`. V 11.16
7. **Return data as the last form; build text with `string-append` and `number->string`.** Prevents: MML0007, the
   whole apply refused (`display` not allowed, nothing applied); there is no `format` family and no ports.
   `skills/mendixcli-idioms.md:41,81`, `ham/SMOKE-LINUX-11.16.1.md:12`. V 11.16.1
8. **Write a list-valued part whole: read the list, build the full new list, write it, read back the count.**
   Prevents: "`with` + `append` on a ref list drops the existing parts (lost 4 of 5 custom settings)".
   `skills/mendixcli-gotchas.md:75-76`. rc.10
9. **An entity and its access rules go in the same apply.** Prevents: CW8437 "The entity ... has no access rule, and
   the project checks security for everything, so no role can read it."
   `ham/SMOKE-LINUX-11.16.1.md:57`, `skills/mendixcli-build-loop.md:122-123`. V 11.16.1
10. **No `(save!)` in a row script. `(save!)` is alone or the LAST form of an apply; one `merge!` per apply, then
    read back.** Prevents: an apply `(add-entity! …) (save!) (car '())` "returned the error AND left the entity saved
    on disk". `skills/mendixcli-gotchas.md:68-70`, `project-bin/row.sh:21-22,32`. V 11.16

## Running it

11. **Lint a file script first: `bin/row.sh lint <row>` (`mendix check-lisp`): syntax and metamodel problems, nothing
    runs.** No failure is recorded for skipping it; `bin/row.sh apply` runs it before the dry run.
    `project-bin/row.sh:16,37,43`. V 11.16.1 for the verb; beside a live server UNVERIFIED
12. **Dry-run the whole body with `read` until 0 errors and no new error diagnostics, then send the SAME body through
    `apply` on the same branch.** Read every error, fix all of them, run again.
    Prevents: an apply of untested forms (40 of 636 applies failed in the measured runs).
    `skills/mendixcli-idioms.md:9,104-105`, `skills/mendixcli-build-loop.md:57-58`. rc.10; the flow V 11.16.1 (`ham/SMOKE-LINUX-11.16.1.md:12`)
13. **Save before a SHELL dry run (`bin/row.sh dry`): it reads the saved model. Or dry-run through `read`.**
    Prevents: MML5009 "#f is not an element selector" for a folder only the unsaved state has.
    `skills/mendixcli-gotchas.md:152-154`. V 11.16
14. **Judge a run by its `(errors …)` output, not by the exit code.** Prevents: a wrong verdict; `run-lisp --dry-run`
    on a failing script returned exit 44, not the documented 300 (one sample).
    `CLI-11.16.1-DIFF.md:40-41`. V 11.16.1

## After the apply

15. **`mendix check` after every apply (`bin/mendix-gate.sh check <row>`, on the saved model); MxBuild
    (`bin/mendix-gate.sh build`) at module close.** Prevents: errors the CLI check never shows. CE0117, CE2729 and
    CE0495 were caught only by MxBuild; an unquoted `[%CurrentDateTime%]` in an XPath passed `check` and failed the
    build (CE0161). `skills/mendixcli-gotchas.md:89-90,163-165`, `skills/mendixcli-build-loop.md:83-86,98`. V 11.16 (XPath); rc.10 (codes)
16. **Keep every change as a script file (`scripts/<row>.scm`, committed with the row).** Prevents: work that only an
    in-memory branch holds; after a failed `(save!)` ("MDB_READERS_FULL") the rest was replayed from the row scripts.
    `skills/mendixcli-gotchas.md:186-191`. V 11.16

## Not yet known (named in `CLI-11.16.1-DIFF.md` only: not rules)

| Form | Recorded | Settle it with |
|---|---|---|
| `(batch …)` "for many writes" | `CLI-11.16.1-DIFF.md:78`, from the 11.16.1 skill text | one `read`: `(skill 'mendix)`, and `(apropos "batch")` then `(describe …)` on a name it returns |
| `mendix format-lisp` | `CLI-11.16.1-DIFF.md:30`, the verb name | `mendix format-lisp --help` |

Record the answer as a gotchas line with its tag, and one line in CHANGELOG-HAM.md.

## Done when

Per row, 6 of 6 marks in the report: dry run 0 errors · 1 apply of that same body · the verification views read back ·
`(save!)` alone or last (lead) · `bin/mendix-gate.sh check <row>` 0 errors · `scripts/<row>.scm` committed. Per
module: N of N rows carry the six marks, plus one `bin/mendix-gate.sh build` PASS. A mark not earned is written
"NOT RUN: <reason>"; silence is not a mark.
