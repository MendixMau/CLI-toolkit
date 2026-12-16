# UI kit field run (X3), 2026-12-16

Captured, not hand-written: every file under `shots/` came from the two runs below.

- Engine: Mendix CLI `0.0.7-beta (2026-12-08)`, Mendix 11.17.0, MxBuild 11.17.0, JDK 25, Linux x64 container.
- Kit: branch `ui/starter-kit` (this PR), from `origin/lean2/cut-unused` 7cea1fd6.
- Browser: Playwright 1.63.0 Chromium, `tests/lib.js` = `project-bin/journeys-lib.js` of this branch.

## kit arm (`shots/kit/`)

1. `bin/init-project.sh <scratch>/fp --blank KitApp`: init's own blank fix, then `bin/ui-kit.sh` (theme files, `index.html`,
   `ui-starter.scm` + `(save!)`).
2. `field-app.scm` (`@@DEMO_PW@@` substituted) + `(save!)`: a typical module row; its list page is made ON
   `Atlas_Core.Atlas_Default`, its 3 menu items have no icons, its Status column has no class.
3. `bin/ui-starter.scm` again + `(save!)`: `(moved-pages 1) (icons-added 3) (badge-columns 1) (errors ())`.
4. `_kitapp.scss` copied in and imported after `ham-ui-kit` (the app's own partial: 5 `@include ham-status` lines).
5. `bin/mendix-gate.sh check field-app` PASS 0 errors; `bin/mendix-gate.sh build field-app` (MxBuild) PASS 48 s.
   `mendix check -w`: 24 warnings, the same 24 as the stock arm (the kit adds none).
6. `mendix run-app` on 8096 (admin 8097; the Default configuration set by `field-app.scm`), then
   `DEMO_PW=… BASE=http://localhost:8096 OUT=… node field-shots.js` from the project root.

## stock arm (`shots/stock/`)

The same app without the kit: `mendix create-project`, the init blank fix only (CheckEverything + `run-settings.scm`),
`field-app.scm`, run on 8096, the same `field-shots.js`. Only 4 of its 7 shots are kept (1440, 900, 390, after a menu tap).

## What the numbers say (`measure.json`)

| measure | stock | kit |
|---|---|---|
| grid cells cut with an ellipsis, 1440 / 900 / 390 (of 72) | 18 / 50 / 72 | 0 / 0 / 0 |
| sidebar at 1440 and 900 | 48 px icon rail, labels clipped | 240 px with labels |
| sidebar at 390 on a list page / after a menu tap | 0 / 232 px, stays over the page | 0 / 0 (closes after the tap) |
| status badges / distinct colours | 0 / 0 | 9 / 5 |
| signed-in user + Sign out in the top bar | none | `demo_anna` + Sign out (name hidden under 768 px) |
| menu icons (4 items) | 1 | 4 |
| tab title | `Mendix - All requests` | `Kit App - All requests` |
| page scrolls sideways at any width | no | no (the grid scrolls inside its card under 1100 px) |
