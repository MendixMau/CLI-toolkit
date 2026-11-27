# BRD to Build Plan: the trigger-only sections (on demand)

**Applies to:** Mendix CLI 11.16, read beside `brd-to-build-plan.md`.
**Purpose:** the sections of `brd-to-build-plan.md` that only some plans need, moved here verbatim (2026-11-27) so
a one-module or no-BRD plan reads the row schema and the closing rows without them. Open the section whose trigger
fires: a confirmed Marketplace Buy (Step 0), a module with a workflow, BRD leaves to claim (Step 5b), a clickable
prototype (prototype route), or the field history behind the closing rows.

## Step 0: Import Confirmed Marketplace Dependencies (moved body)
**This step consumes a decision — it does not make one.** The confirming happens upstream, at `conversion-runbook.md`'s Stage 3 `✋` gate (`architecture-blueprint.md` Step 4 fit-gap, owned by `architect-agent`). If you arrive here and `architecture/fit-gap.md` has "maybe, decide if needed" rows instead of a resolved **Buy**/**Build**/**Native**/**Config** verdict, that gate wasn't actually closed — go back and close it; don't quietly decide it here to keep moving.

If `architecture/fit-gap.md` has any confirmed **Buy** verdicts, resolve them now — before Step 1, before any domain-model script, before the skeleton build begins:

The Mendix CLI imports a package but does not download one. Follow `mendixcli-gotchas.md` → "Marketplace import": download the `.mpk` (still needs the old tool, `mxcli marketplace download <id>`, and a PAT; without it the download is a step for the person at the keyboard, written as its own `RUN` row), `mendix module-import <file.mpk> <App.mpr>` with dependencies first, `(update-widgets! 'Module)` and `(update-design-properties! 'Module)`, `(save!)`, then `bin/mendix-gate.sh build`. Do not guess a form.

**Verify each install by what it is.** A module package resolves with `(ref 'Module)` through `read`. A **widget-only package** (Charts, for example) installs as `widgets/<Name>.mpk` and **never** appears as a module, so a plan row verified that way never passes. Verify it by the file instead: `ls widgets/Charts.mpk` (or the widget's own `.mpk` name), and say which check applies in the row's acceptance line.

**Why this has to happen before scripting, not during it:**
- The dry run of a script through MCP `read` and `bin/mendix-gate.sh check` validate that referenced entities, microflows and associations exist, and they cannot validate a reference into a marketplace module that isn't imported yet.
- Whoever (or whichever `build-agent`) drafts a script against the marketplace module needs to read its real entity, microflow and association names first (`(entity-view 'Module.Entity)`, `(documents 'Microflow 'Module)`) — guessing them produces scripts that look right and fail at the dry run.
- A module imported mid-build, after other modules already reference stubs for what it should have provided, means re-wiring those stubs — the exact rework this whole skill exists to prevent (see "Why This Step Exists" above).

If fit-gap.md has no confirmed "Buy" verdicts yet — only "maybe, decide if needed" — resolve that decision first (back in `architecture-blueprint.md` Step 4) rather than deferring it into the build.

## Step 5: why the closing rows are rows (moved)
**Why the closing rows are rows, not a step in the build loop (an unattended field build,
2026-09-27).** A 137-row plan was built unattended to DONE. The full e2e suite showed 62 pass and
0 fail, and a time-and-outage run proved the escalation and ERP paths. The project looked finished.
Asked for a "% done", the Stage 5 gate ran for the first time and showed the module-close script of the time at 0 of 7
modules, look / sweep / journeys each 0 of 7, the coherence pass, walking skeleton and
design-reaches-app checks never run, 8 owed artifacts missing, and `PROJECT.md` still at Stage 4.
`iterative-build-loop.md` requires all of it (steps 3–5 and 17). But the build prompt walked the
plan's rows, and the plan's only verification rows were each row's own DONE check. Nothing that
walks a plan does a step the plan does not list. Give the close a row and it gets numbered,
depended on and run.

**Why this is a schema and not advice (a customer training round, 2026-08-25).** That plan had 35 build
rows and one coverage ledger at the end — zero verification rows. Nobody omitted them: the row
schema in use was `# / script / produces / depends on / write mode / state`, every column of which
describes a build. There was nowhere to write "prove the mapping returns 202" or "run the journey",
so no one did, and a day's work went unverified on machines where the build gate was also
silently skipping. Give verification a row and it can be numbered, depended on, counted, and
rendered in `progress-report.html` like anything else.

## A module carrying a workflow gets a construct row (moved body)
**Read `workflow-structure-rules.md` §11 and §12 before writing the phase.** Any module whose
build includes a workflow gets one extra `BRIEF`-adjacent line listing **every construct
the Stage-3 workflow diagram asks for**, each marked from §11:

| Construct (from the diagram) | §11 status | Where it gets built |
|---|---|---|
| single user task + outcomes + role XPath targeting | proven | script NN |
| parallel split, 7 paths | proven | script NN |
| non-interrupting timer event sub-process | **hand-add (not writable by a form)** | checklist row NN-h |

A construct marked *hand-add* becomes its **own numbered row** — `Kind: RUN`, Step
"add <construct> on <activity> by hand, save", with the same `Depends on` and `State`
cells as any other row. It is never a footnote, never a sentence in the brief, and never left out
because no form expressed it. No Mendix CLI equivalent to list which constructs a form can write: ask `(apropos "workflow")` and load server skill `mendix-workflows` before marking one hand-add.

The failure this prevents, in full: No form writes the construct → the build script omits it →
`mendix check` passes, the module reports **done** → and the escalation the
requirements asked for does not exist in the product. Every gate in the chain is green, because
every gate checks what was written, and nothing checks what was *supposed* to be written. The
construct row is the only place that comparison happens.

Row 10 of `workflow-structure-rules.md` §12 is the denominator: N constructs in the diagram, N
rows in the plan. If those two numbers differ, the plan is not finished.

## Step 5b: claims (moved body)
**The incident (2026-07-29, Order_List / F001).** The row read:

```
4 · f001-04-page-orderlist.scm | page skeleton | filter bar · grid · footer
```

Six BRD requirements vanished behind it — the action bar, row-click navigation, footer
pagination, a mandatory AI panel (BR-07), `ACT_Order_OpenDetail`, and two alternate flows.
`mendix check` was clean, the page existed, and nobody noticed for days. `coverage-ledger.md` names the
root cause: *"No traceability back to source — no row said which BRD fields it discharged. Loss was
undetectable because there was nothing to check against."*

**The second measurement (2026-08-20).** `claims` was designed as the fix, and `coverage-ledger.md`
consumes it — but nothing ever required an author to write it. A real 12-BRD migration plan
(PROJECT-A, authored 2026-08-06) contains **zero** occurrences of `claims`. There is now no way to know
what that plan dropped without reading twelve BRDs against a built app. A field that is only needed
by a downstream check gets written by nobody; that is why this step sits here, in Step 5, and not in
the ledger skill.

### Format

Directly under each row, a `claims:` block, one pointer per line:

```
5 · 05-orders-pages.scm | Order_List page + supporting microflows
claims:
  /pages/0/buildComposition/gridColumns/* (7)
  /pages/0/buildComposition/filterBar/* (3)
  /pages/0/buildComposition/actionBar/* (2)
  /pages/0/buildComposition/rowClick
  /pages/0/buildComposition/footer
  /pages/0/buildComposition/rightPanel
```

Three rules, all of them from `coverage-ledger.md` §"Expansion rules" — that skill is the authority
on the format and on how the pointers are checked; this step only makes writing them part of
authoring a row:

- A bare pointer claims exactly that leaf.
- A wildcard **must carry a count**: `/a/b/* (N)`. An uncounted wildcard silently absorbs every
  requirement added to the BRD after the plan was written, which is the same failure again.
- Claiming a container is not a claim. Leaves and counted wildcards only.

### Accepted forms

The `claims:` header and the pointer lines under it may be written any of these ways —
`project-bin/_claims.sh` (the single reader, wired into `coverage-preflight.sh`) accepts all five.
Prefer plain; the others exist because real plans use them, most often because an agent copied this
skill's own worked example above, which is itself inside a fence:

- **plain** — `claims:` on its own line, pointers indented underneath, no fence. The form shown
  above and the one to write for a new row.
- **fenced** — a bare ``` ``` ``` fence wraps the whole block and `claims:` is the first line
  inside it. This is what copy-pasting the worked example above produces.
- **fenced-under** — `claims:` on its own line, then a ``` ``` ``` fence opens on the next line
  around the pointers. Older convention, still read.
- **fenced with a language tag** — ```` ```claims ```` opens the fence directly, with no separate
  `claims:` line at all.
- **note** — `claims: (some prose)` — the header line itself carries a parenthetical note;
  pointers still follow indented underneath, same as plain.

Whichever form is used, one pointer per line, and a pointer is either:

- **leading-slash**: `/pages/0/buildComposition/rowClick` (the form used above), or
- **BRD-prefixed, no leading slash**: `F001/domainEntities/Dashboard/attributes/Name` — useful
  when a row claims leaves from more than one BRD and the pointer needs to say which.

A pointer may carry one trailing annotation, always in parentheses:

- a count, digits only — `/a/b/* (7)` — this is the wildcard-count contract above; `expand_claims`
  in `bin/coverage-check.sh` is the sole authority on what a count expands to, unchanged by this.
- or a free-text note — `F005/domainEntities/Account (Administration, not created here)` — kept
  off the pointer and discarded, not treated as a count.

A range, `F001/businessRules/BR001..BR004`, counts as **one** literal pointer — it is not expanded
into four here; `expand_claims` stays the one place that expansion happens.

A leaf that is real but deliberately not built by any row — deferred to a later slice, descoped,
blocked on an open question — is not omitted. It goes in the coverage ledger with a category and a
reason (`coverage-ledger.md` §"Ledger Categories"). Omission is the thing this step exists to stop;
a written "not now, because X" is fine.

### This applies to new rows only

**A row authored from this point forward carries `claims`. A row that already exists does not have
to, and a build plan written before this section existed is not defective, not incomplete, and not
a finding.** Projects whose plans predate the convention — PROJECT-A among them — are in a known,
accepted state. Do not flag them at the operator, do not report their plans as broken, do not open
an improvement-register entry for them, and do not start a backfill unless the user explicitly asks
for one. Retrofitting claims onto a plan whose build is already underway means re-reading every BRD
against a built app, which is expensive, and the value is in the rows still to be written.

If you edit an existing plan to **add** a row, that new row carries `claims`. The rows around it
stay as they are; a plan may legitimately be half-claimed for the rest of its life.

### Nothing blocks on this

This step adds no gate, no exit code, and no script that refuses. It changes no existing check —
`coverage-ledger.md`'s Stage 4 verdicts are exactly as they were. It is authoring guidance, and at
most an advisory note in chat ("rows 7–9 are new and carry no claims — want me to add them?"). A
surprising new blocker in a shared toolkit gets switched off, and then the guidance is gone too.


## Every page names its prototype route (moved body)
When the project has a clickable prototype (`design-artifacts.md` Step 3), the page list in the plan carries one more column: the route of the screen the page is built against, copied from the BRD's `pages[].route` (`brd-generation.md`).

| Page | Module | Wire point | Prototype route |
|------|--------|------------|-----------------|
| `Order_Overview` | OrderRegistration | Main nav > Orders | `#/order-list` |
| `Order_NewEdit` | OrderRegistration | opened from `Order_Overview` | `#/order-edit` |

WHY. The build checks find a page's wireframe by name, and page names and wireframe names drift apart as soon as the target model is renamed (on one project every page missed). `PAGE-MAP.tsv` is the fix, and this column is its content: each row becomes one map line, written once here instead of reconstructed page by page during the build.

```
# design/wireframes/PAGE-MAP.tsv, generated from the table above
Order_Overview	../prototype.html#/order-list
Order_NewEdit	../prototype.html#/order-edit
```

A page with no route is either a page no use case reaches (check it against `brd-validation.md` check 8 before planning a script for it) or a page with no prototype screen, which `ui-preflight-pages.md` Step 1 stops on. Decide which now; an empty cell is not a decision.
