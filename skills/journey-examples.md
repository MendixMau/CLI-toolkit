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
- No trace rung. `app-trace` is listed in `CLI-11.16.1-DIFF.md` by name only: **not yet tried**.
- No data-read channel. The data rung reads the row back in the UI as a second role
  (`journey-proof.md`, `testing-shape.md`); a seed is asserted with a microflow (`fixture-seeding.md`).

## The shape

One recorded run exists (`ham/SMOKE-LINUX-11.16.1.md` step 7): test `T-01`, scenario `smoke`, step
`signed-in-not-on-login`, PASS. A script of that shape, using only what line 135 exports:

```js
const { start, stop, login, logout, step } = require('./lib.js');
(async () => {
  await start();
  let s;
  const ok = await step('T-01', 'smoke', 'sign-in', null, async () => { s = await login('journey_user'); });
  if (ok) {
    await step('T-01', 'smoke', 'signed-in-not-on-login', s.page,
      async () => !/login\.html/.test(s.page.url()) || 'still on login.html');
    await logout(s);
  }
  await stop();
})();
```

This sketch was written from the code and **has not been executed**; the smoke run's own script was
not kept.

## Helpers `tests/lib.js` exports (line 135)

| Helper | Lines | What it does | What it does not do |
|---|---|---|---|
| `start()` / `stop()` | 23–24 | launch / close one Chromium | — |
| `login(user, pw)` | 30–55 | new context at 1440x900, sign in on `/login.html` with `U[user] \|\| user` and `pw \|\| $DEMO_PW`; returns `{ context, page }`; on "sign in failed" or the session-limit text waits 60 s and retries once; then **throws** | no fallback identity; no device or phone profile; refuses a second open session (31) |
| `logout(s)` | 58–81 | calls `mx.logout()`, requires the logout POST to answer 200, then blocks further requests so no anonymous session takes a seat; throws and records a note when not confirmed | — |
| `goto(page, route)` | 98 | opens `BASE + '/p/' + route`, then `settle` | not a user tap: see the rule below |
| `settle(page, ms)` | 25–29 | network idle, no `.mx-progress`, then a fixed wait (800 ms default) | — |
| `errors(page)` | 100–103 | visible Mendix error/validation/dialog text, joined with ` \| ` | — |
| `closeDialogs(page)` | 104–107 | clicks the first visible `OK` in a dialog | — |
| `pickCombo(page, widgetName, text)` | 109–116 | opens the combo box `.mx-name-<widgetName>`, clicks the **first** option whose text *contains* `text` | does not read back what was committed |
| `shot(page, name)` | 82–86 | full-page PNG in `SHOTS`, returns the repo-relative path | does not create the folder |
| `step(row, scenario, name, page, fn)` | 126–134 | runs `fn` under a timeout, screenshots, calls `record()`, returns `true`/`false` | — |
| `record(r)` | 87–95 | appends the result lines (below) and prints `r` | — |
| `loadState()` / `saveState(s)` | 96–97 | a JSON scratch file in `tests/` for values carried between scripts | — |
| `BASE`, `U`, `SHOTS` | 7, 17–20, 9 | base URL, persona map, screenshot folder | — |

Environment: `BASE` (7, default `http://localhost:8090`), `DEMO_PW` (39), `PLAYWRIGHT_PATH` (6),
`STEP_TIMEOUT_MS` (120, default 120000). Everything else is plain Playwright on the `context` and
`page` that `login()` returns. There is no helper for nav, fill, click, back, offline or geolocation.

## What `step()` counts as PASS (128–132)

| `fn` ... | Result | `defect` |
|---|---|---|
| returns `false` | FAIL | visible UI error text, if any |
| returns a string | FAIL | that string |
| throws, or runs past `STEP_TIMEOUT_MS` | FAIL | first line of the message (`timeout: step "<name>" ran over <ms> ms`) |
| returns anything else, **`undefined` included** | PASS | — |

Rules that follow from the code, each with the false green it prevents:

1. **Every step returns its assertion.** A `fn` that clicks and returns nothing is PASS with zero
   checks. `journey-proof.md` classes a step with zero checks as `fault`; lib.js does not enforce it.
2. **Everything a test does happens inside a `step()`, sign-in included.** A script that dies
   outside a step (a thrown `login()`) leaves the earlier PASS lines as that test's whole newest run,
   and the gate reads all-PASS. State the step count in the evidence line (S of S steps).
3. **Rerun a whole test id, never one step.** One process start is one `run` (16). A process that
   reruns one step writes a new run holding only that step, and the gate judges only the newest run.
4. **After `pickCombo`, assert the committed value.** It takes the first option containing the text
   (`Order 1` also matches `Order 10`) and does not re-read the input. Measured on the old engine: a
   wrong pick committed a real, valid, *neighbouring* row, and every later check agreed with it — the
   row saved, both associations were set, the screenshot looked perfect.
5. **A screenshot is evidence, never the verdict.** A failed `shot()` is swallowed (131) and
   `evidence` is `""`: an empty `evidence` on a PASS line means nobody can look. Create
   `docs/progress/snapshots/scenarios` before the first run.
6. **`goto()` is a reset between journeys, not a step in one.** Journeys open from the tap a user
   makes (`journey-proof.md`); nav groups toggle (`testing-shape.md` §4a rule 4 is the canonical
   statement). Screenshot timing: `testing-shape.md` §4a rule 7.
7. **One session at a time** (31): sign out before the next `login()`. A test that needs two
   sessions on one record (`unhappy-path-testing.md`) cannot use `login()` as it stands; say so in
   the plan rather than faking it with one session.

## What `record()` writes (87–95)

Two files, both append-only:

| File | When | Fields |
|---|---|---|
| `tests/results-CP-2.jsonl` (11) | every call | `t` + whatever was passed. From `step()`: `row`, `scenario`, `step`, `result`, `evidence`, `defect`. From a note: `note`, `user` |
| `tests/results.jsonl` (15) | only when both `row` and `result` are present (90) | `t`, `run`, `id`, `status`, `scenario`, `step` |

`t` is the ISO time of the call, `run` the ISO time the process started, `id` is `String(row)`,
`status` is `result` (`PASS` or `FAIL`). `evidence` and `defect` are **not** in `tests/results.jsonl`.
How the Stage 6 gate reads that file: `report-schema.md`.

So `row` must be the TEST-PLAN id exactly (`T-01`): the gate compares ids as whole strings. A named
control (`journey-proof.md`, "Every journey names its claim and ships a control") is expected to
FAIL; recorded under the journey's own `T-<n>` it makes that test's newest run red. Give the control
a row id that `STAGE6-CLOSE.md` does not name and report it as PROVEN / NOT PROVEN in the evidence
line. lib.js has no control mode and no separate control file: this is a convention, checked by
nobody.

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
| `fn` returns nothing | PASS on a step that checked nothing | return the assertion; a string names the defect |
| Login outside `step()` | the test is green with steps missing | rule 2 |
| One step rerun alone after a fix | gate green on a partial run | rule 3 |
| `row` is `T-1` in the script, `T-01` in the plan | `T-01 has no record in tests/results.jsonl: run it` | one spelling |
| Wrong `DEMO_PW`, retried | a locked account; the next run fails for a different reason | stop after the first refusal (`fixture-seeding.md`) |
| A context closed without `logout()` | a stranded session; later logins read "sign in failed" | always `logout(s)`; on HTTP `402` restart with `(start-app! 'keep-data)` |
| Treating an empty list as a feature failure | someone debugs the app for a fixture gap | INVALID, not FAIL; `fixture-seeding.md`'s cause table |
| Control run against a demo baseline | the control writes real rows | re-seed after it (`fixture-seeding.md`) |

## lib.js carries one pilot's conventions — defects, not conventions to copy

`project-bin/journeys-lib.js` was lifted from one pilot and still says so. These are open defects
for the toolkit lead; this file documents the behaviour, it does not endorse it:

1. The pilot's checkpoint tag `CP-2` is in the header comment (1), the state file (10), the full
   results file (11) and every screenshot name (83).
2. The persona map `U` (17–20) is that pilot's five roles; other names pass through unchanged (38).
3. `logout()` recovers through the pilot's route `/p/dashboard` (63).
4. `journey-proof.md` names `journey-findings.json` and a control findings file; lib.js writes neither.
5. Rules 1, 3, 4, 5 and 7 above are gaps in lib.js that a script has to cover by hand.
