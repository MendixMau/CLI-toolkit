# RESUME.md

Overwritten at the end of each session, never appended. At most 60 lines.

## Where we are

SafePlate: Stage 6, the release checks. All 25 use cases, 52 rules and 15 screens of `sources/SPEC.md` are built in three modules
(Core, Inspections, Enforcement). Open results and counts: `docs/progress/STAGE6-CLOSE.md`. Decisions made without a person: `PROJECT.md`,
every row marked ASSUMED; a person confirms them before release.

## How to run it

`RUN.md`. Development: `bin/mendix-serve.sh start` with `DEMO_PW` in the environment, `bin/warm-app.sh up`, the mock in `sources/mock` on port 9090.

## How to change it

- Flows are written in `flows/<nn>-*.flow`, pages in `flows/<nn>-pages.py`; `ONLY="<nn>" tools/all` compiles them to `scripts/` and applies them.
  Pages of row 21 changed: rows 22, 25 and 29 follow (they add parts); row 07: also 22. Then `tools/gridcss`.
- `bin/warm-app.sh check <row>`, `bin/warm-app.sh up`, the journeys of the change, then `node bin/journeys-run.js --module all`.
- Fresh-data tests restore the snapshot "seed2": make it again after a change of `flows/30-demo.flow`
  (`(start-app! 'fresh-data)`, then `(save-app-data! "seed2")`).
- Six seats: sign out, or wait three minutes.

## Next actions

1. A person confirms or overturns the ASSUMED decisions in `PROJECT.md`; Stage 6 stays a release candidate until then.
2. Faults reported by a reviewer: one row in the change log of `PROJECT.md`, then the fix.

## Waiting changes

none
