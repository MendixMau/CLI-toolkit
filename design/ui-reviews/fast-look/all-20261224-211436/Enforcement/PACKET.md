# Fast-look review packet — Enforcement

7 of 7 pages shot (every page of the module) at 1280,390, roles tomas,celia,fenna,petra,selma,wanda; capture 2026-12-24T21:14:37 on commit fd513a4.

## Your job (reviewer: you did not build these pages)

Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |
built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check
each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into
`design/ui-reviews/fast-look/all-20261224-211436/Enforcement/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report Enforcement`.
Full-size shots are under `shots/<role>/Enforcement/` when a tile is too small to judge.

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

## Tiles (26)

- `tiles/Enforcement.DailyProcessing-wanda-p1.jpg`
- `tiles/Enforcement.DailyProcessing-wanda-p2.jpg`
- `tiles/Enforcement.Dashboard-celia-p1.jpg`
- `tiles/Enforcement.Dashboard-celia-p2.jpg`
- `tiles/Enforcement.Dashboard-selma-p1.jpg`
- `tiles/Enforcement.Dashboard-selma-p2.jpg`
- `tiles/Enforcement.Home-tomas-p1.jpg`
- `tiles/Enforcement.Home-tomas-p2.jpg`
- `tiles/Enforcement.Home-celia-p1.jpg`
- `tiles/Enforcement.Home-celia-p2.jpg`
- `tiles/Enforcement.Penalty_Edit-fenna.jpg`
- `tiles/Enforcement.Penalty_Overview-celia-p1.jpg`
- `tiles/Enforcement.Penalty_Overview-celia-p2.jpg`
- `tiles/Enforcement.Penalty_Overview-fenna-p1.jpg`
- `tiles/Enforcement.Penalty_Overview-fenna-p2.jpg`
- `tiles/Enforcement.Penalty_Overview-selma-p1.jpg`
- `tiles/Enforcement.Penalty_Overview-selma-p2.jpg`
- `tiles/Enforcement.Penalty_Settle-fenna.jpg`
- `tiles/Enforcement.Penalty_View-celia-p1.jpg`
- `tiles/Enforcement.Penalty_View-celia-p2.jpg`
- `tiles/Enforcement.Penalty_View-fenna-p1.jpg`
- `tiles/Enforcement.Penalty_View-fenna-p2.jpg`
- `tiles/Enforcement.Penalty_View-petra-p1.jpg`
- `tiles/Enforcement.Penalty_View-petra-p2.jpg`
- `tiles/Enforcement.Penalty_View-selma-p1.jpg`
- `tiles/Enforcement.Penalty_View-selma-p2.jpg`

## dom-check flags, grouped by check and page (3 groups)

| check | page | widths | roles | visits | e.g. |
|---|---|---|---|---|---|
| badDate | Enforcement.DailyProcessing | 390,1280 | wanda | 2 | 2026-12-24 |
| badDate | Enforcement.Penalty_Settle | 390,1280 | fenna | 2 | 2026-12-24 |
| narrowText | Enforcement.Home | 1280 | celia | 1 | Requested needs 72px, box 65px |
