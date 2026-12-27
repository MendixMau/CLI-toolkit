# Keeping the database between runs: what HAM lacks, and what to build

> Folded into the Mendix CLI fork 2026-11-06 from the private ham notes (HAM rc.10 era). Mendix CLI = HAM; `ham-*` files are now `mendixcli-*`. Re-check each claim on 11.16 before relying on it.

## Verdict on 11.16.1 (2026-11-18, Linux x64, issue #11): PASS on one Linux x64 run, both routes keep the data

Probe: local PostgreSQL 16, empty database `persist`, a scratch app (blank app + `Item` entity + an after-startup microflow that creates one `Item` named `boot` on every start).
`bin/mendix-gate.sh build --keep` made the package, `bin/mendix-postgres-run.sh` wrote the Postgres block into `etc/configurations/Default.conf` and ran `bin/start`.

| Step | Item rows (`select id,name,qty from "myfirstmodule$item" order by id`) | `System.User` |
|---|---|---|
| boot 1 (empty DB, 12 s to HTTP 200) | `7036874417766549\|boot\|1` | 3 rows, ids 7881299347898592 .. 13510798882111617 |
| stop (process gone, `http after stop: 000`) | | |
| boot 2 (same package dir, same DB) | `7036874417766549\|boot\|1` (kept) and `7036874417779368\|boot\|1` (new) | same 3 rows, same ids |

The row of boot 1 survived with its id; boot 2 added its own. Neither checked table (`Item`, `System.User`) was reset by the restart. So `mendix run-app`'s empty-database behaviour (F-17) is avoidable on 11.16.1 with the packaged route.
Also proved, on the dev route: `(start-app! 'keep-data)` keeps the built-in database across stop/start (assert microflow `finished` after restart; `failed` without `'keep-data`; see `ham/SMOKE-LINUX-11.16.1.md`). So the "adopt the mxcli run lane" fallback in the issue is not needed: the CLI's own `start-app! 'keep-data` is the keep-the-data lane for development, and Postgres is for a packaged run that must outlive a CLI restart.

Conditions: password 12+ characters (`MX_ADMIN_PASSWORD`, CW8465); values inline in `Default.conf`, never `include file(...)` (silently ignored); the app must not run twice on the same package dir.
Not measured: that the rows were written by the after-startup microflow and not by a user through the UI; freeing licence seats with `delete from "system$session"` (old step 4); restart time of the packaged route after a model change (it needs a new package; there is no hot reload there); a Postgres major other than 16; macOS.

Older status (rc.10 era): **probe done 2026-10-23: the mixed route works, with conditions.** Proposal items 2–4 still open (item 1, the probe, is superseded by the verdict above; items 2–4 stay open; probe step 4, freeing licence seats, was not measured). Written 2026-10-23 from the HAM cook-off arm (example-app slice 1).
Tracked in BUGS.md (row DB) and compare.html.

## The problem in one line
`ham app run` starts every run on a **new, empty database** (F-17). The mxcli arm's `mxcli run --local` keeps a Postgres
database between runs and hot-reloads a model change in about a second.

## What it cost (measured, build minutes)
| Where | Min | Why the empty database causes it | Evidence |
|---|---|---|---|
| Seed proven at runtime | 19 | 4 app starts, each one re-seeds from zero | TIME-LEDGER.md, 09:37–09:56 |
| Restart after every fix | 12 | stop → script → MxBuild → start → the journeys must re-create their own data | F-23, 5 cycles × ~2.5 min |
| Licence jam had only a slow way out | (part of 20) | mxcli frees seats with `delete from "system$session"` in Postgres; on HAM the only way out was a restart, which wipes the test data | F-19; mxcli arm RESUME.md:29 |
| **Total directly attributable** | **31+** | | |

The mxcli arm paid none of this: it seeded once and fixed without restarting.

## Why it matters beyond the cook-off
- **Iteration speed:** every fix costs a full restart plus a re-seed. Fixes in a long build add up.
- **Tests:** a journey can't build on data an earlier journey made, so every journey has to set up its own state.
- **Recovery:** you can't reach a stuck session or bad row with SQL. A restart is the only tool, and it wipes everything.
- **Demos:** demo data you set up by hand is gone after the next fix.

## Probe result (2026-10-23, on a copy): HAM writes, mxcli runs
Source: `scratchpad/mixprobe/MIX-PROBE-REPORT.md` + `probe-logs/` (session fca7f7c3).

| Question | Answer | Evidence |
|---|---|---|
| Does mxcli v0.26.0 run a HAM model (Mendix 11.16.0-rc.2)? | yes, with `--mxbuild-path` to HAM's mxbuild + a runtime symlink under `~/.mxcli` | probe steps 1–3 |
| Does data survive a restart? | **yes**: users 5, depts 4, vendors 3, items 5, marker 1 after boot 2 and boot 5 | Postgres DB `mixprobe_pf` |
| Hot reload after a model change? | **no**, for HAM and mxcli writes alike: `IO_PathNotFound … deployment/web/layouts/Atlas_Core.Atlas_SideBar.js` | `probe-logs/s5-wait.txt` |
| Cost of a change instead | `mxcli run restart`: 14–18 s (HAM cold start: ~2.5 min incl. re-seed) | probe timings |
| Do the tools lock each other out? | no: one writer at a time by agreement | probe step 4 |
| Did mxcli touch the model? | no: `.mpr` md5 `9ddfa2d4` and all 509 mprcontents hashes unchanged | probe step 3e, re-checked by the lead |

What it removes from the 31 min: the re-seed (19) and most of the restart cost (12 → ~1.5 for 5 cycles).
Next: it runs as its own project, a second project folder (from commit 37f20b6), so both arms can be measured.
The hot-reload failure is an mxcli problem → goes to the CLI toolkit as a GitHub issue.

## What HAM offers today (from `ham app run --help`, not yet tested)
> "It warns for an external database in the default configuration, but does not isolate or replace that database."

So HAM **does run against an external database** if the project's Default configuration names one (for example a local
Postgres). That would keep the data between runs. **Untested.** The next step is a 10-minute probe:
1. Run a local Postgres (Docker, or the one mxcli uses) and create database `example_app_ham`.
2. Set the Default configuration's database to PostgreSQL / localhost / example_app_ham, with a HAM script or by hand.
3. Run `ham app run` twice and check that the seed users and a requisition survive the second start.
4. Check that `delete from "system$session"` frees licence seats on the running app.

Even with a persistent database, HAM still rebuilds and restarts on every model change, because it has no hot reload.
A persistent database removes the re-seed and the data loss, but not the ~2 min restart.

## What to build (proposal)
| # | What | Where | Effort |
|---|---|---|---|
| 1 | Probe the external-database route (steps above) and record the verdict here | this project | 10 min |
| 2 | Skill `ham-persistent-db`: set the Default configuration to a local Postgres, start, reset on purpose with `drop/create`, and free seats with SQL | personal toolkit, HAM-only skills | 30 min |
| 3 | Script `ham-run.sh`: start or stop the app with the database kept, wait for the real runtime-started line, and write a status file `licence-budget.py` can read | personal toolkit, HAM-only bin | 30 min (cut in this fork) |
| 4 | Feature request to the HAM team: a `--keep-db` / `--database <url>` flag, plus a hot-reload or `app reload` that applies a saved model without a cold start | HAM feedback channel | write-up |

## Related
F-17, F-19, F-23 (FINDINGS.md) · TIME-LEDGER.md · BUGS.md · compare.html
