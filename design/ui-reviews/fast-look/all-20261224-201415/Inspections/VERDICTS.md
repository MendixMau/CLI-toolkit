# Verdicts — Inspections

Reviewer: independent review agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Inspections.Action_Overview
WIREFRAME-MATCH: Inspections.Action_Overview = match

## Inspections.Action_View
WIREFRAME-MATCH: Inspections.Action_View = match
- P3 1280 and 390: wireframe shows Establishment and Inspection as fields in the card; built gives them only in the subtitle (empty notes are hidden by design; the captures show no action pending, so Report done, Verify, Reject and the extension card were not seen here)

## Inspections.Checklist_Overview
WIREFRAME-MATCH: Inspections.Checklist_Overview = match
- P3 1280 and 390: Draft badge is grey, wireframe draws it amber
- P3 1280 and 390, admin, auditor: the Active version has no "Activated on" date and no "Last edited by"; the wireframe shows both

## Inspections.Checklist_View
WIREFRAME-MATCH: Inspections.Checklist_View = match
- P3 1280: Points values are right-aligned under a left-aligned heading

## Inspections.Extension_Ask
WIREFRAME-MATCH: Inspections.Extension_Ask = match

## Inspections.Inspection_Overview
WIREFRAME-MATCH: Inspections.Inspection_Overview = match
- P3 1280: the Plan inspection button sits higher than the Planned from/to fields and Export CSV (celia)
- P3 1280: Inspector heading touches its sort icon and inspector names wrap to two lines
- P3 1280 and 390: unassigned inspector is blank (I-0005), wireframe says "Not assigned"
- flag narrowText: false — at 1280 "Number" and "Inspector" are shown in full; only tight against the sort icon (P3 above).

## Inspections.Inspection_Plan
WIREFRAME-MATCH: Inspections.Inspection_Plan = match
- P3 1280 and 390: confirm button reads "Save", wireframe "Plan"
- flag badDate: false — yyyy-mm-dd in a date entry field is the accepted stage-5 decision in PROJECT.md.

## Inspections.Inspection_View
WIREFRAME-MATCH: Inspections.Inspection_View = match
- P3 1280 and 390: Details shows Inspection date before Planned date and its two rows are tight; on 390 the order interleaves the columns (Approved on before Planned date)

## Inspections.LabLog_Overview
WIREFRAME-MATCH: Inspections.LabLog_Overview = match

## Inspections.MyEstablishments
WIREFRAME-MATCH: Inspections.MyEstablishments = diverges: actions, results and penalties are tappable lists, the wireframe draws tables (same content)
- P3 1280 and 390: Rating is plain text, wireframe shows a badge

## Inspections.Question_Edit
WIREFRAME-MATCH: Inspections.Question_Edit = match

## Inspections.Reason_Popup
WIREFRAME-MATCH: Inspections.Reason_Popup = match

## Inspections.Sample_Edit
WIREFRAME-MATCH: Inspections.Sample_Edit = match
- P3 1280 and 390: test options are upper case (SALMONELLA, LISTERIA, HISTAMINE), wireframe writes Listeria
- flag badDate: false — yyyy-mm-dd in a date entry field is the accepted stage-5 decision in PROJECT.md.

## Inspections.Sample_View
WIREFRAME-MATCH: Inspections.Sample_View = match
- P3 1280 and 390: Test reads "LISTERIA" in upper case
- P3 1280 and 390: a technical "Request id" field (demo-request-S-0002) is shown; the wireframe has none
