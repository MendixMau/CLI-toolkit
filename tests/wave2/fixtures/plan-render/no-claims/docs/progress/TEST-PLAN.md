# TEST-PLAN — SampleAppA

Runner: `tests/journeys.js` (T-01..T-19), `tests/roleprobe.js` (T-21, T-35, after the journeys) and `tests/race/check-sheet-race.js` (T-20), on `tests/lib.js`; results in
`tests/results.jsonl`. Run as: `BASE=http://localhost:8080 DEMO_PW=<from the session secret> node tests/journeys.js`.
Personas: demo_operator (Operator A), demo_operator2 (Operator B), demo_supervisor (Supervisor), a freshly registered
account (T-17), anonymous (T-17). Each journey names its positive control: the step that would go red if the rule were missing.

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
| T-21 | Approval, Core | security: server-side access (WEBAPP_CONTEXT §7 "server checks role"); QA fix round | Supervisor, Operator | the Supervisor's real approve request (a runtimeOperation captured from the inbox, held back) replayed by the Operator through /xas/ is refused (HTTP 560 "failed for security reasons") and the log stays awaiting a decision; the Supervisor replaying the same request approves it | positive control: Supervisor replay approves | crafted request (tests/roleprobe.js) |
| T-35 | Packing, Maintenance | QA fix round B2 (least privilege): state, decision, totals and number are not writable by the owner | Operator (owner) | the payload marks Status/LatestDecision/BagCount/DocumentNo readonly; a confirm request with any of them injected is refused whole and nothing changes; a draft-delete replayed at the confirmed log is refused and the log stays | positive control: the same edit + confirm with only a Note change lands | tampered client (tests/roleprobe.js, tests/xas.js) |
| T-36 | All | robustness (no BRD row): no unhandled error surfaces under arbitrary use | Operator, Supervisor | monkey run: random actions per role (menu, button, tab, combo, radio, checkbox, text incl. Thai/empty/200 chars; 1280 and 390px; seed MONKEY_SEED) find no error dialog, page error or blank page, no console error, no session drop | positive control: an injected `throw` via page.evaluate is caught as a pageerror (recorded per role before the run) | random input, wrong state, narrow viewport |

Unhappy-path classes covered (unhappy-path-testing.md): required/conditional fields (T-04, T-14, T-15), length/format
(T-12, T-19), duplicates (T-08, T-19 duplicate code seen in the polish run), role-gated actions and crafted calls
(T-05, T-18, T-21), inactive account (T-17), two sessions on one record (T-20). Backend stopped on purpose: the app
has no outbound backend (no REST/integration in scope: fit-gap G-5..G-7), so the "backend down" class is N/A.
