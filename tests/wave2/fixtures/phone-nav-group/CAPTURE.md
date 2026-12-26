# A tap on a menu group at phone width: field run, 2026-12-24

Captured, not hand-written. Mendix CLI 0.9.0-beta, Mendix 11.18.0 (MxBuild 11.18.0), JDK 25, Linux x64 container,
preinstalled Playwright Chromium, touch context (real `tap()`). App: `init-project.sh <scratch> --blank KitApp`, then
`../ui-kit/field-app.scm`, `../journeys-menu/field-groups.scm` and `bin/ui-kit.sh` (it moves the new pages onto the kit's
layout; without it they stay on the stock Atlas one), run with `mendix app run` on 8096.

- `field-before.jsonl`: `field-group.js` on the app built with `ham-phone-nav.2026-12-24.js`, the script as shipped before
  the fix; `bin/ui-kit.sh` knows it by its checksum. At 390 and 767 px a tap on the group closes the sidebar (240 to 0 px)
  with the group open behind it: the user must open the sidebar again.
- `field-after.jsonl`: the same app after `bin/ui-kit.sh <project> --no-model` and a rebuild. The sidebar stays open and
  the child item can be tapped; a tap on an item opens its page and closes the sidebar. 1440 px is the same in both arms.

After "child item tapped" the group is open, so the caret tap closes it and "open group tapped again" opens it. In the
before arm those lines read `"group":"true"` throughout: the client opens the active item's group again when the menu
loses the focus to the toggle.

**Cause**: the script closed the sidebar after a click on any sidebar link. In the client this version ships
(`NavigationTree.js`) a link with sub-items only toggles its group and carries `aria-expanded`; other links have none.
`journeys-menu/field-menu.js` on the after app: all items opened, "phone, closed group" with 2 toggle clicks (4 before).

Not run in a real app: a menu bar inside a sidebar and a link without `aria-expanded` (test cases N7, N8 on captured
markup), a Mendix version before 11.18, a physical phone, iOS Safari, macOS and Windows browsers.
