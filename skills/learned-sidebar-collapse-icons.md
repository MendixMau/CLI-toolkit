# Collapsible sidebar navigation — icon-only when collapsed, never truncated text

**Applies to:** any navigation profile with a collapsible/responsive sidebar menu.

## The rule

**A collapsed sidebar must show icon-only (no text) per menu item. Never truncated text**
("Produc", "Packag", "Config") as a stand-in for a real collapsed state. Expanded state shows
icon + full label; collapsed state shows icon alone.

## Why

Confirmed on a project's nav layer: the sidebar's "collapsed" state was just the default Atlas Core nav
clipping label text at a fixed narrow width — there was no real collapse/expand mechanism,
and no icon assigned per menu item to fall back to. The result read as broken UI ("Produc",
"Packag") rather than an intentional compact state, and the toggle control didn't visibly
change anything because there was nothing to toggle between.

Two things have to both be true for a collapsed sidebar to make sense, and it's easy to build
neither without noticing:

1. **Each top-level menu item needs an assigned icon** (glyph or custom SVG) *before* you rely
   on a collapsed state — otherwise collapsing just removes the only identifying content.
2. **Whether a menu-item icon can be written through the Mendix CLI is UNVERIFIED: probe your
   server, do not trust a prior.** The navigation forms this kit records are `add-menu-item!` on
   the navigation profile and `set-home-page!` (`mendixcli-idioms.md`); neither row records an
   icon argument. Look up with `(apropos "menu")` and `(apropos "icon")`, then `(describe 'name)`
   on what they return, in one `read`; `(navigation-view)` shows what an item stores.

   > **Past incident, 2026-09-21 (old tool).** This bullet once said the old tool's grammar had
   > *no* icon token and that per-item icons had to be assigned by hand in the editor. That was
   > wrong for the binary then in use, and it cost a real project: a field build shipped five
   > text-only menu items through an entire build and two UI sweeps, because the skill said icons
   > were not scriptable so nobody re-probed. The user's verdict on the result was "lots of text
   > ugly stuff".
   >
   > This is the toolkit's own **capability-probe rule** failing in the place it was meant to
   > protect: *"a general prior is NOT evidence about this binary"* — and a prior written into a
   > skill file is the most convincing general prior there is. **Before acting on any capability
   > claim in this file, run the `apropos` probe above against the server in front of you.**

## How to apply

Before building any navigation profile with a collapsible/responsive sidebar:

- Confirm every top-level menu item has an icon assigned before assuming a collapsed state
  will be legible.
- Don't assume Atlas's default responsive behavior gives you a real collapse/expand — verify
  the toggle actually changes rendered width and content in a real browser check, not just
  that the gate passed and the theme compiled.
- Assign the icons in the same row script that writes the menu, with the form the probe found.
  If the probe finds none: No Mendix CLI equivalent; plan a numbered manual-step row
  (`iterative-build-loop.md`, "Planned manual steps") and record it in `docs/progress/FINDINGS.md`.
  Read `(navigation-view)` back after the write: N of N top-level items carry an icon.
- **Icon-only-when-collapsed is CSS, not a model write.** The icon on the item puts the glyph
  there; nothing in the navigation model controls what a collapse hides. Inspect the Atlas Core
  version in *your* `themesource/atlas_core/` for the real sidebar class names before writing the
  rules — do not copy class names from another project's theme. The theme is SCSS on disk,
  written by you (`learned-stylegallery.md`).

## How to catch this in review

Open the running app, trigger the sidebar's collapse toggle, and check two things: (1) does
the width/content actually change, and (2) is every remaining item still identifiable by its
icon alone. If either fails, the "collapsed" state isn't done — it's clipped text wearing a
collapsed state's name.
