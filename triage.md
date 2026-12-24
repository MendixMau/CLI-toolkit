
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

**This is a two-way call, not three-way, and it is the user's call, not the agent's.** Tick one
row. There is no third option and no manual-only path: field finding, recorded in
`source-triage.md`'s Core Principle, is that reading source without an extractor missed
information even on small, cleanly structured apps. A small app still gets an extractor; it just
means the extractor is small too. Inventing a third row here — "direct read", "no extractor
needed" — is the specific drift this scaffold exists to prevent (PROJECT-A, 2026).

| Decision | Chosen? | Which pipeline / what has to be built |
|---|---|---|
| **Reuse existing pipeline** | N/A (text-native corpus) | no legacy code; the entity tables stand in SPEC.md §3 as prose and are read whole |
| **Build new pipeline** | N/A (text-native corpus) | the only code file is the laboratory mock (330 lines), read whole as a contract, not as an app to convert |

Reasoning: 3 Markdown files and one 330-line mock. SPEC.md §3 lists 17 entities as prose, §5 four state tables; both are lifted into the BRDs by hand, one finding per rule number.

Who chose it, and when: auto-mode, 2026-12-24 (ASSUMED, PROJECT.md)

---

## Business Capability Map

Business capabilities, not source file or class names. Step 2 of `source-triage.md`. Both the
scope section below and `modularize-domain.md` read this table later, so it is built once, here.

| Business capability | Source components | Rough size (entities/screens) | Owner / team (if known) |
|---|---|---|---|
| Establishments, contacts, conflicts of interest | SPEC BR-03 to BR-09, SC-03, SC-04, SC-07 | 5 entities, 3 screens | auto-mode |
| Checklists and inspections | SPEC §5.1, BR-10 to BR-24, SC-05, SC-06, SC-13 | 4 entities, 3 screens | auto-mode |
| Samples and laboratory link | SPEC §5.2, BR-27 to BR-34, mock/README.md, SC-08, SC-09 | 3 entities, 2 screens | auto-mode |
| Corrective actions and extensions | SPEC §5.3, BR-21, BR-25, BR-26, SC-10, SC-11 | 2 entities, 2 screens | auto-mode |
| Penalties | SPEC §5.4, BR-35 to BR-39, SC-12 | 1 entity, 1 screen | auto-mode |
| Daily processing, dashboard, export, audit, administration | SPEC BR-40 to BR-49, SC-01, SC-02, SC-14, SC-15 | 3 entities, 4 screens | auto-mode |

---

## Coverage Matrix

Step 3 of `source-triage.md`. One row per capability above. Answer, per capability: can it be
extracted automatically, does a mapper exist to turn that extraction into a BRD, and is the
output reliable enough to trust without heavy rework.

| Capability | Extractable? | Mapper -> BRD? | Reliable? | Verdict |
|---|---|---|---|---|
| Establishments, contacts, conflicts of interest | N/A (text-native corpus) | N/A | N/A | **Manual** |
| Checklists and inspections | N/A (text-native corpus) | N/A | N/A | **Manual** |
| Samples and laboratory link | N/A (text-native corpus) | N/A | N/A | **Manual** |
| Corrective actions and extensions | N/A (text-native corpus) | N/A | N/A | **Manual** |
| Penalties | N/A (text-native corpus) | N/A | N/A | **Manual** |
| Daily processing, dashboard, export, audit, administration | N/A (text-native corpus) | N/A | N/A | **Manual** |

**The five verdicts. Use these words; do not invent a sixth.** They mirror
`architecture-blueprint.md`'s fit-gap vocabulary on purpose, so the two documents stay legible
side by side.

- **Ready** — extract and map today, and trust the output.
- **Extract-only** — the JSON extracts fine, but no mapper exists for this shape yet.
- **Manual** — skip automation; this capability's BRD is written by hand.
- **Defer** — out of scope for this phase; revisit later.
- **Unknown** — cannot be assessed yet; needs a spike.

---

## Recommended Scope Subset

Step 4 of `source-triage.md`. **A slice is an ordering, not an exclusion.** The whole source is
always in scope; this section decides sequencing, not what gets dropped. Do not force POC framing
onto a project committed to a full migration — the decision (which capabilities go first) is the
same either way.

Two things this recommendation must NOT rest on alone: extraction cleanliness (the easiest
capability to automate is not automatically the right one to migrate first — ask the user about
business priority), and "everything is Ready, so do it all at once" (a large first slice needs
the same dependency and priority reasoning as a small one).

Format: capability -> verdict -> recommended for this slice (yes/no/deferred) -> why.

- 1. Establishments, contacts, conflicts of interest -> **Manual** -> yes -> everything else hangs on the district and conflict rows
- 2. Checklists and inspections -> **Manual** -> yes -> the core chain; SC-06 is the screen to impress
- 3. Samples and laboratory link -> **Manual** -> yes -> blocks approval while unfinished
- 4. Corrective actions and extensions -> **Manual** -> yes -> come into being on approval
- 5. Penalties -> **Manual** -> yes -> need an overdue action
- 6. Daily processing, dashboard, export, audit, administration -> **Manual** -> yes -> read or move what the others made


---

## Architecture Scale Flag

Step 5 of `source-triage.md`. Does this need multiple Mendix **apps** — separate runtimes and
databases integrated over REST/OData/Business Events — rather than multiple modules inside one?

**Flag it, do not answer it unilaterally.** This toolkit has not validated multi-app
decomposition criteria against a real large migration. Raise it as an open question in
`PROJECT.md` when BOTH triggers fire, and resolve "one app or several" BEFORE
`modularize-domain.md` draws module boundaries — the app-count question is upstream of the
module-count question.

| Trigger | Fired? | Evidence |
|---|---|---|
| Capabilities with clearly independent release cadences, ownership, or security/regulatory domains | no | one authority, one release |
| In-scope entity/screen count large enough that `modularize-domain.md` would still land on 8–10+ modules after its own merge criteria | no | 17 entities, 15 screens |

Verdict: No concern — one app.

---

## Sign-off

Confirmed by: auto-mode (kickoff recorded by coordinator-prepared: full build of the whole specification) on 2026-12-24 — recorded ASSUMED in PROJECT.md, a person confirms before release.

Sign-off means a human saw the scope and said go — the extraction decision, the coverage verdicts
and the slice ordering — not that this file is filled in.

**This is a low bar on purpose, and it is not a signature.** "Confirmed in chat, 2026-08-20" is a
complete answer. So is "user said move to the next stage". A full name is *not* required and must
not be chased: the gate is checking that somebody was asked, not maintaining an audit trail, and a
session that interrogates a colleague for their legal name before it will proceed has turned a
five-second confirmation into an obstacle. Do not block on it, do not ask twice, and never invent
a name to get past it.

The one thing `gate-check.sh <project> 0` refuses is this file signing *itself* off — the shipped
bracketed placeholder, and an empty value. Record the same decision in `PROJECT.md` as `CONFIRMED`
(or `ASSUMED`, if the user answered "you decide" — never if the question went unasked).
