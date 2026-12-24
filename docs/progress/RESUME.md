# RESUME.md

Overwritten at the end of each session, never appended. At most 60 lines.

## Where we are

SafePlate: `Stage 6: RELEASE CANDIDATE (auto-mode)` on 2026-12-24, app commit fd513a4, judge verdict DEMO-READY (0 P1, 6 P2 open). All 25 use cases, 52 rules and 15 screens of `sources/SPEC.md` are built in three modules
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

## Next actions, in order

1. J-01: limit the reasons (return, cancel, reject, refuse, end of a conflict) to 200 characters; keep the completion note, the extension
   reason, the conflict reason and the motivation at 2000 (SPEC section 3). Files: flows/20-extensions.flow, flows/08-conflicts.flow.
2. J-02 and J-04: filters of Establishments on one line; indexes on RiskClass, Severity, and outcome and sample number of the log.
3. A person confirms or overturns the 10 ASSUMED gate decisions in `PROJECT.md` and `triage.md`; Stage 6 stays a release candidate until then.

## Waiting changes

none agreed; the open findings are in docs/progress/STAGE6-CLOSE.md
