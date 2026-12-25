# Module Brief — Oversight
- **Dependency order:** 3 (depends on: Core, Inspections) · **Build status:** in progress
- **Pointers:** BRD F006 · plan rows 20-27 · access: the plan's role-to-access table · screens: design/interaction-model.md (the six start pages) · tests: TEST-PLAN.md T-18 to T-22
- **Write route:** none — every element goes through `apply`

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Processing date | required, today to 60 days ahead (BR-40) | message on the page |
| Export range | from not after to | message in the dialog |
| Dashboard district | auditor only; empty means all | — |

## Golden-path data effects
| Action | Creates or changes | Associations that MUST be set |
|---|---|---|
| Daily run | states, surcharges, inspections, audit lines, four counts | Inspection_Establishment |
| Export | a file document that is offered for download, audit line | — |
| Start of an empty app | all demo records of sources/README.md | every association of the demo tables |

## Open business questions
None.

## Document folder plan
| Document | Folder |
|---|---|
| Home_*, MyEstablishments, Establishment_Detail | Start |
| Dashboard, DS_Dashboard | Dashboard |
| DailyProcessing, ACT_Daily_Run | Daily |
| Export | Export |
| ASU_*, SUB_Demo_* | DemoData |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| r21-demo-data | the plan row of r21-demo-data | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r22-daily | the plan row of r22-daily | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r23-dashboard | the plan row of r23-dashboard | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r24-start-pages | the plan row of r24-start-pages | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |
| r25-export | the plan row of r25-export | the entities of the row; Core.SUB_Lock, Core.SUB_Audit | the first flow of the module | plan row |

## Ready-check
- [x] Every pointer resolves
- [x] Every attribute and action has a validation row, every integration call its error-path rows
- [x] Every create or change action has a golden-path row naming its associations
- [x] No open business question blocks this module
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps cover every document
