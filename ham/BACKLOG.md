# Mendix Agent Harness backlog

> Folded into the Mendix CLI fork 2026-11-06 from the private ham notes (HAM rc.10 era). Mendix CLI = HAM; `ham-*` files are now `mendixcli-*`. Re-check each claim on 11.16 before relying on it.

Source: the example-app cook-off (its `docs/progress/`: FINDINGS.md, BUGS.md, TIME-LEDGER.md).
Order = minutes saved per slice, measured.

**rc.10 (2026-10-26):** `start-app!` keeps MxBuild warm, `'keep-data` keeps the database and MxBuild errors come back as data. Items 1, 2 and 5 are covered by HAM itself: re-check in the rc.10 run, then delete. Item 4 is started as `skills/mendixcli-gotchas.md`; the rc.2 entries in it are not re-checked yet.

| # | Item | Saves | Source | State |
|---|---|---|---|---|
| 1 | **Persistent database for `ham app run`**: probe the external-database route (Default configuration → local Postgres), then a skill `ham-persistent-db.md` | ~31 min (seed 19 + restarts 12) | DB-PERSISTENCE.md, F-17, F-23 | probe done 2026-11-18 (PASS on one Linux run, `ham/DB-PERSISTENCE.md`); skill not written |
| 2 | `ham-run.sh` (not written): start/stop the app, wait for the real "Mendix Runtime successfully started" line (HAM's "Application ready" is a false green, F-10), write a status file | part of the 11 app starts (~15–20 min) | F-10, F-23 | open |
| 3 | `licence-budget.py` support for HAM-run apps: it reads mxcli's `run-local.json` and reports "app down" for a running HAM app | avoids a blind batch | cook-off, row 41 | open (cut in this fork) |
| 4 | Skill `ham-gotchas.md` (rc.10 part written; add these once re-checked on rc.10): `transform!` refuses a `(part …)` ref (MML5009); nanoflow decisions need `errorHandlingType Abort` (CE6035); `list-view` leaves `editable` off; HAM passes page expressions MxBuild refuses (F-14, F-15, F-21); no open-link action (use a JS action); copies carry `.mpr.lock` | the D1 hunt alone was 17 min | F-14..F-28 | open |
| 5 | Feature request to the HAM team: `--database <url>` / keep-db flag on `app run`, and an `app reload` without a cold start | the restart cycle | DB-PERSISTENCE.md | to write |
| 6 | Make `journeys/lib.js` engine-neutral and propose it to the mxcli toolkit (issue #567) | harness writing per project | #567 | after the user says "promote" |
| 7 | **Report to the HAM team:** `ham app build --output <dir>/x.zip`, with `<dir>` the parent of the project folder, DELETES the project folder. Reproduced 2026-10-23 on a copy. Until fixed: write the output into a fresh `mktemp -d` (a sibling project's gate-build script does) | a lost copy each time | cook-off slice 2 | to write |
| 8 | **Two enabled scheduled events stop `ham app run`:** MxBuild writes `"ScheduledEvents.ScheduledEvents" = A,B` unquoted into etc/StudioPro.conf; the runtime refuses it (HOCON "Key … may not be followed by token"). Hit after installing GenAICommons (2 cleanup events). Workaround: keep at most one enabled (a sibling project's script 81). Check whether Studio Pro's own build quotes it; if not, it is an MxBuild bug | one failed start + the hunt (~8 min) | a sibling project's row 51, `docs/progress/row51-evidence/` | to write |
| 9 | **Report to the HAM team:** a blank `ham create-project` app does not `start-app!` (exit 111, security level CHECKEVERYTHING) although runtime.conf says DevelopmentMode = true | first start of every new app | 2026-10-26, example-app-ham-a | to write |
| 10 | **Demo password under MCP:** constants come only from the saved model and `start-app!` echoes passwords. Need a way to give a secret to a run without it passing through the agent (ask HAM team: env or file override for constants) | secrets rule | 2026-10-26 | open, user decides interim |
