# Journey examples — what a journey script uses on the Mendix CLI route

**Applies to:** Mendix CLI 11.16.1 projects whose journeys are Playwright scripts over `tests/lib.js`
(installed from `project-bin/journeys-lib.js`).

**Purpose:** the reference for the file you actually write: the helpers `tests/lib.js` exports, what
`step()` counts as PASS, and the fields `record()` writes. `journey-proof.md` argues *why*; this file
says *what is there*. Line numbers are `project-bin/journeys-lib.js`.

**Preconditions are a different skill.** What data and accounts a journey needs, who may create
them, and how the fixture is reset between a real run and a control run: `fixture-seeding.md`.

**Where the journey list comes from:** `docs/progress/TEST-PLAN.md`, one `T-<n>` row per journey
(`mendixcli-build-loop.md`); when the project ran Stage 3, the blueprint's cross-persona journey
table (`architecture-blueprint.md` Step 3d) seeds it.

## What is not on this route

- No Mendix CLI equivalent for the JSON journey contract (`*.journey.json` with `seeds[]`, `spans`,
  `data.oql`, `outcome.sql`). Its reader, `project-tests/e2e/journey-runner.js`, is still installed, but
  its seed and data rungs spawn the old tool and its trace rung needs a collector. Nothing on this
  route reads those fields. The old field-by-field tour is in git history (fork point `7d7594b0`).
- The example journeys and the static validator this file used to walk through were cut (`LEAN.md`,
  "examples 23").
- Trace rung: lib.js does not call it. Count `Call microflow M.F` in `(app-trace 50)` (through `read`) before and
  after the step, at least 1 s after it ends: expect +1; activities and `(failed "…")` show. Never plain
  `(app-trace)`: it is only the last request, usually a list refresh (V 11.16.1, probeC 30-33).
- No data-read channel. The data rung reads the row back in the UI as a second role
  (`journey-proof.md`, `testing-shape.md`); a seed is asserted with a microflow or read at a breakpoint, and
  `(restore-app-data! 'clean)` resets the data before a run (`fixture-seeding.md`).

## The shape

One recorded run exists (`ham/SMOKE-LINUX-11.16.1.md` step 7): test `T-01`, scenario `smoke`, step
`signed-in-not-on-login`, PASS. A script of that shape, using only what line 308 exports:

```js
const { start, stop, login, logout, step, plan } = require('./lib.js');
(async () => {
  await start();
  let s;
  plan('T-01', 2);                       // every step of T-01 in this run; the gate counts them
  const ok = await step('T-01', 'smoke', 'sign-in', null, async () => { s = await login('journey_user'); return true; });
  if (ok) {
    await step('T-01', 'smoke', 'signed-in-not-on-login', s.page,
      async () => !/login\.html/.test(s.page.url()) || 'still on login.html');
    await logout(s);
  }
  await stop();
})();
```

This sketch was written from the code and **has not been executed** against an app; the smoke run's
own script was not kept, and that run predates `plan()`.

## Helpers `tests/lib.js` exports (line 308)

| Helper | Lines | What it does | What it does not do |
|---|---|---|---|
| `start()` / `stop()` | 63–64 | launch / close one Chromium | — |
| `login(user, pw)` | 96–99 (body `openSession` 70–95) | new context at 1440x900, sign in on `/login.html` with the `JOURNEY_USERS` entry for `user` or `user` itself, and `pw \|\| $DEMO_PW`; returns `{ context, page }`; on "sign in failed" or the session-limit text waits 60 s and retries once; then closes the context and **throws** | no device or phone profile; refuses while any session is open (97) |
| `loginSecond(user, pw)` | 102–105 | the same sign-in in a second, separate context while exactly one `login()` session is open: two roles on one record | refuses a third session |
| `loginRefused(user, pw, page, {timeout})` | 124–148 | a NEGATIVE sign-in (disabled account, demo mode off, wrong password): fills the form once, returns `{ refused, signedIn, message, url, page, context }`; refused = still on `login.html` AND `#loginMessage` shows text; a sign-in that succeeds is logged out at once | never waits 60 s or retries (`login()` does, F-15) |
| `logout(s)` | 151–167 (`confirmLogout` 109–115) | calls `mx.logout()`, requires the logout POST to answer 200, then blocks further requests so no anonymous session takes a seat; from `login.html` it first opens `BASE + HOME_PATH`; throws and records a note when not confirmed | — |
| `nav(page, caption)` | 289–307 | clicks the first VISIBLE, on-screen menu item whose text or title equals the caption (the menu renders twice); at 390 px presses the sidebar toggle once and retries; throws when none | not `goto`: this is the user's tap |
| `goto(page, route)` | 201 | opens `BASE + '/p/' + route`, then `settle` | not a user tap: see the rule below |
| `settle(page, ms)` | 65–69 | network idle, no `.mx-progress`, then a fixed wait (800 ms default) | — |
| `errors(page)` | 203–206 | visible Mendix error/validation/dialog text, joined with ` \| ` | — |
| `closeDialogs(page)` | 207–210 | clicks the first visible `OK` in a dialog | — |
| `rowByText(page, listName, text)` | 215–217 | Locator of the rows `li[class*="mx-name-index-"]` under `.mx-name-<listName>` whose text contains `text` (the React client has no `.mx-listview-item`, F-16) | — |
| `messageDialog(page, timeoutMs)` | 221–227 | the LAST visible `.modal-dialog` with an OK button (a popup page is a `.modal-dialog` too): `{ text, ok() }`, or `null` within `timeoutMs` (6000) | — |
| `pickCombo(page, widgetName, text)` | 230–254 | opens the combo box `.mx-name-<widgetName>`; picks the option whose text **equals** `text`, else the **one** option containing it; throws on none or several; reads the widget back and throws unless it shows the pick; returns the picked text | — |
| `shot(page, name)` | 169–175 | creates `SHOTS`, full-page PNG, returns the repo-relative path; **throws** when it fails | — |
| `step(row, scenario, name, page, fn)` | 261–282 | runs `fn(check)` under a timeout, screenshots, calls `record()`, returns `true`/`false`; warns when the id has no `plan()` in this run | — |
| `plan(id, steps)` | 191–198 | declares how many steps test `id` runs in this process; writes the plan line (below); throws when called twice, after the id's first step, or with a count below 1 | — |
| `record(r)` | 176–188 | appends the result lines (below) and prints `r` | — |
| `loadState()` / `saveState(s)` | 199–200 | a JSON scratch file in `tests/` for values carried between scripts | — |
| `BASE`, `U`, `SHOTS`, `RESULTS_JSONL`, `RUN_ID`, `CONTROL` | 35, 60, 42, 49, 50, 38 | base URL, persona map, screenshot folder, gate file, this run's id, control-run flag | — |

Environment (header, lines 14–28): `BASE` (default `http://localhost:8080`), `DEMO_PW`,
`JOURNEY_USERS` (persona map: JSON object or the path of a JSON file; default none, names pass
through; a broken map throws at load), `HOME_PATH` (default `/`), `JOURNEY_TAG` (optional suffix for
the log, state and screenshot names), **`CONTROL`** (`1` or a label: a control run, a mutant or a deliberate break;
its step and plan lines go to `tests/results-control.jsonl`, never `tests/results.jsonl`, so a red control cannot
reach the Stage 6 proof; the tag becomes `control[-<label>]`), `SHOTS_DIR` (default
`docs/progress/snapshots/scenarios`), `STEP_TIMEOUT_MS` (default 120000), `PLAYWRIGHT_PATH`. Everything else is plain
Playwright on the `context` and `page` that `login()` returns: no helper for fill, click, back, offline or geolocation.

## What `step()` counts as PASS (268–275)

| `fn` ... | Result | `defect` |
|---|---|---|
| returns `true` | PASS | — |
| returns nothing after one or more `check(cond, msg)` calls, none false | PASS | — |
| returns nothing and called no `check()` (an empty `fn`) | FAIL | `no assertion: ...` |
| returns `false` | FAIL | visible UI error text, if any |
| returns a string | FAIL | that string |
| returns anything else (an object, a number, `null`) | FAIL | `fn returned <type>, not true` |
| throws, a `check()` is false, or runs past `STEP_TIMEOUT_MS` | FAIL | first line of the message (`timeout: step "<name>" ran over <ms> ms`) |
| any of the above, then the screenshot fails | FAIL | `... screenshot failed: <message>` |

Rules that follow from the code, each with the false green it prevents:

1. **Every step returns its assertion** (`true`, a defect string) or calls `check()`. A `fn` that
   clicks and returns nothing is FAIL, not a PASS with zero checks; `return page.goto(...)` (a
   Response object) is FAIL too.
2. **Declare the step count, then keep everything inside a `step()`, sign-in included.** Call
   `plan('T-01', N)` before T-01's first step. The gate accepts the newest run only with its plan
   line and exactly N step lines: a script that dies outside a step leaves fewer, and the gate FAILs
   it as incomplete. A step whose id has no `plan()` in this run prints a warning.
3. **Rerun a whole test id, never one step.** One process start is one `run` (50). A process that
   reruns one step writes a run with 1 of N steps (FAIL, incomplete) or with no plan line (FAIL).
4. **`pickCombo` returns what it committed.** It no longer takes the first option containing the
   text (`Order 1` also matched `Order 10`). Measured on the old engine: a wrong pick committed a real,
   valid, *neighbouring* row, and every later check agreed with it. Assert the returned text if the
   test depends on it.
5. **A screenshot is evidence, never the verdict.** `shot()` creates its folder; a screenshot that
   fails makes the step FAIL with `screenshot failed`, never a PASS with empty `evidence`.
6. **`goto()` is a reset between journeys, not a step in one.** Journeys open from the tap a user
   makes (`journey-proof.md`); nav groups toggle (`testing-shape.md` §4a rule 4 is the canonical
   statement). Screenshot timing: `testing-shape.md` §4a rule 7.
7. **Two sessions: `login()` then `loginSecond()`** (96, 102). A test that needs two sessions on one
   record (`unhappy-path-testing.md`), or a second role reading the first role's change, holds both,
   then signs both out. A third session is refused.
8. **Scope selectors to the visible popup** (`.modal-dialog:visible`): a stale hidden input of an earlier popup
   matches first (build4 T-04).
9. **Set the list page size or sort newest first before counting rows**: the default 10-row page hid the 11th
   booking and a race test read "found 0" (build4 T-05).

## What `record()` writes (176–188)

Two files, both append-only:

| File | When | Fields |
|---|---|---|
| `tests/journey-log[-<JOURNEY_TAG>].jsonl` (44) | every call | `t`, `run` + whatever was passed. From `step()`: `row`, `scenario`, `step`, `result`, `evidence`, `defect`. From a note: `note`, `user`. From `plan()`: `event`, `id`, `steps` |
| `tests/results.jsonl` (49; `tests/results-control.jsonl` under `CONTROL`) | a step (both `row` and `result` present, 180) or a `plan()` (`event: "plan"`, 183) | step: `t`, `run`, `id`, `status`, `scenario`, `step`. plan: `t`, `run`, `id`, `event`, `steps` |

`t` is the ISO time of the call, `run` the ISO time the process started, `id` is `String(row)`,
`status` is `result` (`PASS` or `FAIL`). `evidence` and `defect` are **not** in `tests/results.jsonl`.
How the Stage 6 gate reads that file: `report-schema.md`; it requires the newest run of each named id
to carry one plan line and exactly that many step lines, all PASS (`bin/gate-check.sh`
`stage6_proof_check`).

So `row` must be the TEST-PLAN id exactly (`T-01`): the gate compares ids as whole strings.

### Controls

A named control (`journey-proof.md`) or mutant run is expected to FAIL. Run it with `CONTROL=1` (or
`CONTROL=<label>`): every step and plan line goes to `tests/results-control.jsonl` (journeys-lib.js:38-51), so it
never makes a real test's newest run red in `tests/results.jsonl` (field run F-13: before control mode, a mutant
run's T-03 FAILs landed there). Report each control PROVEN (it went red) or NOT PROVEN from that file. A GATE-LOG
label for the same break is `control-<what>`: Stages 5 and 6 ignore its FAIL only once a newer non-control
run of that gate PASSes (restore, re-check); left newest, it holds the stage red (`bin/lib/gate_log.py`).

## Fields `journey-proof.md` names that lib.js does not read

`persona`, `claim`, `requirement`, `control`, `requires` / `leaves` / `consumes`, `requiresEnv`: no
code on this route reads any of them. They are written in the TEST-PLAN row and the script; order,
preconditions and env checks are code the script carries itself. Report that as unenforced, not as
checked.

- **Persona is the name passed to `login()`.** It must be a demo user that exists
  (`fixture-seeding.md`: `add-demo-user!`). A report that names an identity that never walked is the
  failure this prevents; here a refused login throws instead.
- **Requirement pointers** have the form `<BRD id>#<RFC 6901 JSON Pointer>`, e.g.
  `F101#/useCases/0/mainFlow/6`. Point at what the check exercises, not at the module. Do not attach
  a pointer a walk cannot cover: an attached pointer is a claim of coverage. No BRD: say so and leave
  it empty; inventing a pointer to fill the cell is the exact failure the harness exists to prevent.
  Nothing resolves a pointer, and a dangling one looks exactly like a satisfied one.
- **Data claims are three, not one** (saved; saved *with* its association; pointing at the *right*
  one). Set-ness is not correctness. Read back the row this run created, by a run-unique key, as a
  second role; "a row exists" passes on a row an earlier run wrote.

## Common mistakes

| Mistake | How it presents | Fix |
|---|---|---|
| `fn` returns nothing | FAIL `no assertion` | return the assertion; a string names the defect |
| Login outside `step()`, or no `plan()` | gate FAIL: incomplete run, or no plan line | rule 2 |
| One step rerun alone after a fix | gate FAIL: incomplete run | rule 3 |
| `row` is `T-1` in the script, `T-01` in the plan | `T-01 has no record in tests/results.jsonl: run it` | one spelling |
| Wrong `DEMO_PW`, retried | a locked account; the next run fails for a different reason | stop after the first refusal (`fixture-seeding.md`) |
| A context closed without `logout()` | a stranded session; later logins read "sign in failed" | always `logout(s)`; 6 sessions max, the 7th sign-in is HTTP `560`: restart with `(start-app! 'keep-data)` (probeC 101) |
| Treating an empty list as a feature failure | someone debugs the app for a fixture gap | INVALID, not FAIL; `fixture-seeding.md`'s cause table |
| Control run against a demo baseline | the control writes real rows | re-seed after it (`fixture-seeding.md`) |

## Open gaps in lib.js

1. `journey-proof.md` names `journey-findings.json` and a control findings file; lib.js writes neither.
2. The step count in `plan()` is what the script declares: a script that declares 1 for a 3-step
   test and reruns one step passes the gate. Write N as the TEST-PLAN row's step count.
3. Tested only with stub page objects (`tests/wave2/test-journeys-lib.sh`), not against a browser:
   the combo box read-back assumes the picked caption shows in the widget's `input` or text.
