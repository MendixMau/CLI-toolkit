# Coverage ledger

<!-- plan-render:ledger BEGIN (bin/plan-render.sh; generated, edits inside are overwritten) -->
## BUILDABLE (generated from architecture/build-plan.md `claims:`)

- F001: 323 leaves · 306 claimed by 44 claim(s) · **6 by an exact pointer, 300 only through 38 wildcard(s)** (element claimed, its leaves and acceptance criteria not checked one by one) · 17 claimed by no row (Table 2 must ledger them, or a row must claim them)
- F002: 282 leaves · 267 claimed by 41 claim(s) · **6 by an exact pointer, 261 only through 35 wildcard(s)** (element claimed, its leaves and acceptance criteria not checked one by one) · 15 claimed by no row (Table 2 must ledger them, or a row must claim them)
- F003: 170 leaves · 148 claimed by 18 claim(s) · **2 by an exact pointer, 146 only through 16 wildcard(s)** (element claimed, its leaves and acceptance criteria not checked one by one) · 22 claimed by no row (Table 2 must ledger them, or a row must claim them)
- F004: 129 leaves · 121 claimed by 16 claim(s) · **4 by an exact pointer, 117 only through 12 wildcard(s)** (element claimed, its leaves and acceptance criteria not checked one by one) · 8 claimed by no row (Table 2 must ledger them, or a row must claim them)
- F005: 154 leaves · 140 claimed by 17 claim(s) · **3 by an exact pointer, 137 only through 14 wildcard(s)** (element claimed, its leaves and acceptance criteria not checked one by one) · 14 claimed by no row (Table 2 must ledger them, or a row must claim them)
- F006: 125 leaves · 109 claimed by 24 claim(s) · **4 by an exact pointer, 105 only through 20 wildcard(s)** (element claimed, its leaves and acceptance criteria not checked one by one) · 16 claimed by no row (Table 2 must ledger them, or a row must claim them)

| pointer | type | title | slice | writeMode | acceptance | status |
|---|---|---|---|---|---|---|
| `F001/businessRules/2/* (3)` | WILDCARD 3 leaves | BR-03 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/businessRules/3/* (3)` | WILDCARD 3 leaves | BR-04 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/0/* (6)` | WILDCARD 6 leaves | District | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/1/* (14)` | WILDCARD 14 leaves | AppUser | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/2/* (32)` | WILDCARD 32 leaves | Establishment | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/3/* (10)` | WILDCARD 10 leaves | ContactLink | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/4/* (22)` | WILDCARD 22 leaves | Conflict | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/5/* (9)` | WILDCARD 9 leaves | Holiday | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/6/* (24)` | WILDCARD 24 leaves | Settings | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/domainEntities/7/* (27)` | WILDCARD 27 leaves | AuditLine | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/businessRules/0/* (3)` | WILDCARD 3 leaves | BR-01 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/businessRules/1/* (3)` | WILDCARD 3 leaves | BR-02 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/businessRules/9/* (3)` | WILDCARD 3 leaves | BR-48 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/businessRules/11/* (3)` | WILDCARD 3 leaves | BR-50 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/businessRules/12/* (3)` | WILDCARD 3 leaves | BR-51 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/businessRules/13/* (3)` | WILDCARD 3 leaves | BR-52 | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/useCases/0/postconditions/0` | leaf | UC-02 Add and change establishments | no row: - acceptance: The establishmen | - | T-01 | CLAIMED |
| `F001/useCases/0/* (15)` | WILDCARD 15 leaves | UC-02 Add and change establishments | no row: - acceptance: The establishmen | - | T-01 | CLAIMED |
| `F001/useCases/1/postconditions/0` | leaf | UC-03 Link business contacts | no row: - acceptance: The establishmen | - | T-02 | CLAIMED |
| `F001/useCases/1/* (12)` | WILDCARD 12 leaves | UC-03 Link business contacts | no row: - acceptance: The establishmen | - | T-02 | CLAIMED |
| `F001/businessRules/7/* (3)` | WILDCARD 3 leaves | BR-08 | no row: - acceptance: The establishmen | - | - | CLAIMED |
| `F001/businessRules/8/* (3)` | WILDCARD 3 leaves | BR-09 | no row: - acceptance: The establishmen | - | - | CLAIMED |
| `F001/pages/0/* (4)` | WILDCARD 4 leaves | Establishment_Overview | no row: - acceptance: The establishmen | - | - | CLAIMED |
| `F001/pages/1/* (4)` | WILDCARD 4 leaves | Establishment_Detail | no row: - acceptance: The establishmen | - | - | CLAIMED |
| `F001/pages/2/* (4)` | WILDCARD 4 leaves | Establishment_Edit | no row: - acceptance: The establishmen | - | - | CLAIMED |
| `F001/pages/3/* (4)` | WILDCARD 4 leaves | ContactLink_Add | no row: - acceptance: The establishmen | - | - | CLAIMED |
| `F001/useCases/4/postconditions/0` | leaf | UC-22 Manage holidays and settings | no row: - acceptance: The change is st | - | T-04 | CLAIMED |
| `F001/useCases/4/* (14)` | WILDCARD 14 leaves | UC-22 Manage holidays and settings | no row: - acceptance: The change is st | - | T-04 | CLAIMED |
| `F001/useCases/5/postconditions/0` | leaf | UC-24 Read the audit trail | no row: - acceptance: The change is st | - | T-05 | CLAIMED |
| `F001/useCases/5/* (11)` | WILDCARD 11 leaves | UC-24 Read the audit trail | no row: - acceptance: The change is st | - | T-05 | CLAIMED |
| `F001/businessRules/10/* (3)` | WILDCARD 3 leaves | BR-49 | no row: - acceptance: The change is st | - | - | CLAIMED |
| `F001/pages/6/* (4)` | WILDCARD 4 leaves | Administration | no row: - acceptance: The change is st | - | - | CLAIMED |
| `F001/pages/7/* (4)` | WILDCARD 4 leaves | Settings_View | no row: - acceptance: The change is st | - | - | CLAIMED |
| `F001/pages/8/* (4)` | WILDCARD 4 leaves | Holiday_Add | no row: - acceptance: The change is st | - | - | CLAIMED |
| `F001/pages/9/* (4)` | WILDCARD 4 leaves | AuditTrail_Overview | no row: - acceptance: The change is st | - | - | CLAIMED |
| `F002/domainEntities/0/* (18)` | WILDCARD 18 leaves | ChecklistVersion | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F002/domainEntities/1/* (23)` | WILDCARD 23 leaves | ChecklistQuestion | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F002/domainEntities/2/* (48)` | WILDCARD 48 leaves | Inspection | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F002/domainEntities/3/* (13)` | WILDCARD 13 leaves | Answer | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F003/domainEntities/0/* (50)` | WILDCARD 50 leaves | Sample | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F003/domainEntities/1/* (26)` | WILDCARD 26 leaves | LabLogLine | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F004/domainEntities/0/* (26)` | WILDCARD 26 leaves | CorrectiveAction | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F004/domainEntities/1/* (20)` | WILDCARD 20 leaves | ExtensionRequest | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F005/domainEntities/0/* (62)` | WILDCARD 62 leaves | Penalty | no row: - acceptance: the gate reads 0 | - | - | CLAIMED |
| `F001/useCases/2/postconditions/0` | leaf | UC-06 Declare a conflict of interest | no row: - guard: `Core.SUB_Lock` and a | - | T-03 | CLAIMED |
| `F001/useCases/2/* (16)` | WILDCARD 16 leaves | UC-06 Declare a conflict of interest | no row: - guard: `Core.SUB_Lock` and a | - | T-03 | CLAIMED |
| `F001/useCases/3/postconditions/0` | leaf | UC-07 End a conflict of interest | no row: - guard: `Core.SUB_Lock` and a | - | T-03 | CLAIMED |
| `F001/useCases/3/* (12)` | WILDCARD 12 leaves | UC-07 End a conflict of interest | no row: - guard: `Core.SUB_Lock` and a | - | T-03 | CLAIMED |
| `F001/businessRules/4/* (3)` | WILDCARD 3 leaves | BR-05 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F001/businessRules/5/* (3)` | WILDCARD 3 leaves | BR-06 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F001/businessRules/6/* (3)` | WILDCARD 3 leaves | BR-07 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F001/pages/4/* (4)` | WILDCARD 4 leaves | Conflict_Overview | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F001/pages/5/* (4)` | WILDCARD 4 leaves | Conflict_Declare | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/pages/5/* (4)` | WILDCARD 4 leaves | Reason_Dialog | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/useCases/5/postconditions/0` | leaf | UC-21 Prepare and activate a checklist version | no row: - acceptance: Exactly one vers | - | T-06 | CLAIMED |
| `F002/useCases/5/* (15)` | WILDCARD 15 leaves | UC-21 Prepare and activate a checklist version | no row: - acceptance: Exactly one vers | - | T-06 | CLAIMED |
| `F002/businessRules/9/* (3)` | WILDCARD 3 leaves | BR-19 | no row: - acceptance: Exactly one vers | - | - | CLAIMED |
| `F002/pages/6/* (4)` | WILDCARD 4 leaves | Checklist_Overview | no row: - acceptance: Exactly one vers | - | - | CLAIMED |
| `F002/pages/7/* (4)` | WILDCARD 4 leaves | Checklist_Detail | no row: - acceptance: Exactly one vers | - | - | CLAIMED |
| `F002/pages/8/* (4)` | WILDCARD 4 leaves | Question_Edit | no row: - acceptance: Exactly one vers | - | - | CLAIMED |
| `F002/useCases/0/postconditions/0` | leaf | UC-04 Plan an inspection and assign an inspector | no row: - guard: `Core.SUB_Lock` and a | - | T-07 | CLAIMED |
| `F002/useCases/0/* (14)` | WILDCARD 14 leaves | UC-04 Plan an inspection and assign an inspector | no row: - guard: `Core.SUB_Lock` and a | - | T-07 | CLAIMED |
| `F002/useCases/1/postconditions/0` | leaf | UC-05 Reschedule, reassign or cancel an inspection | no row: - guard: `Core.SUB_Lock` and a | - | T-08 | CLAIMED |
| `F002/useCases/1/* (17)` | WILDCARD 17 leaves | UC-05 Reschedule, reassign or cancel an inspection | no row: - guard: `Core.SUB_Lock` and a | - | T-08 | CLAIMED |
| `F002/businessRules/0/* (3)` | WILDCARD 3 leaves | BR-10 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/1/* (3)` | WILDCARD 3 leaves | BR-11 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/2/* (3)` | WILDCARD 3 leaves | BR-12 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/4/* (3)` | WILDCARD 3 leaves | BR-14 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/pages/0/* (4)` | WILDCARD 4 leaves | Inspection_Overview | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/pages/2/* (4)` | WILDCARD 4 leaves | Inspection_Plan | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/pages/3/* (4)` | WILDCARD 4 leaves | Inspection_Reschedule | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/pages/4/* (4)` | WILDCARD 4 leaves | Inspection_Assign | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/useCases/2/postconditions/0` | leaf | UC-08 Start an inspection and answer the checklist | no row: - guard: `Core.SUB_Lock` and a | - | T-09 | CLAIMED |
| `F002/useCases/2/* (12)` | WILDCARD 12 leaves | UC-08 Start an inspection and answer the checklist | no row: - guard: `Core.SUB_Lock` and a | - | T-09 | CLAIMED |
| `F002/useCases/3/postconditions/0` | leaf | UC-11 Submit an inspection | no row: - guard: `Core.SUB_Lock` and a | - | T-09 | CLAIMED |
| `F002/useCases/3/* (10)` | WILDCARD 10 leaves | UC-11 Submit an inspection | no row: - guard: `Core.SUB_Lock` and a | - | T-09 | CLAIMED |
| `F002/businessRules/3/* (3)` | WILDCARD 3 leaves | BR-13 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/5/* (3)` | WILDCARD 3 leaves | BR-15 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/6/* (3)` | WILDCARD 3 leaves | BR-16 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/7/* (3)` | WILDCARD 3 leaves | BR-17 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/8/* (3)` | WILDCARD 3 leaves | BR-18 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/pages/1/* (4)` | WILDCARD 4 leaves | Inspection_Detail | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/useCases/4/postconditions/0` | leaf | UC-12 Approve or return an inspection | no row: - guard: `Core.SUB_Lock` and a | - | T-10 | CLAIMED |
| `F002/useCases/4/* (12)` | WILDCARD 12 leaves | UC-12 Approve or return an inspection | no row: - guard: `Core.SUB_Lock` and a | - | T-10 | CLAIMED |
| `F002/businessRules/10/* (3)` | WILDCARD 3 leaves | BR-20 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/11/* (3)` | WILDCARD 3 leaves | BR-21 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/12/* (3)` | WILDCARD 3 leaves | BR-22 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/13/* (3)` | WILDCARD 3 leaves | BR-23 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/businessRules/14/* (3)` | WILDCARD 3 leaves | BR-24 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F002/pages/9/* (4)` | WILDCARD 4 leaves | Inspection_Result | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/useCases/0/postconditions/0` | leaf | UC-09 Take a sample and hand it in | no row: - guard: `Core.SUB_Lock` and a | - | T-11 | CLAIMED |
| `F003/useCases/0/* (16)` | WILDCARD 16 leaves | UC-09 Take a sample and hand it in | no row: - guard: `Core.SUB_Lock` and a | - | T-11 | CLAIMED |
| `F003/businessRules/0/* (3)` | WILDCARD 3 leaves | BR-27 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/businessRules/1/* (3)` | WILDCARD 3 leaves | BR-28 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/businessRules/2/* (3)` | WILDCARD 3 leaves | BR-29 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/businessRules/3/* (3)` | WILDCARD 3 leaves | BR-30 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/pages/0/* (4)` | WILDCARD 4 leaves | Sample_Detail | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/pages/1/* (4)` | WILDCARD 4 leaves | Sample_Edit | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/integrations/0/* (4)` | WILDCARD 4 leaves | LabLink | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/useCases/1/postconditions/0` | leaf | UC-10 Synchronise with the laboratory and handle failed or rejected sa | no row: - guard: `Core.SUB_Lock` and a | - | T-12 | CLAIMED |
| `F003/useCases/1/* (16)` | WILDCARD 16 leaves | UC-10 Synchronise with the laboratory and handle failed or rejected sa | no row: - guard: `Core.SUB_Lock` and a | - | T-12 | CLAIMED |
| `F003/businessRules/4/* (3)` | WILDCARD 3 leaves | BR-31 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/businessRules/5/* (3)` | WILDCARD 3 leaves | BR-32 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/businessRules/6/* (3)` | WILDCARD 3 leaves | BR-33 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/businessRules/7/* (3)` | WILDCARD 3 leaves | BR-34 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F003/pages/2/* (4)` | WILDCARD 4 leaves | LabLog_Overview | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F004/useCases/0/postconditions/0` | leaf | UC-14 Report a corrective action as done | no row: - guard: `Core.SUB_Lock` and a | - | T-13 | CLAIMED |
| `F004/useCases/0/* (14)` | WILDCARD 14 leaves | UC-14 Report a corrective action as done | no row: - guard: `Core.SUB_Lock` and a | - | T-13 | CLAIMED |
| `F004/useCases/1/postconditions/0` | leaf | UC-15 Verify or reject a reported action | no row: - guard: `Core.SUB_Lock` and a | - | T-13 | CLAIMED |
| `F004/useCases/1/* (15)` | WILDCARD 15 leaves | UC-15 Verify or reject a reported action | no row: - guard: `Core.SUB_Lock` and a | - | T-13 | CLAIMED |
| `F004/pages/0/* (4)` | WILDCARD 4 leaves | Action_Contact | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F004/pages/1/* (4)` | WILDCARD 4 leaves | Action_Overview | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F004/pages/2/* (4)` | WILDCARD 4 leaves | Action_Detail | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F004/useCases/2/postconditions/0` | leaf | UC-16 Ask for an extension | no row: - guard: `Core.SUB_Lock` and a | - | T-14 | CLAIMED |
| `F004/useCases/2/* (12)` | WILDCARD 12 leaves | UC-16 Ask for an extension | no row: - guard: `Core.SUB_Lock` and a | - | T-14 | CLAIMED |
| `F004/useCases/3/postconditions/0` | leaf | UC-17 Decide on an extension | no row: - guard: `Core.SUB_Lock` and a | - | T-14 | CLAIMED |
| `F004/useCases/3/* (12)` | WILDCARD 12 leaves | UC-17 Decide on an extension | no row: - guard: `Core.SUB_Lock` and a | - | T-14 | CLAIMED |
| `F004/businessRules/0/* (3)` | WILDCARD 3 leaves | BR-25 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F004/businessRules/1/* (3)` | WILDCARD 3 leaves | BR-26 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F004/pages/3/* (4)` | WILDCARD 4 leaves | Extension_Request | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/useCases/0/postconditions/0` | leaf | UC-18 Create and propose a penalty | no row: - guard: `Core.SUB_Lock` and a | - | T-15 | CLAIMED |
| `F005/useCases/0/* (16)` | WILDCARD 16 leaves | UC-18 Create and propose a penalty | no row: - guard: `Core.SUB_Lock` and a | - | T-15 | CLAIMED |
| `F005/useCases/1/postconditions/0` | leaf | UC-19 Approve or return a penalty | no row: - guard: `Core.SUB_Lock` and a | - | T-15 | CLAIMED |
| `F005/useCases/1/* (15)` | WILDCARD 15 leaves | UC-19 Approve or return a penalty | no row: - guard: `Core.SUB_Lock` and a | - | T-15 | CLAIMED |
| `F005/useCases/2/postconditions/0` | leaf | UC-20 Settle a penalty | no row: - guard: `Core.SUB_Lock` and a | - | T-15 | CLAIMED |
| `F005/useCases/2/* (12)` | WILDCARD 12 leaves | UC-20 Settle a penalty | no row: - guard: `Core.SUB_Lock` and a | - | T-15 | CLAIMED |
| `F005/businessRules/0/* (3)` | WILDCARD 3 leaves | BR-35 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/businessRules/1/* (3)` | WILDCARD 3 leaves | BR-36 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/businessRules/2/* (3)` | WILDCARD 3 leaves | BR-37 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/businessRules/3/* (3)` | WILDCARD 3 leaves | BR-38 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/businessRules/4/* (3)` | WILDCARD 3 leaves | BR-39 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/pages/0/* (4)` | WILDCARD 4 leaves | Penalty_Contact | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/pages/1/* (4)` | WILDCARD 4 leaves | Penalty_Overview | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/pages/2/* (4)` | WILDCARD 4 leaves | Penalty_Detail | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/pages/3/* (4)` | WILDCARD 4 leaves | Penalty_Edit | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F005/pages/4/* (4)` | WILDCARD 4 leaves | Penalty_Settle | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F006/useCases/2/postconditions/0` | leaf | UC-23 Run daily processing | no row: - guard: `Core.SUB_Lock` and a | - | T-20 | CLAIMED |
| `F006/useCases/2/* (12)` | WILDCARD 12 leaves | UC-23 Run daily processing | no row: - guard: `Core.SUB_Lock` and a | - | T-20 | CLAIMED |
| `F006/businessRules/0/* (3)` | WILDCARD 3 leaves | BR-40 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F006/businessRules/1/* (3)` | WILDCARD 3 leaves | BR-41 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F006/businessRules/2/* (3)` | WILDCARD 3 leaves | BR-42 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F006/businessRules/3/* (3)` | WILDCARD 3 leaves | BR-43 | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F006/pages/6/* (4)` | WILDCARD 4 leaves | DailyProcessing | no row: - guard: `Core.SUB_Lock` and a | - | - | CLAIMED |
| `F006/useCases/0/postconditions/0` | leaf | UC-01 See the dashboard | no row: - acceptance: The seven figure | - | T-18 | CLAIMED |
| `F006/useCases/0/* (12)` | WILDCARD 12 leaves | UC-01 See the dashboard | no row: - acceptance: The seven figure | - | T-18 | CLAIMED |
| `F006/businessRules/4/* (3)` | WILDCARD 3 leaves | BR-44 | no row: - acceptance: The seven figure | - | - | CLAIMED |
| `F006/businessRules/5/* (3)` | WILDCARD 3 leaves | BR-45 | no row: - acceptance: The seven figure | - | - | CLAIMED |
| `F006/pages/5/* (4)` | WILDCARD 4 leaves | Dashboard | no row: - acceptance: The seven figure | - | - | CLAIMED |
| `F006/useCases/1/postconditions/0` | leaf | UC-13 See the own establishments, results and penalties | no row: - acceptance: Only linked esta | - | T-19 | CLAIMED |
| `F006/useCases/1/* (15)` | WILDCARD 15 leaves | UC-13 See the own establishments, results and penalties | no row: - acceptance: Only linked esta | - | T-19 | CLAIMED |
| `F006/pages/0/* (4)` | WILDCARD 4 leaves | Home_Inspector | no row: - acceptance: Only linked esta | - | - | CLAIMED |
| `F006/pages/1/* (4)` | WILDCARD 4 leaves | Home_Lead | no row: - acceptance: Only linked esta | - | - | CLAIMED |
| `F006/pages/2/* (4)` | WILDCARD 4 leaves | Home_Legal | no row: - acceptance: Only linked esta | - | - | CLAIMED |
| `F006/pages/3/* (4)` | WILDCARD 4 leaves | Home_Admin | no row: - acceptance: Only linked esta | - | - | CLAIMED |
| `F006/pages/4/* (4)` | WILDCARD 4 leaves | MyEstablishments | no row: - acceptance: Only linked esta | - | - | CLAIMED |
| `F006/useCases/3/postconditions/0` | leaf | UC-25 Export inspections as CSV | no row: - acceptance: A UTF-8 file wit | - | T-21 | CLAIMED |
| `F006/useCases/3/* (14)` | WILDCARD 14 leaves | UC-25 Export inspections as CSV | no row: - acceptance: A UTF-8 file wit | - | T-21 | CLAIMED |
| `F006/businessRules/6/* (3)` | WILDCARD 3 leaves | BR-46 | no row: - acceptance: A UTF-8 file wit | - | - | CLAIMED |
| `F006/businessRules/7/* (3)` | WILDCARD 3 leaves | BR-47 | no row: - acceptance: A UTF-8 file wit | - | - | CLAIMED |
| `F006/pages/7/* (4)` | WILDCARD 4 leaves | Inspections_Export | no row: - acceptance: A UTF-8 file wit | - | - | CLAIMED |
<!-- plan-render:ledger END -->

## NON-BUILDABLE

| pointer | category | reason |
|---|---|---|
| `F001/id` | provenance | describes the document, not the app |
| `F001/title` | provenance | describes the document, not the app |
| `F001/provenance` | provenance | describes the document, not the app |
| `F001/modules/* (1)` | provenance | describes the document, not the app |
| `F001/actors/* (5)` | provenance | describes the document, not the app |
| `F001/sourceKB/* (1)` | provenance | describes the document, not the app |
| `F001/openQuestions/* (7)` | provenance | answered question; its answer shaped the row of its use case |
| `F002/id` | provenance | describes the document, not the app |
| `F002/title` | provenance | describes the document, not the app |
| `F002/provenance` | provenance | describes the document, not the app |
| `F002/modules/* (1)` | provenance | describes the document, not the app |
| `F002/actors/* (3)` | provenance | describes the document, not the app |
| `F002/sourceKB/* (1)` | provenance | describes the document, not the app |
| `F002/openQuestions/* (7)` | provenance | answered question; its answer shaped the row of its use case |
| `F003/id` | provenance | describes the document, not the app |
| `F003/title` | provenance | describes the document, not the app |
| `F003/provenance` | provenance | describes the document, not the app |
| `F003/modules/* (1)` | provenance | describes the document, not the app |
| `F003/actors/* (3)` | provenance | describes the document, not the app |
| `F003/sourceKB/* (1)` | provenance | describes the document, not the app |
| `F003/openQuestions/* (14)` | provenance | answered question; its answer shaped the row of its use case |
| `F004/id` | provenance | describes the document, not the app |
| `F004/title` | provenance | describes the document, not the app |
| `F004/provenance` | provenance | describes the document, not the app |
| `F004/modules/* (1)` | provenance | describes the document, not the app |
| `F004/actors/* (3)` | provenance | describes the document, not the app |
| `F004/sourceKB/* (1)` | provenance | describes the document, not the app |
| `F005/id` | provenance | describes the document, not the app |
| `F005/title` | provenance | describes the document, not the app |
| `F005/provenance` | provenance | describes the document, not the app |
| `F005/modules/* (1)` | provenance | describes the document, not the app |
| `F005/actors/* (2)` | provenance | describes the document, not the app |
| `F005/sourceKB/* (1)` | provenance | describes the document, not the app |
| `F005/openQuestions/* (7)` | provenance | answered question; its answer shaped the row of its use case |
| `F006/id` | provenance | describes the document, not the app |
| `F006/title` | provenance | describes the document, not the app |
| `F006/provenance` | provenance | describes the document, not the app |
| `F006/modules/* (1)` | provenance | describes the document, not the app |
| `F006/actors/* (4)` | provenance | describes the document, not the app |
| `F006/sourceKB/* (1)` | provenance | describes the document, not the app |
| `F006/openQuestions/* (7)` | provenance | answered question; its answer shaped the row of its use case |
