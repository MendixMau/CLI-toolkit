# Fast-look review packet — Weblogs

19 of 19 pages shot (every page of the module) at 1280,390, roles admin,admin2,harbourAdmin,author,limited,breadAdmin; capture 2026-12-24T20:20:29 on commit ad5fc03.

## Your job (reviewer: you did not build these pages)

Read every tile below (one image per page and role: wireframe 1280 | built 1280 on top, wireframe 390 | built 390 |
built 900 below). For each page ask: is it logical, does it look right, does it match the wireframe? Then check
each flag group: confirm it on the tile (a finding) or dismiss it in one line. Write your verdicts into
`design/ui-reviews/fast-look/all-20261224-202028/Weblogs/VERDICTS.md` (the form is already there), then the lead runs `bin/fast-look.sh report Weblogs`.
Full-size shots are under `shots/<role>/Weblogs/` when a tile is too small to judge.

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

## Tiles (37)

- `tiles/Weblogs.BookmarkEdit-harbourAdmin-p1.jpg`
- `tiles/Weblogs.BookmarkEdit-harbourAdmin-p2.jpg`
- `tiles/Weblogs.Bookmarks-harbourAdmin-p1.jpg`
- `tiles/Weblogs.Bookmarks-harbourAdmin-p2.jpg`
- `tiles/Weblogs.BookmarksImport-harbourAdmin-p1.jpg`
- `tiles/Weblogs.BookmarksImport-harbourAdmin-p2.jpg`
- `tiles/Weblogs.FolderEdit-harbourAdmin-p1.jpg`
- `tiles/Weblogs.FolderEdit-harbourAdmin-p2.jpg`
- `tiles/Weblogs.MainMenu-admin.jpg`
- `tiles/Weblogs.Maintenance-harbourAdmin-p1.jpg`
- `tiles/Weblogs.Maintenance-harbourAdmin-p2.jpg`
- `tiles/Weblogs.MemberResign-author-p1.jpg`
- `tiles/Weblogs.MemberResign-author-p2.jpg`
- `tiles/Weblogs.Members-harbourAdmin-p1.jpg`
- `tiles/Weblogs.Members-harbourAdmin-p2.jpg`
- `tiles/Weblogs.MembersInvite-harbourAdmin-p1.jpg`
- `tiles/Weblogs.MembersInvite-harbourAdmin-p2.jpg`
- `tiles/Weblogs.PingTargetEdit-admin-p1.jpg`
- `tiles/Weblogs.PingTargetEdit-admin-p2.jpg`
- `tiles/Weblogs.PingTargets-admin-p1.jpg`
- `tiles/Weblogs.PingTargets-admin-p2.jpg`
- `tiles/Weblogs.Pings-harbourAdmin-p1.jpg`
- `tiles/Weblogs.Pings-harbourAdmin-p2.jpg`
- `tiles/Weblogs.StylesheetEdit-breadAdmin-p1.jpg`
- `tiles/Weblogs.StylesheetEdit-breadAdmin-p2.jpg`
- `tiles/Weblogs.TemplateEdit-breadAdmin-p1.jpg`
- `tiles/Weblogs.TemplateEdit-breadAdmin-p2.jpg`
- `tiles/Weblogs.Templates-breadAdmin-p1.jpg`
- `tiles/Weblogs.Templates-breadAdmin-p2.jpg`
- `tiles/Weblogs.ThemeEdit-harbourAdmin-p1.jpg`
- `tiles/Weblogs.ThemeEdit-harbourAdmin-p2.jpg`
- `tiles/Weblogs.WeblogCreate-admin-p1.jpg`
- `tiles/Weblogs.WeblogCreate-admin-p2.jpg`
- `tiles/Weblogs.WeblogRemove-harbourAdmin-p1.jpg`
- `tiles/Weblogs.WeblogRemove-harbourAdmin-p2.jpg`
- `tiles/Weblogs.WeblogSettings-harbourAdmin-p1.jpg`
- `tiles/Weblogs.WeblogSettings-harbourAdmin-p2.jpg`

## dom-check flags, grouped by check and page (3 groups)

| check | page | widths | roles | visits | e.g. |
|---|---|---|---|---|---|
| console | Weblogs.PingTargets | 390,1280 | admin2 | 2 | Failed to load resource: the server responded with a status of 402 (Payment Required); [Startup] An error occurred while creating a new session. T: Internal ser |
| http | Weblogs.PingTargets | 390,1280 | admin2 | 2 | 402 /xas/ |
| unlabeled | Weblogs.BookmarksImport | 390,1280 | harbourAdmin | 2 | mx-name-opmlFileInput |
