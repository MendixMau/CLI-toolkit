# Mendix best practices: which page, which guide, which check

**Applies to:** any Mendix CLI project.
**Purpose:** answer "is there a Mendix best practice for this, and what checks it here?" with one row. An index, never a copy: the
practice stays on the Mendix page.

**When:** a finding code (`MXP…`) needs its reason, you want the official page behind a design choice, or you are about to state a Mendix
best practice from memory.

## Use it

1. **Before you build:** find the row and open the guide. No row: read
   [Development Best Practices](https://docs.mendix.com/refguide/dev-best-practices/), do not answer from memory, and add the row.
2. **After you build:** `bin/mendix-gate.sh lint <Module>...` prints the count per code; look each `MXP` code up here.
   **It says nothing about best practices while the app has errors.** The CLI then prints `0 recommendations` and a note that the checks
   were skipped (seen 2026-12-28, CLI 0.9.0-beta, also with one error in a new blank app). Get to 0 errors first.
3. **For a judgement and not a count**, the CLI's own review skill: `(skill 'mendix-review)`, with `(performance-view 'M)`,
   `(architecture-view)`, `(posture-view 'M)`, `(accessibility-view 'M)`.

## The index

Addresses below are under `https://docs.mendix.com/`. "none" means that this kit has nothing for it: read the page.

| Area | Mendix page | Guide here, before the write | Check, after the write |
|---|---|---|---|
| Names and app setup | `refguide/dev-best-practices/` | `mendixcli-app-rules.md`, `module-folder-convention.md` | `(naming-view 'M)` |
| Microflow size, one job each | `refguide/extracting-and-using-sub-microflows/` | `microflow-preflight.md`, `learned-microflow-patterns.md` | `(review-view 'M)` |
| Create, change or commit in a loop | `refguide/performance-best-practices/` | `microflow-loop-antipatterns.md` | MXP004, MXP005; `bin/mendix-gate.sh model-checks` |
| Committing one variable twice | same page | `microflow-preflight.md` | MXP012 |
| Retrieve or a call in a loop | `refguide/community-best-practices-for-app-performance/` | `microflow-loop-antipatterns.md` | `(loop-pitfalls 'M.MF)`; model-checks for a call that commits or deletes |
| Bounded lists, batches | `refguide/community-best-practices-for-app-performance/` (Microflow) | `microflow-preflight.md`, "Bounded lists" | none: the pre-flight is the only check |
| Writes near the end of the flow | `refguide/performance-best-practices/` | `microflow-preflight.md` | MXP014 |
| Microflow that could run in the browser | same page | none | MXP006 |
| Errors of an outside call | `refguide/error-handling-in-microflows/` | `rest-integration-first-time-right.md`, `rest-call-example.md` | none |
| Validation | `refguide/setting-up-data-validation/`, `refguide/validation-rules/` | `learned-microflow-patterns.md` | none |
| Event handlers on an entity | `refguide/event-handlers/` | `learned-microflow-patterns.md` | none |
| Keeping objects that live in memory only (caching them on the session) | `refguide/performance-best-practices/` | none | MXP008 |
| Calculated attributes, inheritance | `refguide/performance-best-practices/` | `modularize-domain.md` | MXP001, MXP002, MXP009 |
| Indexes for sorting and filtering | `refguide/indexes/`, performance page | `mendixcli-app-rules.md` rule 9 | MXP003, MXP007, MXP016; model-checks |
| Access rules, row limits | `refguide/access-rules/`, `howto/security/best-practices-security/` | `security-is-not-a-later-script.md` | `(access-view 'M)`, `(role-matrix 'M)`; MXP010, MXP013, MXP015; `bin/mendix-gate.sh risk-checks` for what an outside role may write |
| Pages in the navigation that no role may open | `refguide/access-rules/`, `howto/security/best-practices-security/` | `security-is-not-a-later-script.md` | `(navigation-pages-without-roles 'M)`; `(access-view 'M)` |
| Session length, sign-in | `refguide/security/`, `refguide/session-management/` | none | none; read `(security-view)` |
| Module borders | `refguide/community-best-practices-for-app-performance/` (Domain Model) | `modularize-domain.md` | `(architecture-view)`, `(module-cycles)` |
| Pages: nesting, grids, forms | same page (Pages) | `ui-preflight-pages.md`, `learned-page-patterns.md` | MXP011 |
| A question before a delete | none known | `ui-preflight-pages.md`, "Confirm before delete" | `bin/mendix-gate.sh risk-checks` |
| Documentation on entities and microflows | `refguide/dev-best-practices/` | none | none; `(set-documentation! …)` writes it |
| A note in a large microflow | `refguide/annotations/` | `microflow-preflight.md` | `(microflows-needing-annotation 'M)`: more than 10 elements or 2 decisions and no note |
| Layout of the microflow canvas | `refguide/extracting-and-using-sub-microflows/` | `microflow-preflight.md`, "Layout" | none; `(layout-microflow! 'M.MF)` places everything again |
| Testing | `refguide/testing/` | `testing-shape.md`, `unit-test.md` | `bin/mendix-gate.sh test` |

Checked 2026-12-28: the 15 pages answered 200, and MXP001 to MXP016 are the headings of the performance page. Not checked: that this CLI reports
every one of the 16 codes. The `MXS` security codes have no public page we know of; `bin/mendix-gate.sh lint` turns them on.

## Keep it true

A row is wrong when its page is gone or its code has another meaning. Correct it in the change that found it, and look at the page with
`curl -sIL -o /dev/null -w '%{http_code}' <address>`. A code from `lint` without a row gets a row.
