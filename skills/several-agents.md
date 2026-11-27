# Several agents on one model: the setup, the helper's done line, the merge

**Applies to:** a Mendix CLI 11.16.1 project where the lead splits model work across helper agents on branches.
**Purpose:** the sequence the third field build (multi-agent, 2026-11-27) had to work out by hand, in order. The rules
(ownership, layers, never `claim-document!`, never a git merge) are `dispatching.md` "Model writes"; this file is how.
Tags: **build3** = that build's FINDINGS / hand-backs (F3-n, F3c-n, F3u-n); **par** = the parallel-work probe;
**r7** = verified on a scratch server (probe files named), all Mendix CLI 11.16.1, Linux x64.

## 1. Setup on main, before any branch (lead)

1. Modules, module roles, user roles and the mapping, in one apply on main (build3 `scripts/lead-00-setup.scm`).
   Rename `MyFirstModule` into a LEAD-owned module: it holds the template home page `Home_Web`, and navigation is the
   lead's (F3-9). Renamed the admin user role? Set the string too, or CW8561 (§5).
2. `(save!)` alone, `bin/mendix-gate.sh check setup`, commit.
3. `docs/progress/OWNERSHIP.md`: one row per document or area: owner, branch. Each helper owns a module whole;
   the lead owns navigation, project security, settings, constants, theme, seed data, Marketplace modules, every
   merge, save, gate and app start. From the moment this file exists, `bin/mcp-call.py` refuses a read or apply
   without `--agent` and `--branch` (exit 2): a call without a branch writes on whatever branch is current.
4. Branches, one apply: `(branch! 'h-catalog) (branch! 'h-customers) (branch! 'base-l1) (branches)`. The lead names
   them; `agent-<module>` is only the default (F3c-5). `base-l1` gets no writes: it is main at fork time, which HAM
   does not expose (§4 step 1).
5. One brief per module (`module-brief.md`). Before dispatch, check its security table against its own rules: a
   member that only microflow X may change is ReadOnly for every role, or the role edits it through a Save button
   (F3-15, F3u-10). Every number a decision compares has a default (`mendixcli-app-rules.md` rule 11).
6. `docs/progress/HELPER-ENV.md`, the helper's first commands (build3's, made generic):
   ```bash
   cd <project root>; export JAVA_HOME=<JDK 25> PATH=<JDK 25>/bin:$PATH
   eval "$(bin/mendix-serve.sh env)"   # MENDIX_MCP_URL and the token; never print the token
   bin/mcp-call.py read "(list (projects) (branches))" --agent helper-catalog --branch h-catalog
   ```
   Expected: `(project Shop (current) … (branch h-catalog) (unsaved 0))` and your branch `(current)`; anything else,
   STOP. Every later call: `bin/mcp-call.py read|apply '<forms>' | --file scripts/X.scm --agent <you> --branch <b>`
   (`--time S`, `--fuel N`, `--output N` are the tool's limits). With the MCP tools instead, pass `agent`, `project`
   and `branch` in every call. Never start, stop or kill the server: branches live only in its memory.

## 2. What a helper reads wrong on a branch

- **Revision numbers are project-wide**: helper A's apply `5 6`, helper B's `5 7`, main then reads `7 7`. A jump is
  the other helper, not your branch (build3 F3-6, F3-7, F3c-7).
- **`(unsaved 0)` stays 0 after branch applies**: it counts the saved line. Prove branch work with
  `(view-branch 'main (exists? …))` from main, or your own views (F3u-6; r7 probe-branches2).
- **Definitions are kept per client name and agent name, across sessions** (`mendixcli-lisp-rules.md` rule 6):
  `helper-catalog-spin`, which a helper "never defined", was the lead's test define sent as that agent (build3
  setup-concurrency, F3c-1, F3u-5). Prefix every define with your agent name; `let` inside a row script.
- **`exists?` on a name an entity shares with a module role** answers for the wrong element (§5).
- **Assumptions go in your hand-back**, not `docs/progress/ASSUMPTIONS.md`; the lead copies them at merge (F3c-3).
- **CW0114 / CI8533 after a microflow row** stay until the page row that uses it (F3c-4): expected, say so.

## 3. The helper's done line (what it can earn)

A helper on a branch cannot `(save!)`, cannot run `bin/mendix-gate.sh` (it reads the SAVED file, which has no branch
work) and does not commit (F3-8, F3c-2, F3u-7). Its marks per row: the apply, the verification views, `diagnostics-of`
of its module on its branch, the script file. Its hand-back, `docs/progress/handback-<module>.md`, carries one line per
row, exactly:

```
BRANCH-DONE Catalog-01-domain | branch h-catalog | diagnostics-of Catalog (error warning): () | scripts/Catalog-01-domain.scm
```

The label is the plan row's number or its script name; the diagnostics are pasted, and only `()` counts; the last
field holds only `scripts/<Module>-*.scm` paths, and OWNERSHIP.md must give that branch that module. Write the line
before the lead's merge check: a hand-back changed after it waits for a re-check. Marks it
cannot earn are written `NOT RUN: branch, the lead gates after the merge`. Stage 5 counts such a row as done only
with the lead's passing `bin/mendix-gate.sh check merge-<branch>` after the merge (`merge-h-catalog+h-customers` for
one check of both); a line with no merge check, or a failed one, stays PENDING (`gate-check.sh` stage5_cli_check).

## 4. The merge (lead), one branch at a time, in dependency order

1. **What did the branch change?** HAM has no form for it (`(apropos "branch")`: branch! branches use-branch
   drop-branch! in-branch view-branch; r7). Run `bin/branch-diff.py h-catalog=Catalog h-customers=Customers
   --base base-l1`: one read that compares every module and project document on each branch with the base. Exit 1
   lists each document OUTSIDE its owner's module (r7 probe: `h-b changed DomainModel in Catalog OUTSIDE Customers`);
   read it and decide before any merge. `(merge! b 'check)` says `(mergeable b)` for such a branch (build3 F3-2).
   Without `--base` it compares with the CURRENT main: after the layer's first merge every later branch shows the
   merged module OUTSIDE (r8 probe, false exit 1), so diff EVERY branch of the layer before the first merge.
   After the last merge, `(drop-branch! 'base-l1)` (no steps: nothing to refuse, r8).
2. `(view-branch 'h-catalog (diagnostics-of 'Catalog '(error warning)))` in a read.
3. `(merge! 'h-catalog 'check)` in its own apply, then `(merge! 'h-catalog)`: a plain merge removes the branch
   itself (build3 h-customers; r7 h-a: `(branches)` no longer lists it).
4. Not a detector: a documents-only merge then `(drop-branch! b)` refuses ALWAYS, outside write or not (build3 F3-11).
5. After the last merge: `(project-diagnostics 'error)`, `(save!)` alone (it says when a branch is still unmerged:
   "branch h-b holds changes that are not merged (40 touched elements), so the save leaves them out", r7),
   `bin/mendix-gate.sh check merge-<b1>+<b2>`, the hand-backs' assumptions into ASSUMPTIONS.md, then
   `bin/mendix-gate.sh build`, commit.

## 5. Facts met on branches (r7 = scratch-verified)

- `(exists? 'Customers.Customer)` with entity and module role of that name: `#t` before the entity exists (the
  role), `#f` after (ambiguous): HAM's idempotent `(if (not (exists? …)) (add-entity! …))` misfires both ways. Use
  `(exists? (car (find-name "Customer" 'Entity)))` (`#t`) or give the entity another name (F3u-1; r7 probe-branches2).
- `(rename! 'Administrator "ShopAdmin")` leaves `adminUserRoleName` at "Administrator": CW8561. Fix:
  `(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'adminUserRoleName "ShopAdmin")))`
  (build3 F3-4, `lead-01-admin-role-name.scm`; r7 reproduced CW8561).
- Two applies on two branches at the same instant both ran (elapsed .490 / .493 s, revisions `5 6` and `5 7`), and
  two helpers applying minutes apart saw 0 refusals, 0 waits, 0 stale reads (19 calls on h-customers) (build3 setup-concurrency
  round 4, F3c-7, F3u-9). Not proven: a long run.
- Layer 2 on merged helper modules needed no edit of them; cross-module associations live in the layer-2 module
  (build3 F3-19).

**Done when:** OWNERSHIP.md names 1 owner per module and lead area; N of N helpers proved their branch in their
first read; N of N branches diffed with `branch-diff.py` (0 outside, or each outside document decided) and merged
plainly after a `'check`; 0 `claim-document!`; 1 save and 1 `check merge-…` PASS after the last merge; every helper
row has its BRANCH-DONE line.
