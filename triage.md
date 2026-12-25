# Source Triage: SafePlate

**Stage 0 — every entry mode.** This file is the Stage 0 deliverable named by
`skills/conversion-runbook.md` and gated by `bin/gate-check.sh <project> 0`. Fill it in by
following `skills/source-triage.md` — that skill is the reasoning, this file is only where the
answers land. Render it for review with `bin/triage-report.sh <project>` → `analysis/triage.html`.

**Never delete this file.** Whatever your entry mode, `gate-check.sh` would then report
*"triage.md not found"* — an unanswered gate rather than a settled one, and telling those two
apart is the only reason the gate exists. Until 2026-08-20 this header said the opposite
(*"requirements-driven or greenfield — delete this file"*) while the gate required it
unconditionally. Real sessions found the contradiction, correctly guessed that keeping the file
and marking rows `N/A` was the intent, and had to stop and ask. The instruction is now the one
they reverse-engineered.

**Stage 0 is the scope stage, not the extractor stage.** Only the *extraction* parts below need a
codebase. What varies by mode:

- **Migration** — everything applies.
- **Requirements-driven** — the Extraction Approach and Coverage Matrix rows are `N/A` **only if
  the corpus holds no extractable structure at all**. Open the folder before deciding: a DB schema
  or table dump, an ORM model, an OpenAPI/GraphQL contract, or entity/field tables inside a spec
  are extractable structure, and each gets a Coverage Matrix row and the two-way call above,
  exactly as a codebase would. Mark `N/A` on evidence (*"prose only — no schema anywhere in the
  corpus"*), never on the entry-mode label: "requirements-driven" says where the project came
  from, not what is in the folder. The Business Capability Map and the Recommended Scope Subset
  **still apply and still matter** — a document corpus has capabilities and a slice order exactly
  like a codebase does. Run `bin/source-sufficiency.sh` over the corpus.
- **Requirements-driven from a conversation (no corpus)** — mark the extraction rows *and* the
  coverage matrix `N/A`. The scope subset is still the deliverable.

**Documents plus a database schema is not a documents-only source.** A table schema, an ORM model
or an OpenAPI contract is extractable structure and grades as such, whatever the markdown around
it looks like.

---

## Extraction Approach

| Decision | Chosen? | Which pipeline / what has to be built |
|---|---|---|
| **Reuse existing pipeline** | N/A | N/A (text-native corpus): `sources/README.md`, `sources/SPEC.md` and `sources/mock/README.md` are Markdown read whole; no legacy code, schema, dump or API document |
| **Build new pipeline** | N/A | N/A (text-native corpus): the 17 entity descriptions in SPEC §3 are lifted by hand into the BRDs; `sources/mock/lablink_mock.py` is a test double, not behaviour to convert |

Reasoning: the only code in the corpus is the laboratory mock, which stands outside the app; its contract is written out in `mock/README.md`.

Who chose it, and when: auto-mode, 2026-12-25 (recorded in PROJECT.md)

---

## Business Capability Map

| Business capability | Source components | Rough size (entities/screens) | Owner / team (if known) |
|---|---|---|---|
| Register: establishments, contacts, conflicts, holidays, settings, audit | SPEC §3 1-5, 15-17; BR-01 to BR-09, BR-48, 49 | 8 entities, 6 screens | Team leads, administrators |
| Inspections: checklists, planning, answers, scoring, approval | SPEC 5.1; BR-10 to BR-24 | 4 entities, 3 screens | Inspectors, team leads |
| Laboratory: samples, hand-in, synchronisation, log | SPEC 5.2; BR-27 to BR-34; `mock/README.md`, `mock/lablink_mock.py` | 3 entities, 2 screens | Inspectors, administrators |
| Corrective actions and extensions | SPEC 5.3; BR-21, 25, 26 | 2 entities, 2 screens | Business contacts, inspectors, team leads |
| Penalties | SPEC 5.4; BR-35 to BR-39 | 1 entity, 2 screens | Legal officers, team leads |
| Oversight: daily processing, start pages, dashboard, export | BR-40 to BR-47 | 0 entities, 3 screens | Administrators, team leads, auditors |

---

## Coverage Matrix

| Capability | Extractable? | Mapper -> BRD? | Reliable? | Verdict |
|---|---|---|---|---|
| Register | N/A (text-native corpus) | By hand | Yes, specified | **Manual** |
| Inspections | N/A (text-native corpus) | By hand | Yes, specified | **Manual** |
| Laboratory | N/A (text-native corpus) | By hand | Yes, runnable mock | **Manual** |
| Corrective actions and extensions | N/A (text-native corpus) | By hand | Yes, specified | **Manual** |
| Penalties | N/A (text-native corpus) | By hand | Yes, worked examples | **Manual** |
| Oversight | N/A (text-native corpus) | By hand | Yes, specified | **Manual** |

---

## Recommended Scope Subset

Full scope in one pass, in this order:

- Register -> **Manual** -> yes -> every other capability reads establishments, conflicts and settings
- Inspections -> **Manual** -> yes -> the core chain and the screen to impress
- Laboratory -> **Manual** -> yes -> gates the approval
- Corrective actions and extensions -> **Manual** -> yes -> come from the approval
- Penalties -> **Manual** -> yes -> need Overdue actions
- Oversight -> **Manual** -> yes -> reads all of the above

---

## Architecture Scale Flag

| Trigger | Fired? | Evidence |
|---|---|---|
| Capabilities with clearly independent release cadences, ownership, or security/regulatory domains | no | one authority, one process chain |
| In-scope entity/screen count large enough that `modularize-domain.md` would still land on 8–10+ modules | no | 17 entities, 15 screens |

Verdict: No concern

---

## Sign-off

Confirmed by: auto-mode (Interview mode: auto, set by coordinator-prepared) on 2026-12-25; a person confirms the assumed decisions in PROJECT.md before release.
