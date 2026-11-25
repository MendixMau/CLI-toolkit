# Skill: test-result-audit — did the testing itself hold up, not just get filed

**Applies to:** the end of any build+test cycle on Mendix CLI 11.16 that wrote test results:
`module-review.md` stage 3/5 and Stage 6 close.

**Status:** a judgement pass, run at the end of each build+test cycle, one level up from
`finding-disposition.md`. **The evidence it reads** (there is no `docs/report.json` on this route):
- `tests/results.jsonl`: one line per step, `{t, run, id, status, scenario, step}`; `id` is the
  TEST-PLAN id (`T-<n>`), `status` PASS or FAIL, `run` one value per process start. The step log
  lib.js `record()` writes beside it adds `evidence` (screenshot path) and `defect`.
- `docs/progress/TEST-PLAN.md` (what was planned), `docs/progress/STAGE6-CLOSE.md` (what is claimed).
- `docs/progress/GATE-LOG.tsv`: `time, row, gate, result, seconds`, one line per gate run.
- The step screenshots, and the model views of step 1.

---

## The gap this closes, and the one it does not

`finding-disposition.md` (+ its mechanical backstop, `project-bin/report-disposition-check.sh`)
answers exactly one question: **did the findings a report already surfaced get filed to
`docs/improvement-register.md`?** It is a paper-trail check. It cannot tell you whether the report
was worth trusting in the first place — a run that tested three of nine pages and reported "0
findings" passes `report-disposition-check.sh` cleanly (nothing owed filing),
and that clean exit is exactly where the false confidence lives.

**This skill answers a different question: was the testing itself logically complete and internally
consistent, against whatever the project's requirements artifacts say it should cover?** It re-reads
a *finished* report the way a skeptical second reviewer would — not to re-run anything, but to
notice what the report's own numbers imply and what they don't.

Two failure modes this catches that `finding-disposition.md` structurally cannot:

1. **Missing coverage that never became a FAULT/FAIL row.** A page nobody wrote a journey for
   doesn't fault — it's simply absent from every instrument's denominator, and an absence is
   silent by construction. `report-disposition-check.sh` only reads what a report *says*; it has
   no notion of what a report *should* have said.
2. **Logically suspicious passing results.** Every check row it reads passed its own local
   assertion and still adds up to something a human would call implausible: every row in a grid
   carrying the identical value, an empty-state message rendering next to a populated table, a
   "12 total" header sitting over 8 visible rows with no stated denominator gap, a persona whose
   entire journey is one page shorter than every sibling persona's for no stated reason. None of
   these individually fail an instrument's assertion. Together they are exactly the pattern a
   distracted human reviewer would catch and an unattended sweep would not.

## Why this is a toolkit skill, not a project-local one

Filed here rather than under this project's own `.ai-context/`, for the same reason
`finding-disposition.md` and `module-review.md` are toolkit skills and not project-local ones:
**the judgement transfers.** Nothing about "does the report's own arithmetic hold together" is
specific to the originating project's domain or its modules — every project
that runs its journeys through `tests/lib.js` produces the same `tests/results.jsonl` lines
this skill reads, and the same four suspicious-pattern checks below apply unchanged. Per
`close-the-loop.md`'s own routing test ("is this still true in a repo that isn't this one?" — yes),
it belongs alongside its sibling `finding-disposition.md`, not duplicated per-project. A
project-local copy would also drift the moment lib.js `record()` gains a field, exactly the
failure `close-the-loop.md`'s "nothing in two places" rule exists to prevent.

## When to run it

**At the same boundary `finding-disposition.md` fires at** — the end of a build+test cycle, right
after (not instead of) that skill's own disposition pass. Order matters: `finding-disposition.md`
first files what the report already knows it found; this skill then re-reads the same finished
report for what it *didn't* say. Running this skill does not replace `report-disposition-check.sh`
— both run, in that order, and this skill's own findings are filed through the identical path
(below), so a session that skips `finding-disposition.md`'s mechanical backstop doesn't get to
skip this either.

Do not run this mid-cycle, against a report that is still being written — it audits a *finished*
report's own claims, not a live instrument run.

---

## The procedure

### 1. Gather the three inputs — read them, don't guess

```bash
# What ran and what passed: read every line of the newest run per id, not a tally
cat tests/results.jsonl
cat docs/progress/STAGE6-CLOSE.md docs/progress/TEST-PLAN.md
tail -5 docs/progress/GATE-LOG.tsv          # is the newest run newer than the last gate row?

# Every finding already on record, so this pass builds on it instead of re-discovering it
cat docs/improvement-register.md

# Requirements artifacts — read whichever of these actually exist, and say so either way
ls architecture/modules/*/module-brief.md 2>/dev/null
ls analysis/*/knowledge-base/brd/*.brd.json 2>/dev/null
```

**Name what you have before judging anything.** A project with no BRD and no module brief makes
both `ls` calls return nothing. **That is not a reason to skip this skill; it changes
what "coverage" means to judge against.** Judge coverage against the model itself instead:
`(documents 'Page 'M)` per module (MCP `read`) and, for the actions, the buttons each
`(page-view 'M.P)` prints. Say exactly that — "no BRD/module-brief exists; coverage judged against
`(documents 'Page 'M)` and the page views instead" — rather than silently treating "no requirements
artifact" as "nothing to check against." A project that *does* have BRDs/module-briefs judges
coverage against those directly: does the tested page/action list actually match what the BRD's
acceptance criteria describe, not just what the harness happened to walk.

### 2. Five checks against the report's own numbers — this is the judgement, not a script

None of these are mechanically checkable the way `report-disposition-check.sh`'s grep is — that is
exactly why this is a skill and not a new script, per `skills-over-scripts.md`. A script can compute
"12 rows in this table" from a screenshot's DOM dump; it cannot decide whether "12 total · 2
available" next to 8 visible rows is a pagination artifact or a wrong count, or whether an empty
Product-number column is real data or a rendering bug — those need a reader who can hold the report
next to the model and to each other.

**a. Missing coverage.** Cross-reference the pages the run reached (each step's `scenario`/`step`
and its screenshot) against the fuller inventory from step 1 — `(documents 'Page 'M)` and the page
views, or the BRD's acceptance criteria where one exists. Every page or
action present in the inventory but absent from every step is a coverage gap — name it, don't
just note the aggregate count. Also compare the ids: a `T-<n>` in TEST-PLAN.md with no line in
`tests/results.jsonl` was planned and never run. Don't stop there: a page with **no TEST-PLAN row
at all** shows up in neither file; only the inventory cross-reference catches that class.

**b. Logically suspicious passing results.** Open the screenshot of every step with `status: "PASS"`
(not just the fails — a suspicious pass is the entire point) and ask, for each:
- **Identical values across rows** — every row of a grid carrying the same status/date/name where
  variety would be expected (a strong tell for seed data that was never varied, or a binding that
  resolved to a constant instead of the row's own attribute).
- **An empty-state message rendering alongside real, populated content** — the exact class already
  found and logged this session on `Approval.Approval_Archive` (`ctnEmptyHint` with no `Visible:`
  condition, rendering under 3 real rows). A structure/a11y check can pass while this sits right
  next to it, because neither check's assertion covers "does the empty-state hint contradict the
  grid it sits under."
- **Counts that don't add up** — a header stating "N total" that doesn't match the visible row
  count without a stated pagination reason; a persona's journey landing on fewer stations/pages
  than a sibling persona's equivalent journey with no `descoped`/access-control reason given.
- **A page reached only via a fallback identity, with no explanation of why the primary identity
  couldn't reach it** — read the step's note; if it says "reached only via fallback
  identity X" without naming *why* (role gate vs. harness bug), that is itself worth flagging as
  underspecified, not just accepted at face value.

**c. Unreached personas.** Cross-reference every user role the model defines
(`(security-view)`, and `(role-matrix 'M)` per module) against which personas the run's steps
actually signed in as. A role with a materially different module-role bundle from
every persona a journey covers is untested surface, not a redundant duplicate.

**d. Unreached modules/pages, restated with their own denominator.** Don't just cite the report's
top-line pass/fail/fault tally — state, in the audit's own words, "N of M pages reviewed, N of M
journeys run, N of M personas exercised," per `module-review.md`'s own denominator discipline. A
report that never states its denominator is itself a finding under this check, independent of what
it did or didn't find.

**e. Was the run itself strong enough?** Three questions, each answered with its own count from
the report (`testing-shape.md` §7 has the report lines). Source: a field comparison of two builds
against one frozen spec (2026-09-29, #172) — the toolkit build had more tests and still lost on
exactly these three:
- **Refusals proven on the server?** `N of N restricted (role, page/microflow) pairs probed
  server-side`, each as that role, expecting the refusal (the field run saw HTTP 560 / access
  denied). A hidden menu item or missing button proves the UI hides the action, not that the
  server refuses it: a role that opens the page by URL or calls the microflow over `/xas/` is not
  stopped. The toolkit build checked every refusal client-side only.
- **Every unexpected 4xx a failure?** `undeclared 4xx/5xx: 0 of M requests`. A 400 or 422 means
  the request was wrong or refused, so a step that carries on past it measures a page that never
  saved. A step that expects a refusal (the probe above) declares it; any other 4xx/5xx the report
  lists as "info" next to a passing step is a finding against that step.
- **One clean-database final run?** `final run <id>: N of N scenarios, timers included` (`<id>` = one
  `run` value in `tests/results.jsonl`, newer than the last GATE-LOG row). "20/20"
  stitched from three runs never showed the scenarios together on one database: a later scenario
  may lean on data an earlier run left, and a timer scenario may have passed only where its data
  happened to exist. A stitched total is reported as stitched, with the run ids, never as the
  verdict.
A report that does not give one of these numbers fails that question; say which.
An INVALID run has two causes outside the app (#278, field run 2026-10-12): a demo account locked out by failed logins from a runner started with its password variable unset, and the trial licence's session cap filled by sessions never signed out (lib.js records `LOGOUT NOT CONFIRMED`; a restart with `(start-app! 'keep-data)` frees the seats). Name which, re-run after the lockout window or the restart, and never count either as FAIL.

### 3. Produce a written critique — not a rubber stamp

The deliverable is prose, not a checklist of ✅s. State plainly:
- What was actually covered, with the denominator from 2d.
- Every gap found under 2a–2c and 2e, each with what page/persona/module it names and why it counts as a
  gap (missing journey file vs. role-gated-and-undocumented vs. genuinely out of scope).
- Every suspicious-but-passing result found under 2b, with the evidence line from the report that
  triggered the suspicion and what would need to be checked live to confirm or dismiss it (do not
  claim it as a confirmed defect from report-reading alone — that is this skill's own limit; if the
  suspicion is confirmable in a few minutes via `(page-view 'M.P)` or a look at the running page,
  confirm it before filing, as was done for a blank-rendering overview page in the source run).
- If nothing suspicious was found: say so, and say what you checked to reach that conclusion — an
  empty critique with no stated method reads exactly like the rubber stamp this skill exists to
  prevent.

### 4. File findings — through the SAME path, never a parallel one

Every real finding from step 2 — confirmed or still-suspected — is filed to
`docs/improvement-register.md` via `close-the-loop.md`'s routing table, using
`finding-disposition.md`'s "detailed enough for a cold pickup" bar (module/source pass, reproducible
description, suspected fix class, disposition). **This skill produces zero new report artifacts.**
Its output is: register rows for what it found, plus the written critique from step 3 posted in
chat (or appended to the HTML surface the triggering skill already produces, the module-review
report) — never a second JSON/HTML file that competes with `tests/results.jsonl` as a second source of truth.

A suspected-but-unconfirmed finding (2b's "would need to be checked live") still gets a register row
— mark its Disposition `open (unconfirmed by this audit pass — needs live check)` rather than
omitting it because it isn't proven yet. An unfiled suspicion is exactly the kind of thing that
evaporates at the next `/clear`, per `close-the-loop.md`'s own argument for why filing beats memory.

### 5. Closing question — same shape as `finding-disposition.md`'s

> **"Test-result audit: N coverage gaps, M suspicious-passing results (K confirmed live, J still
> unconfirmed) logged to the improvement register. Which should I investigate further now versus
> leave logged?"**

Then stop and wait, per `interview-protocol.md`. Do not silently confirm or dismiss an unconfirmed
suspicion just because investigating it would be quick — that decision is the user's, same as any
other "should I keep going" moment this toolkit gates.

---

## What this skill is not

- **Not a re-run of the tests.** It reads the finished results; it does not re-execute journeys
  or gates. If the report itself looks stale (older than the code
  it claims to describe), that staleness is itself a finding under 2b/2d, not a reason to silently
  re-run anything.
- **Not a replacement for `finding-disposition.md`.** That skill's job (did the report's *own*
  findings get filed) still has to happen, in the same cycle, before this one adds its layer on top.
- **Not a second report format.** See step 4 — everything this skill produces lands in the existing
  register and the existing HTML surface, never a new file.

## Related

- `skills/finding-disposition.md` — the sibling this skill runs after, and whose filing bar (module/
  source-pass/reproducible/fix-class/disposition) this skill reuses rather than inventing its own
- `project-bin/journeys-lib.js` (project: `tests/lib.js`) — `record()` and `step()` define the
  `tests/results.jsonl` fields this skill reads; `project-bin/mendix-gate.sh` writes GATE-LOG.tsv
- `skills/close-the-loop.md` — the routing table every finding from this pass goes through
- `skills/module-review.md` — the denominator discipline (2d) this skill borrows rather than
  reinventing
- `project-bin/report-disposition-check.sh` — the mechanical backstop for the *sibling* skill
  (filing presence); this skill has no mechanical backstop of its own by design — the judgement in
  §2 cannot be reduced to a grep without losing the thing that makes it worth doing (see
  `skills-over-scripts.md`)
