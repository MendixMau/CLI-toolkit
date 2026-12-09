| Id | Module | Requirement (BRD) | Persona | Claim | Positive control | Unhappy class |
|---|---|---|---|---|---|---|
| T-00 | Core | F001 UC role homes | Operator | signs in and lands on Home with Thai KPIs | Home title text present | — |
| T-01 | Packing | F002 create + draft (rules 1-3, 7) | Operator A | draft with one item saves; item shows 600 ถุง | bag count text = 600 | — |
| T-02 | Packing | F002 confirm (rules 4, 26) | Operator A | confirm computes 600 ถุง / 15.000 MT, number PK-yyyymmdd-L07-D-nnnn | regex on DocumentNo, totals | — |
| T-03 | Packing | F002 visibility (rule 28) | Operator B | B sees A's confirmed log, none of A's drafts | doc present, no draft badge | role / data |
| T-04 | Packing | F002 validation on confirm (rule 7) | Operator A | empty item refused with the Thai message | message text | required fields |
| T-05 | Packing, Approval | F001 role menus, F004 decision visible | Operator A | no management menu; detail shows อนุมัติแล้ว + revisions panel | menu text absent | role-gated action |
| T-07 | OperatorCheck | F003 submit | Operator A | one ✓ cell, submit → detail RY-F-PK-K020 ส่งแล้ว | form number + status | — |
| T-08 | OperatorCheck | F003 one submitted per date+line+shift (rule 6) | Operator B | second submit for the same slot refused | Thai refusal text | duplicate |
| T-11 | Approval | F004 inbox | Supervisor | home is the inbox; confirmed log listed | doc number in the inbox | — |
| T-12 | Approval | F004 reject reason ≥ 5 (rule 11) | Supervisor | 'abc' refused; valid reason records ถูก Reject | validation text, decision text | too short |
| T-13 | Approval | F004 re-decide, append-only (rule 13) | Supervisor | approve after reject; log leaves the inbox | message + row gone | — |
| T-14 | Maintenance | F005 create (rules 1-3) | Operator A | report listed as รอรับงาน with MT-yyyymmdd-HHMM-nnnn | regex + status | required fields |
| T-15 | Maintenance | F005 completion rule (rule 5), timeline | Supervisor | completed without detail refused; in-progress update listed | Thai refusal text | conditional required |
| T-16 | Dashboard | F008 totals | Supervisor | dashboard shows Line 7 · 15 MT from the confirmed log | per-line row text | — |
| T-17 | Core | F001 registration + activation | Anonymous → Supervisor → new Operator | register → sign-in refused → supervisor activates with reason → sign-in works | refused login, then accepted login | inactive account |
| T-18 | Core | F006 self-protection (rule 17) | Supervisor | own deactivation refused | Thai refusal text | role-gated action |
| T-19 | Core | F006 SKU code rules (rules 2-3) | Supervisor | '-x' refused; 'pvc sg nnnn' saved as PVCSGnnnn; add form resets | refusal + normalised code + empty form | bad format |
| T-20 | OperatorCheck | app-rule 1 race; F003 rule 6 | Operator A + B at once | concurrent submit for one slot: exactly one submitted, one refused; 3 runs on 3 lines | per-run outcome pair | two sessions on one record |
| T-21 | Approval, Core | security: server-side access (WEBAPP_CONTEXT §7 "server checks role") | Operator, Supervisor | a crafted /xas executeaction call is refused (HTTP 560) for both roles; the Operator has no menu or page for it (T-05) | HTTP status | crafted request |

