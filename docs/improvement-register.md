# Improvement register

One row per finding of a review, look or lint pass; the detail is in the source named.

| Date | Module/Cluster | Source pass | Defect class | Severity | Finding | Disposition |
|---|---|---|---|---|---|---|
| 2026-12-25 | Inspections | spec review | other | P1 | Cancelling an inspection cancelled a sample that was being handed in | fixed b542db4 |
| 2026-12-25 | Inspections | spec review | other | P2 | Second request id for one sample after a stop during the first hand-in | fixed b542db4 |
| 2026-12-25 | Inspections | spec review | access-rule-gap | P2 | Administrators could read results in the laboratory log | fixed b542db4 |
| 2026-12-25 | Inspections | spec review | swallowed-error | P2 | One event with over-long values blocked every later result | fixed b542db4; an event whose value has the wrong JSON type still fails the whole fetch, see FINDINGS.md |
| 2026-12-25 | Inspections | journey T-14 | other | P2 | A button stayed after the request was made | fixed b542db4 |
| 2026-12-25 | all | race T-16 | other | P2 | A reload left the detail page; the menu marked the wrong item | fixed b542db4 |
| 2026-12-25 | Core | spec walk | access-rule-gap | P2 | Auditors could not read settings and holidays | fixed b542db4 |
| 2026-12-25 | design | prototype look | dead-wiring | P1 | Five actions had no button in the wireframes (the app had them) | fixed as CR-2 |
| 2026-12-25 | all | lint | other | P3 | Naming advice (ENUM_ prefix, page suffixes) and flows without an annotation | not done: names are used by design, tests and documents; no effect for users |
| 2026-12-25 | all | module looks (ui-review-*-fast-2026-12-25.html) | other | P2 | Lists cut off below 1100 px, popup buttons cut off at 390, row buttons clipped, two unclear dates and amounts | fixed 48b9737, 5197374 |
| 2026-12-26 | Inspections | independent tester A | swallowed-error | P1 | A remark typed just before Submit was lost with a technical error | fixed 588c31f, T-09 "a remark typed just before Submit is kept" |
| 2026-12-26 | Inspections, Oversight | independent tester A | other | P2 | Own proposal listed as "to approve"; next step ignored a waiting sample | fixed 588c31f |
| 2026-12-26 | Core | final-look-2026-12-26.html | other | P2 | Establishment type choices ran off a phone screen | fixed 4efb979 |
| 2026-12-26 | Inspections | final-look-2026-12-26.html | other | P2 | Checklist versions did not look like links | fixed 4efb979 |
| 2026-12-26 | Oversight | pre-judge | missing-empty-state | P3 | Two lists of the business contact said only "None." | fixed with f18 |
| 2026-12-26 | all | final-look-2026-12-26.html | other | P3 | 26 polish remarks: two headings in some popups, labels without a value, an empty Action column for roles without the action, holidays oldest first, labels beside the fields on the sign-in page, others in the report | open, no task is harder for them |
