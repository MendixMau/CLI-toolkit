# Verdicts — Establishments

Reviewer: independent review-agent A

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Establishments.Conflict_End
WIREFRAME-MATCH: Establishments.Conflict_End = match
- P3 all: text area shorter than drawn

## Establishments.Conflict_New
WIREFRAME-MATCH: Establishments.Conflict_New = match
- P3 all: text area shorter and intro text smaller than drawn

## Establishments.Conflict_Overview
WIREFRAME-MATCH: Establishments.Conflict_Overview = match
- P3 all: Active shows a red "Yes"; the wireframe has a blue "Active" badge
- P3 1280: code and name are split over two columns, "Establishment" holds only the code, and names and reasons wrap
- P3 inspector 390, 900: the empty-state box has no border or rounded corners, unlike the other cards
- flag pagerFew: false — only the row count "1 to 3 of 3" shows, no paging buttons

## Establishments.ContactLink_New
WIREFRAME-MATCH: Establishments.ContactLink_New = match
- P3 all: title "Add contact" has no establishment code (the line below names it)

## Establishments.Establishment_Detail
WIREFRAME-MATCH: Establishments.Establishment_Detail = match
- P3 1280: "Linked on" stands at the far right of a very wide Contact column
- P3 1280, 900: Address wraps although the row has free space
- P3 390: the rating badge drops to its own line
- P3 390, 900: card labels differ from the column headers (Name / Contact, Type / Inspection type, Rating / Inspection rating)
- flag pagerFew: false — only the row count shows, no paging buttons

## Establishments.Establishment_Edit
WIREFRAME-MATCH: Establishments.Establishment_Edit = match
- P3 all: title "Establishment"; the wireframe says "Change establishment E-006"
- P3 all: chosen combo values are grey like placeholders while text fields are dark
- P3 390: fields sit nearer the right edge of the popup than the left

## Establishments.Establishment_Overview
WIREFRAME-MATCH: Establishments.Establishment_Overview = match
- P3 all: filters have placeholders only, no labels
- P3 900: filters are uneven; the second row has other widths and stops short of the right edge
- P3 1280: no sort icon on Code and District
- flag pagerFew: false — only the row count "1 to N of N" shows, no paging buttons

