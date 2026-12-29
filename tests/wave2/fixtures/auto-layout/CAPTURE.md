# auto-layout captures (Mendix CLI 0.0.7-beta, 2026-12-16)

Every file here is verbatim CLI output (only the JDK's `Picked up ...` line removed). The run files are the output of
the exact pipe `bin/mendix-gate.sh layout` sends: `project-bin/layout-app.scm` with `@@DOMAIN_MODELS@@` = `#f`, then
`(list la-result (if (null? la-errors) (save!) (quote not-saved)))`, into `mendix run-scheme <mpr> -`.

| File | Model | What |
|---|---|---|
| run-blank-first.txt | `mendix create-project --app-name LayoutKit` | first layout: 1 own module (Administration is fromAppStore), the template's MyFirstLogic moved, `(saved saved)` |
| run-sampleappc-rerun.txt | copy of the sampleappc build's app, after one layout | the re-run: `(revisions 0 0)`, nothing moved (idempotent), still `(saved saved)` |
| run-errors-not-saved.txt | blank app + `ACT_Broken` (a change step on an undefined variable) | `(errors ((MyFirstModule 2)))`, value `not-saved`, no `(saved ...)` |
| run-blank-rerun-nochange.txt | the same blank app, second run | `(revisions 0 0)` + `(saved saved)`: nothing moved; only `.mendix-cache` changed on disk, no project file (cksum of every file before/after) |
| run-unbound.txt | blank app, the script with `layout-microflow!` renamed to `layout-microflow-unbound!` (0.0.7-beta binds the real name; no 11.16 CLI here) | MML1011 "... isn't bound", exit 64: the gate's SKIP path |
| check-could-not-run.txt | an empty `.mpr` | `mendix check` exit 1 with no diagnostics summary (SqliteFailure): the gate reports COULD NOT RUN, not errors |
| check-sampleappc-after.txt | sampleappc copy, after the layout | `mendix check --gnu --fail-on error`: 0 errors (138 warnings, as before) |
| check-errors.txt | the ACT_Broken app | exit 1, 2 errors (CE0109, CE7710): the gate refuses the layout |
| positions-ACT_Posting_Retry-{before,after}.txt | sampleappc `FieldSync.ACT_Posting_Retry` | `(kind x y)` of every object (`relativeMiddlePoint`), read with a select over `objectCollection`/`objects` |

## tidy/ (Mendix CLI 0.9.0-beta, 11.18 app, 2026-12-29)

A blank app (`mendix app create --app-name LayoutKit`) plus `make.scm`: one flow each with long parameter names and a note, an
empty branch past a loop and one inside it, two empty branches one over the other, and short names. Its module `User` has the
name of a user role. Same pipe as above; the positions with `mendix script run <mpr> positions.scm -n --value`.

| File | What |
|---|---|
| run-old-script-name-clash.txt | the script before this change: `(diagnostics m 'error)` is ambiguous for module `User` (MML5009), nothing saved |
| positions-before.txt | after the CLI's own layout (the old script with only that line corrected): 60 units apart, no line rerouted |
| run-first.txt, positions-after.txt | the script as it is now, on that app |
| run-rerun.txt | again: `(revisions 0 0)` |

## changed/ (Mendix CLI 0.9.0-beta, 11.18 app, 2026-12-29)

What `layout <Module> --changed` lays out. A blank app with five flows. `base/`: ACT_Quiet, ACT_Words, ACT_Steps and the nanoflow NAN_Count
moved by hand (40 right, 77 down) and committed. `edited/`: after a module's work: ACT_New made, a step put into ACT_Steps and NAN_Count, another
log text in ACT_Words. `laid/`: the files the layout then wrote, two; ACT_New already had its places.

| File | What |
|---|---|
| base/App.mpr | the app's `.mpr` after the row, its Unit table cut down to these flows, their module and the project |
| {base,edited,laid}/mprcontents | the units, byte for byte; a file is only in the stage that changed it |
| run.txt | the output of that layout (`mendix script run`) |
| srv-moved.txt, srv-nothing.txt | the MCP server's answer to that layout with its `(save!)`: it moved a flow, `(revisions 1 2)`; it moved nothing, `(revisions 1 1)`, not `0 0` |
| srv-notsaved.txt | a layout without the save: the server then held its moves unsaved |
| srv-in-progress.txt, srv-finished.txt | a layout behind 60 checks, over 60 s: the first answer, and the answer to the next `(app-status)` |
| srv-apps.txt | `(apps)` with nothing unsaved (the path shortened) |
| srv-undone.txt, srv-undone-nosave.txt, srv-moved-on.txt | `(if (= (revision) N) (list (undo!) (save!)) 'moved-on)`: N is the revision; the same without `(save!)`; N is not the revision |

## Field runs

- **pr-lean2** (copy in /tmp, `.mpr` + mprcontents + source dirs): check 0 errors / 133 warnings before; `layout` laid out
  41 flows in MyFirstModule and PurchaseRequests (13 s), saved; check 0 errors / 133 warnings after. Only one unit changed
  on disk: the template's `MyFirstModule.MyFirstLogic`. The 40 build flows were already where `layout-microflow!` puts
  them (`create-microflow!` lays a flow out when it makes it).
- **sampleappc** (same kind of copy): check 0 errors / 138 warnings before and after; 90 flows in 4 own modules (12 s);
  `ACT_Posting_Retry` lost a 460 px gap left by later step edits (the loop moved from x 2110 to 1800, the end event from
  2600 to 2270) and the main line moved from y 210 to 260. Re-run: 3 s, 0 units changed.
- **All 12 builds with an app, dry run** (`-n`, read-only): flows `layout-microflow!` would move, of the own flows:
  sampleappc 3/90, purchase-requests 3/45, sampleappa 2/102, kyb 1/110, sampleappd 1/92, pr-lean2 1/41, x1-nobar 1/40,
  x3-uikit 1/45, purchase-requests-lean 0/35, sampleappb 0/93, x4-lean 0/31, x4-lean2 0/40. The moved ones are
  flows edited after `create-microflow!` (insert/replace steps) and the template's MyFirstLogic.
