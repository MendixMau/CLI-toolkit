# KB 01: domain and roles

Source: `sources/SPEC.md` §1-3, §6 Access; `sources/README.md` demo users and demo data.

## Overview
SafePlate runs the inspection chain of the Harrowmere Food Safety Service (fictional): plan, inspect, sample, approve, correct, penalise, audit.

## Roles
| Role | District | Writes | Rows (BR-03, minus active conflicts BR-06) |
|---|---|---|---|
| Inspector | one | own inspections, samples, verification | district establishments; own inspections in every state; Approved/Closed of the district; no penalties |
| Team lead | one | establishments, planning, approval, extensions, second approval | everything of the district; not the conflicts of others |
| Legal officer | none | penalties | all establishments; Approved/Closed inspections; all penalties |
| Business contact | none | report done, ask extension | linked establishments; their Approved/Closed inspections (score, rating, non-compliant answers, actions, requests); penalties Approved/Late/Settled, six fields |
| Auditor | none | nothing | everything |
| Administrator | none | checklists, holidays, settings, links, ending conflicts, daily run | establishments read only; all conflicts; laboratory log; audit trail without inspection, sample, action, extension and penalty lines |

## Entities
District, User profile, Establishment, Contact link, Conflict of interest, Checklist version, Checklist question, Inspection, Answer, Sample, Laboratory log line, Corrective action, Extension request, Penalty, Holiday, Settings, Audit line. Fields and lengths: SPEC §3; texts 200, long texts 2000, product name 100, request id 64.

## Findings that shape the model
- A conflict removes rows of four record kinds for one user, so it belongs in entity access, not in page filters.
- Contacts may read an inspection but not its samples or approver names: attribute-level access.
- Demo records keep fixed numbers; the counters continue after them (next I-0011, S-0003, A-0011, P-0004, E-008).
- `contact.quinn` has no data and `inspector.yuna` no inspections: every list needs an empty state.
