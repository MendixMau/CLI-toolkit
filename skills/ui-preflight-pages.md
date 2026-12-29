# UI Pre-flight — Design Cross-Reference Before Building Pages
**Applies to:** Mendix CLI 11.16 (MCP `read` / `apply`). Server skill for the forms: `mendix-pages`.

**Purpose:** Before writing any page or snippet (the `mendix-pages` forms), cross-reference
the wireframe, design-system token file, and in-app StyleGallery examples. This prevents pages that
are structurally correct but visually wrong (bare-Atlas styling, wrong class names, binding
mismatches vs. the wireframe spec).

**Companion skills:** `learned-page-patterns.md` (way in, rights per role, lists you can type in, sorting, grid buttons: read it for a page with a list, a grid or inputs), `design-artifacts.md` (how
wireframes and the design system are produced), `iterative-build-loop.md` (Step 3 reads binding
tables; Step 11 verifies against wireframe), `upstream/skills/learned-skill-ux-audit.md` (post-build visual audit),
`design-spacing.md` (**mandatory, not situational** — the spacing scale, rhythm hierarchy, and
the page-header scaffold every page starts with), `oneshot-page-structure-patterns.md`
(container/spacing/card repair mechanics once you've decided what the wireframe wants).

**When to use:** Every time the build helper (or main session) is about to draft a page or snippet.
Not needed for pure microflow/domain/security writes.

**This file works only when its full text is in the drafting context.** Measured (A/B, 5 reps
per arm on the same page, 2026-08-31, `upstream/process/preflight-skill-baseline-2026-08-31.md`): with
this file inlined in the drafting agent's context, 5/5 reps chose the correct layout shell,
5/5 opened with an H1, 0/5 wrote an inline style or invented a class; without it, 0/5, 2/5 and
3/5+1/5 respectively, the field defects. The failed field run *cited this file by name* while
producing the without-arm's numbers: a citation is not a read. So when
page-drafting is dispatched to a subagent, the dispatch prompt must include this file's text
(or the subagent must read it as its first action) — a one-line "follow ui-preflight-pages.md"
reproduces the baseline.

---

## The scaffold's shell — keep it

`init-project.sh --blank` installed the UI starter kit (`<toolkit>/bin/ui-kit.sh`; an app made another way: run `<toolkit>/bin/ui-kit.sh <project-root>` once). The
shell defects it prevents came back in LOOK and judge rounds of 7 of 9 field builds (X3 table, PR #72). It gives you:

| You get | So do not |
|---|---|
| `AppShell.App_Layout`: sidebar with labels on desktop, closed at phone width, app title + signed-in user + Sign out in the top bar | build pages on `Atlas_Core.Atlas_Default`/`Atlas_TopBar` (the re-run moves them), or rebuild the top bar |
| `bin/ui-starter.scm`, re-runnable: moves pages onto that layout, an icon per menu item, a badge class on every grid column whose attribute ends in `Status`/`State` | hand-assign icons or badge classes |
| `theme/web/_ham-ui-kit.scss`: grid cells wrap, grids scroll inside their card under 1100 px, footers wrap, badge tones | edit it; your rules go in your own partial imported after it |
| `tests/lib.js` `menu(page, caption)` and `atWidth(page, w)` | click menu text with `.first()`, or shoot 390 without reloading at 390 |

Re-run the starter after any row that adds pages or menu items (its header has the command) and give each status
key one line in your partial: `@include ham-status(Approved, success);` (tones: neutral, info, success, warning,
danger, accent, muted). A wireframe that draws a top bar: copy `Atlas_TopBar` into AppShell the same way, before the
re-run. Field proof: the same 8-column page on a stock blank app cut 72 of 72 cells at 390 and kept the sidebar open
after a menu tap; with the kit, 0 of 72 and closed (`tests/wave2/fixtures/ui-kit/`).

## Step 0 — enumerate what already reaches this capability

Before you build a page, or add a navigation item or button to open one, list the entry points
that already exist. Reach for the reference tools, not text search:

```
(usages 'Module.Microflow-or-Page)        ; MCP read: who references it, what breaks if it changes
(find-name "HomePage" 'Page)              ; resolve the qualified name first
(page-view 'Module.HomePage)              ; buttons and snippet calls already on it
(pages-showing 'Module.Entity)            ; pages that show this entity
```

A text search is not a reference check: it will not surface a show-page action inside a page's
widget tree, and an icon-only floating button has no caption for a browser scrape to match
either. Two silent instruments agreeing is not confirmation. `(usages ...)` is the reference
check.

Then read the target page's own layout in `(page-view 'M.P)`. A page on a popup layout
(`ConversationalUI.Layout_FloatingPopup` and its kin) is a **popup, not a destination** — it is
opened by a button passing a context object, and a navigation menu item cannot pass a page
parameter. Route it through navigation only where the requirement asks for a dedicated page.

Done when every usage and page reference the views above actually returned is
named in your list — not summarized, not "(and others)" — and the new entry point states, in
one line, which of those named results do not already cover the requirement.

## The Five Steps (all mandatory, in order)

Steps 1–4 are judgement; Step 5 is the mechanical check that judgement alone was measured to miss.

### Step 1 — Read the wireframe

Find the HTML wireframe for the page you are building. Project convention is a `design/wireframes/`
folder. Match by page or feature name (e.g. `item-management.html`, `location-detail.html`,
`mobile-scan.html`).

If the project has assembled the clickable prototype (`design/prototype.html`, `design-artifacts.md`
Step 3), a screen can also be named by its route: `design/prototype.html#/item-management`. The
per-screen file stays the source to read and edit; the route form is for tools and map rows. Print
one screen on its own with `node <toolkit>/project-bin/prototype-route.js design/prototype.html#/<route>`
and `--list` the routes. A `PAGE-MAP.tsv` row may name a route instead of a file.

Read the full wireframe file and extract:

| Extract | Where to look in the HTML |
|---------|--------------------------|
| Layout structure | Top-level `<div>` hierarchy — layoutgrid columns, row order, section nesting |
| Section list | Number every section (header block, filter bar, each card, table or form, action bar, side panel); its count is the M of `sections K of M` in the LOOK (`module-review.md` 4d). Tick each one on the built page before you hand it over |
| Widget list | Any element with a `.bind` annotation class or a `data-bind` attribute; also `.wf-note` comment callouts |
| Binding table | Usually a `<table>` or `<dl>` near the bottom of the HTML, or in a companion `.md` annotation file in the same folder |
| Conditional visibility | Callout notes describing "shown only when…" or "edit mode vs. view mode" states |
| Navigation entry point | `.origin` annotation or a nav-link callout stating what opens this page |

**A supplied prototype mapped in `design/wireframes/PAGE-MAP.tsv` IS the wireframe** (`design-artifacts.md` Step 2a): read the mapped file and extract the same table; where it carries no binding annotations, take bindings from the BRD and the module brief.

**If no wireframe exists** — no `design/wireframes/<page>.html`, and no `PAGE-MAP.tsv` row naming a file or route on disk: ⛔ STOP. Report to the main session that the wireframe is missing and that the page script cannot be drafted until one exists. Do not proceed, do not guess layout or bindings, do not ask whether to proceed without one — the wireframe is not optional. See `design-artifacts.md` to produce one first.

**If an annotated `.md` companion exists** (e.g. `item-management.md` alongside
`item-management.html`): read it — it often contains the binding table, widget-type decisions, and
filter-field mappings that are harder to parse from the raw HTML.

---

### Step 2 — Read the design-system token file

Find the project's design-system CSS file. Typical paths (project may use one or both):

- `design/ds.css` — raw CSS source of truth (`:root` tokens, component classes)
- `design/design-system.html` — annotated gallery: same tokens plus Atlas mapping table, usage notes
- `themesource/<gallery-module>/web/main.scss` — Mendix-compiled port of `ds.css`. **This is the only stylesheet that ships**; a CSS change landed only in `ds.css` is a no-op in-app (`learned-stylegallery.md`, the ⛔ rule)

From the relevant component sections, extract the **exact class names** you will need for this
page — read them out of the project's own `ds.css` / `design-system.html` / `main.scss`, never
from memory or from another project's palette. Every design system names its components
differently (one project's KPI tile is `.kpi` + `.kpi-value`, another's is `.k-value`); the
authoritative list is the stylesheet in front of you, and a class table cached in a skill goes
stale the day the next project is scaffolded. `grep -o '^\.[a-z-]*' design/ds.css | sort -u`
is a fine first pass; then read the rules you plan to lean on, because a selector's shape
matters (`.kpi b` styles a `<b>` inside the tile — it is not a class you can put on a widget).

**Hard rule (B0) — before the FIRST page of the project, prove the design system reached the
app.** A stylesheet that shipped is not a stylesheet the app is wearing. Run
`project-bin/check-design-reaches-app.sh` against the built stylesheet and read the three
denominators: framework knobs bound, tokens arrived, classes arrived. `0 of N` on any of them
means every class you are about to write resolves to nothing, and every later page inherits it.
Write the report block to **`docs/design-reaches-app.md`**, first line carrying the denominators
(`N of M framework knobs bound · tokens N of M · classes N of M`, build date, `theme.compiled.css`
path) — that file is the mark that discharges the `design-reaches-app` obligation in
`bin/lib/obligations.tsv`; without it the pass reads as never performed.

(2026-09-09 field build: 0 of 35 framework knobs bound and 0 of 20 component classes built,
while `mx check`, lint and e2e stayed green. Full story: `process/baseline-incident-history.md` § UI1.)

If there is no build yet, say so in the report block — "binding UNPROVEN, no build" is a legal
answer and silence is not.

**Hard rule (B1):** every class value on a page widget must match a token in the project's
design-system file. Do not invent class names, do not use bare-Atlas class names as the only
class on a design-system-styled widget, do not write inline styles.

**Page column (the 0/10 defect):** if the wireframe caps its `main` (e.g. `main{max-width:900px}`)
and the design system has **no reusable page-column class** — only an element-level `main` rule,
which Mendix page markup never matches — the cap is unbuildable from the page author's seat and
silence ships every page full-bleed. Promote a page-column class into `main.scss` (e.g.
`.page-column { max-width: <wireframe px>; margin-inline: auto; }`), carry it on the page's
body container, and record the promotion in the report block. If you cannot touch `main.scss`
in this session, flag the gap in the report block instead — measured 2026-08-31: 10/10 drafts
shipped full-bleed against a 900px wireframe and only 1 rep even noticed the class was missing.

---

### Step 3 — Find the closest StyleGallery example

List the project's StyleGallery module: `(documents 'Page 'StyleGallery)` and `(documents 'Snippet 'StyleGallery)` (use the real gallery module name; `(find-name "X" 'Page)` if unsure). Actually
list it; do not trust a remembered file inventory, because each project's gallery holds the
components *its* design system has, under its own numbering. From the real listing, pick the
document(s) whose component matches what you are building (a KPI-tile file for stat tiles, a grid
file for list overviews, the home/scaffold page for page structure) and note in your report
which pages and snippets you read and which you rejected. (If the gallery has an AI copilot / chat frame
snippet, it is the *frame* only; for the working chat surface read `skills/mendix-agent-ui.md`.)

Read the **full page** with `(page-view 'StyleGallery.X)` and use it as the canonical pattern to copy container nesting, widget
naming conventions, and `class:` values from. If no gallery document matches, note this and fall back to
the design-system HTML directly.

**⛔ Reuse is mandatory, not optional.** If a gallery component exists for a pattern your page needs
— a status badge/pill, a stepper, an empty-state, a KPI tile, a card — the page **must use it**, not
reimplement it as plain text or a bare container. A plain-text status column next to a built badge
component is a defect (`module-review.md` §4e flags exactly this). If you deliberately do *not*
reuse an existing component, state why in the UI cross-reference block — silence reads as "forgot to
reuse", which is the failure this rule prevents. Concretely: enum/state/priority values → the badge
component; a multi-state progression header → the stepper; an empty grid/gallery → the empty-state
component; a single aggregate metric → the KPI tile (not a record list).

---

### Step 4 — Cross-check before writing a single widget

For each widget group in your planned page, verify every row:

| Check | Verify |
|-------|--------|
| **Binding** | Attribute/datasource in your script matches the wireframe binding table |
| **Class names** | Every class value is present in `ds.css` / `main.scss` |
| **Widget nesting** | Container depth mirrors the StyleGallery example |
| **Component reuse** | Every pattern with an existing gallery component (badge, stepper, empty-state, KPI, card) uses that component — not plain text or a bare container |
| **Block separation** | Every distinct content block the wireframe draws as its own section gets a `card` wrapper (project's design-system card component if one exists, else Atlas stock `card` design property) — not just a spaced, borderless container (`oneshot-page-structure-patterns.md`, decision 4) |
| **Page column** | If the wireframe caps its `main` width, the page body carries the project's page-column class (promoted per Step 2 if it didn't exist) — an uncapped page renders full-bleed at 1360px against a 900px design |
| **Page scaffold** | The page starts with the header block — crumb + one `RenderMode: H1` title (+ subtitle/actions where the wireframe has them) — per `design-spacing.md` §3. A full page with no H1 is a defect, not a layout choice |
| **Spacing rhythm** | Every top-level section container carries `spacing-outer-bottom-large`; sibling groups use `-medium`; no gap between sections is 0; no spacing via inline pixel styles (`design-spacing.md` §2 — all gaps on the 8/16/24/32/48 scale) |
| **Empty state** | Every grid/gallery has an empty-state message for the zero-result case — never renders nothing |
| **Equal card height** | Every card/tile repeated in a grid or gallery renders at the SAME height as its row siblings, regardless of how much content each one holds — a card with a description and one without must look the same size. The grid container needs `align-items: stretch` (CSS Grid's default, but verify nothing overrides it) AND the card itself needs `height: 100%` — stretch alone sizes the grid CELL, not the card inside it, which is the gap that lets this pass a casual look. (Real incident, 2026-09-01: measured on the running app — a card with a one-line description rendered at 151.6px, a card with none at 127.6px, same grid row, same class. The grid's own row had stretched to 188.6px; the cards inside it hadn't, because `.dashboard-card` had no `height: 100%` to consume that stretch.) |
| **Validation feedback** | Every form with a required/unique field surfaces a visible validation message on failed save (validation-message widget, or the form's own error display) — a save that fails silently (server rejects, UI shows nothing) is a P1, not a pass. Give a field that validates a `min-height` with room for the message (about 110px on stock Atlas): without it the message closes on correction, the button moves up and the first tap on Submit misses |
| **Response after a write** | Every button whose action commits, deletes, or otherwise mutates data resolves, on success, to at least one of: a navigation (`show page`/`close page`), a validation/confirmation message on the object, or a data source provably re-scanned after the commit (the mutated object is the target widget's own selection, or the same microflow refreshes the list). A commit that returns to the same screen with no navigation, no message and no refreshing data source is a P1, not a pass — the object was saved and the screen looks untouched, which reads to a user as the button doing nothing. Symmetric to the row above: that one is "does failure say so," this one is "does success say so" — an unchanged screen is silent regardless of which one happened. (Real incident, 2026-09-01: a create-dashboard button committed and returned `true` with no navigation; the create form kept the same object's data, and the gallery below it was a separate microflow data source that does not re-run because a sibling committed. The user's own words: "after clicking new dashboard I don't see anything happening.") |
| **Confirm before delete** | The delete action of a button asks nothing. Every button that deletes, or does something that cannot be undone, gets a question that names the thing, with captions that say what happens ("Delete ticket" / "Keep"), not OK / Cancel. On a microflow button that is the `confirmationInfo` of its settings (form: `mendixcli-traps.md`); the client delete action has none, so use a microflow |
| **Text for users** | No build words on screen: stage or row numbers, rule ids, TODO, module or attribute names, "stub". Seen in 3 of 3 apps, in titles and subtitles. Read every caption, title and message of the page, N of N |
| **Dates** | One date format in the whole app, written out in the design system; no format where day and month can be swapped (10/12) |
| **Input width** | No inline `width` on an input: Atlas ignores it without `flex`. Set the width on the column or container |
| **Displayed facts** | Every status, count or freshness value the page shows is read from the source its `Displayed fact:` row in `PROJECT.md` names, never from the raw stored attribute behind it (`process-coherence-pass.md` pass 5). The field case: a badge added in a later task read the stored status and brought back "Notified" on four pages that an earlier fix had made read "Stopped" |
| **Conditional visibility** | Any visibility expression on the widget is accepted by the dry run (`read`) and by `bin/mendix-gate.sh check`; load server skill `mendix-pages` for where it is allowed |
| **Class carrier** | Every class value is on the widget its design-system entry names as the carrier. A class alone does not win the cascade: CONTAINER → a bare `<div>` with no competing rule, but ACTIONBUTTON carries Atlas's compound `.mx-button.btn` (0-2-0) which **beats a single class (0-1-0) and overrides it only partially** — background applies, `display`/`padding`/`font-size` do not. See `learned-stylegallery.md` → "The Mendix DOM contract" |
| **Atlas carriers** | Rules for list view items, the page body or a timeline strip use the selectors in `learned-css-that-never-applied.md` § "Atlas carriers" |
| **Computed class names** | Every `DynamicClasses` expression's **complete output set** exists in the stylesheet. Work out every string the expression can emit and confirm each has a rule — one that does not fails silently, as an empty or unstyled element beside a caption asserting otherwise. Note: **Mendix `div` is float division** (`63 div 10 = 6.3`), so `(x div 10) * 10` does not bucket |

If a wireframe element has no Mendix CLI form you can find (load server skill `mendix-pages` first), flag it before drafting and name the fallback.

---

**Accessibility floor.** Every page has a meaningful title, every input a visible label, every informative image alt text, and every decorative image `alt=''`. Text contrast is >=4.5:1, buttons and inputs >=3:1, focus is always visible and never colour-only (but a keyboard-only ring: Mendix focuses the first nav item from script on every landing, so a plain `:focus-visible` ring shows to mouse users too. Recipe and the two-read check are in `learned-css-that-never-applied.md`), there is no positive tabindex, and link text names its destination.

### Step 5 — Run the checks before you apply (mechanical, seconds)

Steps 1–4 are judgement and they are the substance. Step 5 is what a check can settle, and it
exists because **judgement performed correctly still shipped the wrong shell on ten pages out
of ten**.

1. Dry run: send the page forms through MCP `read` first; fix every error, run again.
2. `apply`, then `(save!)`, then `bin/mendix-gate.sh check` (0 errors).
3. Read the page back with `(page-view 'M.P)` and compare the page column, the layout and
   one H1 title against the wireframe by hand. After the build, `bin/fast-look.sh` names the pages whose title or
   H1 is missing, doubled or shared.

No script does this comparison on Mendix CLI: point 3 is the check. A shell mismatch (layout or page column
wrong) is repaired by re-pointing the page's layout with the `mendix-pages` forms; load the
server skill for the form, do not guess one.

**A page-view comparison is not a LOOK pass, and must never be accepted as one.** It cannot
show where an element sits. The `look` obligation is discharged by a person or an agent opening
the rendered page (data-keeping start, `mendixcli-gotchas.md`, through `apply`, then a Playwright screenshot), and
writing down what it saw: one viewport (1280px; 390px too on a module's first page) after a page script,
1280px and 390px at module review.

If the project still keeps `docs/PAGE-FIDELITY.tsv`, keep appending the by-hand result per page
(first row = first-build score of record, later rows = rework curve); a page with no row was
never scored. Forward-reference stubs are marked `stub`, never inferred.

---

## Report-back format

When you report the completed script back to the main session, include a **UI cross-reference block**:

```
UI cross-reference:
  Wireframe:       design/wireframes/<filename>.html [read — binding table extracted]
  Design system:   design/ds.css — classes used: <list the class names>
  Gallery example:  StyleGallery.<page or snippet name> [read via page-view]
  Components reused: <badge / stepper / empty-state / KPI used — or "none needed">
  Reuse skipped:    <any existing gallery component deliberately NOT used, with reason — or "none">
  Empty states:     <every grid/gallery on the page has a zero-result message: yes/no>
  Gaps:             <any element with no Mendix CLI form found, or "none">
  Shell check:      by hand from page-view — <column, layout, one H1: yes/no each> [or: NOT RUN, and why]
  Page gate:        dry run clean, apply, (save!), bin/mendix-gate.sh check 0 errors [or: NOT RUN, and why]
  Class promotion:  self-audit diff (learned-stylegallery.md, "Keep the two files self-auditing") — <N never-promoted class(es), expect 0> [or: NOT RUN, and why]
```

The class-promotion row exists because a page can be perfect and still render unstyled: every
class it uses lives in `ds.css`, and `ds.css` never ships, only the `main.scss` port does. A
palette-only theme step does not do that port. One `diff` command answers it.

**The shell-check, page-gate and class-promotion lines are the rows in this block with a denominator, and they are not optional.** Every other line is a claim the author grades themselves; that is what made this block unfalsifiable, and a block nobody can fail is not a check. `NOT RUN` is a legal value — silence is not. A shell mismatch on a first build is not a failure to hide; it tells the next step (fix before the next page, per `ui-loop.md`).

If no wireframe existed, say so explicitly here. Never silently skip this block.
