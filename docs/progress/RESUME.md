# RESUME.md

**Overwritten, never appended.** The first file a session reads.

## Where we are

SafePlate, food-safety inspections for the Region Westmark: 7 modules, 40 pages, 25 of 25 use cases built. Unattended
build (`Interview mode: auto`); stages P to 5 are done, Stage 6 is recorded in `docs/progress/STAGE6-CLOSE.md`.
The gate says where it stands: `/root/Mendix/ham-toolkit/bin/gate-check.sh . 6`. Nothing here replaces that verdict.
Start and stop: `RUN.md`. Requirement to screen to test: `docs/trace.md`. Test results: `reports/test-report.html`.

## Next actions, in order

1. A person confirms or overturns the ✋ decisions in `PROJECT.md` that the unattended build assumed.
2. A person reads `docs/judge/REPORT.html` and the known limits in `RUN.md`.
3. Faults from the independent reviewer: one batch, one commit, the tests they touch, a `re-run:` line in `STAGE6-CLOSE.md`.
4. Stage 7 has no cutover: there is no legacy data (WAIVED). A deployment target is not chosen.

## Waiting changes

The second judge says DEMO-READY on 50c233a. Open findings, not fixed (details in `docs/judge/REPORT.html`):
- J-01 (P2): on a tablet (768 to 1024 px) the menu stays open, so lists lose columns or become cards.
- J-12 (P3): `RUN.md` does not say how the first production user is made.
- The other P3s, J-02 to J-14.

## Do not lose

- `DEMO_PW` is needed to start and to test; it is in no file of the repository.
- The generators in `scripts/gen/` write the numbered scripts of each module; change the generator, not the `.scm`.
  Prefixes 18, 19 and 22 are never re-run on the finished model.
- The demo data are dated from the day they are loaded (T and W0 in `sources/README.md`), so an old database shows other due dates.
- A trial licence allows 6 sessions at a time: the journeys sign out after each step, a killed run does not.
- `(restore-app-data! ..)` does nothing when the last start failed (`docs/progress/FINDINGS.md`).

## Read this larger file only if you are doing that specific thing

| Doing | Read |
|---|---|
| Anything in the pipeline | `CLAUDE.local.md` |
| A change to the app | `docs/improvement-register.md`, the module's `architecture/modules/<Module>/module-brief.md` |
| Why a decision was made | `PROJECT.md` |
| A test | `docs/progress/TEST-PLAN.md`, `tests/journeys.js` |
| A Mendix CLI trap | `docs/progress/FINDINGS.md` |
