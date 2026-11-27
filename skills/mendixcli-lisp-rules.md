---
name: mendixcli-lisp-rules
description: Sixteen working rules for writing Mendix Model Lisp through the Mendix CLI MCP tools (read = dry run, apply = all or nothing), plus the probed facts on batch, undo, merge, exit codes and format-lisp. Read before your first row script; each rule names the failure it prevents and where it was seen.
---

# Mendix CLI Lisp working rules

**Applies to:** any Mendix CLI (11.16.1) project, Stages 5 to 7: the lead and every build helper.
**Purpose:** the order of work on a row script. HAM's `(skill 'mendix)` is the manual for the language (load it first);
`mendixcli-idioms.md` has the forms it lacks, `mendixcli-gotchas.md` the traps. Tags as there: **V 11.16.1** (*probe* =
the 2026-11-26 CLI probe, output file named; *build1* = the 2026-11-26 field build) · **V 11.16** · **rc.10**.

## Before you write

1. **`(apropos "part")`, then `(describe 'name)` only on a name it returned, in one `read`** (HAM mendix SKILL.md:68).
   Prevents: `(describe 'guessed-name!)` answering "no type is named X", which says nothing. V 11.16.1
2. **Gather in ONE `read` that returns a list; do the row in ONE `apply`** (HAM batching.md:5-11). Prevents: a turn
   per guess (270 of 1,707 reads failed in the measured runs, mostly guessed syntax). rc.10
3. **Change an existing microflow from its CURRENT `(microflow-view 'M.F)`; the lead compares step counts with the last
   commit before the merge.** Prevents: `replace-microflow!` dropping every step the notation leaves out, silently: a
   three-step flow given a two-step notation lost step B with no warning (V 11.16.1, probe 07-replace-microflow); in the
   field an after-startup flow rewritten from an old script lost four timers, all gates green (V 11.16). Compare with
   `mendix run-lisp --dry-run --value -e "(microflow-view 'M.F)"` in a worktree of the last commit.

## Writing the script

4. **A file script starts with `(import (scheme base) (mendix))`; send the body `bin/row.sh body <row>` prints.**
   V 11.16.1 (build1 scripts). The server accepted a body with the line (V 11.16.1, F3-5); MML1005 for it is rc.10.
5. **Names are symbols; text and expressions are strings** (HAM mendix SKILL.md:40-42). Prevents: MML5009 "a checked
   name is a symbol"; MML5002 "takes a string". V 11.16
6. **Definitions are kept per client name and agent name, across sessions: prefix every define with your agent
   name, check `(definitions)` first, use `let` inside a row script.** Measured (V 11.16.1, r7 probe-defs1-3): a
   `define` in a read or an apply under agent `r7a` was there in a LATER, separate session of the same client name
   (`mcp-call`) and agent; another agent name, or another client name (`tools-mcp`, `other-client`), saw `()` and got
   MML1011 "isn't bound"; a call without `agent` uses the client's one unnamed scope. Redefining is allowed; a failed
   call keeps none (HAM mendix SKILL.md:44). Prevents: MML1011 in a helper on its own client; a define left by an
   earlier session read as your own (build3: helpers listed `<agent>-spin`, the lead's test define, F3c-1, F3u-5).
7. **Return data as the last form; build text with `string-append` and `number->string`.** Prevents: MML0007, the whole
   apply refused for a `display` (rc.10; not re-probed on 11.16.1).
8. **A Part entry is written whole: append to `(part root 'x)`, read back the count** (HAM writing.md:23-37,86).
   Prevents: children lost to a list holding only the new ones. V 11.16.1 (build1 10c-index-created.scm)
9. **An entity and its access rules go in the same apply.** Prevents: CW8437 "has no access rule … so no role can read
   it" (V 11.16.1, probe 09-concurrency-two-sessions).
10. **No `(save!)` in a row script. `(save!)` is alone or LAST, outside any `batch`; one `merge!` per apply, then read
    back.** Prevents: `(add-entity! … 'SavedMid) (save!) (add-entity! … 'AfterSave) (car '())` returned the error AND
    `(saved saved)`: SavedMid on disk, AfterSave not (V 11.16.1, probe 07-save-mid-apply).

## Running it

11. **Lint a file script first: `bin/row.sh lint <row>` (`mendix check-lisp`, exit 0 clean, 1 problems).** It reports
    syntax, arity and unbound names, NOT a wrong attribute kind such as `'((Label Strinng))`: a clean lint is not a clean
    run (V 11.16.1, probe 03-check-lisp).
12. **Send a normal row straight to `apply`: a failed apply applies nothing** (HAM batching.md:9-11; a refused batch
    left the revision unchanged, probe 07-batch). **Preview with `read` first only for a destructive change (a removal,
    `'ours`/`'theirs`, the security level) or when unsure**, then send the SAME body to `apply` on the same branch. The
    trap that stays: a mid-script `(save!)` is not taken back (rule 10). Prevents: 40 of 636 applies failed (rc.10).
13. **Save before a SHELL dry run (`bin/row.sh dry`): it reads the saved model; or dry-run through `read`.** Prevents:
    MML5009 "#f is not an element selector" for a folder only the unsaved state has. V 11.16
14. **Judge a run by its `(errors …)` part, never a bare exit code.** `run-lisp` exits **44** on every error (syntax,
    arity, unbound, runtime, dry run or not, a writable run refused beside a server), not the 300 its `--help` documents
    (V 11.16.1, probe 03-run-lisp-exit, 09b-writer-beside-server). `mendix check` counts only the severities it shows:
    `--fail-on warning` without `-w` exits 0 over warnings, with `-w` 1 (probe 02-positive-control, 02b-exitcode-matrix).

## After the apply

15. **`mendix check` after every apply (`bin/mendix-gate.sh check <row>`, label = the plan row number or its script
    name, `check Orders-01-domain`; a free label such as `Orders-01` joins no row, build3 F3-14); MxBuild
    (`bin/mendix-gate.sh build`) at module close** (HAM mendix SKILL.md:47: MxBuild is the final check). Prevents: CE0117, CE2729, CE0495 seen only by
    MxBuild (rc.10); an unquoted `[%CurrentDateTime%]` XPath that passed `check` and failed the build, CE0161 (V 11.16).
16. **Keep every change as a script file, `scripts/<row>.scm`, committed with the row.** Prevents: work only an
    in-memory branch holds; on 11.16.0 a failed `(save!)` was recovered by replaying the row scripts. V 11.16

## Facts the probe settled (V 11.16.1, probe 2026-11-26)

- **`(batch …)`** is one revision; a refusal inside discards every write of it; `(save!)` inside is MML5005 "save after
  it" (07-batch). Its queries answer for the model as the batch began (HAM batching.md:31-33).
- **`(undo! n)`** runs alone (after a write MML5005, in a `read` MML1012); past the history it returns `#f`; it takes
  back a merge step, `(redo! n)` restores; undo past a save, then `(save!)`, writes the undone state (07-undo,
  08-undo-after-merge). It undoes whoever's step: read `(revision)` first.
- **Merge:** `(merge! 'b 'check)` answers `(mergeable b)` or `(conflicts b n …)`; plain `merge!` on a conflict is
  MML5004; `'ours` kept main, `'theirs` the branch; `'keep-both` was refused on an attribute-type conflict;
  `drop-branch!` needs `'discard` for unmerged steps (08-branches). Ask before any of those three.
- **`mendix format-lisp SCRIPT…`** rewrites in place, idempotent; `-n` exits 1 when a file would change (03-format-lisp).

## Done when

Per row, 6 of 6 marks in the report: dry run 0 errors, or "applied directly" for a non-destructive row (rule 12) ·
1 apply of that same body · the verification views read back · `(save!)` alone or last (lead) ·
`bin/mendix-gate.sh check <row>` 0 errors · `scripts/<row>.scm` committed. A helper on a branch earns the first three
plus `diagnostics-of` its module and the script file, and writes its `BRANCH-DONE` line (`several-agents.md` §3); save,
gate and commit are the lead's after the merge. Per module: N of N rows carry the six marks, plus one
`bin/mendix-gate.sh build` PASS. A mark not earned is written "NOT RUN: <reason>"; silence is not a mark.
