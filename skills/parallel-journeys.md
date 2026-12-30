# Parallel journeys under the trial session cap
**Applies to:** any Mendix CLI project whose journeys run through `tests/lib.js` (`project-bin/journeys-lib.js`) on a
local runtime with a trial or developer licence (6 sessions).
**Purpose:** run a module's or the whole app's journeys in lanes at once, in about a third of the sequential time,
without tripping the licence's session cap, without one lane's data breaking another's assertion, and without a killed
run locking the app for 10-15 minutes.

**Trigger:** a journey suite takes more than a few minutes; you are about to run journeys "in parallel" or split them
over processes; a sign-in fails with `Sign in failed.` that the password does not explain; a run was killed and the next
one cannot sign in.

## The cap, and what it looks like

The runtime log at start says `user limitations: 6 Specified Named` and `separate anonymous users: false`. It counts
**sessions**, not users, anonymous ones included. The 7th sign-in:

- the login page shows only `Sign in failed.`, and the login POST to `/xas/` answers **HTTP 560**;
- the runtime log: `WARNING Core: Maximum number of sessions exceeded! (You are currently using a trial license)`;
- the oldest session is **not** kicked: the six keep working.

A browser that dies without signing out keeps its seat until `SessionTimeout` (10 min, then the 5-minute sweep: 10.5 to
14 min measured). An explicit sign-out frees it at once, with one exception measured on 11.18: a sign-out sent while
another tab of the same session still had a request running answered 200 and the runtime kept the session, listed and
counted (a 5th sign-in was refused beside two such ghosts), until `SessionTimeout`. Seen after a Ctrl-C mid-run (3 of 4
runs) and at a normal end (3 of 13 runs); the runner names them after the run and lowers the next run's budget.

**Every REST call with a user name and password is a sign-in too, and takes a seat** (field, 2026-12).
So in the test plan: give REST tests their own `Run` command, run them one after another and not beside the lanes, name how many
calls each makes, and keep the wrong-login cases last. `401`/`402` with "Maximum number of sessions exceeded" in the log is the cap, not
a refusal by the app: a negative test that expects 401 checks the log, or it passes for the wrong reason.

Count seats with `(app-users)` (live, one name per user however many sessions it holds), never with `(app-status)` or
`(app-statistics)`: those change only at the sweep.

## The rule: one session per user, lanes in one browser

`tests/lib.js` runs in **tab mode** by default: one browser context (= one session) per user, reused; `login()` opens a
new tab in it, `logout()` closes the tab. Sessions = distinct users, however many journeys run at once (field: 32 tabs
over 4 roles held 4 seats, 0 errors). It never opens more than `SESSION_BUDGET` sessions (default **5**: the cap minus
one seat for a human, a LOOK or a judge on the same runtime): at the budget it signs out the least recently used idle
user, else it refuses by name. It signs every session out on `stop()`, on a thrown error, on `process.exit()` and on
SIGINT/SIGTERM/SIGHUP, before the browser closes and with one sign-out per session. It first waits for a sign-in already
sent. Failure it prevents (11.18): Ctrl-C 30 ms after the login POST found 0 sessions to sign out and left the seat held.
`JOURNEY_TABS=0` is the old mode (one context per sign-in, one at a time); the runner then uses one lane.

**A role user's session carries over from one journey to the next** (`logout()` only closes the tab), which the old
mode never did. Use `L.login(user, pw, { fresh: true })`, which signs that user's session out first, in a journey that:
- blocks the user, changes its role or rights, or signs out through the app's own Sign out, and in the journey after it;
- asserts what a new session shows (a first-login page, a session-scoped default, a cleared filter).

A reused session that expired (`login.html`) or turned anonymous (no `mx.session` user: the app's Sign out with
anonymous access on) is signed in again on its next tab; a role change on a live session is not visible to the
harness, so that case needs `fresh`. `fresh` waits for the user's other journeys to finish, then refuses by name: run
the journeys that change a user serially. Failure it prevents (found in review, not yet seen on a field run): a journey blocks
a user; the next journey's `login()` of that user reuses the old session, and a "blocked user is refused" check passes.

Failure it prevents (EssentialsBank, 74 journey steps, one runtime, 4 CPUs):

| Run | Sessions | Result |
|---|---|---|
| 4 node processes, each its own browser, one context per sign-in (prototype, 11.17) | 7 attempted | T-17 crashed on `Sign in failed.`; a 60 s retry elsewhere |
| sequential, `JOURNEY_TABS=0 bin/journeys-run.js --lanes 1` (11.18) | 2 | 74/74, 834 s |
| `bin/journeys-run.js --lanes 4`, tab mode (11.18) | 3 | 74/74, 286-288 s, six runs, no flakes |

A journey that builds its own context (`browser.newContext()` + its own sign-in, a "raw login" for a second user) bypasses
the budget and the forced sign-out. Route it through `L.login(user)`: in tab mode a second login of the same user is a
second tab of the same session, which is what "a stale second tab" tests need anyway.

## Tag what each journey touches

`node bin/journeys-run.js` reads `module.exports = { T, TAGS }` from `tests/journeys.js` (the file's own main must be
guarded by `if (require.main === module)`; the runner refuses a file without it):

```js
TAGS['T-03'] = { touches: ['stock:Newborn diapers@Main', 'stock:Baby wipes@Main'] };   // shared data it writes or asserts on
TAGS['T-05'] = { touches: ['stock:Baby wipes@Main'] };   // same key as T-03: same lane, in file order
TAGS['T-04'] = { lane: 'tampons' };                       // an ordering it relies on (badge before the donation)
TAGS['T-13'] = { serial: true, touches: ['requests'] };   // reads a global count: after every lane
TAGS['T-18'] = { touches: [] };                           // its own data only: goes anywhere
```

- A **key** is anything two journeys share: a seeded record whose stock they assert a delta on, "the first Draft row",
  "one audit per location", a named request, a user with a limit per day, a mock service (its mode is one switch for every lane; a second
  runtime needs a second mock). Field: two lanes planned the same inspector on one day; a judge's run used the same mock as the tests. Each was a red without a fault. Journeys that share a key run in one lane, in file order.
- `serial: true` = it reads a count over all records (a KPI, "no drafts left", "the first Pending request"). Serial
  journeys run after every lane has finished; serial journeys sharing a key (or with none) run one after another.
- **Untagged = serial, all in one line**, in the order of the old run. It is not exactly the old run: sessions carry
  over between journeys (above); `JOURNEY_TABS=0` is the old run.
- **Order** inside a lane and a tail line is the order of the ids you pass, else file order. Tags carry no order: pass
  the ids in the order the project's own sequential run used. Field (EssentialsBank, 2026-12-21): T-16 opens the first
  Pending request and T-15 fulfils three; run in file order (T-13, T-15, T-16) T-16 failed 3 of 3 steps
  (`request no longer under Pending`) even with one lane. In the project's order (T-16 before T-15): 74/74.

Failures it prevents:
- untagged, four processes over a contiguous split: 71/74. T-16 asserted `pending KPI 5 -> 5` while T-15, in another
  lane, fulfilled the request T-16 was about to read (`request 11 no longer under Pending`).
- a key nobody saw in the code: T-01 (blank name refused) and T-03 (New kit) in different lanes, first 4-lane run 73/74,
  T-01 read `An item with that name already exists.` An open New kit commits a blank-named item (a kit is an item).
  Both tagged `item:blank-name`: six runs 74/74. A first FAIL in lanes that the sequential run never shows is a missing
  key until proven otherwise: find what the two journeys share, tag it, run again.

Data helpers in `tests/lib.js`: `L.uniq(prefix)` (time to the millisecond + the lane's letter: HHMMSS alone collided
across lanes in the same second); `L.laneItem(pool)` (each lane its own seeded record, `pool[0]` for lane 1 and for a
plain run); `L.lane()`. The robust form is a journey that creates its own record and asserts on it (create an item,
donate 100, assert on that item): it needs no key at all.

## Run

```
node bin/journeys-run.js --plan                 # the lanes and the tail, from the tags and the last measured times
node bin/journeys-run.js --module <M>|all       # module close: every proof TEST-PLAN.md plans, in lanes, then the Run commands
node bin/journeys-run.js --smoke [ids...]       # after a fix: the plan's smoke set plus the red and affected ids
node bin/journeys-run.js [--lanes N] [ids...]   # default --lanes auto = min(CPUs, free RAM / 700 MB, budget, groups)
```

Keep the default for the full Stage 6 run (`--module all`). When no two journeys can run side by side the runner says `ONE LANE` and
why (no tags, shared keys, budget 1, an old `tests/lib.js`): fix that cause, or copy its `one lane: <reason>` line to `STAGE6-CLOSE.md`.

Before the run it reads `(app-users)` (other MCP clients may stay connected on CLI 0.9; nobody restarts the app or resets its data during the run) and lowers the budget
by every user already signed in, then restores the seed snapshot; after the run it names any user still listed. It
keeps each completed journey's time in `tests/journey-times.json` for the next plan (a crashed one keeps its last good
time). Results are `tests/lib.js`'s own (`tests/results.jsonl`, the screenshots), so the gates read them unchanged.

## Smoke set, chains and seed counts

**Trigger:** you write TEST-PLAN.md, a run was refused before it started, or a result reads `SKIPPED (cascade of ...)`.

Two optional lines in `docs/progress/TEST-PLAN.md`, each on a line of its own:

```
Smoke set: T-01, T-12, T-31
Seed counts: orders 10, open requests 3, users 5+
```

- **Smoke set**: 3 or 4 journeys, about 3 minutes together (`--plan --smoke` prints the estimate): sign in as each main role, the main
  process once, one list with its numbers. Take journeys on data of their own; one whose plan row has a `Run` command (it needs
  fresh data) does not fit. `--smoke T-14` runs the set plus T-14.
- **Seed counts**: `N` is exact, `N+` at least. The journeys file measures them, through the UI as a role that sees all of it:
  `module.exports = { T, TAGS, SEED }`, `SEED = async () => ({ orders: await countRows('orderGrid'), ... })`. The runner compares after
  the restore and before the first journey. A difference is refused by name: a red on other data says nothing about the app.
- **Needs**: when T-05 cannot pass without what T-03 leaves behind, give the plan's table a `Needs` column and write `T-03` in T-05's
  cell (`TAGS['T-05'] = { after: 'T-03' }` says the same in the journeys file). They share a line, in that order; T-03 is
  added when you ask for T-05 alone; T-03 red = T-05 is not started. Name only the journeys whose data it uses, not the whole chain before it. Better: a journey that
  makes its own data needs nothing. Field: 4 affected journeys could not pass alone and nothing said which others they needed,
  so the lead ran the whole chain, 20 to 30 minutes.
- **SKIPPED (cascade of T-03/save)**: a red behind the first red of its chain. Inside one journey the later steps do run: a green stays
  PASS, a red keeps its defect text under SKIPPED. Field (1,096 steps of one build): 15 of 79 FAILs came after an earlier red of
  the same journey, 5 of them the crash that followed; 41 later steps still passed, so a journey is not cut off at its first red.
  No gate takes SKIPPED for a pass; fix the first red and run the ids of the chain again.

Refused before the start (exit 2), each with its remedy: a test id on two plan rows, a second run of this project on the same app
address, seed data that differs. `--why "<reason>"` runs anyway and is kept in `tests/results-steps.jsonl`.

## Seed snapshot: every run starts from the same data

Rows the last run made push new records off page 1 of a 20-row grid and drift every "row is listed" check. Make the
snapshot once, right after the first start on an empty database has seeded the demo data:

```
python3 bin/mcp-call.py apply '(save-app-data! "seed")'     ; (app-data-snapshots) lists it
```

The runner then runs `(restore-app-data! "seed")` before every run (14-17 s) when the snapshot exists, and says so when it
does not. `--no-restore` skips it. `save-app-data!` refuses a name that is taken: `(remove-app-data! "seed")` first to
replace it (CLI 0.9).

## Leaks: the dev session timeout

`run-settings.scm` writes two dev-only custom settings on the Default configuration, unless the project set its own:
`SessionTimeout` 60000 and `ClusterManagerActionInterval` 10000. A killed run (`kill -9`: no sign-out at all) then
gives its seats back in about 69 s instead of 10-15 minutes, and so does a ghost (above). Ctrl-C signs out first on
macOS and Linux; on Windows that is not guaranteed (a console Ctrl-C, or a terminal that kills node.exe outright, may
skip the handler), so there the dev `SessionTimeout` is what bounds the leak: about 69 s. An
open tab keeps its session alive; an idle tab-mode user whose session expired is signed in again on its next tab. `bin/mendix-gate.sh build release` strips both values from the package (the release strip,
`tests/wave2/test-release-strip.sh` R19-R21); a project's own production `SessionTimeout` stays.

**Keep the short timeout in test environments only, also when the spec asks for 30 minutes.** `run-settings.scm` does not overwrite a
`SessionTimeout` that is already in the configuration, so the spec's value set there makes every leaked seat last that long. Leave
60000 in the configuration the tests run on, set the required value where the release runs, and prove that shipped value
(`unhappy-path-reference.md`, "Timed windows"). *Failure (a four-app build, 2026-12): 30 minutes in the test apps, about 40 minutes lost waiting.*

**A script of your own signs out too, when it fails as well.** Sign in through `tests/lib.js`; if you cannot, call `mx.logout()` in a
`finally`, wait for its answer, and only then close the browser. Measured on 11.18, nine sign-ins one after another: with
`mx.logout()` 9 of 9 got in; with `page.goto('/logout')` the 7th was refused and the seats came free after 61 s. The runner names the scripts at risk
(`bin/harness-scan.sh`). `look-capture.js`, `integrity-lib.js` and `judge-video.js` sign out on an error and on Ctrl-C as well.

## Two runtimes (opt-in)

A second copy of the app with its own MCP server, port and database has its own 6 seats and no shared data. Split the
ids from `--plan` over two runner processes, each with its own `BASE` and `MENDIX_MCP_PORT`, each with its own serial
tail. Measured: 290 s → 215 s (-26 %) for about 1.0-1.4 GB RAM per extra runtime, a ~40 s warm start and a project copy.
Worth it for long suites on a box with the RAM; not the default.

## Done when

- `--plan` shows no untagged journey you meant to parallelise, and every shared key you know of is declared.
- Three runs with `--lanes N` give the same pass count as one sequential run (0 flakes), peak sessions within the budget.
- `(app-users)` after the run lists nobody the run signed in.
