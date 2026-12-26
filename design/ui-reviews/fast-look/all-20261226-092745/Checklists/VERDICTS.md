# Verdicts — Checklists

Reviewer: independent review-agent B

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Checklists.Checklist_Detail
WIREFRAME-MATCH: Checklists.Checklist_Detail = match
- P3 1280: the question text wraps in a narrow column while Severity has wide empty space
- P3 1280: Order numbers are left-aligned (right-aligned in the wireframe)
- P3 all: the activation hint says "The active version" without its number, which the wireframe names
- P3 all: pager text under a one-page list of 9 rows (flag pagerFew confirmed)

## Checklists.Checklist_Overview
WIREFRAME-MATCH: Checklists.Checklist_Overview = match
- P3 all: pager text under a one-page list of 3 rows (flag pagerFew confirmed)

## Checklists.Question_Edit
WIREFRAME-MATCH: Checklists.Question_Edit = match
- P3 all: the title is only "Question"; it does not say whether you add or change one

