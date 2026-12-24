# menu() and closed menu groups: field run, 2026-12-24

Captured, not hand-written, except the marked part of `nav.css`. Mendix CLI 0.9.0-beta, Mendix 11.18.0 (MxBuild 11.18.0),
JDK 25, Linux x64 container, Playwright 1.63.0 Chromium. App: `init-project.sh <scratch> --blank KitApp`, then
`../ui-kit/field-app.scm`, `field-groups.scm` and `bin/ui-kit.sh`, run with `mendix app run` on 8096.

- `desktop.html`, `topbar.html`: the rendered `.mx-page` at 1440 px, page content emptied. `desktop.html` is the kit's
  layout (sidebar open, both groups closed); `topbar.html` is `Atlas_Core.Atlas_TopBar` (sidebar closed, menu bar in the
  top bar). A tree with groups renders `role="tree"` / `treeitem` with `aria-expanded` on the group, not `menuitem`.
- `field-before.jsonl`, `field-after.jsonl`: `field-menu.js` against the running app with `tests/lib.js` as shipped before
  and after the fix (`LIB=<file>`). Before: 5 of 7 cases not found, and the sidebar went from 240 to 48 px.
- `nav.css`: the app's own rules, read from its loaded stylesheets; the last block stands in for the rest of Atlas.

The client's part in the test (`NavigationTree.js`, `MenuBar.js`, 11.18): a click on a group in the tree toggles that group
and the open groups are kept; the menu bar has one open group, and any other click on the page closes it.

At 390 px the UI kit's `ham-phone-nav.js` of this run closed the sidebar 300 ms after a tap on any sidebar link, a group
included. menu() then opened the sidebar again and found the group open: 4 toggle clicks in the last-but-one line of
`field-after.jsonl`. Since the group fix (`../phone-nav-group`) a group leaves it open: 2 in test case M9 and in a re-run.

Not run: a menu with 3 levels in a real app (the blank app's own top bar layout refuses it, CE0549; the test nests the
captured groups instead), a layout on a Mendix version before 11.18, macOS and Windows browsers.
