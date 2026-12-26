# Workflow count (workflow-structure-rules §12)

2026-12-26. Native Mendix workflows in this design: **0**. The four life cycles of SPEC §5 are enumerations with guarded
microflows (PROJECT.md, stage 3, "Workflow scope"). Drawn as state diagrams in `blueprint.md` §6: 4 of 4.

| # | Check | Count |
|---|---|---|
| 1 | Paths that end exactly once | 0 of 0 paths; 0 activities after a terminal |
| 2 | Boundary events with type and terminator | 0 of 0 |
| 3 | Parallel splits | 0 of 0 |
| 4 | Enum branches carrying every value plus Empty | 0 of 0 |
| 5 | User tasks with named targeting | 0 of 0 |
| 6 | User tasks safe for empty targeting | 0 of 0 |
| 7 | Multi-user tasks | 0 of 0 (the two approvals of a penalty are two events by two roles) |
| 8 | Expressions on workflow context only | 0 of 0 |
| 9 | Event sub-processes | 0 of 0 |
| 10 | Constructs with a Mendix CLI form | 0 of 0 |
| 11 | Source is not a process diagram | 0 pools; the state tables hold 9 + 7 + 6 + 11 rows, all 33 drawn |
| 12 | Called microflows exposed as workflow actions | 0 of 0 |
| 13 | Later approval steps that exclude requester and earlier deciders | 2 of 2, in microflows: first approval is not the proposer (BR-37), second is not the approver of the inspection (BR-38) |
