# Fast-look review packet — Core

5 of 5 pages shot (every page of the module) at 1280,900,390, roles inspector,lead,legal,contact,auditor,admin; capture 2026-12-26T10:21:21 on commit d1f81c8 (MODEL UNCOMMITTED).

## Your job (reviewer: you did not build these pages)

Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |
built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check
each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into
`design/ui-reviews/fast-look/all-20261226-102117/Core/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report Core`.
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

## Tiles (11)

- `tiles/Core.Administration-admin-p1.jpg`
- `tiles/Core.Administration-admin-p2.jpg`
- `tiles/Core.AuditTrail-auditor-p1.jpg`
- `tiles/Core.AuditTrail-auditor-p2.jpg`
- `tiles/Core.AuditTrail-admin-p1.jpg`
- `tiles/Core.AuditTrail-admin-p2.jpg`
- `tiles/Core.Holiday_New-admin.jpg`
- `tiles/Core.Home-inspector-p1.jpg`
- `tiles/Core.Home-inspector-p2.jpg`
- `tiles/Core.Settings_Edit-admin-p1.jpg`
- `tiles/Core.Settings_Edit-admin-p2.jpg`

## dom-check flags, grouped by check and page (2 groups)

| check | page | widths | roles | visits | e.g. |
|---|---|---|---|---|---|
| pagerFew | Core.Administration | 390,900,1280 | admin | 3 | mx-name-holidayGrid 2 rows |
| pagerFew | Core.AuditTrail | 390,900,1280 | admin,auditor | 6 | mx-name-auditGrid 3 rows; mx-name-auditGrid 1 rows |
