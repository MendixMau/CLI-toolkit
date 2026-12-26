# Module Brief — Laboratory

- **Dependency order:** 5 (depends on: Inspections) · **Build status:** built, checked against the model 2026-12-26
- **Pointers:** BRD F006 · plan rows 11, 35–38 · access: plan "Role to access" table · screens: design/interaction-model.md (Sample_Detail, Sample_Edit, Sample_Cancel, LabLog_Overview) · tests: TEST-PLAN.md T-501, T-503..T-507
- **Write route:** none — every element goes through `apply`
- **Note:** the plan access table grants ACT_Lab_Synchronise to Administrator only; BR-32 and UC-10 also name Inspector and Team lead. Build to BR-32: grant all three and put the button where they can reach it (they have no laboratory log page).

## Field-level validation & edge cases
| Field / action | Rule | Error path the user sees |
|---|---|---|
| Product name | required, not only spaces, ≤ 100 | message on the field |
| Test type | SALMONELLA, LISTERIA, HISTAMINE, required | message on the field |
| Taken at | required, not in the future (UTC) | "The time cannot be in the future." |
| Take / change | assigned inspector, inspection In progress; only New or Rejected can change | "The record has changed. Refresh the page and try again." |
| Hand in | New or Rejected: assigned inspector; Failed: inspector or lead while In progress or Submitted; 5 s limit, outcome within 10 s | sample shows Sent, Retry or Rejected with the lab's message |
| Cancel | New, Retry, Failed, Rejected; reason required | "Enter a reason." |
| Synchronise | inspector, team lead or administrator (BR-32, UC-10); Retry samples first, then one fetch | "Fetching results failed."; summary numbers only |
| Bad or repeated event | seen EventId: Duplicate; unknown or final sample: Ignored; others still processed | log line only |
| Double press / restart mid call | one attempt, one request id; after 1 minute hand in again with the same id (Q-08) | one outcome |
| Laboratory address | from settings, used from the next call; app works without the lab | Retry, no error page |

## Golden-path data effects
| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Take sample | Sample New, next number; audit `Taken` | Sample_Inspection |
| Hand in | RequestId (new only after Rejected), Attempts, HandedInAt, LabReference or LastError; one LabLogLine; audit `Handed in` | log line carries sample number |
| Result | Completed, Result, MeasuredValue, LimitValue, Unit; LabEvent stored; Submitted inspection rescored; audit `Result received` | Sample_Inspection kept |
| Cancel | Cancelled with reason; audit `Cancelled` | none |
| Synchronise | LabState.LastSequence only after a successful fetch | none |

## Open business questions
- [x] none

## Document folder plan
- **Feature groups:** Samples, LabLink

| Document | Folder |
|---|---|
| Sample_*, ACT_Sample_*, SUB_Samples_CancelForInspection | `Samples` |
| LabLog_Overview, ACT_Lab_Synchronise, SUB_Lab_*, SCE_Lab_AutoSync, Java calls | `LabLink` |

## Build steps
| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 36 | sample pages, ACT_Sample_*, lab client (call outside the write lock, with lease) | mock/README.md, BR-28 to 31 | mendixcli-gotchas (REST) | UC-09 |
| 37 | synchronise, result processing, event | BR-32 to 34 | mock modes | UC-10 |
| 38 | module gate and LOOK (4 pages) | access table | module-review.md | proof |

## Ready-check
- [x] every field has its rule and error path
- [x] every action lists its data effects
- [x] no open business question
- [x] every document has a folder
