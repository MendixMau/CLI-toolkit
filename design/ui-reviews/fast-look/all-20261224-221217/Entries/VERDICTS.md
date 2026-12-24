# Verdicts — Entries

Reviewer: independent review agent (did not build this app; earlier verdicts not read)

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Entries.Categories
WIREFRAME-MATCH: Entries.Categories = match
- P3 390: a category without a description leaves an empty line between its name and Edit, Remove

## Entries.CategoryEdit
WIREFRAME-MATCH: Entries.CategoryEdit = match
- P3 1280, 390: Description is a one-line field; the wireframe has a text area

## Entries.CategoryRemove
WIREFRAME-MATCH: Entries.CategoryRemove = match
- P3 1280, 390: the message that the category is in use is a plain sentence, not the blue notice of the wireframe

## Entries.CommentEdit
WIREFRAME-MATCH: Entries.CommentEdit = match

## Entries.Comments
WIREFRAME-MATCH: Entries.Comments = match
- P3 1280, 390: an empty line under the title leaves a gap of about 60 px above the filter
- P3 1280: From and Up to stand a few pixels higher than Text and State, and the calendar buttons higher than their fields
- P3 1280: Delete ends about 8 px from the edge of the card in rows of approved comments; the other tables keep 16 px or more

## Entries.Entries
WIREFRAME-MATCH: Entries.Entries = match
- P3 1280: Published from and Published up to stand a few pixels higher than the other filter fields
- P3 390: a scheduled entry reads "Published 07 Jan 2027", a date in the future

## Entries.EntryComments
WIREFRAME-MATCH: Entries.EntryComments = no wireframe
- P3 1280: same uneven filter fields and same tight Delete as on Comments

## Entries.EntryEdit
WIREFRAME-MATCH: Entries.EntryEdit = match
- P3 1280, 390: the text field has no label and no required mark, while Title has both and the wireframe labels it Text *
- P3 1280, 390: the time field is labelled only "at" and gives no example of the format

## Entries.MediaFileAdd
WIREFRAME-MATCH: Entries.MediaFileAdd = match
- flag unlabeled: false — the label "File" stands visibly above the field at both widths (whether it is tied to the input for a screen reader cannot be seen on a shot)
- P3 1280, 390: the empty file field shows only "..."; the card has more space above its first field than the other forms

## Entries.MediaFileEdit
WIREFRAME-MATCH: Entries.MediaFileEdit = match

## Entries.MediaFiles
WIREFRAME-MATCH: Entries.MediaFiles = match
- P3 1280, 390: the two file cards have different widths, and the text file is pictured with the word "plain"
- P3 1280: Delete selected floats in the middle of its bar, far from Move selected

## Entries.SiteComments
WIREFRAME-MATCH: Entries.SiteComments = match
- P3 1280, 390: the line "All comments of all weblogs" repeats the title
- P3 1280: From and Up to stand a few pixels higher than Text and State

