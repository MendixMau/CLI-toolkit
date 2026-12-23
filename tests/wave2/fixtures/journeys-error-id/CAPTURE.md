# fixtures/journeys-error-id: captured, not hand-written

Read by `tests/wave2/test-journeys-error-id.sh`. Captured 2026-12-23 on the canary app (tests/canary/project, Mendix CLI
0.9.0-beta, runtime and MxBuild 11.18.0, JDK 25, Linux x64, HSQLDB) plus one button on `Desk.Parcel_Edit` that calls
`Desk.ACT_Boom`, a microflow with one step, `parseInteger('not a number')`, and no error handling.

| File | What | How |
|---|---|---|
| `dialog-11.18.html` | the dialog a click on that button opens: the first 2500 characters of its outerHTML, which end inside the resize handles. The ID is in `.mx-dialog-footer-note`, not in the body | Playwright, `outerHTML` of `.mx-dialog-error` |
| `runtime-dialog.log.txt` | the app log from the line before that error to its end, with the error's entry (ID 91211df1), its stack trace and the client's own entry | `app/.mendix-cache/cli/run/runtime.log` |
| `runtime-two-errors.log.txt` | the same button pressed by two journeys: IDs 5e905e40 and 4568dfff | same, on the field run of this change |

The runtime masks the session id itself. `(app-log 'error)` returns the same entries as Scheme data.
