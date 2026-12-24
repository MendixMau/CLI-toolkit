# Verdicts — Enforcement

Reviewer: independent review agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Enforcement.DailyProcessing
WIREFRAME-MATCH: Enforcement.DailyProcessing = match
- flag badDate: false — yyyy-mm-dd in the date entry field is the accepted stage-5 decision

## Enforcement.Dashboard
WIREFRAME-MATCH: Enforcement.Dashboard = diverges: "Inspections per state" and "Establishments per rating" are bare headings with tiles, not card panels
- P3 1280 and 390, celia and selma: the two tile sections are not wrapped in cards as the wireframe draws them

## Enforcement.Home
WIREFRAME-MATCH: Enforcement.Home = match
- P3 1280 and 390, all list roles: rows open on click but the number is plain text; the wireframe draws it as a link, so nothing shows the row can be opened
- P3 1280 and 390, celia: "Submitted (UTC)" shows time with seconds (23 Dec 2026 15:00:00); the wireframe shows the date only
- flag narrowText: false — "Requested deadline" wraps between the two words and is fully readable (shots/celia/Enforcement/Home-1280.png)

## Enforcement.Penalty_Edit
WIREFRAME-MATCH: Enforcement.Penalty_Edit = match

## Enforcement.Penalty_Overview
WIREFRAME-MATCH: Enforcement.Penalty_Overview = match
- P3 1280 and 390, all roles: the number is plain text although the row opens the penalty; the wireframe draws it as a link

## Enforcement.Penalty_Settle
WIREFRAME-MATCH: Enforcement.Penalty_Settle = match
- flag badDate: false — yyyy-mm-dd in the date entry field is the accepted stage-5 decision

## Enforcement.Penalty_View
WIREFRAME-MATCH: Enforcement.Penalty_View = diverges: title is "Penalty P-000n" with the establishment in the subtitle; amount and due fields sit in an extra untitled card above Calculation; Motivation is inside "People and dates", not its own card
- P3 1280 and 390, celia, fenna, selma: card layout and title differ from the wireframe as above; no information is missing
- P3 1280 and 390, celia: the "To be paid by" banner has no detail line and leaves an empty band under the heading
- P3 1280 and 390, selma (auditor): the draft banner says "A motivation is needed before it can be proposed", an instruction to a reader who cannot act
- P3 1280 and 390, fenna and selma: the formula writes the size factor as 1.50, the field below as 1.5
