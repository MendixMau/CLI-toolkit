# auto-layout captures on Mendix CLI 0.0.11-beta (2026-12-16)

Verbatim output of 0.0.11-beta (2026-12-15) on Linux x64, engine 11.17 (`MENDIX_ENGINE=11.17`; the default 11.18 has no
MxBuild on the CDN yet). Same pipe as `../CAPTURE.md`, through `mendix script run <mpr> -` (0.0.7: `run-scheme`), and
`mendix app check <mpr> --gnu --fail-on error` (0.0.7: `check`). Apps from `mendix app create`.

| File | Model | What changed from 0.0.7 |
|---|---|---|
| run-blank-first.txt | blank LayoutKit | the save's value is `(app-saved LayoutKit)`, not `#<unspecified>`; the trailer is `(saved #t)`, not `(saved saved)` |
| run-blank-rerun-nochange.txt | the same app, second run | `(revisions 0 0)` + `(saved #t)` |
| run-errors-not-saved.txt | blank ErrKit + `ACT_Broken` | unchanged: `not-saved`, no `(saved ...)` |
| check-after.txt | LayoutKit after the layout | the summary is `mendix app check: diagnostics: 0 errors, ...`, and three `note:` lines come first; exit 0 |
| check-errors.txt | ErrKit | exit 1, 2 errors (CE0109, CE7710), each followed by a `note: fix:` line |
| build-no-toolchain.txt | `mendix app build` on an 11.18 app with an empty `MENDIX_HOME` | the CLI's own line (the gate greps "No MxBuild toolchain"); `toolchain download` for 11.18.0 answered 404 then (it downloads since 2026-12-21) |
