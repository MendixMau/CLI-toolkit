# Escape and the desktop sidebar: field run, 2026-12-24

Captured, not hand-written: the four result files come from the runs below. Mendix CLI 0.9.0-beta, Mendix 11.18.0
(MxBuild 11.18.0), JDK 25, Linux x64 container, Playwright 1.63.0 Chromium. App: `init-project.sh <scratch> --blank KitApp`,
then `../ui-kit/field-app.scm` and `bin/ui-starter.scm`, run with `mendix app run` on 8096.

**Cause**, read in the client this version ships (`mendix/widgets/web/ScrollContainer.js`): while the sidebar is open, a
`keydown` listener on `document` closes it on `Escape`, at any width, unless a modal popup is open. The kit's script did
not act: it returns early at 768 px and up. The toggle (`ActionButton.js`) focuses itself on click.

- `field-before.json`, `field-after.json`: `field-escape.js` (`ARM=before|after`), the same running app with the old and
  the new `ham-phone-nav.js` served by request interception. `minFrame` = the narrowest sidebar in any animation frame.
- `look-before.jsonl`, `look-after.jsonl`: the 1440 lines of `bin/look-capture.js` on two pages (`--widths 1440,900,390`).
  Before = the app built with the old script; after = `bin/ui-kit.sh <project> --no-model`, then a rebuild.
  The flag text gained its fix hint after this capture.
- `ham-phone-nav.2026-12-23.js`: the script as shipped before the guard; `bin/ui-kit.sh` knows it by its checksum.

What the run also showed: a popup, a dropdown inside a popup and a data grid's column menu do not collapse the sidebar on
their own Escape, in either arm (the client skips a modal popup; the column menu stops the key). The next Escape did.
Not run: a dropdown on a page outside a popup, macOS and Windows browsers, a push or slide layout in a real app.
