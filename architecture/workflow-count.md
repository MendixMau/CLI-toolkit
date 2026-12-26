# Workflow count

The app has no native workflow: four closed state tables are status enumerations with microflows (blueprint.md, State diagrams). Counted against `skills/workflow-structure-rules.md` section 12 on 2026-12-26.

| # | Check | Count |
|---|---|---|
| 1 | Paths that end exactly once | 0 of 0, no native workflow |
| 2 | Boundary events typed | 0 of 0, no native workflow |
| 3 | Parallel splits | 0 of 0, no native workflow |
| 4 | Enum branching complete | 0 of 0, no native workflow |
| 5 | User tasks with targeting | 0 of 0, no native workflow |
| 6 | User tasks with empty-targeting handling | 0 of 0, no native workflow |
| 7 | Multi-user tasks with decision method | 0 of 0, no native workflow |
| 8 | Expressions on workflow context only | 0 of 0, no native workflow |
| 9 | Event sub-processes | 0 of 0, no native workflow |
| 10 | Constructs with a Mendix CLI form | 0 of 0, no native workflow |
| 11 | BPMN source screened | 0 of 0, no native workflow |
| 12 | Microflows exposed as workflow actions | 0 of 0, no native workflow |
| 13 | Later approval steps that exclude earlier deciders, checked in the microflow | 2 of 2: first approval excludes the proposer (BR-37), second approval excludes the lead who approved the inspection (BR-38) |

State tables drawn as diagrams: 4 of 4. Transitions drawn: inspection 10, sample 16, corrective action 7, penalty 11.
