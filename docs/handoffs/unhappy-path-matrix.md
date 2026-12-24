# Final unhappy pass: the matrix

Script: `tests/unhappy.js`, on the release build started by `run/start.sh` with an empty database. Results: `docs/progress/unhappy-results.json`.

| ID | Requirement cite | Scenario | Expected per requirement | Assertion (UI and data read back) |
|---|---|---|---|---|
| F-1 | SPEC §3 "A text of only spaces counts as empty", "at most 200 characters" | Blank, spaces, 201 characters, a date in the wrong format | Refused at the field | Messages; the list still holds 4 establishments |
| F-2 | BR-51 "Pressing a button twice quickly … carries the action out once" | Save of a new inspection pressed twice | One inspection | One I-number at the establishment |
| F-3 | SPEC §5.4 and BR-06: who may approve | The request of the second legal officer sent by the auditor and by the proposer | Refused, penalty stays Proposed | State read by the auditor; control: the right officer's own request approves |
| F-4 | BR-50 stale screen | Inspection returned in one tab, approved in the other | The approval is refused | Message; state In progress |
| F-5 | BR-51 | Back after Submit, then forward | One submission | One Submitted line in the audit trail |
| F-6 | BR-02 to BR-05 rights | A contact opens five staff addresses | Not opened | No page content; control: the own page opens |
| F-7 | SPEC §8, phone use | Start and main page of each role at 390 px | No sideways scroll | Page width at most 391 |
| F-8 | BR on checklist drafts | A question removed from the draft | That question only | Draft 8, version 2 still 8, 3 versions |
| F-9 | Run contract: no password in a file | The unpacked package | Production mode, no password | Default.conf and StudioPro.conf |
| F-10 | House rule: no unhandled error | 50 seeded random actions as each of the 6 roles | No crash | No exception, no 5xx, no error dialog |
| F-11 | SPEC §5.4: the proposer does not approve | The proposer opens the own proposal | No Approve | Button absent; the two approvals by two others are T-31 |
