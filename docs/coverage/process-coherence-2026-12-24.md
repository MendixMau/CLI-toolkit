# Process coherence pass, 2026-12-24

6 of 6 modules covered: Platform, Weblogs, Entries, Reader, Planet, DemoData. Done by the lead, not by a separate architect role.

| Pass | What was read | Result |
|---|---|---|
| 1 Call graph | `(unused-documents)` for the 6 modules: 0 unused pages or microflows. `(module-edges)`: Platform refers to Reader and Planet only for the links of the bar and the administration menu; Weblogs refers to Entries for the counts of the main menu, the start data of a weblog and its removal | 0 dead ends |
| 2 State machines | EntryState: 4 of 4 values reached and shown (Draft, Pending, Scheduled by the editor; Published by the editor, the task and the event). CommentStatus: 4 of 4. Membership: pending, real, gone. PingQueueEntry: made by publishing, emptied by the task | 0 dead states |
| 3 Documents against each other | BRD F003 and F004 gave the comment days as a number, the model has an enumeration of the 8 choices | 1 difference, BRDs corrected, facts locked again |
| 4 Goal to outcome (judged) | 50 use cases, each with a journey in docs/progress/TEST-PLAN.md that ends at its outcome | 0 without an outcome |
| 5 One displayed fact, one source | Comment counts: always counted from approved comments. Tag counts: counted from published entries. Hit count: `Weblogs.HitCount` everywhere. State badge: caption of the enumeration everywhere | 0 facts with two sources |

Findings: 1, fixed.
