# auto-layout captures (Mendix CLI 0.0.7-beta, 2026-12-16)

Every file here is verbatim CLI output (only the JDK's `Picked up ...` line removed). The run files are the output of
the exact pipe `bin/mendix-gate.sh layout` sends: `project-bin/layout-app.scm` with `@@DOMAIN_MODELS@@` = `#f`, then
`(list la-result (if (null? la-errors) (save!) (quote not-saved)))`, into `mendix run-scheme <mpr> -`.

| File | Model | What |
|---|---|---|
| run-blank-first.txt | `mendix create-project --app-name LayoutKit` | first layout: 1 own module (Administration is fromAppStore), the template's MyFirstLogic moved, `(saved saved)` |
| run-fleetfield-rerun.txt | copy of the fleetfield build's app, after one layout | the re-run: `(revisions 0 0)`, nothing moved (idempotent), still `(saved saved)` |
| run-errors-not-saved.txt | blank app + `ACT_Broken` (a change step on an undefined variable) | `(errors ((MyFirstModule 2)))`, value `not-saved`, no `(saved ...)` |
| run-blank-rerun-nochange.txt | the same blank app, second run | `(revisions 0 0)` + `(saved saved)`: nothing moved; only `.mendix-cache` changed on disk, no project file (cksum of every file before/after) |
| run-unbound.txt | blank app, the script with `layout-microflow!` renamed to `layout-microflow-unbound!` (0.0.7-beta binds the real name; no 11.16 CLI here) | MML1011 "... isn't bound", exit 64: the gate's SKIP path |
| check-could-not-run.txt | an empty `.mpr` | `mendix check` exit 1 with no diagnostics summary (SqliteFailure): the gate reports COULD NOT RUN, not errors |
| check-fleetfield-after.txt | fleetfield copy, after the layout | `mendix check --gnu --fail-on error`: 0 errors (138 warnings, as before) |
| check-errors.txt | the ACT_Broken app | exit 1, 2 errors (CE0109, CE7710): the gate refuses the layout |
| positions-ACT_Posting_Retry-{before,after}.txt | fleetfield `FleetSync.ACT_Posting_Retry` | `(kind x y)` of every object (`relativeMiddlePoint`), read with a select over `objectCollection`/`objects` |

## Field runs

- **pr-lean2** (copy in /tmp, `.mpr` + mprcontents + source dirs): check 0 errors / 133 warnings before; `layout` laid out
  41 flows in MyFirstModule and PurchaseRequests (13 s), saved; check 0 errors / 133 warnings after. Only one unit changed
  on disk: the template's `MyFirstModule.MyFirstLogic`. The 40 build flows were already where `layout-microflow!` puts
  them (`create-microflow!` lays a flow out when it makes it).
- **fleetfield** (same kind of copy): check 0 errors / 138 warnings before and after; 90 flows in 4 own modules (12 s);
  `ACT_Posting_Retry` lost a 460 px gap left by later step edits (the loop moved from x 2110 to 1800, the end event from
  2600 to 2270) and the main line moved from y 210 to 260. Re-run: 3 s, 0 units changed.
- **All 12 builds with an app, dry run** (`-n`, read-only): flows `layout-microflow!` would move, of the own flows:
  fleetfield 3/90, purchase-requests 3/45, packtrack 2/102, kyb 1/110, plantops 1/92, pr-lean2 1/41, x1-nobar 1/40,
  x3-uikit 1/45, purchase-requests-lean 0/35, roostercommissie 0/93, x4-lean 0/31, x4-lean2 0/40. The moved ones are
  flows edited after `create-microflow!` (insert/replace steps) and the template's MyFirstLogic.
