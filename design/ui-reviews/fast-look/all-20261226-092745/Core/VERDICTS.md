# Verdicts — Core

Reviewer: independent review-agent B

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Core.Administration
WIREFRAME-MATCH: Core.Administration = match
- P3 all: pager text under a one-page list of 2 rows (flag pagerFew confirmed)
- P3 1280: the setting label "Automatic synchronisation" wraps to two lines in the settings card
- P3 all (app-wide menu): menu order differs from the wireframes on several pages

## Core.AuditTrail
WIREFRAME-MATCH: Core.AuditTrail = match
- P3 1280 auditor: the Detail column is still narrow; text wraps to three lines and the record number splits at its hyphen ("I-" / "0004"). Was P2: now at most three lines instead of five and nothing clipped
- P3 all: event and states are plain text; the wireframe has state badges
- P3 all: filters have only placeholders; the wireframe has visible labels above them
- P3 all: pager text under a one-page list of 1 to 3 rows (flag pagerFew confirmed)

## Core.Holiday_New
WIREFRAME-MATCH: Core.Holiday_New = match

## Core.Home
WIREFRAME-MATCH: Core.Home = match
- P3 inspector, lead, legal: a divider line stays under the last (often only) row of each card

## Core.Settings_Edit
WIREFRAME-MATCH: Core.Settings_Edit = match
- P3 all: the threshold shows as 1000, the read view behind it as 1,000
- P3 all: automatic synchronisation is Yes/No here but "Off" in the read view

