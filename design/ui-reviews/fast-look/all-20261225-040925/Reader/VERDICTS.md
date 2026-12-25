# Verdicts — Reader

Reviewer: review-agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Reader.CategoryView
WIREFRAME-MATCH: Reader.CategoryView = match (wireframe WeblogHome.html by PAGE-MAP.tsv; pager is in no shot)
- P3 390: the Search button is taller than its field and starts about 6 px above it

## Reader.EntryView
WIREFRAME-MATCH: Reader.EntryView = match
- P3 1280+390: the entry writes the time zone as "(UTC)", its comments as "UTC"
- P3 1280+390: the heading "Comments" lacks the number that the wireframe shows

## Reader.Home
WIREFRAME-MATCH: Reader.Home = match (pinned entries are in no shot; the wireframe only notes them, it does not draw them)
- P3 1280+390: "Hot weblogs" lists handles (harbourlight), the list above it titles (Harbour Light Notes)
- P3 1280+390: the brand name in the top bar is in the serif type, in the wireframes sans serif (all pages)
- P3 390: the Search button is taller than its field and starts about 6 px above it

## Reader.ScheduledTasks
WIREFRAME-MATCH: Reader.ScheduledTasks = diverges: three cards instead of one table (accepted in docs/improvement-register.md, not a finding)

## Reader.SearchResults
WIREFRAME-MATCH: Reader.SearchResults = match
- P3 390: the Search button is taller than its field and starts about 6 px above it

## Reader.TagView
WIREFRAME-MATCH: Reader.TagView = match (wireframe WeblogHome.html by PAGE-MAP.tsv; pager is in no shot)
- P3 390: the Search button is taller than its field and starts about 6 px above it

## Reader.WeblogHome
WIREFRAME-MATCH: Reader.WeblogHome = match
- P3 1280+390: the links under "Links" are lighter than the other links of the side column
- P3 390: the Search button is taller than its field and starts about 6 px above it
