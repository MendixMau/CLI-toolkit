# Skill: wiring-sweep — does every clickable thing actually do something

**Applies to:** Mendix CLI 11.16; every module before it is called done, whether it was just built (runs as part of
`module-review.md` stage 3 PROVE, a rung alongside UI/Data/monkey) or already exists and is being
audited.
**Instrument:** `node bin/wiring-sweep.js <Module>` (installed by init; Playwright through `tests/lib.js`; app
running, `eval "$(bin/mendix-serve.sh env)"`, `DEMO_PW`, and who signs in as each role in
`docs/progress/look-routes.json` `"users"` or `JOURNEY_USERS`). It fetches the facts (enumerate, click, observe) and
writes `.claude/loop/sweep/<Module>/sweep.md`, the `sweep` obligation's evidence. The verdict on an ambiguous case
stays a judgement call, made here (`skills-over-scripts.md`).
**Runs after** the module's happy-path journey is green — same ordering rule as `monkey-test.md`:
sweeping a broken page reports the breakage as "no effect" and buries the real finding.

---

## What this is for, honestly

The failure this catches: a button, breadcrumb, nav item, or menu action that renders correctly,
is named and styled correctly, and passes every mechanical class/a11y sweep — and does nothing
when clicked, or navigates somewhere with no logic behind it.

Nothing else in the toolkit catches this exhaustively:
- `design-audit.js` reads structure and classes, never interaction — it cannot see a click do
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

1. **Pages and roles from the model.** The script reads `(documents 'Page '<Module>)` and, per page, who reaches it:
   home pages and menu items (`(navigation-view)`, page `allowedRoles` x `(security-view)`), then buttons of reached
   pages that open it. It lands on each page
   by that real navigation, never a direct URL — an overlay or stray toggle that swallows clicks silently is exactly
   the kind of bug a direct-URL load skips past. A page only a microflow or a deep link opens: add its route to
   `look-routes.json` (`"routes": {"M.P": [{"role", "from", "click"}]}`), or mark it `"unreachable: why"`.
2. **The denominator is the model's, cross-checked against the DOM.** Every clickable widget of
   `(page-view 'M.P)` (buttons, links, tabs, a list whose rows carry an action) is a row; the live DOM is
   enumerated in the page's scope and attributed by `mx-name-<widget>`. A widget the DOM does not show — a `Visible:` condition false at sweep time, an empty list — is
   **UNREACHED**, still counted: a DOM-only list shrinks the denominator silently, "N of N" over a smaller N. Either
   sweep it again under a state that satisfies the condition (put a row in that state, then `--only M.P`), or carry
   it as UNREACHED with its condition shown. DOM clickables no model widget owns are rows too; the menu is swept
   once per role.
   (#156, 2026-09-26: a 3-grid console page enumerated 48 from the DOM; its `Visible: [Active]`
   row action was missing because no row was active. Swept after activating one: 1 of 1 PASS. The
   honest denominator was 49.)
3. **Each element, independently.** The route is walked again before every click; it records URL, title, dialogs,
   messages, widget set, errors and every `/xas/` answer that changed objects. Effect, in this order:
   `error` · `navigated` (URL/title, a closed dialog, another page's widgets) · `opened a dialog` · `showed feedback`
   (a message, a validation line, the page changed in place) · `changed data` (a request whose answer changed
   objects) · `NOTHING HAPPENED`. A request whose answer changed nothing, with nothing visible, is NOTHING HAPPENED:
   a button calling an empty microflow is the dead wire this pass hunts. Not text inputs — that's `monkey-test.md`'s job.
4. **Destructive clicks** (a microflow, nanoflow, save or delete action, or a caption like Delete/Approve/Reject/
   Submit): `(save-app-data! 'sweep-<time>)` first; by default (`--restore per-click`) its restore (about
   11 s) after each such click that sent a request, so every click sees the same data. `--restore per-page` is
   faster, later clicks see earlier ones' data; `--restore none` or a failed save leaves them NOT CLICKED (counted).
5. Cover every page in `module-review.md` §4a's page set — the one derived from the model, not
   from which pages a journey happens to visit. Same denominator discipline: line 1 of `sweep.md` is
   `S of N elements exercised`; "checked a few buttons" is not a claim.

## Verdict table

| Observation | Verdict | What it means |
|---|---|---|
| URL changed to the expected/plausible target (`navigated`) | PASS | wired |
| DOM changed (modal opened, panel expanded, list refetched) with no URL change (`opened a dialog`, `showed feedback`) | PASS | wired, client-side |
| A request fired and its answer changed objects (`changed data`) | PASS | wired, even before confirming the UI reflects it yet |
| Nothing observable at all — no URL/DOM/console change, no request that changed anything (`NOTHING HAPPENED`) | **FAIL** | the exact defect this pass exists to catch |
| An exception or error page appeared (`error`) | **FAIL** | wired to something that breaks — worse than unwired, don't downgrade it |
| Disabled, and the widget's own state explains it — a Data grid 2 pager when every row fits on one page; save on an unchanged form | **N/A (by design)** | counted in the denominator, with the explaining state recorded (`pager: 3 rows, page size 20`). Not a FAIL, and not a per-project excuse |
| Element on screen but not actually interactable (disabled with no such explanation, zero-size, covered by an overlay) | **FAIL**, distinct reason | log the reason; an overlay swallowing a click is the direct-URL trap in procedure step 1, caught here mechanically instead of by luck |
| A conditional widget (`Visible:`/`Editable:`) the sweep never saw satisfied | **UNREACHED** | counted in the denominator with its condition shown; never dropped from it, never read as a pass |
| Instrument absent / route could not be opened / element not found again after the reset | **FAULT** | absence is never a pass — same discipline as `monkey-test.md`'s fourth row |

**Rows that read NOTHING HAPPENED by design, and how the obligation clears them** (third field build, 2026-11-27):
- A Data grid 2 sort header sends a request and changes no data: the sweep now reads a changed `aria-sort` or row
  order as `showed feedback` ("sorted in place"). A menu item that opens the page already open is clicked again from
  another item's page; back on the same title it is `N/A (by design)`, effect `already here`.
- Any other by-design row: one line in `docs/progress/SWEEP-ACCEPTED.tsv` (`module<TAB>state<TAB>element<TAB>reason`,
  state as the row prints it or `*`, element exactly as printed between " / " and " — "). A person decides: editing
  it asks, like LINT-ACCEPTED.tsv. An `error` row is never accepted.
- A fixed page: `--only M.Page` writes `sweep-only-<Page>.md`; when newer than `sweep.md` it replaces that page's rows. Only the file the tool wrote counts: one written or edited by hand (line 1 not the tool's, counts unlike its rows) is ignored, and the obligation names it IGNORED.
  Menu rows belong to no page: a full re-sweep. `--waive sweep/<Module>` is the last resort: it also hides every
  later real defect of the module.
- Owner-scoped pages (`[System.owner = '[%CurrentUser%]']`) reached only through a list row need a row owned by each
  role's demo user, or the route fails for that role (build3 F4-8: 4 FAULT as ShopAdmin and Manager, PASS as Shopper).
  Seed those rows through a UI step per role (`fixture-seeding.md`: System.owner cannot be set in a microflow).

**A PASS on "network request fired" is narrower than it looks.** It proves a wire exists, not
that what's on the other end of it is correct — that a request fired is not proof it *succeeded*
or *did the right thing*; that's the Data rung's job (UI read-back or assert microflow), the same gap `journey-proof.md`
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

Fold into `module-review.md`'s stage-3 PROVE report as a WIRING rung, next to UI/Data/monkey:

```
wiring · <module> · <S> of <N> interactive elements swept, <P> pages   (N = DOM + unshown conditional)
  <F> failed (no observable effect), <E> error-on-click, <P> passed,
  <D> N/A by design (state recorded), <U> unreached (condition shown)
  Read as: these elements are wired to something. Not that the something is correct.
```

## Related

- `skills/monkey-test.md` — same shape (seeded instrument, diagnostic-only, verdict discipline),
  different target: text-input fuzzing, not affordance clicking.
- `skills/process-coherence-pass.md` — the same defect class, found from the microflow side
  (nothing calls it) at the per-journey grain, rather than the page side (nothing clicks through
  it) at the per-element grain.
- `skills/module-review.md` — stage 3 (PROVE) is where this rung runs; stage 4 (LOOK) §4c is
  where judgement on an ambiguous PASS (right target vs. merely *a* target) gets made.
- `bin/look-shots.js` — the LOOK producer; the sweep requires it for the model read and the routes.
- `skills/skills-over-scripts.md` — why the verdict table lives in prose and not in a script
