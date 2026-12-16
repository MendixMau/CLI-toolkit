# Module review — incident record, research and the seeded-defect method behind module-review.md

**Applies to:** every module review on Mendix CLI 11.16. On demand only.
**Purpose:** The incident narratives, measured numbers, research provenance, the seeded-defect
validation method and the anti-pattern table that `module-review.md` cites in one line. Moved
here on 2026-12-15 (lean-baseline trim) so the baseline file carries the five stages, the rules,
the denominators and the report contract, and this file carries the evidence. Open it to argue
with an incident, to validate the loop itself (MR-10), or to read the anti-patterns in one table.

Each section is named by the `module-review.md` section it came from; the text is verbatim.

## MR-1 (4a-0) — The 2026-08-26 gallery look

Measured on a 2026-08-26 field run: one look at a gallery that had never been opened surfaced, in
order, a badge rendering at 7.5px instead of 12px (a stylesheet-wide unit error), a component
rendering as a full-width bar with its text underneath (a class on the wrong widget carrier),
white-on-pale-green text (a rule that set `background` and inherited `color`), and a table reading
"0 to 0 of 0" that led back to a seed microflow silently regressed three scripts earlier. Three of
the four were invisible to `mendix check`, the review queries and the wireframe comparison, and all four had
already survived a full module review.

## MR-2 (4a) — The 2026-08-19 escaped pages

In the 2026-08-19
incident the escaped defects were a native Workflow task-detail page (zero coverage since it was
built, never opened by any journey) and a grid on a module that simply was not run that session.
Both were invisible to a report that enumerated only what ran.

## MR-3 (4d row 1) — The card-hero overlay, 2026-08-23

Measured
consequence (2026-08-23, sibling project): a decorative full-bleed `.card-hero::after` without
`pointer-events: none` sat over the card's real buttons — every screenshot review passed; only
clicking found them dead.

## MR-4 (4d rows 8-9) — Why rows 8-9 were added

Rows 8–9 were added after 2026-08-22,
when a Station page passed its LOOK review with no page title at all, an unstyled default nav bar,
a field missing outright, and ragged field layout, because the rubric only ever interrogated the
content region and the reviewer verified layout from CSS, not pixels (see the rule below).

## MR-5 (4d glyph bullet) — The breadcrumb glyph measurement

Glyph centres read 79 vs 91 before the fix and 79/79 after (a card-disbursement
requirements-driven build, 2026-09-25).

## MR-6 (stage 5, expiry) — The month-old report, 2026-08-22

Measured consequence, 2026-08-22: a month-old
green report was cited for a page that several later build sessions had changed underneath it,
and the page in front of the user matched nothing in the report.

## MR-7 (stage 5, aggregate) — Zero H1 app-wide, 2026-08-23

Measured consequence (2026-08-23, sibling project): zero
`<h1>` app-wide — every heading shipped H2/H3 — read page-by-page as unremarkable notes; nobody
summed them until a systematic sweep.

## MR-8 (final LOOK) — Why the final LOOK is mandatory

- **Why mandatory (2026-10-12, a 20-task UX-fix run over three apps):** every task passed its own
  review and journeys. The final LOOK then found 1 critical and 5 important defects. The critical
  one was a status fix from task 4 that task 18 had undone on four pages.

## MR-9 (Defining acceptable) — Research provenance

Researched 2026-08-13 against DORA, Google's diff-scoped mutation testing, 2026 agentic-review
gate practice (Tricorder's 90% precision floor; CodeRabbit/Tenki staged trust) and SRE error-budget
policy.

## MR-10 (Validating this loop) — Validating this loop — seeded-defect pass

**Do not build a disposable sandbox project.** Every defect on file was found the expensive way,
on real work; what is unmeasured is **recall on the first unprompted pass**, and a sandbox does
not fix that. It costs 1–3 modules of scaffolding, and one built by someone who knows the loop's
blind spots will unconsciously build toward them.

Cheaper, same evidence — on a copy of an already-built module:

1. Snapshot one module that has an association, a scaffolded component, ideally something
   workflow-adjacent.
2. In a session that will **not** run the review, plant a sealed set of 3–6 defects, one per
   category this loop claims to catch: dead-wiring button, unreachable workflow/enum terminal
   state, cross-BRD vocabulary mismatch, silently swallowed error handler, access-rule gap, **an
   unstyled page**.
3. Run all five stages blind to the list.
4. Score **recall** (found / planted) and **precision** (false alarms on defect-free parts).
5. Low recall names which *stage* is unreliable, cheaply, before trusting the loop unsupervised.
6. Build sandbox infrastructure only if this reveals a category the real project cannot exercise.

Not yet run. The first team to run it records recall/precision here as the first data point.

## MR-11 (Anti-patterns) — Anti-patterns this loop prevents (rows restating rules above)

| Anti-pattern | What goes wrong |
|---|---|
| **Reporting stage 3 green as "demo-ready"** | proves specific flows only; says nothing about the pages it never opened or how any of it looks. This is the 2026-08-19 incident |
| **Reviewing only the pages a journey visited** | the page with no coverage is the one that breaks live |
| **Skipping a dimension because its artifact is missing** | a skipped check and a passed check look identical in the report. Degrade to judgement, name the substitution |
| Treating build-clean + "record created" as done | blank fields, unclickable nav, empty grids all pass |
| Navigating by direct URL instead of clicking | overlay/toggle bugs that swallow clicks are never exercised |
| Describing a visual symptom without the computed-CSS root cause | "looks weird" produces no fix; the wrong-DOM-level bug survives |
| Skipping the visual pass when no wireframe exists | degrade loudly against the design system instead |
| Fixing during the review | half-fixed unverified state |
| Never checking the StyleGallery | built components rot while pages reimplement them as plain text |
| Eyeballing classes, a11y or overflow page by page | 4b does it deterministically with a positive control; by hand it degrades after page 20 |
| Treating a clean `design-audit.js` as "the UI is reviewed" | it cannot see a silent 4xx save, a missing empty-state, or a wireframe region never built |
| **Verdicting the content region and never the shell** | nav chrome, breadcrumb, page title and top spacing are on every screen the user sees; a rubric that stops at the card border ships a page with no H1 and calls it reviewed (rubric rows 8–9 exist because of this) |

## MR-12 (Degrade to judgement) — The per-input rows of the degradation table

Moved 2026-12-16 (lean baseline trim, second pass): the rows that fire only when that input is missing. The
always-firing `design-audit.js` row and the catch-all row stay in `module-review.md`; the rule itself is
`degrade-to-judgement.md`. Verbatim:

| Missing / stale | Assess against instead | Report line |
|---|---|---|
| No wireframe for a page | design-system specs + the brief's screen intent; if neither, §4d's unaided-judgement rubric | `⚠ No wireframe for <Page> — visual verdict from <design system \| unaided rubric>` |
| No design system either | §4d rubric rows 1–9 + Atlas conventions. **Every page still gets a written verdict** | `⚠ No design system — visual verdict is unaided judgement, rubric rows cited` |
| No StyleGallery | 4e's question survives without it: is any component on this page a hand-rolled version of something the app already builds elsewhere? Compare against sibling pages | `⚠ No StyleGallery — reuse checked against sibling pages, not a gallery` |
| No module brief | 4c and 4d run unchanged. For 4f, fall back to the BRD, then to the requirements the module was built from, then to the build-plan row | `⚠ No brief for <Module> — intent taken from <BRD \| build plan>; scope may be wider than reviewed` |
| Wireframe older than the page's last build script | compare anyway, flag as possibly stale | `⚠ <Page>.html older than build — divergence may be intentional` |
| Page whose `(page-view)` does not show what the screenshot shows (partial read) | review that page fully by hand | `⚠ <Page> partially read: its clean sweep did not look at the whole page` |
| Project not wired to the toolkit | run this skill ad hoc, from the running app + whatever requirements exist | `⚠ Project not wired — run bin/sync-project.sh; finding #0` |
| An instrument faulted (exit 2) rather than being absent | the fault is a **handoff to judgement**, not an exemption: assess that dimension by hand and report both — the fault, and your verdict | `⚠ <instrument> FAULTED — <dimension> assessed by hand instead; see finding <n>` |

**The last row is the important one.** This table cannot enumerate every way a project can be
half-wired. When you meet a gap it does not cover, the answer is never "not applicable" or a
silent skip — it is to say what is missing and then use your own judgement against the
requirements and the process, exactly as the named rows do.
