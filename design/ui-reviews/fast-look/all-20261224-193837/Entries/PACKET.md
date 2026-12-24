# Fast-look review packet — Entries

12 of 12 pages shot (every page of the module) at 1280,390, roles admin,admin2,harbourAdmin,author,limited,breadAdmin; capture 2026-12-24T19:38:41 on commit c560256 (MODEL UNCOMMITTED).

## Your job (reviewer: you did not build these pages)

Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |
built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check
each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into
`design/ui-reviews/fast-look/all-20261224-193837/Entries/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report Entries`.
Full-size shots are under `shots/<role>/Entries/` when a tile is too small to judge.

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

- `tiles/Entries.Categories-harbourAdmin-p1.jpg`
- `tiles/Entries.Categories-harbourAdmin-p2.jpg`
- `tiles/Entries.CategoryEdit-harbourAdmin-p1.jpg`
- `tiles/Entries.CategoryEdit-harbourAdmin-p2.jpg`
- `tiles/Entries.CategoryRemove-harbourAdmin-p1.jpg`
- `tiles/Entries.CategoryRemove-harbourAdmin-p2.jpg`
- `tiles/Entries.CommentEdit-harbourAdmin-p1.jpg`
- `tiles/Entries.CommentEdit-harbourAdmin-p2.jpg`
- `tiles/Entries.Comments-harbourAdmin-p1.jpg`
- `tiles/Entries.Comments-harbourAdmin-p2.jpg`
- `tiles/Entries.Entries-author-p1.jpg`
- `tiles/Entries.Entries-author-p2.jpg`
- `tiles/Entries.EntryComments-harbourAdmin-p1.jpg` (no wireframe)
- `tiles/Entries.EntryComments-harbourAdmin-p2.jpg` (no wireframe)
- `tiles/Entries.EntryEdit-harbourAdmin-p1.jpg`
- `tiles/Entries.EntryEdit-harbourAdmin-p2.jpg`
- `tiles/Entries.EntryEdit-limited-p1.jpg`
- `tiles/Entries.EntryEdit-limited-p2.jpg`
- `tiles/Entries.MediaFileAdd-harbourAdmin-p1.jpg`
- `tiles/Entries.MediaFileAdd-harbourAdmin-p2.jpg`
- `tiles/Entries.MediaFileEdit-harbourAdmin-p1.jpg`
- `tiles/Entries.MediaFileEdit-harbourAdmin-p2.jpg`
- `tiles/Entries.MediaFiles-harbourAdmin-p1.jpg`
- `tiles/Entries.MediaFiles-harbourAdmin-p2.jpg`
- `tiles/Entries.SiteComments-admin-p1.jpg`
- `tiles/Entries.SiteComments-admin-p2.jpg`

## dom-check flags, grouped by check and page (2 groups)

| check | page | widths | roles | visits | e.g. |
|---|---|---|---|---|---|
| brokenWords | Entries.EntryEdit | 1280 | harbourAdmin,limited | 2 | lantern |
| unlabeled | Entries.MediaFileAdd | 390,1280 | harbourAdmin | 2 | mx-name-fileInput |
