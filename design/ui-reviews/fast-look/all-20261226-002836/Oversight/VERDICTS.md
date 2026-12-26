# Verdicts — Oversight

Reviewer: review-agent (independent, did not build)

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Oversight.DailyProcessing
WIREFRAME-MATCH: Oversight.DailyProcessing = match
- P3 1280: the processing date field stretches across the whole card (the result figures appear only after a run and were not captured)

## Oversight.Dashboard
WIREFRAME-MATCH: Oversight.Dashboard = match
- P3 auditor, all widths: the District selector is blank when all districts are shown; no 'All districts' text

## Oversight.Home_Admin
WIREFRAME-MATCH: Oversight.Home_Admin = match

## Oversight.Home_Inspector
WIREFRAME-MATCH: Oversight.Home_Inspector = match
- P3 inspector: 'My inspections' has a Type column and no Rating column, unlike the wireframe

## Oversight.Home_Lead
WIREFRAME-MATCH: Oversight.Home_Lead = match
- P3 lead: 'Inspections to approve' has no Rating column, which the wireframe shows
- P3 390 and 900: empty-state sentences wrap at about half the card width

## Oversight.Home_Legal
WIREFRAME-MATCH: Oversight.Home_Legal = match
- P3 390 and 900: the empty-state sentence wraps at about half the card width

## Oversight.Inspections_Export
WIREFRAME-MATCH: Oversight.Inspections_Export = match

## Oversight.MyEstablishments
WIREFRAME-MATCH: Oversight.MyEstablishments = match
- P3 contact: the empty sections read only 'None.', centred, while headings and rows are left-aligned
- P3 contact: an action in state Open shows an 'Open' badge next to an 'Open' button, two meanings of one word

