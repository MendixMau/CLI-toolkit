# Skill: Journey-Proof — end-to-end verification that can be shown to fail

**Applies to:** Mendix CLI 11.16. Runner: the project's `tests/lib.js` `step()` (login, xas-checked logout, `shot`). The old `journey-runner.js` and OQL/OTel rungs are not available; the method and verdict rules below still hold.

**When to use:** at the end of a module, when you need to answer *"is this built and correct?"*
for a human who will not read your logs. Also whenever an instrument reports green and you cannot
say what it would have taken for it to report red.

**What it is:** one walk per user journey, asserted at five independent rungs, every rung proven
non-vacuous by a deliberately-broken control, and rendered as a narrated walk through the app with
screenshots, data deltas and requirement pointers.

**What it is not:** unit tests. Nothing here mocks anything. Every claim is measured against a
running app and its real data.

**Scope:** this is the deep implementation of **step 3 (PROVE)** of the module-completion loop, not a
replacement for that loop. It says nothing about build, gate, monkey testing, what counts as
acceptable, or the handoff to the next module — that loop still owns all of those.

**Worked examples:** `journey-examples.md` — a field-by-field reference plus three runnable example
journeys (minimal / full / no-seed) in a neutral domain. Read it before authoring your first
journey; it also lists the places where this spec and the runner currently disagree.

**What is shipped here: rungs 1–5 only.** Every rung, mutant, trap and pipeline stage below has been
run on real work and watched going red. That is the whole of the claim.

> **Rungs 6 and 7 — UI/design quality (`design-audit.js`) — are deliberately NOT part of this
> skill.** They exist, they are written, and they pass their own `--positive-control`; what they have
> not done is go red on real work that a human then agreed was a real defect. Until that happens they
> stay in the personal toolkit and out of the shared pipeline, because promoting an instrument on a
> green run is the exact move this skill exists to forbid: *a green is worthless until the same check
> has been watched going red.* Do not cite rungs 6–7 in a gate, a module brief or a report as though
> they were available here. When one of them catches something real, promote it then, with the
> incident attached.
>
> So: **five rungs, seven mutants** (rung 3 and rung 4 each carry two). "Rung 6/7" in a
> `design-audit` artifact refers to that separate instrument, not to a sixth and seventh rung of the
> journey. Do **not** merge them into one 1–7 table.

---

## Journeys start where the user starts (kit round 2)

**Rule.** Every journey opens from the tab, card or list row a user taps: the day card in the roster, the row in
the list, the menu item. Never `page.goto` to a form URL, and never open the form directly from a test helper.
Context the user carries into a form (date, shift, selected object, preselected person) comes from the tap and is
**asserted inside the journey**: after the tap, the form shows the date of the card tapped, not a default.

**Why.** Round 2 T-09 opened "Offer shift" directly and passed. From the day card the same form showed another
date, so the offer flow was broken for every real user while the journey was green. A direct open skips exactly the
step that carries the context.

**In a journey:**
1. Sign in as the persona, land on the start page the persona gets.
2. Tap through: tab, then card or row, then the action button. One step per tap.
3. Assert the carried context at the form: `expect(form date).toBe(date of the tapped card)`, same for shift, object
   and the other party. Name the assertion in the journey so the report lists it.
4. Positive control: tap a card for a different date and the assertion must go red.
5. A journey that has to reach a page no user taps to (an admin deep link) says so in its header and is not counted
   toward the requirement it names.

---

## The problem it exists to solve

Every instrument in the Mendix stack has been observed reporting success while measuring nothing.

| Instrument | Observed failure |
|---|---|
| Model checks (`(diagnostics-of 'M 'error)`, `bin/mendix-gate.sh check`, build) | All three cleared a miswire that made 13,078 calls in 22s, and a pair of integration flows that had **likely never persisted real parsed data since inception** |
| Playwright UI spec | Asserted `li.ok` and only *printed* `li.user`; every spec silently ran as `MxAdmin`, bypassing the role grants the specs existed to test |
| Trace assertion (older harness) | `[].every()` is `true` — the assertion passed on **zero spans**. Same shape applies to any empty-list check |
| A screenshot | Looked perfect on a step that committed the wrong row (below) |

The common shape: **the instrument could not have failed, and nobody had checked.** Journey-proof's
central discipline is that a green is worthless until the same check has been *watched going red*.

---

## Verdict discipline (the one rule to keep if you keep nothing else)

**PASS / FAIL / INVALID are never collapsed** — full statement, and why, is canonical in
`testing-shape.md` §4 ("Verdict discipline"). In one line: `PASS` measured-correct, `FAIL`
measured-wrong, `INVALID` **the instrument did not run** — absent, never green. Everything below
in this spec assumes that discipline; it is what makes a rung's mutant meaningful rather than
decorative.

---

## Running a suite: INVALID across many journeys is a setup fault

**Trigger:** you are about to run more than one journey, or a suite run came back with INVALID
spread across journeys.

The failure this prevents (field run 2026-10-12, 14 journeys, #286):

```
=== SUMMARY ===
  PASS 305   FAIL 28   INVALID 6        2 of 14 journeys green — first pass discarded
```

Every data rung had gone `INVALID, data read returned nothing` because the runner's default admin
credential was not the app's (HTTP 403), and the suite walked all 14 journeys anyway. Two unset
mock env vars made 3 journeys INVALID one at a time. One journey moved a record on, so the next
journey's seed refused, and that made 6 of 14 INVALID. Each of these looks like a test fault, and
each one was knowable before the first click.

Before the first click, check the setup yourself and stop on any fault:

- **Credentials:** the run signs in with the real demo password (project secrets route), never the template placeholder; a placeholder locked two demo accounts for ~5 min each (#278). A refused login aborts the suite, it does not fall back to admin.
- **App up:** probe `baseUrl` (HTTP below 500 = up). If down, restart with `(start-app! 'keep-data)` and read `(app-log 'error)` for why.
- **Personas:** every demo user a journey logs in as exists with the role the journey expects (read the demo users and their roles from the model, `(access-view 'M)` and the demo-user rows). One line per missing persona, and the batch does not start. Why: 11 per-row runs each waited about 104 s for a login that could never succeed (19 min, nothing flagged it).
- **Env:** every variable a journey names in `requiresEnv` is set, reported as one line, those journeys not walked.
- **Sessions:** leaked sessions fill a trial licence's cap and the next login reads as a wrong password (#287). Restart the runtime to clear the leak; do not loop retries.
- **Data rung:** no OQL/SQL channel on Mendix CLI. Read the row back in the UI as a second role; if you cannot, the data rung is INVALID, never green.

**Declare order, do not rely on file order.** Add optional `requires` / `leaves` / `consumes`
state tokens to a journey (field reference in `journey-examples.md`). The suite order then puts every
journey that leaves X before every journey that requires X, and every journey that requires X
before every journey that consumes X. A journey whose precondition did not hold is reported as
`precondition not met: X (left by journey Y, which did not complete: 1 FAIL / 0 INVALID)`
and is not walked. Without the headers it would show up as a seed INVALID. Journeys without
headers run in file order, as before.

**APP-DOWN is not FAIL (#285).** In one field run a rebuild took the runtime down mid-suite, and every later journey FAILed as if its feature
were broken. Probe `baseUrl` before each journey: 3 tries, 5 s apart. Any HTTP
answer below 500 counts as up.

- **Down before a journey:** an `APP-DOWN` line. The journey is recorded `INVALID` with
  `appDown: true` and is not walked.
- **Down after a journey:** that journey's FAIL rows are flagged `[APP-DOWN after this journey …]`
  and keep FAIL, because the app may have died of what the journey found.

The summary names both lists. Restart the app and rerun only those journeys.

**A hung journey is a named FAIL, never a wait.** Race each journey against a timeout (default 120 s,
set per run; 0 turns it off and the run header says so). `project-bin/journeys-lib.js` has no timeout
built in, so a runner you write wraps each journey (for example `Promise.race` with a timer, reading
`JOURNEY_TIMEOUT_S`). On expiry the row `<id>: TIMEOUT` is FAIL with "runtime not serving / journey
TIMEOUT" (and whether `baseUrl` still answers), the journeys after it are INVALID `<id>: precondition`
"NOT RUN", the findings are written, and the run exits non-zero. Rerun only those. Why: one hung journey held a
run about 10 min; a healthy batch of 3 or 4 journeys took 244 s at most. **Keep journeys narrow:** one
journey per user goal and per reached page. A long journey that walks five screens turns one defect into
a timeout and hides which screen failed; split it, and let `requires`/`leaves` order the pieces.
A deliberate long wait (an absence window, `unhappy-path-testing.md`) raises the timeout for that run.

**A hung journey is a named FAIL, never a wait.** Each journey is raced against `JOURNEY_TIMEOUT_S`
seconds (default 120; `JOURNEY_TIMEOUT_MS` also read; `0` turns it off and the run header says so). On
expiry the row `<id>: TIMEOUT` is FAIL with "runtime not serving / journey TIMEOUT" (and whether `baseUrl`
still answers), the journeys after it are INVALID `<id>: precondition` "NOT RUN", the findings are written,
and the runner exits 124. `--rerun-failed` picks all of them up. Why: one hung journey held a run ~10 min
(speed-night run 3); a healthy batch of 3-4 journeys took 244 s at most.

**Persona preflight before a batch.** `bin/persona-preflight.sh <journeys...>` reads `mxcli -p <app>.mpr -c "show demo users"`
and prints ONE LINE PER MISSING PERSONA (`PERSONA MISSING: "requester_test_user" (J-REQ-01) ...`) before
any browser opens; exit 1 = do not start the batch. A journey may declare `personaRole`; without it the
user role named like the persona (`requester` -> `Requester`) is the expected role. Why: 11 per-row runs
each waited ~104 s for a login that could never succeed (19 min, nothing flagged it).
`verify-module.sh` runs it before the journey step.

Logout runs on every exit path: normal end, a crash, and SIGINT/SIGTERM. A run whose logout is
not confirmed says so. Declared state does not make a rerun idempotent. A journey that consumes
its own fixture still needs a reset/seed journey that `leaves` that state again.

### Three rules a green suite still breaks

1. **When a journey proves a focus or "selected" style: assert the landing state before any
   pointer action.** Mendix focuses the first nav item from script on page load, and Chrome treats
   that as `:focus-visible`. A step that clicks first clears the ring. A check that counts only
   inset box-shadows misses an outline. Right after login, before any click, record
   `landing as <user>: no focus ring before any click`. It FAILs on any element with a visible
   outline, and on a focused element (`document.activeElement`, `:focus`, `:focus-visible`)
   with a box-shadow. One run is one role, so report **"N of N roles: no ring on landing"**
   across the per-role runs. *Field case 2026-10-12 (#281):* the ring showed on landing for
   3 of 3 roles on one app while its 3 UX asserts stayed green. They clicked the page body
   first and counted only inset box-shadows.
2. **When a journey resets or reloads demo data: tag it `"resetsData": true`.** The runner prints
   the tagged journeys at start. Refuse them in any run between a rehearsal and a recording, and
   record or snapshot the state first. *Field case 2026-10-12 (#279):* one suite run between
   rehearsal and recording wiped one app's seeded state, and that app never appeared in the film.
3. **When a fix changes a displayed fact (a status, a count, a label): assert the old text is
   absent on every page that shows the fact, not only on the page being fixed.** Take the page
   list from the fact's `Displayed fact:` row in `PROJECT.md` (`process-coherence-pass.md`
   pass 5, added by #303) and add a `textAbsent` for the old value to a step that lands on each of those pages.
   *Field case 2026-10-12/13 (#283):* a truth fix made a withdrawn item read "Stopped". A later
   task added badges that read the stored status, and 4 pages showed the old status again,
   including an external operator's main page. The task's own journeys passed, because they
   checked only the page that had been fixed.

---

## The five rungs

One journey = a persona walking a path with carried state. Not a list of page stops. Per step, in
this order — the ordering matters, because each rung is only meaningful if the one above held.

**The persona is the signed-in user.** A journey's `persona` must equal the `TEST_USER` the run
signs in as; a mismatched journey is recorded `INVALID` and does not walk it. A cross-role
claim ("Reviewer may approve, Requester may not") is one journey file per role, each run under
its own `TEST_USER` — never one run as admin, which bypasses the grants the journey exists to
prove. (#149: a journey declaring a non-admin persona walked green under the admin user.)

| # | Rung | Asserts | Why it is not covered by the rung above |
|---|---|---|---|
| 1 | **Landing guard** | the step's `ready` widget is visible | Without it, every later assertion runs against the *previous* page and screenshots it under the new page's title |
| 2 | **What the screen says** | `textPresent` / `textAbsent` | The machine can do the work correctly and the screen still lie about it. This is the rung that found the one real product defect in the pilot |
| 3 | **Ordered effects** | microflows fired, **in order**, plus must-not-fire | Existence-only cannot tell a skipped step from a reordered one. No Mendix CLI equivalent for span capture (no OTel): prove order by visible effects in sequence (status after step A, then after step B), and read `(app-log 'error)` over the action window for hidden errors. A must-not-fire claim needs a liveness reference, see below |
| 4 | **Data effects** | row-count delta, association set, association points at the seeded value | See below — three distinct claims that look like one. No OQL channel: read rows back in the UI as a second role |
| 5 | **Outcome** | the end state, read back in the UI | Per-step deltas can each be right while the journey's net result is wrong |

### Rung 4 is three claims, not one

```
delta          the row was created                    →  "something was saved"
assoc set      the association is non-null            →  "it was saved WITH its association"
points at      it points at the SEEDED value          →  "…at the RIGHT one"
```

The middle claim is measured as `total − linked`: a join silently drops null-association rows, so the difference is exactly the count of rows saved without their association. An order created
with no link to the unit it is for is a broken golden path even though it saved.

"Points at" is the third claim and the expensive one to skip. **Set-ness is not correctness.**

### A negative-only claim needs a liveness reference

A step whose whole proof is "X did not run" (Cancel on a "Reset all state?" confirmation) leaves nothing to observe. Nothing observed also happens when the instrument is dead. Never read "nothing seen" as PASS.

| Evidence | Verdict |
|---|---|
| a reference effect the step is known to produce (the page's data retrieve, a visible element) was observed | judged: liveness PASS, then each "did not happen" |
| no reference, or the reference is missing | `INVALID`: the claim is not judged |

No Mendix CLI equivalent for span capture. The negative claim is judged by the state after the step (row count unchanged, status unchanged) plus a liveness reference.

---

## Non-vacuity: one control per rung, never a boolean

Run the journey again with one deliberately broken precondition, and require that **the targeted
check** failed. Not that *something* failed.

**MEASURED, and the reason this is per-rung:** the first control implementation broke exactly one
thing — step 1's landing selector — and reported *"assertions can fail"* for the whole journey. But
breaking step 1 **stops the walk**, so the trace, data and outcome rungs were never challenged at
all. On the live run those were **20 of the 24 results**. One boolean licensed a claim about all of
them from evidence about one, and the rung it did prove was the least interesting in the harness.

So: at least one mutant per rung — seven in all, because rungs 3 and 4 each make two independent
claims — each requiring its own targeted check to be the one that went red.
Accepting any FAIL would let a mutant that breaks by accident vouch for a rung it never reached —
the same vacuity bug one level up.

| Mutant | Breaks | Proves |
|---|---|---|
| `ui-landing` | first step's `ready` selector | the guard that stops the walk |
| `ui-text` | expect text the page never renders | the screen-says rung |
| `trace-order` | expect an effect that never happens, or the wrong order | effect ORDER, not existence |
| `trace-negative` | assert an effect that *did* happen must not have | the negative claim |
| `data-delta` | expect +2 from a +1 action | the row-count delta |
| `data-target` | expect a seeded value that was never picked | the association *target* |
| `outcome` | an unreachable expectation on the end state | the end-to-end claim |

**A rung with no mutant is UNPROVEN, which is `fault` — never `pass`.** Same discipline as INVALID.

### Two traps the control run itself sprang

1. **Reset between journeys.** Without one, 5 of 7 mutants died at step 1 on the *real* selector:
   mutant 2 finished standing on a different page, so mutant 3 began its walk from there, where the
   home button is absent and the nav group was already expanded (clicking it *collapses* it). Five
   rungs reported "unproven" for a reason that had nothing to do with the rung.
   A `goto` **reset between independent journeys is legitimate**; the forbidden one is `page.goto`
   as *mid-journey recovery*, which hides state carry-over inside a walk. Here, carry-over between
   walks is precisely the bug.
2. **A control run writes real rows.** The mutants that get past step 1 commit real records
   (pilot: one transactional table went 50 → 57 rows). Never run controls against anything you are also using as a
   demo baseline, and never against production.

### Every journey names its claim and ships a control

**Trigger:** you write or change a journey. Declare `"claim"` (the one business sentence the journey
exists to prove), then copy the journey to `<id>.control.json` beside it, or in `controls/` beside
it, with one claim the app must not satisfy and `"control": { "of": "<journey id>", "mustFail":
"<check-name text>" }`. Run it with the project's lib.js runner. A control is PROVEN only
when every check whose name contains `mustFail` is FAIL (at least one), and
nothing else is FAIL or INVALID. Its `persona` must equal `TEST_USER`, or it is a FAULT and does not
run. `mustFail` matches check names. Never name a control `*.journey.json`: tooling discovers journeys by that suffix and would walk the control as a journey.
The seven mutants above prove the harness. Only a named control proves the claim.

*Failure it prevents (2026-09-26, #159):* a journey claimed "a case waits while an upstream system is
offline". It passed every rung, and its positive control proved 7 of 7. Its named control read
`NOT PROVEN`, because the case was waiting for a different reason. Warn on a journey with no `claim` or no control file.

### Control output goes in its own file

A single findings file is one slot. A control run once overwrote the real walk in it —
silently, 24 real results replaced by 146 mutant ones. The raw evidence for that day's real walk is
gone.

Two guards, both required, because files outlive the code that wrote them:
- control runs write to their own file (`journey-findings-control.json`);
- the report step **faults** on a control-flagged file sitting in the real slot.

These two files answer different questions — *"does the app work"* and *"can this harness tell when
it doesn't"* — and must never share storage.

---

## The walk: screenshots as evidence, never as verdict

The rungs answer *did it work*. The walk answers *what did it do* — which page, which button, what
was typed, and what the screen looked like **at the moment each assertion was taken**.

**A screenshot is not an assertion.** The step's status comes from its checks; the image is
attached to them. This is load-bearing, and here is the receipt: a combobox off-by-one
committed *"Harbour Depot North"* where the journey asked for *"Harbour Depot Northeast"* — a
real, valid, neighbouring row. Every downstream signal was green: the row saved, both FKs non-null,
the flow ended OK. **The screenshot of that step looked perfect.** Only the committed-value assertion
caught it.

Therefore:
- Screenshots are for **locating and understanding** a failure, never for establishing one.
- **Timing: `testing-shape.md` §4a rule 7 is canonical** — shot after actions and landing guard,
  before text/trace/data. A shot taken later is not evidence for the checks printed beside it.
- A step with **zero checks is `fault`**, however good its screenshot. An empty check list passing
  is `[].every()` in another costume.
- Precedence for a step's status: **fault > fail > pass**. "Could not measure" outranks "everything
  we did measure was fine".

Record actions in reviewer language (`Click "Receive"`) *and* the selector (`.mx-name-bReceive`) —
the sentence is for the person reading, the selector for the person fixing.

Before writing a `click` step, give the widget a name in MDL: an unnamed or generated-name widget has no stable `.mx-name-*` class, so the step cannot find it (a field run could not write 7 of 10 journeys this way).

---

## Requirement carry-through

Every check carries a BRD JSON Pointer (`F007#/rules/3`), taken from the coverage-ledger row and
the module brief's **golden-path data effects** table. Without it, "23 pass" is a statement about
the app, not about the spec — and the governance question was never *did it work*, it was **did we
build what was decided**.

A module with a ledger and no journey is a `fault`, not a silent pass.

---

## Pipeline

```
journeys/<Module>.journey.json          the contract (persona, steps, effects, data read-back, requirement)
  → the project's lib.js runner         the walk        → artifacts/journey-findings.json
  → positive-control run                                → artifacts/journey-findings-control.json
  → report normalize + render           → docs/report.json, docs/verification/report.html
```

The normalizer names every input in one table and emits an `instruments[]` row **whether or not the
file exists** — a missing instrument is reported as `fault`, never as silence. Instruments carry
`canExpressFault` and `evidenceStrength`, so a green from a source whose enum is `pass`/`fail` only
(it cannot say "did not run") is visibly weaker evidence than a journey green.

Both normalizer and renderer are self-testing (`--selftest`) and deterministic — byte-identical
across runs, so a diff in the report means a diff in the project.

---

## Traps, measured

| Trap | What it looks like | Fix |
|---|---|---|
| Downshift combobox | committed a valid *neighbouring* row | Step the highlight and **read `aria-activedescendant` each time**; commit only when it matches. Never compute the index — Downshift's highlight index is a different coordinate system from the DOM array index |
| `CSS.escape` in Node | `CSS is not defined` | `page.locator('[id="..."]')`, not `#id` |
| Nav groups | child vanishes on click | **See `testing-shape.md` §4a rule 4** — groups toggle, never force-click nav |
| Two windows, one account | menu entries disappear mid-run, read as "role restriction" | One account per window; a menu that *loses* entries mid-run is never a role restriction |
| `DEMO_SPEED` raised | four real-looking failures | It divides hand-tuned pauses too |
| Seeds return nothing | whole journey INVALID | Usually a race: runner fired while the runtime was still warming. **INVALID, not FAIL** |
| A seed precondition that can silently match nothing | journey INVALID | A failed precondition must give INVALID, never a feature FAIL. No OQL channel on Mendix CLI: check the precondition in the UI first |
| Raw `curl` to the admin API | "Authentication failed" | Do not conclude an outage from your own broken client. No Mendix CLI equivalent for the admin API; use `(app-log 'error)` and a UI probe |

---

## Checklist before calling a module verified

- [ ] One journey per golden path, each carrying BRD pointers.
- [ ] All five rungs asserted; none quietly absent.
- [ ] Positive-control run, **all seven mutants proven** (every one of rungs 1–5 covered),
      results in their own file.
- [ ] Every journey has a `claim` and a named control, and the named-control run reads PROVEN for each.
- [ ] Zero `INVALID` in the real run — or each one explained as an instrument fault, not a feature.
- [ ] Walk renders: every step has actions, a shot (or an honest placeholder), and its checks.
- [ ] Ledger rows the journey exercises are marked, and modules with a ledger and no journey are
      visible as `fault`.
- [ ] The report states which run it describes, and when.

**Do not fix defects from inside the harness.** It is diagnostic. Findings go to the human.
