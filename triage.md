# Source Triage: SafePlate

**Stage 0, requirements-driven.** Reasoning: `skills/source-triage.md`. Corpus: `sources/README.md`, `sources/SPEC.md`,
`sources/mock/README.md`, `sources/mock/lablink_mock.py` (4 files, all opened and read whole, 2026-12-26).

## Extraction Approach

| Decision | Chosen? | Which pipeline / what has to be built |
|---|---|---|
| **Reuse existing pipeline** | N/A | No legacy code. The one code file, `mock/lablink_mock.py`, is a test double whose contract is written out in `mock/README.md` |
| **Build new pipeline** | N/A | SPEC.md holds entity, state and rule tables in Markdown; they are lifted as stated into the BRDs (each rule text copied verbatim with its line number) |

Reasoning: text-native Markdown corpus, read whole. Extractable structure (17 entities, 4 state tables, 52 rules) is lifted one to one, checked by count (52 of 52 rules, 25 of 25 use cases).

Who chose it, and when: auto-mode, 2026-12-26 (PROJECT.md, Stage 0).

## Business Capability Map

| Business capability | Source components | Rough size (entities/screens) | Owner / team (if known) |
|---|---|---|---|
| Establishments, contacts and conflicts of interest | SPEC.md §3 items 1-5, BR-03 to BR-09 | 5 entities, 5 screens | not stated |
| Checklist versions | SPEC.md BR-19, UC-21 | 2 entities, 2 screens | not stated |
| Planning and carrying out inspections | SPEC.md §5.1, BR-10 to BR-18 | 2 entities, 3 screens | not stated |
| Samples and laboratory link | SPEC.md §5.2, BR-27 to BR-34, mock/README.md, mock/lablink_mock.py | 3 entities, 3 screens | not stated |
| Approval, corrective actions and extensions | SPEC.md §5.3, BR-20 to BR-26 | 2 entities, 4 screens | not stated |
| Penalties | SPEC.md §5.4, BR-35 to BR-39 | 1 entity, 4 screens | not stated |
| Daily processing, dashboard, export, audit trail | SPEC.md BR-40 to BR-49 | 2 entities, 4 screens | not stated |
| Settings and holidays | SPEC.md BR-01, BR-27, BR-36 | 2 entities, 3 screens | not stated |
| Demo data and run contract | README.md | loads 7 establishments, 10 inspections, 17 users | not stated |

## Coverage Matrix

| Capability | Extractable? | Mapper -> BRD? | Reliable? | Verdict |
|---|---|---|---|---|
| Establishments, contacts and conflicts of interest | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Checklist versions | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Planning and carrying out inspections | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Samples and laboratory link | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Approval, corrective actions and extensions | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Penalties | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Daily processing, dashboard, export, audit trail | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Settings and holidays | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |
| Demo data and run contract | Yes, Markdown tables | By hand, lifted verbatim | Yes, counted | **Ready** |

## Recommended Scope Subset

The whole specification is in scope. Order:

- Establishments, contacts and conflicts of interest -> **Ready** -> yes -> every other part hangs on it
- Checklist versions -> **Ready** -> yes -> an inspection needs an Active version
- Planning and carrying out inspections -> **Ready** -> yes -> the core of the app
- Samples and laboratory link -> **Ready** -> yes -> the inspection cannot be approved without it
- Approval, corrective actions and extensions -> **Ready** -> yes -> follows the inspection
- Penalties -> **Ready** -> yes -> needs overdue actions
- Daily processing, dashboard, export, audit trail -> **Ready** -> yes -> reads what the others write
- Settings and holidays -> **Ready** -> yes -> rates and working days feed the rules
- Demo data and run contract -> **Ready** -> yes -> the reviewer starts from it; built right after the data model

## Architecture Scale Flag

| Trigger | Fired? | Evidence |
|---|---|---|
| Capabilities with clearly independent release cadences, ownership, or security/regulatory domains | no | one authority, one release |
| In-scope entity/screen count large enough that `modularize-domain.md` would still land on 8–10+ modules after its own merge criteria | no | 17 entities, 15 screens |

Verdict: No concern. One Mendix app.

## Sign-off

Confirmed by: auto-mode (Interview mode: auto, assumed on the standing brief) on 2026-12-26
