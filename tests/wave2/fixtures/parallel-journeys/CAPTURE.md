# fixtures/parallel-journeys — captured, not hand-written

Read by `tests/wave2/test-parallel-journeys.sh`. Captured 2026-12-21 on the field run of this branch: a scratch copy of
EssentialsBank at 2db486e (`git archive`), upgraded with `bin/mendix-gate.sh upgrade 11.18` (Mendix CLI 0.9.0-beta,
MxBuild 11.18.0, JDK 25, Linux x64, 4 CPUs), runtime on 8521/8531, HSQLDB, demo users with a throw-away `DEMO_PW`.

| File | What | How |
|---|---|---|
| `app-users-empty.txt` | `(app-users)` with nobody signed in | `bin/mcp-call.py read '(app-users)'` |
| `app-users-two.txt` | `(app-users)` while demo_admin (two tabs) and demo_staff were signed in through tab mode | same, from a probe script during the session |
| `snapshots-none.txt`, `snapshots-seed.txt` | `(app-data-snapshots)` before and after `(save-app-data! "seed")` | `mcp-call.py read` |
| `save-seed.txt` | the answer of `(save-app-data! "seed")` | `mcp-call.py apply` |
| `cap7.jsonl` | seven sign-ins, each in its own browser context (admin, staff, partner, applicant, staff, admin, partner): HTTP status of the login POST, `#loginMessage`, `(app-users)` at the cap, then six sign-outs | Playwright probe; the 7th: HTTP 560, `Sign in failed.`, the six kept working |
| `cap7-log.txt` | the runtime's log line for the refused 7th sign-in | `(app-log 'warning)`, filtered to the line |
| `journeys.js` | the field copy's journey ids in file order and its `TAGS` block **verbatim**; the journeys themselves replaced by stubs that sign in, record one step and sign out | generated from the tagged `tests/journeys.js` of the field run |
| `order.txt` | the id order of the project's own sequential runs (T-16 before T-15), passed to every field run | from the partest sequential baseline |
| `journey-times.json` | `tests/journey-times.json` as the sequential field run (seq2) wrote it: the weights the lane plan used | copied before the first `--lanes 4` run |
| `plan-lanes4.txt` | the plan the `--lanes 4` field run printed once T-01 and T-03 shared their key (run lanes4-a: lanes, tail lines, estimate) | that run's output, plan lines |

Only `playwright-stub.js` is written by hand: a test double that answers sign-in and sign-out the way `cap7.jsonl` shows
(200 below the cap, 560 and `Sign in failed.` at it, logout 200 frees the seat at once).
