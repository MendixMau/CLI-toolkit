# Skill: fast-look — the module-close LOOK in about a minute

**Applies to:** any Mendix CLI project (Stage 5-6), every entry mode
**Purpose:** run module-review.md stage 4 (LOOK) on a warm app with a scripted capture, mechanical layout checks and one
image per page for an independent reviewer, so a module's visual review costs about a minute instead of 35-50.

## When

- **Module close** (`mendixcli-build-loop.md`, "Module close"): `bin/fast-look.sh <Module>` covers every page of the
  module. Its report discharges the module's `look` obligation like any other LOOK report.
- **A fix round inside a module** (polish loop, judge or LOOK findings fixed): `bin/fast-look.sh --changed` shoots only
  the pages the model change can show on. A changed-only packet is for the reviewer and the fixer; it never discharges
  a module (`report` refuses it), because pages nobody changed are never re-found by it (J3-01, a P2 date format, sat in
  r6's shots and only a full pass caught it). Close the round with a full `bin/fast-look.sh <Module>`.
- **The final LOOK** (`module-review.md` "The final LOOK", Stage 6): a packet gives it screenshots and is not the review. That
  stays independent reviewers judging every page, as every role, on the commit the release package is built from
  ("Many modules at once", step 8). The app they open is the warm one: the package has no demo users.
- **Not** the release judge: it runs the release package itself (`build-judge.md`) and takes no packet as evidence.

## Before the first run (once per project)

1. `tests/users.json` (`{"role label": "login name"}`, the journeys' file) and `DEMO_PW` in the environment, demo users
   on (`mendixcli-build-loop.md` "Demo passwords"). Playwright as for the journeys.
2. `tests/look-recipes.json` for every page that has no URL or needs a parameter. A page the capture cannot reach
   holds the module: `report` refuses until a recipe shoots it or the register waives that page
   (`bin/gate-check.sh --waive look/<Module.Page> --reason "..."`, then a `NOT DONE` line). Recipe steps:
   `{"go": "<url>"}`, `{"row": ["<grid>", "<text>"]}`, `{"first": "<grid>"}`, `{"click": "<widget>"}`,
   `{"tab": ["<tab container>", "<caption>"]}`, `{"page": "<Module.Page>"}` (reach that page first), `{"waitFor": "<css>"}`;
   optional `"roles"` per page and a top-level `"dateFormat"` regex (header of `bin/look-capture.js`).
   Example: `"Orders.Order_Edit": { "steps": [ {"go": "orders"}, {"first": "orderGrid"}, {"click": "editButton"} ] }`.
3. Commit the model before the module-close capture. The report stamps `VALID AT` with the commit the capture ran on;
   a capture of an uncommitted model can be reviewed but `report` refuses it (demo users switched on do not count).

## The run

```sh
bin/fast-look.sh <Module>          # warm app, pages from the model, capture + dom-check, tiles, packet
```
It prints the time per step and the packet path, `design/ui-reviews/fast-look/<run>/<Module>/PACKET.md`.

1. **Warm app** — `bin/warm-app.sh up` starts the app (the data-keeping form for this CLI, `mendixcli-gotchas.md`) only when the saved model, theme or widgets changed since the
   last start (stamp `.mendix-serve/served-model`). When another client holds the MCP server (409, CLI 11.16.x only), run
   the start (`bin/warm-app.sh form` prints it) through `mcp__mendix__apply`, then `bin/warm-app.sh mark`, then `bin/fast-look.sh <Module> --no-start`.
2. **Review** — dispatch ONE reviewer agent per module (Sonnet is enough; modules in parallel), never the lead or a build agent
   (`report` refuses a `Reviewer:` line naming them),
   with only the packet path. It reads `PACKET.md` and every tile it lists, and fills `VERDICTS.md`: per page a
   `WIREFRAME-MATCH` value and one line per finding with the packet's severity scale; each flag group confirmed or
   dismissed. The tiles and flags do not judge wording, consistency, links or data logic: the reviewer does.
3. **Report** — `bin/fast-look.sh report <Module>` writes `design/ui-reviews/ui-review-<Module>-fast-<date>.html`
   (headline `N of M pages`, `VALID AT`, `Reviewer:`, `PROOF-OF-LOOK` at 1280 and 390, `WIREFRAME-MATCH`, `NOT DONE`,
   `Open totals` counted from the verdicts). Commit it with its run folder (rotation keeps the 3 newest runs and every run a report cites). Fix, re-run, until `Open totals P1: 0 · P2: 0`.
   `bin/gate-check.sh <project> 5` then reads it as the module's `look` mark.

Completion: the report's headline is M of M pages (or each missing page is waived, with its `NOT DONE` line), 0 P1 and 0 P2, and the
gate's `look` row names the module discharged.

## Many modules at once: one frozen commit, one fix batch

**When:** two or more modules are owed a LOOK: they close together, or Stage 6 (the review rounds and the final LOOK). The
lead runs it. Failure it prevents: one build reached its release candidate in 6.9 hours, then spent 13.75 in whole-app
review rounds run one after another, each with its own build, restart and suite.

1. **Freeze.** Commit, start the app on that commit, note `git rev-parse --short HEAD`: every reviewer's `VALID AT`. Until the
   last reviewer reports: no apply on main, no `(save!)`, no app start, no theme edit. A reviewer's next read shows an
   unsaved apply on main. Draft the next rows as scripts or on a server branch, which reads of main do not show.
   **No journeys either**, nor a seed or demo reset: `bin/journeys-run.js` restores the seed snapshot before it runs and
   writes records, so a reviewer's list empties while it looks. Run them before step 2 or after step 5's last report.
2. **Capture once:** `bin/fast-look.sh <A>,<B>,<C>` or `--all` writes one packet per module. It signs in every role at
   once and signs them out at the end, so it runs before any reviewer signs in.
3. **Dispatch:** one fresh review-agent per module that did not build it, plus one for the **shell**: the sign-in page, every
   role's menu and home page, the same element looking the same across modules, the `Displayed fact:` rows, the Stage 6
   lines of its stub. N modules = N + 1 briefs, each with the frozen commit, the module, its pages by name and their count,
   the packet path and its output file. Reviewers never write to the model, start the app or commit. Files:
   - module: the packet's `VERDICTS.md`, or `ui-review-<date>-<Module>.html`. It names no other module: that goes to the shell.
   - shell: `design/ui-reviews/shell-review-<date>.html`, headline `K of K shell surfaces` (K = sign-in page + a menu and a home
     page per role). **Never `ui-review-*`:** the `look` gate takes the newest such file that mentions a module as that module's
     review, so a shell report citing two home pages read `look PASS 2 of 2`, and hid an open P1.
   - sign-in page: its two proof lines alone in `ui-review-<date>-signin.html`: `1 of 1 pages`, `VALID AT`, `Reviewer:`,
     `PROOF-OF-LOOK: theme.login@1280` and `@390`. No module name anywhere in it.
4. **Seats:** the trial runtime has 6 per running app, one per signed-in session; keep 1 spare. Reading a packet takes none. A
   reviewer that drives the app holds one role at a time and signs out before the next. After the capture and before each
   dispatch, `(app-users)`. It lists a name once, however many sessions that user has (three reviewers signed in
   as one role user count as one name), so: free seats = 5 − reviewers now driving − listed names no reviewer uses. The shell and the largest modules go first;
   the others wait, and are dispatched as reports come in, after a new `(app-users)`.
   - A sign-out that failed: the reviewer reports `SEAT HELD: <user>`; it frees after `SessionTimeout` (10-15 minutes).
   - A refused sign-in (560, 402, `Maximum number of sessions exceeded` in the log): no retry loop. The reviewer returns what
     it has as `BLOCKED: seats`; the lead waits until `(app-users)` is short enough and dispatches the missing pages again.
     Still full after 15 minutes: collect every running report, then the empty-database start (`mendixcli-gotchas.md`) and the seed.
5. **Collect, then fix.** Wait for N + 1 of N + 1 reports. The lead makes one list (one cause on many pages = one finding),
   adds the P1 and P2 rows to `docs/improvement-register.md` itself (parallel writers lose rows), and fixes all of them, and
   the P3s that cost nothing extra, in one batch: one build, one restart, one run of the test ids the fixes touch.
6. **Re-review the change:** commit, `bin/fast-look.sh --changed --base <frozen commit>`, then only the reviewers of the pages it
   lists plus the shell, on the new commit. One batch and its re-review is one round.
7. **Stop the rounds** at the first of: 0 P1 and 0 P2; or R rounds (`Pipeline mode`: 3, high-quality 5; a `UI polish: <N>% / <R>
   rounds` line in PROJECT.md overrides). After R rounds: what is open stays in the register, the gate's `look` row stays
   owed, and the person decides (unattended: `FINDINGS.md`, go on with other work). Never write 0 to get out. A P3 never starts a round.
8. **Last full pass = the final LOOK**, once, at Stage 6: after the rounds ended (also when R ran out on P2s, never with an open
   P1), the release build and the final unhappy pass, all on the last commit. `--all`, N + 1 reviewers, `report <Module>`
   for each, and the joined `final-look-<date>.html` (every part's `Reviewer:` and proof lines verbatim, the shell's too, one
   `VALID AT`, the summed `Open totals` last). A first wave that met those conditions and ended at 0 and 0 is already that
   pass. A P1 or P2 it finds: the next round if R allows, else as step 7.
9. **The pre-judge gate** (`build-judge.md`) on the same commit, by agents that did not build the app; **then the judge**. Neither
   counts in R: each pre-judge shortfall or NOT DEMO-READY is one batch, step 6 once, step 8, the pre-judge gate again (Stage 6
   fails when the app changed after its commit), a new judge.
10. **Log** in `docs/progress/METRICS.md`: `review-tail: freeze <UTC>, RC <UTC>, DEMO-READY <UTC>, rounds <n>, judges <n>,
    reviewers <n>, P1/P2 per round <a/b, c/d>`. That this saves hours is an estimate until a build logs it (hours after RC, rounds).

**Several apps under `apps/<App>/`: this section does not work yet.** `bin/fast-look.sh` finds one model (root or `app/`) and exits
2; the `look` gate cannot tell two apps' modules of the same name apart; one app's `final-look` file discharges the
row for the whole repository. Until then review one app after the other by hand (`module-review.md` stage 4, reviewers of
that app in parallel, step 4's seats), and write one `final-look` only when every app is done: `<n> of <n> pages, <a> of <a> apps`.

## What --changed may skip (`bin/model-impact.py`)

Pages whose unit, snippet, layout, data-source flow or calculated attribute changed, or that an SCSS rule names
(`.mx-name-X`, a mixin called with a widget name, a class on their widgets, grid/popup/tab/list widget classes), are
shot; a page reached only by a changed button flow is not (that is journeys). Everything is shot when a layout,
navigation, menu, security, system texts, settings, a JavaScript action, a widget `.mpk`, `index.html`, a theme `.js`, a
snippet on more than 5 pages, or an SCSS line that maps to no widget changed. Field data: 0 pages skipped in the first
three fix rounds of a build, 33, 44 and 46 of 52 in the last three.

## Field run (EssentialsBank copy, 2026-12-21, 4 CPUs, CLI 0.0.11-beta, load 0.2-3.7)

| step | Inventory, 13 pages (module close) | page change, `--changed` | SCSS change, `--changed` |
|---|---|---|---|
| warm app | 0.1 s (fresh) | 6.9 s (`applied reload`) | 0.5 s (`applied styling`) |
| pages from the model | 1.0 s | 4.6 s (1 of 51 pages) | 5.2 s (1 of 51) |
| capture + dom-check, N=6 | 19.2 s (63 visits, sign-in 2.7 s) | 4.7 s | 4.7 s |
| tiles / packet | 4.5 s (25 tiles) / 0.05 s | 0.7 s | 0.8 s |
| **script total** | **25 s** | **17 s** | **11 s** |
| reviewer (one agent, the tiles) + `report` | ~40 s + 0.06 s | | |

Catalog (9 pages, 48 visits): 19 s. The gate read the Inventory report: `look` 1 of 6 modules discharged,
WIREFRAME 13 of 13 (0 of 6 with the report removed). Cold first `(start-app!)` of the session: ~80 s.
Start the app once per session and keep the server up. Speed experiments E1, E2, E4 and E5 (2026-12-20) measured the parts.

## Known limits

- Opening a "New" page creates a draft object: the capture runs on the dev database. Throw-away data only.
- dom-check (header of `bin/look-dom-check.js`) caught 6 of 13 known findings in its field run and every layout-class
  one; `unlabeled`, `reqNoMark`, `console` and `http` have no proven positive yet. Expect a few false flags on a new app.
- A page state the recipe never reaches (a message after Submit) is not shot: add a recipe step.
- A trial runtime has 6 sessions: the capture signs every role out and checks the logout answered 200.
- Tiles hide a wireframe's `.wf-contract` and `.wf-notes` only; a project that names its contract table otherwise sees
  it in the tile (EssentialsBank's yellow table did show).
- The 409 path (CLI 11.16.x: the lead's Claude session holds the server, then `bin/warm-app.sh mark`) is written from E1, not field-run.
