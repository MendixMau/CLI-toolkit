# Verdicts — Inspections

Reviewer: review-agent (independent, did not build)

Checked on commit 259e69c: the 80 tiles of this capture (21 differ from the aaf92b7 capture and were read again; 59 are pixel-identical to tiles I had already read), plus full-size shots for the roles the tiles group as "(= ...)" where those matter. No dom-check flags.

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Inspections.Action_Contact
WIREFRAME-MATCH: Inspections.Action_Contact = match
- P3 all widths, contact: empty "What was done" and "Last rejection reason" are bare labels with no dash.

## Inspections.Action_Detail
WIREFRAME-MATCH: Inspections.Action_Detail = match
- P3 all widths, lead/inspector/legal/auditor: empty detail fields are bare labels with no dash.

## Inspections.Action_Overview
WIREFRAME-MATCH: Inspections.Action_Overview = match

## Inspections.Checklist_Detail
WIREFRAME-MATCH: Inspections.Checklist_Detail = match

## Inspections.Checklist_Overview
WIREFRAME-MATCH: Inspections.Checklist_Overview = match

## Inspections.Conflict_Declare
WIREFRAME-MATCH: Inspections.Conflict_Declare = match

## Inspections.Conflict_Overview
WIREFRAME-MATCH: Inspections.Conflict_Overview = match
- P3 1280, auditor/inspector/lead/legal: an "Action" column header is shown with never any action in it (only the administrator has End).

## Inspections.Establishment_Detail
WIREFRAME-MATCH: Inspections.Establishment_Detail = match
- P3 all widths, all roles: strip label is "Now" where other detail pages say "Next step"; inspector and legal get the filler "See the inspections below.".
- P3 1280, non-admin roles: empty "Action" column in Business contacts.

## Inspections.Establishment_Overview
WIREFRAME-MATCH: Inspections.Establishment_Overview = match

## Inspections.Extension_Request
WIREFRAME-MATCH: Inspections.Extension_Request = match
- P3 1280/900, contact: date field is much narrower than the other fields and ends mid-dialog.

## Inspections.Inspection_Assign
WIREFRAME-MATCH: Inspections.Inspection_Assign = match

## Inspections.Inspection_Detail
WIREFRAME-MATCH: Inspections.Inspection_Detail = match
- P3 all widths, inspector/lead/legal/auditor: Details sits last, below Penalty; the wireframe draws it before Samples and the corrective actions.

## Inspections.Inspection_Overview
WIREFRAME-MATCH: Inspections.Inspection_Overview = match

## Inspections.Inspection_Plan
WIREFRAME-MATCH: Inspections.Inspection_Plan = match
- P3 1280/900, lead: date field is much narrower than the other fields and ends mid-dialog.

## Inspections.Inspection_Reschedule
WIREFRAME-MATCH: Inspections.Inspection_Reschedule = match
- P3 all widths, lead: title repeats ("Reschedule" then "Reschedule I-0011"); the Assign dialog does the same.
- P3 1280/900, lead: date field is much narrower than the other fields and ends mid-dialog.

## Inspections.Inspection_Result
WIREFRAME-MATCH: Inspections.Inspection_Result = match

## Inspections.LabLog_Overview
WIREFRAME-MATCH: Inspections.LabLog_Overview = match

## Inspections.Penalty_Contact
WIREFRAME-MATCH: Inspections.Penalty_Contact = match
- P3 all widths, contact: on 2026-12-26 Next step still says "Pay it on or before 2026-12-25." (state turns Late only at daily processing).

## Inspections.Penalty_Detail
WIREFRAME-MATCH: Inspections.Penalty_Detail = match
- P3 all widths, lead/legal/auditor: same past-date Next step; Delay factor D is shown as "1 + 0.02 x 7" without its value (1.14); empty "Reason for the adjustment" and "Settled on" are bare labels.

## Inspections.Penalty_Edit
WIREFRAME-MATCH: Inspections.Penalty_Edit = match

## Inspections.Penalty_Overview
WIREFRAME-MATCH: Inspections.Penalty_Overview = match

## Inspections.Penalty_Settle
WIREFRAME-MATCH: Inspections.Penalty_Settle = match
- P3 1280/900, legal: date field is much narrower than the other fields and ends mid-dialog.

## Inspections.Question_Edit
WIREFRAME-MATCH: Inspections.Question_Edit = match
- P3 all widths, admin: dialog titled "Question" with a second heading "Add a question"; Sample_Edit does the same.

## Inspections.Reason_Dialog
WIREFRAME-MATCH: Inspections.Reason_Dialog = match
- P3 all widths, lead: the buttons are the generic "Confirm"/"Cancel" instead of naming the action (wireframe: "Cancel inspection I-0006"/"Keep it").

## Inspections.Sample_Detail
WIREFRAME-MATCH: Inspections.Sample_Detail = match
- P3 all widths, inspector/lead/auditor: empty Result, Measured value and Limit are bare labels with no dash.

## Inspections.Sample_Edit
WIREFRAME-MATCH: Inspections.Sample_Edit = match
- P3 1280/900, inspector: date field is much narrower than the other fields and ends mid-dialog.

