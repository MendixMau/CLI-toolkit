# RESUME.md

**Overwritten, never appended.** The one file a session reads first.

## Where we are

SafePlate is built: 25 of 25 use cases, 17 build rows, one module (`FoodSafety`). Stage 6 is a release candidate (auto-mode); its proofs
are in `docs/progress/STAGE6-CLOSE.md`, the position is what
`/root/Mendix/ham-toolkit/bin/gate-check.sh . 6` prints. Interview mode is auto: 17 decisions are ASSUMED and wait for a person.

## Next actions, in order

1. A person confirms or overturns the assumed decisions in `PROJECT.md` (Stage 0, 3 and 4 rows, and the source sign-off).
2. The release package: `bin/mendix-gate.sh build release --keep`. Start it as `RUN.md` says.
3. There is no legacy data and no cutover.

## Waiting changes

Waiting changes: none

## Do not lose

- Every script in `scripts/` holds the final state of its flows. The model is the truth; change it with `bin/row.sh apply`.
- Tests need `DEMO_PW` in the environment, the mock on port 9090 and a data snapshot `seed` of freshly loaded demo data.
- The model server grows with use (8 GB after three hours); stop and start it before a long test run.
- `(sort ... descending)` in a flow is stored as ascending: write `Descending` (`docs/progress/FINDINGS.md`).
- A trial runtime has 6 sessions; the test runner uses 5.

## Read this larger file only if you are doing that specific thing

| Doing | Read |
|---|---|
| Starting the app | `RUN.md` |
| Why something was decided | `PROJECT.md`, `docs/progress/DECISIONS.md` |
| Which test proves what | `docs/progress/TEST-PLAN.md`, `docs/trace.md` |
| Known small points of the screens | `docs/improvement-register.md` |
