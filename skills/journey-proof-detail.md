# Journey-proof — incident record, measured traps and field cases behind journey-proof.md

**Applies to:** Mendix CLI 11.16 projects with a runnable app. On demand only.
**Purpose:** The narratives, observed-failure tables and the measured-traps table that `journey-proof.md`
cites in one line. Moved here on 2026-12-16 (lean baseline trim) so the baseline file carries the rules,
verdicts and checklists and this file carries the evidence and the lookup table. Each section is named by
the `journey-proof.md` section it came from; the text is verbatim.

## JP-1 — Header — why rungs 6 and 7 are not shipped

This fork has no `upstream/project-tests/e2e/design-audit.js` at all (cut with the e2e engine): the independent LOOK judges UI and design
quality (`module-review.md` stage 4). The upstream reasoning, verbatim:

> **Rungs 6 and 7 — UI/design quality (`upstream/project-tests/e2e/design-audit.js`) — are deliberately NOT part of this
> skill.** They exist, they are written, and they pass their own `--positive-control`; what they have
> not done is go red on real work that a human then agreed was a real defect. Until that happens they
> stay in the personal toolkit and out of the shared pipeline, because promoting an instrument on a
> green run is the exact move this skill exists to forbid: *a green is worthless until the same check
> has been watched going red.* Do not cite rungs 6–7 in a gate, a module brief or a report as though
> they were available here. When one of them catches something real, promote it then, with the
> incident attached.
>

## JP-2 — The problem it exists to solve — the observed-failure table

| Instrument | Observed failure |
|---|---|
| Model checks (`(diagnostics 'M 'error)`, `bin/mendix-gate.sh check`, build) | All three cleared a miswire that made 13,078 calls in 22s, and a pair of integration flows that had **likely never persisted real parsed data since inception** |
| Playwright UI spec | Asserted `li.ok` and only *printed* `li.user`; every spec silently ran as `MxAdmin`, bypassing the role grants the specs existed to test |
| Trace assertion (older harness) | `[].every()` is `true` — the assertion passed on **zero spans**. Same shape applies to any empty-list check |
| A screenshot | Looked perfect on a step that committed the wrong row (below) |

## JP-3 — Running a suite — the 2026-10-12 field run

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

## JP-4 — Running a suite — the second statement of "A hung journey is a named FAIL" (the runner form)

**A hung journey is a named FAIL, never a wait.** Each journey is raced against `JOURNEY_TIMEOUT_S`
seconds (default 120; `JOURNEY_TIMEOUT_MS` also read; `0` turns it off and the run header says so). On
expiry the row `<id>: TIMEOUT` is FAIL with "runtime not serving / journey TIMEOUT" (and whether `baseUrl`
still answers), the journeys after it are INVALID `<id>: precondition` "NOT RUN", the findings are written,
and the runner exits 124. `--rerun-failed` picks all of them up. Why: one hung journey held a run ~10 min
(speed-night run 3); a healthy batch of 3-4 journeys took 244 s at most.

## JP-5 — Traps, measured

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
