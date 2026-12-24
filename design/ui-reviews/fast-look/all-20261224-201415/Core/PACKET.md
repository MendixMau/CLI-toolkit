# Fast-look review packet — Core

10 of 10 pages shot (every page of the module) at 1280,390, roles tomas,celia,fenna,petra,selma,wanda; capture 2026-12-24T20:14:16 on commit 9020af4.

## Your job (reviewer: you did not build these pages)

Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |
built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check
each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into
`design/ui-reviews/fast-look/all-20261224-201415/Core/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report Core`.
Full-size shots are under `shots/<role>/Core/` when a tile is too small to judge.

Severity (use the LOWER level when unsure; a P1 names what the user cannot do):
  P1  blocks the task or shows wrong data: an error box, a control the task needs missing or unreachable, wrong or
      garbled values, text unreadable at a width, a page that does not open for a role that needs it.
  P2  the user can finish, but it looks broken or departs from the design: a clipped or cut column, badge or label,
      sideways page scroll, words broken mid-word, a region the wireframe shows missing (a structural divergence),
      two date formats, an empty list with no empty-state sentence.
  P3  polish: spacing, alignment, a pager on a one-page list, wording, colour or weight inconsistency.
  Not a finding: differences in demo data, an intentional divergence already accepted in PROJECT.md.

Budget: about 1 minute for the module. The flags are a mechanical first pass (layout only); wording, style
consistency, wireframe divergence, links and data logic are yours alone.

## Tiles (33)

- `tiles/Core.Admin_Settings-selma-p1.jpg`
- `tiles/Core.Admin_Settings-selma-p2.jpg`
- `tiles/Core.Audit_Overview-selma-p1.jpg`
- `tiles/Core.Audit_Overview-selma-p2.jpg`
- `tiles/Core.Conflict_Declare-tomas.jpg`
- `tiles/Core.Conflict_End-wanda.jpg`
- `tiles/Core.Conflict_Overview-tomas-p1.jpg`
- `tiles/Core.Conflict_Overview-tomas-p2.jpg`
- `tiles/Core.ContactLink_Edit-wanda.jpg`
- `tiles/Core.Establishment_Edit-celia-p1.jpg`
- `tiles/Core.Establishment_Edit-celia-p2.jpg`
- `tiles/Core.Establishment_Overview-tomas-p1.jpg`
- `tiles/Core.Establishment_Overview-tomas-p2.jpg`
- `tiles/Core.Establishment_Overview-celia-p1.jpg`
- `tiles/Core.Establishment_Overview-celia-p2.jpg`
- `tiles/Core.Establishment_Overview-fenna-p1.jpg`
- `tiles/Core.Establishment_Overview-fenna-p2.jpg`
- `tiles/Core.Establishment_Overview-selma-p1.jpg`
- `tiles/Core.Establishment_Overview-selma-p2.jpg`
- `tiles/Core.Establishment_Overview-wanda-p1.jpg`
- `tiles/Core.Establishment_Overview-wanda-p2.jpg`
- `tiles/Core.Establishment_View-tomas-p1.jpg`
- `tiles/Core.Establishment_View-tomas-p2.jpg`
- `tiles/Core.Establishment_View-celia-p1.jpg`
- `tiles/Core.Establishment_View-celia-p2.jpg`
- `tiles/Core.Establishment_View-fenna-p1.jpg`
- `tiles/Core.Establishment_View-fenna-p2.jpg`
- `tiles/Core.Establishment_View-selma-p1.jpg`
- `tiles/Core.Establishment_View-selma-p2.jpg`
- `tiles/Core.Establishment_View-wanda-p1.jpg`
- `tiles/Core.Establishment_View-wanda-p2.jpg`
- `tiles/Core.Holiday_Overview-selma-p1.jpg`
- `tiles/Core.Holiday_Overview-selma-p2.jpg`

## dom-check flags, grouped by check and page (1 groups)

| check | page | widths | roles | visits | e.g. |
|---|---|---|---|---|---|
| narrowText | Core.Audit_Overview | 1280 | selma,wanda | 2 | Record needs 47px, box 41px; Number needs 56px, box 41px |
