# Journey-proof: the why, the measurements and the old-route pipeline (on demand)

**Applies to:** Mendix CLI 11.16, read beside `journey-proof.md`.
**Purpose:** the narratives and measurements behind `journey-proof.md`'s rules, moved here verbatim (2026-11-27) so
the rules, rungs, verdicts and controls read on their own. Open it when you need to argue with a rule, or when you
run the old-route report pipeline. Nothing here is a rule that is not also in `journey-proof.md`.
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

## Running a suite: what went wrong in the 14-journey field run (#286)
Every data rung had gone `INVALID, data read returned nothing` because the runner's default admin
credential was not the app's (HTTP 403), and the suite walked all 14 journeys anyway. Two unset
mock env vars made 3 journeys INVALID one at a time. One journey moved a record on, so the next
journey's seed refused, and that made 6 of 14 INVALID. Each of these looks like a test fault, and
each one was knowable before the first click.

## Non-vacuity: why one control per rung, never one boolean
**MEASURED, and the reason this is per-rung:** the first control implementation broke exactly one
thing — step 1's landing selector — and reported *"assertions can fail"* for the whole journey. But
breaking step 1 **stops the walk**, so the trace, data and outcome rungs were never challenged at
all. On the live run those were **20 of the 24 results**. One boolean licensed a claim about all of
them from evidence about one, and the rung it did prove was the least interesting in the harness.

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

## Moved from journey-proof.md (2026-11-27, word budget): why rungs 6 and 7 are out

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

## Moved from journey-proof.md (2026-11-28, word budget): the field cases of "Three rules a green suite still breaks"

- Rule 1, *field case 2026-10-12 (#281):* the ring showed on landing for 3 of 3 roles on one app while its 3 UX
  asserts stayed green. They clicked the page body first and counted only inset box-shadows.
- Rule 3, *field case 2026-10-12/13 (#283):* a truth fix made a withdrawn item read "Stopped". A later task added
  badges that read the stored status, and 4 pages showed the old status again, including an external operator's main
  page. The task's own journeys passed, because they checked only the page that had been fixed.
