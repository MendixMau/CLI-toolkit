# Improvement register

One row per finding of a review pass; append only.

| Date | Module/Cluster | Source pass | Defect class | Severity | Finding | Disposition |
|---|---|---|---|---|---|---|
| 2026-12-24 | Prototype | prototype-look | other | P1 | Buttons of every state and role were drawn at once | fixed same session |
| 2026-12-24 | Prototype | prototype-look | other | P2 | Control borders under 3:1, small buttons 36 px | fixed same session |
| 2026-12-24 | Prototype | prototype-look | other | P2 | Sample dates of A-0003 and its extension do not match the demo data | accepted: prototype only, the app loads the demo data by rule |
| 2026-12-24 | Prototype | prototype-look | other | P3 | The prototype bar covers a page title; chevrons on fields that are radio buttons | accepted: prototype only |
| 2026-12-24 | Core | look | other | P2 | Date entry showed m/d/yyyy | fixed same session |
| 2026-12-24 | Core | look | unstyled-page | P3 | Pop-up content touched the window edge | fixed same session |
| 2026-12-24 | Inspections | journey T-02 | other | P1 | A detail page showed the old record after somebody else's change | fixed same session |
| 2026-12-24 | Inspections | rules review | access-rule-gap | P1 | The next-step text told inspectors and contacts of a Draft or Proposed penalty | fixed same session |
| 2026-12-24 | Inspections | rules review | other | P1 | A second Hand in press after a rejection made a second call | fixed same session |
| 2026-12-24 | Core | rules review | other | P2 | Establishments list had no district filter | fixed same session |
| 2026-12-24 | Inspections | rules review | swallowed-error | P2 | Removing a checklist question could not notice somebody else's change | fixed same session |
| 2026-12-24 | Core | look round 1 | unstyled-page | P2 | Tables cut off at 390 px: states and buttons out of view (all modules) | fixed same session: rows drawn as cards |
| 2026-12-24 | Core | look round 1 | other | P2 | Date fields read yyyy-mm-dd, shown dates 24 Dec 2026 | accepted: PROJECT.md stage 5 |
| 2026-12-24 | Core | look round 1 | other | P2 | "Number" heading under its sort icon in the audit trail | fixed same session |
| 2026-12-24 | Enforcement | look round 1 | other | P2 | Extension requests on the Start page without the establishment | fixed same session |
| 2026-12-24 | Enforcement | own look | vocabulary-mismatch | P2 | A sentence read "a Home-second approval" | fixed same session |
| 2026-12-24 | Core | look round 2 | unstyled-page | P2 | Phone cards of inspections and penalties inside other pages had no headings | fixed same session |
| 2026-12-24 | Inspections | look round 2 | other | P2 | The extension pop-up had no heading | fixed same session |
| 2026-12-24 | Core | integrity pack | other | P2 | A create form sent again made a second record | fixed same session: one opened form makes one record |
| 2026-12-24 | Enforcement | integrity pack | other | P2 | Cancelling a draft penalty had no journey | fixed same session: T-30 |
| 2026-12-24 | All | design check | reuse-gap | P3 | 29 of 39 design classes are not in the app under their own name | accepted: each has a counterpart, docs/design-reaches-app.md |
| 2026-12-24 | All | final look | other | P3 | 32 polish points: row numbers not drawn as links, plain-text ratings, wrapped headings, badge colours | accepted for this release; listed in design/ui-reviews/final-look-2026-12-24.html |
| 2026-12-24 | Core | pre-judge tester | vocabulary-mismatch | P3 | An empty list read "No Inspection_View-penalty."; a draft penalty with a motivation still asked for one | fixed same session |
| 2026-12-24 | Enforcement | journey T-35 | other | P2 | The district list of the dashboard offered only the chosen district | fixed same session |
| 2026-12-24 | Inspections | judge J-01 | other | P2 | Reasons accept 2000 characters, the specification allows 200 | open: found at the time limit |
| 2026-12-24 | Core | judge J-02 | other | P2 | District filter on a second line at 1280 px | open |
| 2026-12-24 | All | judge J-03 | other | P2 | Amounts without a thousands separator | decision in PROJECT.md, a person confirms |
| 2026-12-24 | Core | judge J-04 | other | P2 | No index on four filtered attributes | open |
| 2026-12-24 | Enforcement | judge J-05, J-06 | other | P2 | Retrieve in the loop of the export, commit in the loop of daily processing | accepted: docs/progress/FINDINGS.md |
| 2026-12-24 | All | judge J-07 to J-09 | other | P3 | Empty starter module, date entry format, no security headers | open |
