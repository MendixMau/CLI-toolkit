# Test speed: what was measured, and what became the default

Measured 2026-12-22 with `bash tests/canary/run.sh --measure` on the canary app: a blank 11.18 app plus one module (1 entity,
2 roles, 2 flows, 2 pages, 1 testflow, 10 journeys, 1 restart proof). Linux x64 cloud container, 4 CPUs, 15 GB RAM,
Mendix CLI 0.9.0-beta, MxBuild 11.18.0, JDK 25. Medians in seconds of wall time, every round beside them.

| What | The slower path | Now the default | Rounds: slower / default |
|---|---|---|---|
| Serve a page change | 53 cold start | **2.5** reload | 50 to 56 (8 starts) / 2.5, 2.5, 2.9 |
| Serve a flow change | the same | **2.5** reload | / 2.3, 2.5, 2.6 |
| Serve an SCSS change | the same | **3.5** reload | / 3.2, 3.5, 3.8 |
| Serve a domain change | the same | **11.6** restart, data kept | / 11.0, 11.6, 12.6 |
| Testflows of the module, model just changed | 55 `mendix-gate.sh test` | **3.2** `warm-app.sh test`, reload included | 55.2, 55.2, 55.4 / 3.1, 3.2, 3.3 |
| Testflows of the module, nothing changed | the same | **0.8** | / 0.8, 0.8, 1.0 |
| 10 journeys (19 checks) | 51 in one lane | **25** with `--lanes auto`, four lanes here (two lanes 32, five lanes 18) | 50.6, 50.9, 51.7 / 24.7, 24.7, 29.2 (two: 31.5, 31.7, 32.0; five: 17.8, 17.9, 18.0) |

For scale: a row's apply through MCP 0.3 to 2.6 s; `mendix-gate.sh check` 10 to 14 s per row while the server runs, now the
largest fixed cost of a row; `mendix-gate.sh build` 61 s (one run). An earlier three rounds of the journeys, on the same app,
gave the same numbers: 50 to 51, 31 to 32, 18 to 20.

A whole module close, `node bin/journeys-run.js --module Desk --lanes 5`: 42 to 48 s for 12 of 12 planned proofs (five runs),
the seed restore and a real stop and start of the app included.

## What changed because of it

- **Per row: the check gate, not a test run.** One full run when the module closes, counted against the plan (`N of M planned
  proofs ran`). Rule and command: `skills/mendixcli-build-loop.md`, "Test cadence".
- **One warm app per session** (`bin/warm-app.sh up`), never stopped between rows.
- **Testflows run on that app** (`bin/warm-app.sh test`). It reloads first: a bare `(run-tests!)` on a stale app read passed
  on a rule that was broken and saved. It also counts the testflows on disk: after a git pull under a running server,
  a red one was skipped without a word.
- **Journeys run in lanes.** The runner's default was already `--lanes auto`; an untagged journey still runs alone, so
  the build loop now says to tag each journey as it is written.
- **The canary runs after a merge** (`.github/workflows/canary.yml`): 3.5 minutes here without `--measure` (216 s). It ends
  by breaking the app's fee rule: the testflow and journey T-02 must both go red.

## What these numbers do not say

- One small app on one machine. A large model reloads and checks more slowly; the ratio is the finding, not the seconds.
- The ten journeys share no data. A suite whose journeys share records has fewer that can run side by side; on one bigger
  app 74 checks still went from 834 s to 286 s in four lanes (`skills/parallel-journeys.md`).
- Five lanes beat the default four on these 4 CPUs, with 0 failures in 12 runs: ten equal journeys split evenly over five.
  That is one small suite, so `--lanes auto` still stops at the number of CPUs.
- No macOS or Windows run.
- "The slower path" is another command the toolkit has, not a measured build that used it all the time.
- The `warm-app.sh test` rows were timed by hand on the same app after its code changed in review; the four-lane runs came after it; the rest is one `--measure` run.

## Failures the work turned up

- The first counted module close said 11 of 12: the canary's own restart proof misread a number and could not run.
- The canary's first run failed its stop step: it looked for the server the instant after telling it to stop. It now waits
  up to 15 s; the next plain run passed all steps.
- What a testflow commits stays in the warm app's database. The runner restores the seed snapshot before each full run.

Run it again: `bash tests/canary/run.sh --measure <log-dir>` (about 13 minutes; numbers in `<log-dir>/timings.tsv`).
