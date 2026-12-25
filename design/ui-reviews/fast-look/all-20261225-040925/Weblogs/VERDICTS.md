# Verdicts — Weblogs

Reviewer: review-agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Weblogs.BookmarkEdit
WIREFRAME-MATCH: Weblogs.BookmarkEdit = match

## Weblogs.Bookmarks
WIREFRAME-MATCH: Weblogs.Bookmarks = match (blogroll is chosen by a row of links instead of a combo box with Filter; Rename and Delete blogroll are hidden for the default blogroll, no shot of another blogroll)
- P3 1280: the label "Move selected to" is above its combo box, so the selection bar reads out of order after "Delete selected"

## Weblogs.BookmarksImport
WIREFRAME-MATCH: Weblogs.BookmarksImport = match
- P3 1280+390: the empty file picker shows only "..." as its hint
- flag unlabeled: false — the shot shows the visible label "OPML file" above the picker (what a screen reader gets was not tested)

## Weblogs.FolderEdit
WIREFRAME-MATCH: Weblogs.FolderEdit = match

## Weblogs.MainMenu
WIREFRAME-MATCH: Weblogs.MainMenu = match (invitation notice on the guest shots MainMenu-invited-1280/-390; the empty state for a user without a weblog has a sentence and a create button)
- P3 390: "Decline" of the invitation wraps to a line of its own, slightly indented against the text
- P3 390: the address line of the weblog breaks right after the dash

## Weblogs.Maintenance
WIREFRAME-MATCH: Weblogs.Maintenance = match

## Weblogs.MemberResign
WIREFRAME-MATCH: Weblogs.MemberResign = match
- P3 1280+390: the text names the weblog only by its handle, not by its title

## Weblogs.Members
WIREFRAME-MATCH: Weblogs.Members = match
- P3 390: the radio button "Remove" wraps to a second line

## Weblogs.MembersInvite
WIREFRAME-MATCH: Weblogs.MembersInvite = match
- P3 1280+390: the last user of the scroll list is cut in half by the edge of the list

## Weblogs.PingTargetEdit
WIREFRAME-MATCH: Weblogs.PingTargetEdit = match

## Weblogs.PingTargets
WIREFRAME-MATCH: Weblogs.PingTargets = match
- P3 1280: the column head "Automatic for new weblogs" wraps to two lines

## Weblogs.Pings
WIREFRAME-MATCH: Weblogs.Pings = match

## Weblogs.StylesheetEdit
WIREFRAME-MATCH: Weblogs.StylesheetEdit = match (only Save in the shot; "Revert to the theme" and "Delete my stylesheet" are in no shot, weblog has a custom theme)

## Weblogs.TemplateEdit
WIREFRAME-MATCH: Weblogs.TemplateEdit = match (required template: only Content; the fields of a custom template are in no shot)

## Weblogs.Templates
WIREFRAME-MATCH: Weblogs.Templates = match
- P3 390: uneven line distance inside a row, a wide gap between action and description

## Weblogs.ThemeEdit
WIREFRAME-MATCH: Weblogs.ThemeEdit = match (combo box instead of radio buttons; the import check box is in no shot, state: custom theme)
- P3 1280+390: the descriptions of the two themes run on in one text

## Weblogs.WeblogCreate
WIREFRAME-MATCH: Weblogs.WeblogCreate = match

## Weblogs.WeblogRemove
WIREFRAME-MATCH: Weblogs.WeblogRemove = match

## Weblogs.WeblogSettings
WIREFRAME-MATCH: Weblogs.WeblogSettings = match (one card split into titled cards)
