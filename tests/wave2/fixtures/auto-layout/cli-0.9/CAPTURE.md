# auto-layout captures on Mendix CLI 0.9.0-beta (2026-12-23): modules that are not the app's own

Verbatim output (only the JDK's `Picked up ...` line removed) on Linux x64, engine 11.18, same pipe as `../CAPTURE.md`
through `mendix script run <mpr> -`. Blank apps from `mendix app create`; the package is the template's MyFirstModule
exported with `mendix legacy create-module-package`, whose microflow the layout would move (a flow already in place is
accepted, so a package made by `create-microflow!` does not show the refusal).

| File | Model | What |
|---|---|---|
| run-imported-module-old-script.txt | LayoutKit + `mendix legacy module-import --module-name PartsLib MyFirstModule.mpk` (PartsLib: fromAppStore #f, importState Imported) | the script before 2026-12-23: MML5008, the whole run ended, nothing laid out |
| run-imported-module-skipped.txt | the same app | the script now: own flow laid out, `(skipped (imported PartsLib) ...)`, `(saved #t)` |
| run-protected-module-skipped.txt | LayoutKit + the same module as `GuardLib.mxmodule`, `import-module!` | a protected module has no ModuleSettings unit; `(skipped (protected GuardLib) ...)`. The old script ended here too: "The module 'GuardLib' is a protected module and can't be changed." |
| run-all-own-modules-imported.txt | LayoutKit with MyFirstModule's importState set to Imported | `(flows 0)`, empty `(modules)`: the gate says SKIP, not PASS |
| run-own-module-no-flows.txt | LayoutKit without MyFirstLogic | `(flows 0)` with `(modules MyFirstModule)`: nothing to do, PASS (no change) |
