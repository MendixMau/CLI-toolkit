# Assessment: SafePlate

New Mendix 11.18 app for one fictional authority, built from documents only. No legacy system, no data to move.

## Inventory

| File | What it gives |
|---|---|
| `sources/SPEC.md` | 6 roles, 17 records, 4 state tables, 52 rules, 25 use cases, 15 screens |
| `sources/README.md` | Design answers, 17 demo users, demo data, run contract |
| `sources/mock/README.md` | Laboratory contract and test controls |
| `sources/mock/lablink_mock.py` | The laboratory stand-in, used in tests |

## Six areas

| Area | Finding |
|---|---|
| Functional | Complete and numbered; every use case names its rules and screens |
| Data | 17 records with fields and lengths; demo data relative to the load date |
| Integration | One outbound REST service, two calls, no authentication, five failure modes |
| Security | Rows depend on district, assignment, state, contact link and active conflict (BR-03, BR-06) |
| Non-functional | UTC, English, 5 s call limit, once-only actions, stale-data refusal, scripts on a clean Linux copy |
| Delivery | Built-in database, demo passwords only from the environment |

## Risks

| Risk | Answer |
|---|---|
| Conflict of interest hides rows for four record kinds; a page filter alone leaks through the address or the client API | A stored visibility association per user and establishment, used in entity access; proven per role over the client API |
| Two people press the same button (BR-51) | Lock the establishment or inspection row inside the transaction; race tests |
| Contacts may see only part of an inspection (no samples, no approver names) | Attribute-level access for the contact role, proven per attribute |
| Laboratory slow, failing, duplicating | Tests in all five modes of the mock |
| Trial licence stops the runtime after some hours and allows six sessions | Tests log out; noted in RUN.md |
