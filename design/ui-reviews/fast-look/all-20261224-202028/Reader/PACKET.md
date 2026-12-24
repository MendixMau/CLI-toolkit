# Fast-look review packet — Reader

7 of 7 pages shot (every page of the module) at 1280,390, roles admin,admin2,harbourAdmin,author,limited,breadAdmin; capture 2026-12-24T20:20:29 on commit ad5fc03.

## Your job (reviewer: you did not build these pages)

Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |
built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check
each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into
`design/ui-reviews/fast-look/all-20261224-202028/Reader/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report Reader`.
Full-size shots are under `shots/<role>/Reader/` when a tile is too small to judge.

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

## Tiles (15)

- `tiles/Reader.CategoryView-author-p1.jpg` (no wireframe)
- `tiles/Reader.CategoryView-author-p2.jpg` (no wireframe)
- `tiles/Reader.EntryView-author-p1.jpg`
- `tiles/Reader.EntryView-author-p2.jpg`
- `tiles/Reader.Home-admin-p1.jpg`
- `tiles/Reader.Home-admin-p2.jpg`
- `tiles/Reader.ScheduledTasks-admin-p1.jpg`
- `tiles/Reader.ScheduledTasks-admin-p2.jpg`
- `tiles/Reader.ScheduledTasks-admin2-p1.jpg`
- `tiles/Reader.ScheduledTasks-admin2-p2.jpg`
- `tiles/Reader.SearchResults-author.jpg`
- `tiles/Reader.TagView-author-p1.jpg` (no wireframe)
- `tiles/Reader.TagView-author-p2.jpg` (no wireframe)
- `tiles/Reader.WeblogHome-author-p1.jpg`
- `tiles/Reader.WeblogHome-author-p2.jpg`

## dom-check flags, grouped by check and page (2 groups)

| check | page | widths | roles | visits | e.g. |
|---|---|---|---|---|---|
| console | Reader.ScheduledTasks | 390,1280 | admin2 | 2 | Failed to load resource: the server responded with a status of 402 (Payment Required); [Startup] An error occurred while creating a new session. T: Internal ser |
| http | Reader.ScheduledTasks | 390,1280 | admin2 | 2 | 402 /xas/ |
