# RESUME.md

## Where we are

Fernwater Blogs, a migration of Apache Roller 6.1.3 to Mendix 11.18, built unattended (`Interview mode: auto`). All six
modules are built: Platform, Weblogs, Entries, Reader, Planet, DemoData. Stage 6 state: `docs/progress/STAGE6-CLOSE.md`
and `bin/gate-check.sh . 6` of the toolkit; that verdict, not this file, is the answer.

## How to work on it

- Start as a user: `RUN.md`. Start for building: `bin/mendix-serve.sh start`, `bin/warm-app.sh up` (same port 8080: stop the other one first).
- Row scripts: `scripts/src/<row>.scm` with `scripts/src/prelude.scm` in front makes `scripts/<row>.scm`. Rows 02 to 52 are applied; a next change is a new row.
- Tests: `docs/progress/TEST-PLAN.md`. All: `node bin/journeys-run.js --module all --no-restore`. Final unhappy pass: `node tests/unhappy.js`.
  Buttons: `node tests/sweep.js tests/data/sweep-inventory.json`, then `python3 scripts/sweep-marks.py /tmp/sweep-out.json`.
- The runtime without a licence has 6 sessions: run one test program at a time.

## Next actions, in order

1. The judge's open findings, `docs/judge/REPORT.html`: J-08 first (licence error for a visitor beside five signed-in users), then J-02 and J-03. J-01 is fixed (row 51, T-137). After those: the open P3 rows of 2026-12-25 in `docs/improvement-register.md`; every change in `app/` asks for a new proof run.
2. A person confirms or overturns the ASSUMED decisions in `PROJECT.md`; the stage 6 gate waits for that by design.
3. Real mail and pings, a licence and a database server when this goes live.

## Known gaps

Browser Back from an entry shows the first page of a weblog, not the older page the reader came from: a page address of the platform cannot carry an optional page number. No warning on leaving the editor with unsaved text; no tag suggestions while typing; an entry has no preview (out of scope). At most 6 sessions without a licence.

## Waiting changes

Waiting changes: none
