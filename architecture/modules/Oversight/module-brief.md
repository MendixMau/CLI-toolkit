# Module Brief — Oversight

- **Dependency order:** 7 (depends on: Core, Establishments, Checklists, Inspections, Laboratory, Penalties) · **Build status:** built, checked against the model 2026-12-26
- **Pointers:** BRD F009 · plan rows 13, 44–49 · access: plan "Role to access" table · screens: design/interaction-model.md (Dashboard, Export, DailyRun, role homes) · tests: TEST-PLAN.md T-701, T-702, T-704, T-801
- **Write route:** none — every element goes through `apply`

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Processing date | required, today to today + 60, today filled in | "Choose a date from today to 60 days ahead." |
| Daily processing | Administrator; 02:00 UTC as system; same date twice changes nothing | four numbers shown (second run 0, 0, 0, 0) |
| Dashboard rows | lead: own district without conflicted establishments; auditor: all, district filter | other roles: page not offered |
| Average score | Approved or Closed, approval date ≥ today − 90, one decimal half up | dash when none |
| Export From / To | optional planned dates, both included; From after To gives header only | no error |
| CSV text | quote comma, quote, line break; prefix ' before = + - @ | file downloads |
| Export roles | Team lead, Auditor; only visible rows | "You may not do this." |
| Home parts | each shows only records the user may see (SC-01) | empty list with a sentence |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Daily run | Open past deadline → Overdue, Pending request Lapsed; Approved past due → Late, surcharge 10%; Routine inspection for establishments due ≤ 14 days; audit lines and `Daily processing run` | Inspection to Establishment |
| Dashboard | nothing changes | none |
| Export | CsvExport file for the current user; audit `CSV exported` | file owned by the session user |

## Open business questions
- [x] none

## Document folder plan
- **Feature groups:** Daily, Dashboard, Export, Home

| Document | Folder |
|---|---|
| DailyRun, ACT_DailyRun, SUB_DailyRun, SCE_DailyRun | `Daily` |
| Dashboard, DS_Dashboard | `Dashboard` |
| Export, ACT_Export | `Export` |
| home snippets and lists | `Home` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 44 | 16-demo-data if not yet complete, checked against README | sources/README.md | entity-view counts | demo |
| 45 | daily processing | BR-40 to 43 | mendixcli-gotchas (scheduled events) | UC-23 |
| 46–47 | dashboard, role homes, CSV export | BR-44 to 47 | mendix-pages skill | UC-01, UC-25 |
| 48–49 | run scripts, module gate and LOOK (3 pages) | access table | module-review.md | proof |

## Ready-check
- [x] every field has its rule and error path
- [x] every action lists its data effects
- [x] no open business question
- [x] every document has a folder
