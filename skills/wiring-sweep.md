# Skill: wiring-sweep — is every named control there, and does every clickable thing actually do something

**Applies to:** Mendix CLI 11.16; on demand (2026-12-25): a click that does nothing was reported, a module has pages no journey
opens, or `PROJECT.md` says `Required obligation sweep: <reason>`; also a module that already exists and is being
audited (runs as part of `existing-app-assurance.md` Track B, step 5).
**Instrument:** `playwright-cli snapshot` + `click`, driven by hand or by an agent — no new
harness file. This is a driving procedure over the Playwright CLI (or `tests/lib.js`), not a
bespoke script. The kit does not install `playwright-cli`: when `command -v playwright-cli` finds nothing, do the same
steps in a short script on `tests/lib.js` (Playwright Node API, `:visible` locators). Per
`skills-over-scripts.md`: run this by hand at least twice before any part of it becomes code, and
even then only the fact-fetching part (snapshot + click + observe) ever could — the verdict on an
ambiguous case stays a judgement call, made here, not automated.
**Runs after** the module's happy-path journey is green — same ordering rule as `monkey-test.md`:
sweeping a broken page reports the breakage as "no effect" and buries the real finding. After a fix only the
changed pages.

**"Named controls" below is not on demand**: every module with a page owes it at module close.

---

## Named controls: from the spec to the page

The sweep further down starts from the page, so it cannot miss what the page lacks, and it passes a link that opens a new tab. Journeys
find widgets by `mx-name-`, which stays the same whatever the control is. This check starts from the spec.

1. **List the rows from the spec, test contract and prototype, before the pages are built**, never from the screen or the model: each
   field, button, link and dialog they name, with its role, its exact name, the step or state it is visible in, and the source line.
   A document that names no control gives no row: ask (`design-artifacts.md`). N is that count.
2. **Look each row up on the running page by role and exact name**, as the user who has it, on **every** step of a wizard: there on its own
   step, absent on the others. Follow each link: same tab.
3. **Report `named controls: N of N rows`**, and each red with what the page has instead. A red is fixed to the control the
   source names. The source is wrong: ask, change it there first, then the row.

One journey per module, planned as Kind `controls`, so `module-close` counts it. Run on 11.18: right rows green; a wrong role, a button
on every step and a link in a new tab each red.

```js
// step (or [steps]), role, exact name, source: from the spec, never from the page
const WANT = [[1, 'combobox', 'Status', 'UC-3 step 2'], [1, 'link', 'All requests', 'UC-3 step 5'], [2, 'button', 'Submit request', 'UC-3 step 4']];
async function named(page, at) {   // once on each step
  const bad = [];
  for (const [on, role, name, src] of WANT) {
    const n = await page.getByRole(role, { name, exact: true }).count();
    if (n !== ([].concat(on).includes(at) ? 1 : 0)) bad.push(`${role} "${name}" (${src}): ${n} on step ${at}`);
  }
  return !bad.length || bad.join('; ');
}
async function sameTab(page, name) {
  const tabs = page.context().pages().length;
  await page.getByRole('link', { name, exact: true }).click(); await L.settle(page, 1500);
  return page.context().pages().length === tabs || `link "${name}" opened a new tab`;
}
```

Name the step `` `named controls: ${WANT.length} rows, step ${at}` ``, so that the result line carries N. A control of several steps lists them:
`[[1, 2], 'button', 'Cancel', 'UC-3 step 6']`.

Roles on 11.18: `combo-box` is `combobox`, `radio-buttons` a `radiogroup` with that name, `text-box` a `textbox`, a popup page a `dialog`. A
link-style button is a `button` until it also has `ariaRole Link`, and `open-link-action` opens a new tab (`mendixcli-traps.md`).

*Failure (a four-app build, 2026-12): drop-downs built as radio buttons, then as text boxes after "cannot be filled"; links built as
buttons that opened a new tab; Submit on every wizard step. Own journeys 9 of 9, an outside check failed on most of its rows, over four hours
of repair. After one pass over every row by role and name, the rest was right the first time.*

## What the sweep is for, honestly

The failure this catches: a button, breadcrumb, nav item, or menu action that renders correctly,
is named and styled correctly, and passes every mechanical class/a11y sweep — and does nothing
when clicked, or navigates somewhere with no logic behind it.

Nothing else in the toolkit catches this exhaustively:
- The LOOK's dom-check (`look-dom-check.js`) reads layout and text, no interaction but one Escape — it cannot see a click do
  nothing.
- `journey-proof.md` only exercises the clicks a *declared* journey happens to walk — and by
  definition, a dead affordance is one nobody wrote a journey through, because nobody knew it was
  broken. A journey suite can be green and never once touch the dead button.
- `module-review.md` §4c asks "does every action/View button point at the current page" by eye,
  one page at a time. This pass makes the *enumeration* mechanical and exhaustive, so the eye in
  §4c is spent on judgement (is this the *right* target, not just *a* target), not on making sure
  nothing got skipped.

This is the mirror image of `process-coherence-pass.md`'s originating defect. That skill catches
"a working microflow with nothing wired to call it" from the microflow side, at the per-journey
call-graph grain. This skill catches the same underlying pattern — a wire that was never actually
run — from the page side, at the per-element grain, on every page whether or not a journey ever
visits it.

## Procedure

1. Land on the page under review by real navigation (nav menu or a button click), not a direct
   URL — an overlay or stray toggle that swallows clicks silently is exactly the kind of bug a
   direct-URL load skips past. `playwright-cli` session list to confirm the session is live, and `(app-status)` through MCP `read` to confirm the app runs.
2. `playwright-cli snapshot` — every interactive element on the page comes back with a ref (`e12`,
   `e15`, ...), role, and accessible name. This is the enumeration of what the DOM shows *now*.
   **It is not exhaustive on its own:** a widget behind a `Visible:` expression is absent from the
   DOM unless its condition holds at sweep time, so a DOM-only list shrinks the denominator
   silently — "N of N" over a smaller N.
   **So also enumerate from the page script.** `(page-view 'Module.Page)` through MCP `read`
   and list every clickable widget that carries a `Visible:` or `Editable:`
   condition. Each one is either swept under a state that satisfies the condition (put a row in
   that state, then sweep), or carried as **UNREACHED** with its condition shown. The denominator is the
   DOM's count plus every conditional widget the DOM did not show — never the DOM's count alone.
   (#156, 2026-09-26: a 3-grid console page enumerated 48 from the DOM; its `Visible: [Active]`
   row action was missing because no row was active. Swept after activating one: 1 of 1 PASS. The
   honest denominator was 49.)
3. For each ref that is a clickable affordance — button, link, breadcrumb crumb, nav/menu item,
   tab; **not** a plain text input, that's `monkey-test.md`'s job:
   a. Record the pre-click baseline: current URL, a snapshot (for a DOM diff), and start watching
      `playwright-cli network` / `playwright-cli console`.
   b. `playwright-cli click <ref>`.
   c. Observe: did the URL change, did the DOM change (new snapshot differs — a modal opened, a
      panel expanded, a list refetched), did a network request fire, did a console error or an
      error page appear? Any one of the first three is an observable effect.
   d. Record the verdict (table below).
   e. Return to the pre-click page (back-navigate or re-`goto`) before testing the next ref, so
      each click is judged independently — a modal left open from element N must not become
      element N+1's baseline.
      Leave a popup page with its own Cancel or close button, never Escape: Escape closes the whole popup page,
      and its remaining elements then read as dead (a combo box and a Save button did).
4. Cover every page in `module-review.md` §4a's page set — the one derived from the model, not
   from which pages a journey happens to visit. Same denominator discipline: `14 of 14 elements on
   <Page> swept` is a claim, "checked a few buttons" is not.

## Verdict table

| Observation | Verdict | What it means |
|---|---|---|
| URL changed to the expected/plausible target | PASS | wired |
| DOM changed (modal opened, panel expanded, list refetched) with no URL change | PASS | wired, client-side |
| A network request fired (microflow call, datasource refetch) | PASS | wired, even before confirming the UI reflects it yet |
| Nothing observable at all — no URL/DOM/network/console change | **FAIL** | the exact defect this pass exists to catch |
| An exception or error page appeared | **FAIL** | wired to something that breaks — worse than unwired, don't downgrade it |
| Disabled, and the widget's own state explains it — a Data grid 2 pager when every row fits on one page; save on an unchanged form | **N/A (by design)** | counted in the denominator, with the explaining state recorded (`pager: 3 rows, page size 20`). Not a FAIL, and not a per-project excuse |
| Element present in the snapshot but not actually interactable (disabled with no such explanation, zero-size, covered by an overlay) | **FAIL**, distinct reason | log the reason; an overlay swallowing a click is the direct-URL trap in procedure step 1, caught here mechanically instead of by luck |
| A conditional widget (`Visible:`/`Editable:`) the sweep never saw satisfied | **UNREACHED** | counted in the denominator with its condition shown; never dropped from it, never read as a pass |
| Instrument absent / snapshot didn't return the element / session not live | **FAULT** | absence is never a pass — same discipline as `monkey-test.md`'s fourth row |

**A PASS on "network request fired" is narrower than it looks.** It proves a wire exists, not
that what's on the other end of it is correct — that a request fired is not proof it *succeeded*
or *did the right thing*; that's Data (OQL) or a Trace span's job, the same gap `journey-proof.md`
rung 4 calls out for its own Data claim. This pass answers exactly one question — **is there a
wire at all** — and a PASS here must never be cited as proving more than that.

## The three rules

1. **Every element tested, not a sample.** A denominator claim (`12 of 12 interactive elements on
   <Page> tested`) is evidence; "clicked around" is not.
2. **Diagnostic only.** Same as `monkey-test.md` and `module-review.md`: no unapproved fix from a
   sweep. Findings go to the punch-list.
3. **Independent per element.** Reset to the pre-click baseline between elements — a side effect
   from one click contaminating the next element's starting state produces both a false FAIL (the
   modal from element N blocks element N+1's click) and a false PASS (element N+1 "changes the
   DOM" only because element N's modal is still closing).

## Reporting

Fold into `module-review.md`'s stage-3 PROVE report as a WIRING rung, next to UI/Data:

```
wiring · <module> · <S> of <N> interactive elements swept, <P> pages   (N = DOM + unshown conditional)
  <F> failed (no observable effect), <E> error-on-click, <P> passed,
  <D> N/A by design (state recorded), <U> unreached (condition shown)
  Read as: these elements are wired to something. Not that the something is correct.
```

When S < N, write one line per element not swept, or the obligation reads DENOMINATOR SHORT:
`NOT DONE: Committee.Question_Edit/saveButton — UNREACHED, needs an open question (Visible: $q/Open)`.

## Related

- `skills/monkey-test.md` — same shape (seeded instrument, diagnostic-only, verdict discipline),
  different target: text-input fuzzing, not affordance clicking.
- `skills/process-coherence-pass.md` — the same defect class, found from the microflow side
  (nothing calls it) at the per-journey grain, rather than the page side (nothing clicks through
  it) at the per-element grain.
- `skills/module-review.md` — stage 3 (PROVE) is where this rung runs; stage 4 (LOOK) §4c is
  where judgement on an ambiguous PASS (right target vs. merely *a* target) gets made.
- `tests/lib.js` and the `playwright-cli` help: the command reference, session management, and selector rules
  this pass is built on. This skill adds no new tooling on top of them.
- `skills/skills-over-scripts.md` — why the verdict table lives in prose and not in a script
