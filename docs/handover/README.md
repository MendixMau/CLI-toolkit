# Hand-over: SafePlate POC

One document for each use case. How to start: `RUN.md`. Journey: `tests/journey.js`.

| Use case | Roles | Built | Journey steps |
|---|---|---|---|
| [UC-01](UC-01.md) See the dashboard | Team lead, Auditor | yes | D01 D02 |
| [UC-02](UC-02.md) Add and change establishments | Team lead | yes | J01 J02 |
| [UC-03](UC-03.md) Link business contacts | Administrator | yes | J03 |
| [UC-04](UC-04.md) Plan an inspection and assign an inspector | Team lead | yes | J04 J05 J06 J07 |
| [UC-05](UC-05.md) Reschedule, reassign or cancel an inspection | Team lead | yes | J41 J42 J43 A05 |
| [UC-06](UC-06.md) Declare a conflict of interest | Inspector, Team lead, Legal officer | yes | J42 |
| [UC-07](UC-07.md) End a conflict of interest | Administrator | yes | J43 |
| [UC-08](UC-08.md) Start an inspection and answer the checklist | Inspector | yes | J09 J11 J12 |
| [UC-09](UC-09.md) Take a sample and hand it in | Inspector | yes | J13 J15 J38 J39 |
| [UC-10](UC-10.md) Synchronise with the laboratory and handle failed or rejected samples | Inspector, Team lead, Administrator | yes | J19 J37 J38 J39 J40 D04 |
| [UC-11](UC-11.md) Submit an inspection | Inspector | yes | J10 J11 J14 J16 |
| [UC-12](UC-12.md) Approve or return an inspection | Team lead | yes | J17 J18 J20 J21 J22 D05 |
| [UC-13](UC-13.md) See the own establishments, results and penalties | Business contact | yes | J23 J34 J50 D07 |
| [UC-14](UC-14.md) Report a corrective action as done | Business contact | yes | J27 J36 |
| [UC-15](UC-15.md) Verify or reject a reported action | Inspector, Team lead | yes | J27 J36 |
| [UC-16](UC-16.md) Ask for an extension | Business contact | yes | J24 J25 |
| [UC-17](UC-17.md) Decide on an extension | Team lead | yes | J26 A17 |
| [UC-18](UC-18.md) Create and propose a penalty | Legal officer | yes | J30 J31 J32 |
| [UC-19](UC-19.md) Approve or return a penalty | Legal officer, Team lead | yes | J32 J33 A19 |
| [UC-20](UC-20.md) Settle a penalty | Legal officer | yes | J35 J36 |
| [UC-21](UC-21.md) Prepare and activate a checklist version | Administrator | yes | J44 |
| [UC-22](UC-22.md) Manage holidays and settings | Administrator | yes | J45 J46 |
| [UC-23](UC-23.md) Run daily processing | Administrator | yes | J28 J29 D03 |
| [UC-24](UC-24.md) Read the audit trail | Auditor, Administrator | yes | J47 J52 |
| [UC-25](UC-25.md) Export inspections as CSV | Team lead, Auditor | yes | J54 |

## Not built

- Real single sign-on: the sign-in page is a stand-in with demo users.
- What the specification puts out of scope: payments, e-mail, photos, objections, printing, managing users and districts.

## Skipped, as a POC build allows

The project intake interview, a style gallery page, native microflow tests, the five-rung journey proof, the stage gates.

## Remove or change before real use

- The demo data and demo users (`SEED_*`, `ASU_Start`, folder Demo data). The demo reset is `run/start.sh`: it starts on an empty database.
- The trial licence (6 sessions, about 3 hours).
- The scheduled events `SE_DailyProcessing` and `SE_LabSynchronisation` must be switched on in each environment.
- Package for another machine with `bin/mendix-gate.sh build release --keep`, never with the development settings.
- A page a role may not open leads to the bare sign-in page (messageCode=403).

## Open for approval by a person

Access rights per role (`(role-matrix 'Food)`, `(access-view 'Food)`) and the security warnings in `docs/progress/SECURITY.md`. No person has approved them; an agent does not approve.

## Proof (24 December 2026, app started with `run/start.sh` from a copy without the repository)

| Run | Result |
|---|---|
| Journey run 1, warm | 54 of 54 |
| Journey run 2, after `run/start.sh --keep-data`, on the used database | 54 of 54 |
| Broken control (one expected message changed) | failed at J10, as it must |
| Demo data on a fresh start | 7 of 7 |
| More rules on a fresh start | 10 of 10 |
| Every page, 6 roles, 1280 and 390 | 12 of 12 |
| Automatic synchronisation every 10 minutes | worked at 19:30 UTC, logged as `system` |
| Daily processing at 02:00 UTC | not run by the clock; the same flow was run by hand |

Logs: `docs/progress/journey/`. After the two journey runs only the session time in `run/start.sh` and one unit test (`TEST_Rounding`) changed; the start, the page sweep and a double-click probe were run again on the final files.
