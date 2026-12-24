# Verdicts — Core

Reviewer: independent review agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Core.Admin_Settings
WIREFRAME-MATCH: Core.Admin_Settings = match
- P3 1280 admin, auditor: "Second approval from (EUR)" wraps to two lines while the other three rate labels do not.

## Core.Audit_Overview
WIREFRAME-MATCH: Core.Audit_Overview = match
- P3 1280 auditor, admin: the "Number" heading is complete but touches its sort icon with no gap.
- P3 1280 auditor, admin: narrow Record and Event columns wrap "Demo data loaded" onto three lines while Time, User and Detail have spare width.
- P3 both widths: filter order is number, kind, user; the wireframe has kind, number, user.
- flag narrowText: false — "Record" and "Number" are shown in full at 1280 (only the tight "Number" heading, P3 above).

## Core.Conflict_Declare
WIREFRAME-MATCH: Core.Conflict_Declare = match

## Core.Conflict_End
WIREFRAME-MATCH: Core.Conflict_End = match

## Core.Conflict_Overview
WIREFRAME-MATCH: Core.Conflict_Overview = match
- P3 both widths: State "Active" is plain text; the wireframe shows a coloured badge.
- P3 1280 admin, auditor: Since dates and user names wrap onto two lines.

## Core.ContactLink_Edit
WIREFRAME-MATCH: Core.ContactLink_Edit = match

## Core.Establishment_Edit
WIREFRAME-MATCH: Core.Establishment_Edit = match

## Core.Establishment_Overview
WIREFRAME-MATCH: Core.Establishment_Overview = diverges: Code is plain text, not a link; three more filters beside the search box
- P3 both widths: Code is not a link as in the wireframe, so nothing shows that a row opens the establishment (row click not verifiable from a shot).
- P3 1280: the District filter wraps alone onto a second row.
- P3 both widths: "Not rated" is plain text; the wireframe shows a grey badge like the other ratings.

## Core.Establishment_View
WIREFRAME-MATCH: Core.Establishment_View = diverges: inspection numbers are not links; District is in the facts card, not in the subtitle
- P3 1280: the sixth fact, Next due date, wraps alone onto a second row of the facts card.
- P3 both widths: the inspection number is plain text; the wireframe shows a link.

## Core.Holiday_Overview
WIREFRAME-MATCH: Core.Holiday_Overview = match
