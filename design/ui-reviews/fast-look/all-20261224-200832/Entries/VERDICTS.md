# Verdicts — Entries

Reviewer: review-agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Entries.Categories
WIREFRAME-MATCH: Entries.Categories = match
- P3 1280: the brand wordmark 'Fernwater' and the 'Your profile' / 'Server administration' links of the wireframe top bar are replaced by a boxed 'Public home' button (shared layout, seen on every page of the module). Fix: once, in the layout: show the brand name as the home link.

## Entries.CategoryEdit
WIREFRAME-MATCH: Entries.CategoryEdit = match
- P3 1280,390: Name is required but has no required mark. Fix: add the ' *' mark to the label.
- P3 1280,390: Description is a one-line box; the wireframe has a multi-line text area. Fix: use a text area of 3 rows.

## Entries.CategoryRemove
WIREFRAME-MATCH: Entries.CategoryRemove = match
- P3 1280,390: the explanation is plain text that sits directly on the 'Move the contents to' label; the wireframe has an info notice with space below. Fix: use the info alert style with 16px bottom margin.
- P3 1280,390: label says 'Move the contents to' while the text above says entries. Fix: 'Move the entries to'.
- P3 390: Remove and Cancel touch the bottom edge of the dialog. Fix: keep 16-24px bottom padding in the dialog body.

## Entries.CommentEdit
WIREFRAME-MATCH: Entries.CommentEdit = match
- P3 1280,390: field label 'Text' where the wireframe and the list say 'Comment'. Fix: label it 'Comment'.

## Entries.Comments
WIREFRAME-MATCH: Entries.Comments = match
- P2 1280: two date formats: the date picker reads m/d/yyyy while the Posted column shows 23 Dec 2026. Fix: set the picker's custom format to 'dd MMM yyyy' (the wireframe's browser-native inputs also read mm/dd/yyyy, so the lead may record this as accepted instead).
- P3 1280: 'Delete' wraps alone to a second line in every row. Fix: widen the action column (take it from the Comment column) or tighten the action gaps so four actions fit on one line.
- P3 1280,390: a larger empty gap between title and filter card than on the sister pages. Fix: hide the empty subtitle when it has no text.

## Entries.Entries
WIREFRAME-MATCH: Entries.Entries = match
- P2 1280: the default value of 'Sort by' is cut to 'Update ti...'. Fix: give the Sort by field a wider column (at least 180px), or turn off its clear button, which also makes no sense on a mandatory choice.
- P2 1280: two date formats: the date picker reads m/d/yyyy while the Published and Updated columns shows 23 Dec 2026. Fix: set the picker's custom format to 'dd MMM yyyy' (the wireframe's browser-native inputs also read mm/dd/yyyy, so the lead may record this as accepted instead).
- P3 1280,390: the Category filter is blank where the wireframe says 'Any'. Fix: set the empty caption to 'Any'.
- P3 1280: header 'Published (weblog time)' wraps to two lines. Fix: widen the column or shorten the caption.
- P3 1280: date labels and boxes sit a few pixels higher than the other filters in the row. Fix: align the filter row on the input baseline.
- P3 390: two dates stand under each other without a label, so published and updated cannot be told apart. Fix: prefix them with 'Published' and 'Updated' in the stacked layout.

## Entries.EntryComments
WIREFRAME-MATCH: Entries.EntryComments = no wireframe
- P2 1280: two date formats: the date picker reads m/d/yyyy while the Posted column shows 23 Dec 2026. Fix: set the picker's custom format to 'dd MMM yyyy' (the wireframe's browser-native inputs also read mm/dd/yyyy, so the lead may record this as accepted instead).
- P3 1280: 'Delete' wraps alone to a second line in every row. Fix: as on Entries.Comments.
- P3 1280,390: the line 'Comments for entry ...' touches the filter card. Fix: 12-16px margin below it.

## Entries.EntryEdit
WIREFRAME-MATCH: Entries.EntryEdit = match
- P2 1280: the address is broken mid-word ('lante / rn-walk-on-the-pier'); flag brokenWords confirmed, both roles. Fix: show the path only ('/p/entry/harbourlight/lantern-walk-on-the-pier') as in the wireframe and use overflow-wrap: break-word instead of word-break: break-all, so it breaks at a hyphen.
- P2 1280: two date formats: the date picker reads m/d/yyyy while 'Last updated' shows 23 Dec 2026. Fix: set the picker's custom format to 'dd MMM yyyy' (the wireframe's browser-native inputs also read mm/dd/yyyy, so the lead may record this as accepted instead).
- P3 1280,390: Title, Text and Category are required but carry no mark, and the text area has no visible 'Text' label. Fix: add the ' *' marks and the label.

## Entries.MediaFileAdd
WIREFRAME-MATCH: Entries.MediaFileAdd = match
- P3 1280,390: the file field has no 'File' label, only the hint 'The file is stored under its own name.'; flag unlabeled confirmed. Fix: show the label 'File' above the field and move the hint below it.
- P3 1280,390: the empty file field shows '...'. Fix: placeholder 'No file chosen'.

## Entries.MediaFileEdit
WIREFRAME-MATCH: Entries.MediaFileEdit = match
- P3 1280,390: the dialog is titled 'Media file'; the wireframe shows the file name. Fix: title it with the file name.
- P3 1280,390: size reads '2745 bytes'; the wireframe uses KB. Fix: show KB from 1024 bytes up.
- P3 1280,390: Name is required but has no required mark. Fix: add ' *' to the label.

## Entries.MediaFiles
WIREFRAME-MATCH: Entries.MediaFiles = match
- P3 1280,390: a stray line is left under the shorter card (timetable.txt), so the tile looks broken. Fix: remove the list-item border and stretch the cards to equal height (height: 100%).
- P3 1280,390: the select box stands on its own line above the file name; the wireframe has them side by side. Fix: put box and name in one flex row.
- P3 1280: 'New folder' and 'Delete selected' float in the middle of their cards after a wide gap. Fix: close the gap or align them right.
- P3 1280,390: the size filter is three fields labelled 'Size', 'Number' and 'Unit'; 'Number' is unclear. Fix: caption it 'Size value' or group the three under 'Size'.

## Entries.SiteComments
WIREFRAME-MATCH: Entries.SiteComments = match
- P2 1280: two date formats: the date picker reads m/d/yyyy while the Posted column shows 23 Dec 2026. Fix: set the picker's custom format to 'dd MMM yyyy' (the wireframe's browser-native inputs also read mm/dd/yyyy, so the lead may record this as accepted instead).
- P3 1280,390: title is 'Comments' with a subtitle touching the filter card; the wireframe title is 'Comments of all weblogs'. Fix: use that title and drop the subtitle.

