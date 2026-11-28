# Fixture seeding — derive it, measure the gap, ask only what cannot be derived

**Applies to:** Mendix CLI 11.16.1 projects: establishing the data and identities a `journey-proof.md` run needs, before it runs - seed data, test data, demo data, empty pages, fixtures.

**Purpose:** decide what the app needs, measure what it has, and seed the difference through a microflow and `add-demo-user!`, each seed proven by an assert microflow that was seen to fail first.

Status tags are those of `mendixcli-gotchas.md` (top). Every form below is recorded in
`ham/SMOKE-LINUX-11.16.1.md` (one Linux x64 run, 2026-11-18) unless tagged otherwise.

## The rule that shapes everything else

**Seeding is not part of the harness.** `journey-proof.md` states it for defects — *"do not fix
defects from inside the harness; it is diagnostic"* — and the same logic binds harder for
preconditions. A harness that repairs its own fixture can no longer report that the fixture was
absent, which is the same category error as an instrument that cannot go red.

So the journey **asserts** the precondition and stops. A separate, approved step **satisfies** it:
the lead runs the seed through `apply`, outside every `tests/lib.js` scenario.

## The flow

```
1. DERIVE    what the journeys declare they need           TEST-PLAN rows, scenario scripts, briefs
2. MEASURE   what the running app has                       (run-microflow! 'Mod.Assert...) -> (failed "..." (ms n))
3. CLASSIFY  the gap, by cause and by owner                 table below
4. INTERVIEW only the residue that is genuinely undecidable   <- the human gate
5. SEED      seed microflow + add-demo-user!                  <- needs approval, every time
6. VERIFY    the same assert microflow                      -> (finished (ms n)), a fresh reply (F-5 below)
```

No Mendix CLI equivalent for the old one-command manifest (`fixture-manifest.sh`, cut in this fork), for
SQL/OQL reads, or for SQL inserts on the built-in database. Steps 2 and 6 are the assert microflow.

## 1. Derive — do not interview for what is already written down

Asking a human for preconditions yields a slower, less accurate copy of a file you could have read:

| Source | What it already answers |
|---|---|
| `docs/progress/TEST-PLAN.md` rows (`T-<n>`) | which journeys exist, as which actor |
| the scenario script: `login()` names, `goto()` routes | the identity each run signs in as, the pages it must find rows on |
| module brief golden-path tables | action → creates/changes → associations |
| `(role-matrix 'M)`, `(access-view 'M)`, `(user-roles-with 'M.Role)` | which roles can open each page and read each entity |
| `(page-view 'M.P)` over every page of `(documents 'Page 'M)` | the data source and XPath each list reads |

### Explore the data structure first

Journeys declare what they *touch*; a journey that never reaches a page declares no need for it.
Before choosing any row, answer three questions from the model itself, not from entity names:

| Question | Read it from | Failure if skipped |
|---|---|---|
| What must be filled, what is unique? | `(entity-view 'M.E)` (attributes, associations); required/unique validation, defaults and persistence where the view shows them, else `(describe 'M.E)` or server skill `mendix-domain-model` (never seed non-persistent entities — pages build them from microflows) | the seed flow answers `failed` on a validation, or creates a second row beside one the app creates itself |
| Which association hangs a child on a page? | the associations in `(entity-view)` + each page's data-source XPath in `(page-view)`; set the association that path names | the row exists, the page list stays empty |
| Which enum values do pages filter on? | XPath strings in page data sources and access rules | an overview filtered on `Status != 'Open'` stays empty because the seed only held `Open` rows |

Order that worked: persistent entities -> associations -> enumerations -> access rules per role with
their XPath -> page data sources with XPath; end with one table,
`entity | who needs it | state it must be in`. These are `read` calls; no running app is needed.
A view name you do not know: `(apropos "part")` in a `read`, never a guess (`mendixcli-idioms.md`).

### Choose the data by use case, not by table

Write the use case in three sentences first (who, what they do, what they see). Then:

- **One record in every status a page filters on**, and one in each end state of a lifecycle.
- **Children for list and detail pages**: every "children" list gets at least 2 children.
- **Role-linked identities**: the test user must own a domain object (an Employee linked to the
  Account) or a list scoped by `[HR.Employee_Account='[%CurrentUser%]']` is empty for exactly
  that role. Give that scope 2-3 rows. **`System.owner` cannot be set in a microflow**: `(set System.owner "$Shopper1")`
  passed the dry run and `mendix check`, then MxBuild refused it at `start-app!`, CE1050 "Member 'System.owner' of
  create object activity …" (build3 F4-2; r7 scratch). Rows scoped `[System.owner = '[%CurrentUser%]']` come from a
  UI setup step signed in as that user (build3 `tests/seed-customers.js`), one per role whose pages need them.
- **Referential integrity**: set every association a page follows. Counters that microflows maintain
  (`NumberOfTickets`) must equal their children: create the children through the app's own
  sub-microflow, or set the counter in the seed.
- **Realistic invented values**: `SI-20261013-001`, mail at example.com, never `Item-001` unless Q3 said so.
- **5-20 rows per entity**; a dashboard needs a spread, not volume.
- **Dates relative to now** (`[%CurrentDateTime%]` arithmetic in the flow; "this week" counters read 0 on a fixed date).
- **Reruns repeat through a stable business key, never through ids.** Guard each create with a
  retrieve on the business key (`e2e-harness-base.md`, "Seed-data bootstrap"); an unguarded seed run
  twice doubles every list, and an id is different on every database.

## 2–3. Measure and classify — the assert microflow

`(run-microflow! 'Mod.Flow)` answers `(finished (ms n))` or `(failed "message" (ms n))`, no data. So a measurement is
a microflow that fails on purpose when the fixture is short (V 11.16.1):

- Count the rows, decide, and in the short branch evaluate
  `parseInteger('Assertion failed: expected at least 3 Item objects, found ' + toString($ItemCount))`.
  An error end event straight after a decision is `CE0710` (`mendixcli-gotchas.md`). **Return the variable**, or
  `mendix check` raises CW0094 "Variable 'Fail' is never used" on every assert and the lint gate FAILs (build2 F2-8):

  ```scheme
  (microflow ACT_Assert_Items (returns Integer)
    (1 retrieve All (from M.Item)) (2 aggregate N Count All)
    (3 decision "$N >= 3" (true 4) (false 5) (caption "At least 3?"))
    (4 end "$N")
    (5 create-variable Fail Integer "parseInteger('Assertion failed: expected at least 3 Item objects, found ' + toString($N))")
    (6 end "$Fail"))
  ```
  V 11.16.1 `check` (scratch r4s): this form no warning; the same flow with a plain `(4 end)`/`(6 end)` and no
  `returns` gave CW0094. The failing evaluation in step 5 is unchanged; the run-microflow! reply was not re-run.
- One branch per fixture element (entity + state), each message naming the element and the bar.
  The reply echoes the expression text, not its value (below), so the count found is **not**
  returned: the bar in the message is all you learn. A flow stops at its first shortfall, so write
  one assert flow per element and state how many ran (A of A).
- **The number itself, when the UI cannot show it: the debugger.** `(add-breakpoint! (list-ref (microflow-objects
  flow) 3))`, `run-microflow!` answers `(paused "<id>" … (variables … (variable "C" long 57)))`; `(step! "<id>" 'over)`,
  `(paused-object "<id>" "Var")` returns every attribute; then `(continue! 'all)` and `(remove-breakpoint! 'all)`.
  A list filled only by a Count aggregate shows `empty` (V 11.16.1, probeC 50, `probe/count.sh`;
  `(skill 'mendix-app-run "references/debugging.md")`).
- No parameters; it runs as the **system user**. It proves the rows exist, not that a role can
  see them: that is the landing-page check under "Done when".

**Wait 1.5 s between `run-microflow!` calls (F-5).** The reply is read from the newest readable trace, readable about
1 s after the flow ends: calls 65 ms apart returned the previous reply byte for byte though the work ran every time
(trace 6 of 6); 1.5 s apart every reply was fresh (V 11.16.1, probeC 41-44). Field run: assert `(failed ... (ms
22.73))`, seed, assert again `(failed ... (ms 22.73))` though the seed had run. The fail-then-pass proof counts fresh
replies only; record each `ms`.

**Run it before seeding. `failed` on the unseeded app is the measurement and the control in one.**
An assert never seen to fail is decoration. The recorded control answered
`(failed "Failed to evaluate expression ... parseInteger('Assertion failed: expected at least 3 Item objects, found ' + toString($ItemCount)) ... at MyFirstModule.AssertItemsAtLeast3 ..." (ms 30.91))`.

**"The assert did not answer `finished`" has several causes with different owners.** Never report
it as one:

| Symptom | Cause | Owner | Verdict |
|---|---|---|---|
| `(app-status)` reads `(app not-running)`, or `apply` errors | app down, or not started by `start-app!` | operator | **fault** — do not seed on the strength of it |
| `failed` with a message that is not the assert's own | broken flow, renamed entity | whoever wrote the assert | **fault** — fix the flow, do not seed |
| `failed` quoting the assert's own `parseInteger('Assertion failed: ...` line | fixture absent or short | this skill | **finding** — seed |
| app still starting | race | operator | **fault** — re-run, do not seed |

`journey-proof.md`'s trap table attributes an empty seed to *"usually a race"*. It was wrong at
least once, on a genuinely empty database, and a default explanation of that kind sends someone to
debug the wrong subsystem.

## 4. Interview — a proposal with evidence, then stop and wait

Only after the measurement exists. Four questions are genuinely undecidable from the repo; everything
else is derivable and must not be asked.

1. **A page the persona cannot open — fixture defect or app defect?** *This is the load-bearing
   one.* If a journey dies at step 1 because the page grants only `MxRole_*` and the persona holds
   generic `User`, seeding **can** close it by granting the roles — and must not decide to. Either
   the grants are wrong (an access-control defect worth finding) or the persona is wrong (a fixture
   defect). Silently granting the roles turns the journey green and buries the finding. Present
   both readings with the grant evidence; let the human choose.
2. **Keep the current database, or start empty and re-seed?** `(start-app! 'keep-data)` is fast and
   holds whatever earlier runs left, of unknown provenance. `(start-app!)` starts empty: reproducible,
   and every row must come from the seed. Real trade-off, real decision.
3. **Volume and realism.** A test fixture and a customer-facing demo have different bars. 20
   locations or 2000; plausible names or `Item-001`.
4. **One persona or several?** If several roles resolve to an identical page set, a per-role report
   is N identical reports — say so rather than emitting them.

Ask these in chat, then **end the turn and wait**. `ASSUMED` is earned by asking and hearing "you
decide" — never by skipping.

## 5. Seed — route per element, not per project

| Element | Channel | Why |
|---|---|---|
| Login accounts | `(add-demo-user! 'name "<password>" 'Administration.Account 'UserRole) (save!)` | Declarative, in the model, present after an empty start (V 11.16.1) |
| Domain rows, dev route | a seed microflow (the routing table names an `AcceptanceSeed` module), run with `(run-microflow! 'Mod.Seed...)` | The only data-write channel on an app started by `start-app!` |
| Domain rows, packaged route (`bin/mendix-postgres-run.sh`) | the same flow as the after-startup microflow | `run-microflow!` needs `start-app!`; the packaged app has none |
| Reference/config data | an after-startup microflow | Idempotent, ships with the model |
| One existing row in an exact state the UI cannot reach | a state fixture — § State fixtures below | Set and revert, guarded; not a seed |
| A row only a user action can make (a submitted form with its audit trail) | a seed *step* through the UI, run and named as setup | Its rows are setup, never counted as proof |

**Accounts: `add-demo-user!` is the default** (the old ban on after-startup account seeding was the
old tool's). A microflow or UI route for accounts is allowed only
when the app's own account flow is the thing under test, and it carries one known cost: a password
that fails the policy inside an after-startup account create aborts the boot
(`M2EE: Starting Mendix Runtime failed.`, `learned-constants-and-secrets.md`). Linking a domain object
to a demo user (Employee → Account) is a seed-flow step: retrieve the account by name, guard on it.
Whether demo-user accounts already exist when an after-startup flow runs is UNVERIFIED 11.16.1.

**Demo accounts by a DemoMode constant (app rule 8): the local secret channel.** Constants `DemoMode` / `DemoPassword`
stay off and empty in the model; an after-startup flow creates the accounts when on. A local start switches it on
through `app/.mendix-cache/cli/constants.json` (keys `"<Module>.<Constant>"`) or `MX_<Module>_<Constant>` in the MCP
server's environment (the env var also through `mendix run-app`; constants.json proven through `start-app!` only); the env var wins over constants.json and over a
shared configuration value (V 11.16.1, probeC 08, 81; env var VERIFIED Linux x64, 2026-11-28, probe-existing 5). Record the route taken in PROJECT.md.
The route that passed app rule 8 (moved here from `mendixcli-app-rules.md`): constants `DemoMode` (`"false"`) and
`DemoPassword` (`""`) committed off; an after-startup microflow that creates or activates the demo users when
`DemoMode` is on and the password has 12+ characters, and deactivates them otherwise (build1 `scripts/12a-demomode.scm`,
build2 `scripts/10-demomode.scm`); platform demo users off and the template's demo users removed (build1
`scripts/12b-security.scm`: `(with (with (with root 'enableDemoUsers #f) 'demoUsers '()) 'adminPassword …)` on
`ProjectSecurity`); a local start switches demo mode on through the channel above. A user's roles in a create step:
`(set System.UserRoles "$Roles")`, a list filled by `create-list` + `change-list add` (build2 10-demomode.scm, signed in).

Setting the after-startup microflow: the form is in `mendixcli-idioms.md` ("the after-startup microflow"). Start an
existing after-startup flow's change from its current `(microflow-view)`, and never `replace-microflow!` it from an
old script (it drops every step left out, silently).

### Traps that have each cost real time

- **`add-demo-user!` takes a plain user-role name, not a module role.** Verbatim: `'Administration.Administrator`
  → `MML5009 "The project security has no user role Administration.Administrator."` Read the name
  first: `(user-roles-with 'Administration.Administrator)` → `(Administrator)`. Role names differ per
  app (`QualityManager` here, `DepartmentManager` there); read them from the model, not habit.
- **Password under 12 characters → `CW8465`.** The password comes from the secrets route into
  `$DEMO_PW`; it is never written in a script, a journey or a report.
- **A fallback identity is worse than no identity.** If a run signs in as someone else when the
  persona is missing, every role-scoped assertion goes vacuously green. An empty database fails
  loudly; a bad persona passes. `tests/lib.js` `login()` throws on a refused login: keep it that way.
- **Wrong password → lockout.** Retries block the account, and the *next* run then fails for a
  different reason than the original one (a placeholder password locked two demo accounts for ~5 min
  each). No Mendix CLI equivalent for reading the blocked flag: wait it out or restart, do not loop.
- **Session cap: 6 concurrent sessions.** The 7th sign-in answers HTTP `560` "Maximum number of sessions
  exceeded" (sessions, not users) and reads as "Sign in failed" (V 11.16.1, probeC 100-103): restart with `(start-app! 'keep-data)`, do not retry in a loop.
- **`(start-app!)` without `'keep-data` empties the database.** It is the reset, and it is also how a
  seeded state is lost by accident.
- **View and external entities cannot be seeded.** A view entity is computed and an external entity
  lives in the remote service: seed the entities the view reads, or the source system.

### Scan the actions before you run anything

Reset, delete-all and import-demo-data actions wipe the seed **and the test users**. Grep the
action inventory (buttons, microflow names) for them before the first run. Verbatim symptom from a
generated journey that pressed a "Reset all demodata" button: Administrator passed, then every other
role reported `login FAIL: The username or password you entered is incorrect` - 104 of 127 journeys,
and the same on an empty and a seeded database, so before and after looked identical. Administrator
*delete* journeys do the same through cascades: deleting an Employee also deleted the Account
linked to it, because that association's delete behaviour cascades (read it from the model first;
1 account of 3 left, 157 of 183 journeys failing login). Seeds that link Employee to Account are
what make it bite; an empty database hides it. Run destructive journeys **last, or after a planned
re-seed**, and count them separately.

Every write here is a model write (`apply` of a flow or a demo user) or a data write
(`run-microflow!`). **Get approval before each one.**

## 6. Verify — with the same assert

Re-run the assert microflow from step 2, after the pause above, and require a fresh `(finished (ms n))`. There is no second
definition to drift: the flow that measured the gap is the flow that closes it.
**The assert checks every attribute a journey's decision reads, not only that the rows exist.** *Failure (build3
F4-4):* three asserts failed first and finished after, yet the fixture was short: the customer assert counted owned
rows, not the credit limit Submit compares, and the seed's guard `$Customer1/CreditLimit = 0` was false for an EMPTY
limit, so limits stayed empty; only a journey found it. The strengthened assert (`CreditLimit = 500 / 300`) failed on
the old snapshot and finished after the fixed seed. A guard `= 0` misses empty: write `= empty or … = 0`.
An unverified seed is the same false-green class the whole verification mode exists to retire.

**Kept across a restart?** Stop, `(start-app! 'keep-data)`, assert again: `finished`. The recorded
control: the same assert after plain `(start-app!)` answered `failed`.

### One more contract, easy to miss

A positive-control run **writes real rows** — one transactional table went 50 → 57 in a single
control run (`journey-proof.md`). So the fixture must be re-establishable to a known baseline between
a real run and a control run. **The reset: `(save-app-data! 'clean)` once after seeding and the assert (12.7 s, it
stops and restarts by itself; `(app-data-snapshots)` lists it), then `(restore-app-data! 'clean)` before each test
run (11.2 s, no stop, row count back exactly; sessions in the snapshot come back too).** The snapshot survives
`(stop-app!)` and a plain `(start-app!)`: empty database, restore brought it back in 10.4 s (V 11.16.1, probeC 20-23).
Decide that *before* you need it, and record it.

### Workflow data: abort through the runtime

Abort workflow instances through the runtime (Workflow Commons admin, or a microflow with *Change
workflow state*) before a re-seed. Reset a context object only after its instances are gone: a
deleted context object makes an instance incompatible, and that cannot be resolved (Mendix docs,
*Workflow versioning*). On the packaged PostgreSQL route, if SQL is unavoidable (local database only),
delete the workflow link tables first; list their real names from `information_schema.tables`.

## State fixtures — an exact state the UI cannot reach

**Trigger:** a journey needs an *existing* row in one exact state, and the app's own UI cannot
produce it (a scenario clock at 13:08 when Jump only reaches fixed moments), or producing it through
the UI would consume seed state other journeys need. Without one, that journey can only ever read
INVALID. Anything else is seeding (above), not this.

**Recipe:** a microflow pair, set and revert, run with `run-microflow!`. No Mendix CLI equivalent for
the old SQL template (`state-fixture.template.sh`, cut in this fork) or its transaction dry run.

1. **Find the row by a stable key, never by object id.** A re-seed re-creates ids.
   A singleton is "the only row"; anything but exactly one row fails the flow.
2. **Guards first.** Before the change the flow checks that nothing races the write (clock paused,
   no queued task) and that the target is legal for the app's own rules; a failed guard takes the
   `parseInteger` exit and changes nothing.
3. **Write what the app would write.** Call the sub-microflow that normally makes the change;
   where that is impossible, mirror it field for field, derived fields included, and list in the
   flow's documentation what the fixture does not do (events not played, no client refresh).
4. **Save before, mark used.** The set flow stores the old value on the row or a fixture entity;
   the revert flow restores it and fails when the row changed since or when run a second time.
5. **Journeys assert, never set.** A journey checks the state in the UI; the harness never runs
   the set flow — the rule at the top of this file. Setting is a run-sheet precondition step, run
   by the lead **with approval** (§4).
6. **Local test app only.** Never run against a shared or production runtime; the flows live in the
   seed module.

Wrong shape this prevents: a state written by object id (`... WHERE id = 281474976710657`) — the id
is gone after the next re-seed, nothing checked the clock was paused, and there is no way back.

Done when: set → assert `finished` → revert → assert-old `finished` ran once on the local app, and
the set flow run against a failing guard answered `failed` (1 guard control per guard, G of G).

## What seeding buys - set expectations

Journeys PASS / FAIL / INVALID on two public template apps, same set, empty vs seeded database
(measured with the old tool; the split is engine-neutral):
**33 / 93 / 68 -> 58 / 68 / 68** and **20 / 163 / 114 -> 51 / 132 / 114**. Seeding raised passes by
25 and 31; INVALID (no click path, no role, external call) cannot move. The remaining FAILs were not
seed shortfalls alone: no click path or a conditional widget, DATA-STATE not yet seeded (an action shown
only for a reviewed or closed row - add that row, the next iteration), and instrument limits.
Classify each remaining FAIL into those buckets; do not call a seeded
run "done" because it beat the empty one.

## Done when (denominators)

- [ ] 3-sentence use case written; one table row per persistent entity a page reads (N of N).
- [ ] Every enum value a page filters on has >= 1 row (V of V values).
- [ ] Every demo user a journey signs in as exists with its role (P of P personas).
- [ ] Every role's landing page opened once and non-empty (R of R roles).
- [ ] Destructive actions listed (D found, D run last or before a re-seed; "none found" is a legal count).
- [ ] Every assert flow answered `failed` before the seed and `finished` after (A of A); a second
      run of the seed, then an exact-count assert, still answers `finished`.

## Related

| Need | Read |
|---|---|
| What the fixture is *for* | `journey-proof.md` |
| Roles, access rules, why a demo user sees an empty menu | `security-is-not-a-later-script.md` |
| The forms, and what they answered | `mendixcli-gotchas.md`, `ham/SMOKE-LINUX-11.16.1.md` |
| Keeping data between runs, the packaged PostgreSQL route | `ham/DB-PERSISTENCE.md` |
| Signing in and recording a step | `journey-examples.md` |
