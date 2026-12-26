# Source Triage: SafePlate

**Stage 0, requirements-driven.** Corpus: `sources/README.md`, `sources/SPEC.md`, `sources/mock/README.md`, `sources/mock/lablink_mock.py`. All four files were read whole.

## Extraction Approach

| Decision | Chosen? | Which pipeline / what has to be built |
|---|---|---|
| **Reuse existing pipeline** | N/A | No codebase to extract from |
| **Build new pipeline** | N/A | The corpus is text-native Markdown; its only structure is one numbered field list (SPEC §3) and four state tables (§5), which are read whole into the knowledge base |

Reasoning: no database schema, ORM model, OpenAPI file or legacy code is in the corpus. The one code file, `lablink_mock.py`, is the external service this app calls: its contract is taken from `mock/README.md` and checked against the code by running it.

Who chose it, and when: auto-mode, 2026-12-26, recorded in PROJECT.md as ASSUMED.

## Business Capability Map

| Business capability | Source components | Rough size (entities/screens) | Owner / team (if known) |
|---|---|---|---|
| Access, roles, conflicts of interest, contact links | SPEC §2, BR-03..07, BR-09 | 4 entities, 1 screen | Administrator |
| Establishments | SPEC §3.1/3.3, BR-08 | 2 entities, 2 screens | Team lead |
| Checklist versions | SPEC §3.6/3.7, BR-19 | 2 entities, 1 screen | Administrator |
| Planning and inspections | SPEC §5.1, BR-10..18, BR-20..24 | 2 entities, 3 screens | Inspector, team lead |
| Samples and laboratory link | SPEC §5.2, BR-27..34, mock/README.md | 3 entities, 2 screens | Inspector |
| Corrective actions and extensions | SPEC §5.3, BR-21, BR-25/26 | 2 entities, 2 screens | Business contact, inspector |
| Penalties | SPEC §5.4, BR-35..39 | 1 entity, 1 screen | Legal officer |
| Administration and daily processing | BR-01, BR-27, BR-40..43 | 2 entities, 1 screen | Administrator |
| Dashboard and CSV export | BR-44..47 | 0 entities, 1 screen | Team lead, auditor |
| Audit trail | BR-48/49 | 1 entity, 1 screen | Auditor |

## Coverage Matrix

| Capability | Extractable? | Mapper -> BRD? | Reliable? | Verdict |
|---|---|---|---|---|
| Access, roles, conflicts of interest, contact links | Read directly | By hand | Yes, rules are numbered | **Manual** |
| Establishments | Read directly | By hand | Yes | **Manual** |
| Checklist versions | Read directly | By hand | Yes | **Manual** |
| Planning and inspections | Read directly | By hand | Yes, state table | **Manual** |
| Samples and laboratory link | Read directly | By hand | Yes, contract plus running mock | **Manual** |
| Corrective actions and extensions | Read directly | By hand | Yes, state table | **Manual** |
| Penalties | Read directly | By hand | Yes, state table and worked example | **Manual** |
| Administration and daily processing | Read directly | By hand | Yes | **Manual** |
| Dashboard and CSV export | Read directly | By hand | Yes | **Manual** |
| Audit trail | Read directly | By hand | Yes | **Manual** |

## Recommended Scope Subset

Everything in SPEC.md is in scope; this is the order.

- Access, establishments, checklist versions, audit trail -> **Manual** -> yes, first -> every other capability reads them, and row security is the riskiest part
- Planning and inspections -> **Manual** -> yes, second -> the core chain and the screen to impress
- Samples and laboratory link -> **Manual** -> yes, third -> only outside dependency; it feeds the score
- Corrective actions and extensions, penalties -> **Manual** -> yes, fourth -> exist only after an approval
- Administration, daily processing, dashboard, CSV export -> **Manual** -> yes, last -> calculate over all the rest

## Architecture Scale Flag

| Trigger | Fired? | Evidence |
|---|---|---|
| Capabilities with clearly independent release cadences, ownership, or security/regulatory domains | no | One authority, one release |
| In-scope entity/screen count large enough that `modularize-domain.md` would still land on 8-10+ modules after its own merge criteria | no | 17 entities, 15 screens |

Verdict: No concern. One app.

## Sign-off

Confirmed by: auto-mode (Interview mode: auto, nobody answers during this build) on 2026-12-26
