# Verdicts — Entries

Reviewer: review-agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Entries.Categories
WIREFRAME-MATCH: Entries.Categories = match
- P3 390: a category without a description leaves an empty line in its row

## Entries.CategoryEdit
WIREFRAME-MATCH: Entries.CategoryEdit = match
- P3 1280+390: Description is a one-line field, the wireframe has a text area

## Entries.CategoryRemove
WIREFRAME-MATCH: Entries.CategoryRemove = match
- P3 1280+390: the explanation is plain text, the wireframe shows it as a blue notice

## Entries.CommentEdit
WIREFRAME-MATCH: Entries.CommentEdit = match

## Entries.Comments
WIREFRAME-MATCH: Entries.Comments = match
- P3 1280: the row actions wrap to two lines with ragged gaps
- P3 1280: the labels of the two date fields in the filter bar sit about 5 px higher than the other labels

## Entries.Entries
WIREFRAME-MATCH: Entries.Entries = match (Newer/Older is in no shot; the 9 entries fit on one page)
- P3 1280: the column head "Updated (UTC)" names the time zone, "Published" does not
- P3 1280: the labels of the two date fields in the filter bar sit about 5 px higher than the other labels

## Entries.EntryComments
WIREFRAME-MATCH: Entries.EntryComments = match (wireframe Comments.html by PAGE-MAP.tsv)
- P3 1280: the row actions wrap to two lines with ragged gaps
- P3 1280: the labels of the two date fields in the filter bar sit about 5 px higher than the other labels
- P3 1280+390: every row repeats the title of the one entry this page is about

## Entries.EntryEdit
WIREFRAME-MATCH: Entries.EntryEdit = match
- P3 1280+390: the text field has no visible label, only the toolbar above it
- P3 limited: no item of the side menu is marked while an existing entry is edited (the menu only has New entry)

## Entries.MediaFileAdd
WIREFRAME-MATCH: Entries.MediaFileAdd = match
- P3 1280+390: extra empty space above the first field of the card
- flag unlabeled: false — the shot shows the visible label "File" above the picker (what a screen reader gets was not tested)

## Entries.MediaFileEdit
WIREFRAME-MATCH: Entries.MediaFileEdit = match

## Entries.MediaFiles
WIREFRAME-MATCH: Entries.MediaFiles = match (Delete folder is hidden for the default folder; no shot of another folder)
- P3 390: the two file cards have different widths
- P3 1280: "Delete selected" stands far right, apart from the other selection actions

## Entries.SiteComments
WIREFRAME-MATCH: Entries.SiteComments = match (weblog is in the link line instead of a column of its own)
- P3 1280+390: the subtitle "All comments of all weblogs" repeats the title
