# Walking skeleton — prove the whole loop on one thin slice before any module

**Applies to:** Mendix CLI 11.16; every entry mode (migration, requirements-driven; a POC builds it as its first slice) — the first thing
Stage 5 does, before the first module of the build plan. À-la-carte work on an existing app skips it.
**Purpose:** one entity, one microflow, one page, one nav item, one demo user, one journey, one
screenshot — proven end to end in the *running* app. It is not a feature. It is the proof that the
build, run, look and test machinery all work on this machine, on this app, before a module depends
on them.

## Why this exists (the failure it prevents)

A real build (2026-07, a workflow PoC) executed 27 scripts and ran **zero** tests. Its build gate
had reported "0 errors" for several commits while pointing at an mxbuild binary that could not run
on that machine, so nothing had been verified at all. The happy path appeared twice as a "next"
item and never as a done one. Every page was later queued for a rewrite because the first look at
a page happened after all pages existed. None of that survives a skeleton: an mxbuild that cannot
execute fails the skeleton's first `bin/mendix-gate.sh check`; a page shape that ignores the design system is visible in
the skeleton's one screenshot; a test runner that is not wired fails the skeleton's one journey.
Twenty minutes, once, instead of twenty scripts of blast radius.

The build loop (`iterative-build-loop.md`) is layered — entities, then microflows, then pages — and
gated per module. The skeleton is the vertical cut through those layers that the loop otherwise
never takes until module close.

## The slice

Pick the app's central noun and its one central action (an approval app: `Request` and
`Submit`). Nothing else. Everything below is one row script, `scripts/00-skeleton.scm`, unless the
project convention splits security out.

| # | Element | Rule |
|---|---|---|
| 1 | One persistent entity, 2–3 attributes | The real central noun, not `Foo`. Using a throwaway name means the skeleton gets deleted, and with it the evidence. |
| 2 | One microflow that changes state | Must write to the database (create or commit), so the data rung has something to assert. |
| 3 | The smallest screen set that lets the action happen — usually an overview with a "New" button plus the form it opens | Built through `ui-preflight-pages.md`, on the app's owned layout; `(page-view 'M.P)` shows the shell you meant. This is the first place the design system is tested. |
| 4 | One navigation item + one module role + one user role + one demo user | The journey logs in as the demo user and clicks the nav item. Admin-only reachability is a fail. |
| 5 | One journey | Log in → click nav → fill the form → run the action → assert the row exists (a list page of the entity as Administrator, or the data route in server skill `mendix-project`). Playwright via the project's harness (`lib.js`). |
| 6 | One screenshot of the page, kept | `docs/looks/00-skeleton.png`, judged with the four `ui-loop.md` questions. **Beside it the page's wireframe, opened in a browser at the same size**, and one verdict per part, same or different: menu, top bar, brand, user block, form labels (cut off?), grid row height and row buttons, amounts and dates. No wireframe: `NOT COMPARED: <reason>`. A difference here returns on every page: 44 of 44 pages had the wrong menu, found after the build was called done. It sits in the theme or the layout; fix it before the second page. |

## Completion — all six, with the evidence named

The skeleton is done when the following are pasted in chat, each with its artifact:

1. `read` dry run clean, `apply`, `(save!)`, and `bin/mendix-gate.sh check` at 0 errors for `00-skeleton.scm`
   (not skipped or unverified). On a cloud container this is also the moment the MCP server and `mendix` CLI are
   proven to start.
2. The app is up: `(start-app!)` returned, `(app-status)` says running, or `curl … /login.html → 200`.
3. The journey **passes**, and a deliberately broken copy of it **fails** (rename the nav
   item in the journey file and re-run). A journey that cannot fail is not evidence
   (`testing-shape.md` §4).
4. The data assertion names the row: `1 Request where Title = '<value the journey typed>'`.
5. The screenshot exists and the four `ui-loop.md` answers are written under it.
6. The register line in `PROJECT.md`: `Skeleton proven <date>: exec pass, journey pass/fail-control,
   look done` (the word "exec" stays: `status.sh` reads this line; here it means the gate check) — `status.sh` reads it. **And the same line, with its denominator as the first line (`7 of 7 skeleton steps proven`;
   a shortfall such as `6 of 7 — <row> NOT RUN` is honest but leaves the obligation INCOMPLETE, and `0 of 0` FAILs), written to `docs/skeleton-proof.md`** — that file is what the
   `skeleton` obligation row in `bin/lib/obligations.tsv` reads, so `gate-check.sh <project> 5`
   reports `PENDING` on the obligation until it exists. Two lines, two readers; the file is the
   one that holds the gate.

`NOT RUN` is a legal answer for any row and is written as such. Silence is not.

## Field run — greenfield pilot, 2026-09-04

Cloud container, old engine, Mendix 11.13.0. Skeleton done in one session: gate `pass` on the second attempt, app up,
journey PASS and its broken control FAIL, `1 approvals$request where status='Submitted'`, three screenshots judged.
What it caught before a single module existed: every project script refused the two-tree layout (fixed); a gate printed
a CE0117 with no location (fixed); a bare enum value in a change passed the reference check and failed the build; a demo
user needs security above Off and a 12-character password and failed at statement 13 of 14 with 12 already applied; the
form rendered horizontal with truncated labels, the first thing the first module fixes, known on day one instead of at
module close. The causes were the old engine's; the lesson (find the machinery faults on one slice) is not.

## What it is not

- Not the first module. The skeleton entity may be *absorbed* by the first module's script that
  owns that document (change it with `apply`), never deleted.
- Not a design review. One page, four questions. `module-review.md` still runs at module close.
- Not optional for a new app. A new app is where the machinery is newest and least proven.

## Related

`iterative-build-loop.md` (the loop this precedes) · `ui-loop.md` (the look) · `testing-shape.md`
(what the journey must be able to do) · `upstream/skills/cloud-dev-environment.md` (the container setup the
skeleton proves).
`mendixcli-gotchas.md` and `mendixcli-idioms.md` apply to the skeleton script too.
