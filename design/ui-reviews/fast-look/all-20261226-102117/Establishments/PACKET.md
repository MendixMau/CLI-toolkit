# Fast-look review packet — Establishments

7 of 7 pages shot (every page of the module) at 1280,900,390, roles inspector,lead,legal,contact,auditor,admin; capture 2026-12-26T10:21:21 on commit d1f81c8 (MODEL UNCOMMITTED).

## Your job (reviewer: you did not build these pages)

Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |
built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check
each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into
`design/ui-reviews/fast-look/all-20261226-102117/Establishments/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report Establishments`.
Full-size shots are under `shots/<role>/Establishments/` when a tile is too small to judge.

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

## Tiles (25)

- `tiles/Establishments.Conflict_End-admin.jpg`
- `tiles/Establishments.Conflict_New-inspector.jpg`
- `tiles/Establishments.Conflict_Overview-inspector-p1.jpg`
- `tiles/Establishments.Conflict_Overview-inspector-p2.jpg`
- `tiles/Establishments.Conflict_Overview-admin-p1.jpg`
- `tiles/Establishments.Conflict_Overview-admin-p2.jpg`
- `tiles/Establishments.ContactLink_New-admin.jpg`
- `tiles/Establishments.Establishment_Detail-lead-p1.jpg`
- `tiles/Establishments.Establishment_Detail-lead-p2.jpg`
- `tiles/Establishments.Establishment_Detail-auditor-p1.jpg`
- `tiles/Establishments.Establishment_Detail-auditor-p2.jpg`
- `tiles/Establishments.Establishment_Detail-admin-p1.jpg`
- `tiles/Establishments.Establishment_Detail-admin-p2.jpg`
- `tiles/Establishments.Establishment_Edit-lead-p1.jpg`
- `tiles/Establishments.Establishment_Edit-lead-p2.jpg`
- `tiles/Establishments.Establishment_Overview-inspector-p1.jpg`
- `tiles/Establishments.Establishment_Overview-inspector-p2.jpg`
- `tiles/Establishments.Establishment_Overview-lead-p1.jpg`
- `tiles/Establishments.Establishment_Overview-lead-p2.jpg`
- `tiles/Establishments.Establishment_Overview-legal-p1.jpg`
- `tiles/Establishments.Establishment_Overview-legal-p2.jpg`
- `tiles/Establishments.Establishment_Overview-auditor-p1.jpg`
- `tiles/Establishments.Establishment_Overview-auditor-p2.jpg`
- `tiles/Establishments.Establishment_Overview-admin-p1.jpg`
- `tiles/Establishments.Establishment_Overview-admin-p2.jpg`

## dom-check flags, grouped by check and page (3 groups)

| check | page | widths | roles | visits | e.g. |
|---|---|---|---|---|---|
| pagerFew | Establishments.Conflict_Overview | 390,900,1280 | admin,auditor | 6 | mx-name-conflictGrid 3 rows; mx-name-conflictAdminGrid 3 rows |
| pagerFew | Establishments.Establishment_Detail | 390,900,1280 | admin,auditor,lead | 9 | mx-name-inspectionGrid 3 rows; mx-name-contactGrid 1 rows; mx-name-contactAdminGrid 1 rows |
| pagerFew | Establishments.Establishment_Overview | 390,900,1280 | admin,auditor,inspector,lead,legal | 15 | mx-name-establishmentGrid 3 rows; mx-name-establishmentGrid 4 rows; mx-name-establishmentGrid 7 rows |
