# Skill: fast-look — the module-close LOOK in about a minute

**Applies to:** any Mendix CLI project (Stage 5-6), every entry mode
**Purpose:** run module-review.md stage 4 (LOOK) on a warm app with a scripted capture, mechanical layout checks and one
image per page for an independent reviewer, so a module's visual review costs about a minute instead of 35-50.

## When

- **Module close** (`mendixcli-build-loop.md`, "Module close"): `bin/fast-look.sh <Module>` covers every page of the
  module. Its report discharges the module's `look` obligation like any other LOOK report.
- **After a fix** (judge or LOOK findings fixed): `bin/fast-look.sh --changed --base <commit of the last look at these pages>` shoots only
  the pages the model change can show on. Without `--base` it compares with the last fast-look of any module in this checkout, else with HEAD: a committed fix can then give 0 pages, which is not looked at. A changed-only packet is for the reviewer and the fixer; it never discharges
  a module (`report` refuses it), because pages nobody changed are never re-found by it (J3-01, a P2 date format, sat in
  r6's shots and only a full pass caught it); that full pass is the final LOOK.
- **Not** the final LOOK (`module-review.md` "The final LOOK", Stage 6) and not the release judge: both stay full,
  independent reviews of the whole app on its release package. `--all` can feed them screenshots; it does not replace them.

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
3. axe-core for the accessibility check; without it the check reads UNMEASURED, never clean. Playwright installed in `tests/`:
   `(cd tests && npm i -D axe-core)` (a `package.json` that init or sync wrote there since 2026-12-28 has it already). Playwright
   from anywhere else (preinstalled, global): `npm i --prefix .mendix-serve axe-core`, once per checkout. An install in `tests/`
   would there fetch a second Playwright without its browser, and the journeys fail with `Executable doesn't exist`.
4. Commit the model before the module-close capture. The report stamps `VALID AT` with the commit the capture ran on;
   a capture of an uncommitted model can be reviewed but `report` refuses it (demo users switched on do not count).

## The run

```sh
bin/fast-look.sh <Module>          # warm app, pages from the model, capture + dom-check, tiles, packet
```
It prints the time per step and the packet path, `design/ui-reviews/fast-look/<run>/<Module>/PACKET.md`.

1. **Warm app** — `bin/warm-app.sh up` starts the app (the data-keeping form for this CLI, `mendixcli-gotchas.md`) only when the saved model, theme or widgets changed since the
   last start (stamp `.mendix-serve/served-model`). When the lead's Claude session holds the MCP server (409), run
   the start (`bin/warm-app.sh form` prints it) through `mcp__mendix__apply`, then `bin/warm-app.sh mark`, then `bin/fast-look.sh <Module> --no-start`.
2. **Review** — dispatch ONE reviewer agent per module (Sonnet is enough; modules in parallel), never the lead or a build agent
   (`report` refuses a `Reviewer:` line naming them),
   with only the packet path. It reads `PACKET.md` and every tile it lists, and fills `VERDICTS.md`: per page a
   `WIREFRAME-MATCH` value and one line per finding with the packet's severity scale; each flag group confirmed or
   dismissed. The tiles and flags do not judge wording, consistency, links or data logic: the reviewer does.
3. **Report** — `bin/fast-look.sh report <Module>` writes `design/ui-reviews/ui-review-<Module>-fast-<date>.html`
   (headline `N of M pages`, `VALID AT`, `Reviewer:`, `PROOF-OF-LOOK` at 1280 and 390, `WIREFRAME-MATCH`, `NOT DONE`,
   `Open totals` counted from the verdicts). Commit it with its run folder (rotation keeps the 3 newest runs and every run a report cites). Fix the P1s and look at those pages (`--changed`, an addendum); open P2s go to the final LOOK.
   `bin/gate-check.sh <project> 5` then reads it as the module's `look` mark.

Completion: the report's headline is M of M pages (or each missing page is waived, with its `NOT DONE` line), 0 P1 and 0 P2, and the
gate's `look` row names the module discharged.

## Several reviewers at once: one per module, one for the shell

For a module close of several modules, or the final LOOK of an app too big for one reviewer. The split changes who looks, not what is
owed: a final LOOK still covers every page as every role (`module-review.md` "The final LOOK").

1. **Commit, start, capture, in that order.** Commit the model and theme, then run `bin/fast-look.sh <A>,<B>` or `--all` once: it starts
   the app on that commit when needed and writes one packet per module. Without packets, start the app yourself (`bin/warm-app.sh up`).
2. **Then freeze** (beside the behaviour review: only the worktree, below). From here until the last reviewer reports, nobody applies to main, saves, edits the theme, starts the app, or runs
   journeys or a data restore on the app they look at. *Failure: a journey run restores the seed snapshot, and the list a reviewer is
   judging changes under it.* All reviewers write that commit as `VALID AT`. Each runs `git log --oneline <commit>..HEAD -- '*.mpr'
   '*mprcontents*' '*theme/*' '*themesource/*'` before reporting: any line printed means the app moved, and the report says `STALE`, not a verdict.
3. **N modules = N + 1 reviewers.** Each brief names the commit, the pages with their count, the packet and the output file:

| Who | Does | Writes |
|---|---|---|
| Module reviewer, one per module | every page of that module | `VERDICTS.md` of its packet; without a packet `ui-review-<date>-<Module>.html`, naming no other module |
| Shell reviewer, one | what no module owns: sign-in page, menu and home page of every role, the same element looking the same across modules, a `Displayed fact:` shown in two modules. For a final LOOK also the whole-app jobs: the `STAGE6-CLOSE.md` lines and row S2 (`agents/review-agent.md`), and every microflow a later script redefined, diffed before and after (`module-review.md` "The final LOOK") | `design/ui-reviews/shell-review-<date>.html`, headline `K of K shell surfaces`, `VALID AT`, and `Open totals P1: n · P2: n` (without that line the gate says FAIL); several apps: `shell-review-<date>-<App>.html`; the sign-in page's two `PROOF-OF-LOOK: theme.login` lines alone in `ui-review-<date>-signin.html`, naming no module |
| Lead | freezes, dispatches, collects N + 1 of N + 1, then adds all rows to `docs/improvement-register.md` (parallel writers lose rows) and, for the final LOOK, joins the parts in one `final-look-<date>.html` with the total pages and roles, ending with `Open totals P1: n · P2: n` summed over all parts, the shell included | no verdict of its own; `Reviewer:` names the reviewers |
| Fixer | one batch after all reports (`build-judge.md` "The release chain runs once") | never reviews it |

   **Never name the shell report `ui-review-*`.** That name is for a module's own review: the gate counts such a file for a module when
   its name holds the module, or when it names no module and covers all that module's pages. *Failure, before 2026-12-29: a shell report
   under that name cites a page per module, so `look` read PASS 2 of 2 with no module reviewed, and an open P1 in an older module report
   disappeared.*
   **The gate reads `Open totals` in the shell report and in a `final-look` file** dated from 2026-12-29: an open P1 there is FAIL. The lead
   files it, has it fixed and has it looked at again. It closes with a newer report, or an addendum in the same file. The last
   `Open totals P1: n · P2: n` in a file counts, so the addendum ends with its own. Of two reports of the same day, the later `VALID AT`
   commit wins, then the higher `-r2`, `-r3` at the end of the name, then the one with the open P1. In an older `final-look` file the
   gate only prints a NOTE, so there the lead holds the close by hand.
4. **Nobody grades their own work.** Whoever built or fixed a page does not review it, the shell included. A re-look after a fix
   goes to an agent that did not make the fix.
5. **Licence seats.** Reading a packet takes none; a reviewer driving a browser takes one per session, so at most 5 drive at once on a
   trial runtime (`parallel-journeys.md`: 6 sessions, 1 spare). One role at a time, signed out before the next. Give two reviewers
   different users: `(app-users)` shows a shared name once. No seat free: report `BLOCKED: seats`; do not retry in a loop. A sign-out
   that failed keeps its seat for 10 to 15 minutes: report `SEAT HELD: <user>`.

### Beside the behaviour review

The first complete version gets its page look while the behaviour review runs (`build-judge.md`), and the lead goes on building.
An `apps/<App>/` repository cannot use these steps (the script exits 2 there): look by hand, "Several apps in one repository" below, on a runtime of that commit.
1. Commit. Capture once, for the modules without a valid LOOK (`bin/fast-look.sh <A>,<B>`), before any other work on that app.
2. `git worktree add --detach <dir> <that commit>` and copy the run folder to the same path in it. The reviewers read the packets and
   fill `VERDICTS.md` there: the freeze holds in that worktree, and main may move as soon as the capture is done. A reviewer who needs a
   live app (the shell, a page by hand) uses a runtime of that commit that no behaviour reviewer writes to, never the lead's.
3. `bin/fast-look.sh report <Module>` in that worktree, then copy the report and the run folder back to main and commit them. *On main
   it refuses once the model changed after the capture.*
4. The fixes go in one batch with the behaviour review's; then one `bin/fast-look.sh --changed --base <that commit>`, added to the reports.

**Several apps in one repository.** `bin/fast-look.sh` finds one app, in the root or `app/`, and stops with exit 2 for `apps/<App>/`: look
there by hand, with one shell reviewer and one sign-in file (`<App>.theme.login`) per app. The gate cannot tell two modules of the
same name apart, and one `final-look` file closes the row for the whole repository: write it when every app is done, with
`<n> of <n> pages, <a> of <a> apps` in the headline.

## Page checks: reported, never blocking

`PACKET.md`, `page-checks.txt`, the report and the end of the run name the pages with a problem, over all pages asked for
("37 of 38 pages measured, 1 with a problem"). One role whose visit failed, was not done loading or ended elsewhere (sign-in, a
"not found" message) makes the page UNMEASURED, with the role's name:

| Check | What it names | What it cannot see |
|---|---|---|
| Accessibility | serious and critical axe findings (WCAG 2.1 A and AA) per page and role at the first width, and fields with a missing or empty label | keyboard order, alt text that says nothing, colour in states nobody opened. `aria-required-children` on an empty Data grid 2 is Mendix's own and counted apart |
| Page title and H1 | no title or only the app's name, a stock or document name, a title two pages share; no H1 or more than one. A popup is judged on its header | a title that is wrong but looks normal: the reviewer |
| Demo data | text that reads as filler ("Test 2", lorem ipsum, "Name 1" and "Name 2", 3 equal rows); lists with no row or 1 row for every role shot ("to check"; not on a page that opens one record) | plausible but wrong values. Lists that are empty for one role: `bin/demo-coverage.js` at Stage 6 |

The reviewer grades one only when it harms a user (scale in the packet) and dismisses the rest like any flag. A list may be empty on purpose.
Before the final LOOK run `bin/fast-look.sh --all` on the last model commit and copy each module's `page-checks.txt` into that
report. `--changed` leaves axe out. Cost, measured on a 38-page app: axe takes 0.4 s per page and role (17 to 19 s of browser time for 45, 6 at a time, so 3 s of a 41 s
capture); the title, H1 and demo data checks are part of the dom-check, under 0.1 s per page and width.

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
  one; `reqNoMark`, `console` and `http` have no proven positive yet. Expect a few false flags on a new app.
- A page state the recipe never reaches (a message after Submit) is not shot: add a recipe step.
- A trial runtime has 6 sessions: the capture signs every role out and checks the logout answered 200.
- Tiles hide a wireframe's `.wf-contract`, `.wf-notes` and `.wf-state` only; a project that names its contract table otherwise sees
  it in the tile (EssentialsBank's yellow table did show).
- The 409 path (the lead's Claude session holds the server, then `bin/warm-app.sh mark`) is written from E1, not field-run.
