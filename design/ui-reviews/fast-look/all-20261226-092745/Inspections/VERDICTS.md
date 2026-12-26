# Verdicts — Inspections

Reviewer: independent review-agent A

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Inspections.Action_Detail
WIREFRAME-MATCH: Inspections.Action_Detail = match
- P3 all: the help sentence "More time can be asked once..." is glued to the labels under it, and it stays after the one request was made
- P3 all: stray hairline at the bottom of the Extension request card
- P3 all: Decision reason reads "none" on a Pending request; the wireframe says "none yet"
- P3 all: A-0003 was due 24 Dec and is still Open with a Pending request on 26 Dec; check that the daily run has happened since

## Inspections.Action_Overview
WIREFRAME-MATCH: Inspections.Action_Overview = match
- P3 1280: equal-width columns wrap every description over 2 lines while Severity and State have room to spare
- P3 all: the filter has a placeholder only, no label above it
- P3 1280: no sort icon on Number and Establishment
- flag pagerFew: false — only the row count "1 to N of N" shows, no paging buttons

## Inspections.Action_Reason
WIREFRAME-MATCH: Inspections.Action_Reason = match
- P3 all: generic title "Give a reason"; the wireframe names the act and the number ("Reject the report on A-0004")
- P3 all: the second button says "Back"; the wireframe and the other action popups say "Cancel"
- P3 all: text area shorter than drawn

## Inspections.Action_Report
WIREFRAME-MATCH: Inspections.Action_Report = match
- P3 all: title has no action number (it is in the line below); text area shorter than drawn

## Inspections.Extension_New
WIREFRAME-MATCH: Inspections.Extension_New = match
- P3 all: title has no action number; text area shorter than drawn
- P3 390: fields sit nearer the right edge of the popup than the left

## Inspections.Inspection_Assign
WIREFRAME-MATCH: Inspections.Inspection_Assign = match
- P3 all: title has no inspection number
- P3 all: the help says "Leave empty to take the inspector off" but the empty choice is called "Nobody"

## Inspections.Inspection_Detail
WIREFRAME-MATCH: Inspections.Inspection_Detail = match
- P3 all: extra Corrective actions card above Samples, not in the wireframe, pushes Samples and Score down
- P3 inspector: "Take sample" sits below the sample list; the wireframe has it above
- P3 auditor: stray hairline at the bottom of the Checklist and Samples cards
- P3 390: larger gap than elsewhere between the badge and the Next step panel

## Inspections.Inspection_Overview
WIREFRAME-MATCH: Inspections.Inspection_Overview = match
- P3 1280: establishment and inspector names wrap over 2 to 3 lines because all columns are equally wide
- P3 all: filters have placeholders only, no labels
- P3 900: the fourth filter drops alone to a second row with another width
- P3 1280: no sort icon on Number, Establishment and Inspector, and nothing shows that the list is ordered by number
- P3 all: an inspection without an inspector (I-0005) shows an empty cell instead of "Nobody"
- flag pagerFew: false — only the row count "1 to N of N" shows, no paging buttons

## Inspections.Inspection_Plan
WIREFRAME-MATCH: Inspections.Inspection_Plan = match
- P3 390: fields sit nearer the right edge of the popup than the left

## Inspections.Inspection_Reason
WIREFRAME-MATCH: Inspections.Inspection_Reason = match
- P3 all: generic title "Give a reason"; the wireframe says "Cancel inspection I-0008"; text area shorter than drawn

## Inspections.Inspection_Reschedule
WIREFRAME-MATCH: Inspections.Inspection_Reschedule = match
- P3 all: title "Change the planned date" has no inspection number
- P3 390: field and date button sit nearer the right edge of the popup than the left

## Inspections.MyEstablishments
WIREFRAME-MATCH: Inspections.MyEstablishments = match
- P3 all: a solid "Open action" button on every row, also Reported ones where the contact has nothing to do, so no row stands out
- P3 all: no divider between action rows; stray hairline at the card bottom
- P3 all: penalty P-0003 was due 25 Dec and shows Approved, EUR 2,437, without surcharge on 26 Dec; check that the daily run has happened since (wrong data only if it has)

## Inspections.MyInspection
WIREFRAME-MATCH: Inspections.MyInspection = match
- P3 all: the remark under "Seen during the visit" is larger and darker than drawn
- P3 all: stray hairlines at the card bottoms; help sentence tight above the first row

