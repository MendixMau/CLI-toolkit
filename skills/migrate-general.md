# General Migration to Mendix Skill
**Applies to:** migration.

Guidance for migrating any legacy application to Mendix on the Mendix CLI. Platform-agnostic process; OutSystems 11 specifics live in `skills/source-os11.md`.

## When to Use This Skill

- Planning a migration from any legacy platform (OutSystems, K2, Oracle Forms, SAP WebDynpro, etc.) to Mendix
- Deciding design order and the order of the row scripts
- Applying the stub pattern for external integrations
- Understanding what the Mendix CLI cannot do for a migration

---

## 1. Correct Design Order — CRITICAL

**Domain → page sketch → logic + pages together.**

Do NOT write microflow signatures before sketching the page structure. Page design determines microflow signatures, not the other way around.

### Why this matters

A microflow called from a page button can only receive **entity objects** — not individual primitives (String, Integer, etc.). The objects available to that button depend on which data views enclose it on the page. Designing microflows before pages means guessing what objects are in scope, and the guess is often wrong.

**Concrete failure:** `ACT_OrderCustomerBase_Create` was initially designed with 8 individual String parameters (CompanyName, PostalCode, etc.). The correct design is `(Header: ApplicationCommonHeader, SearchResult: PartnerSearchResult)` — two objects the page already has in scope. The 8-string version required a refactor.

### Design order per feature

1. Review source screenshots / requirements for this feature
2. Sketch page data view nesting: which DV holds which object, what each button has in scope
3. Remember: a button inside a nested DV has access to objects from **all enclosing DVs**, not just the innermost one
4. Derive microflow parameter signatures from the sketch
5. Write and apply microflows (row script, `mendixcli-build-loop.md`)
6. Build pages to match, in the same or the next row

---

## 2. Row Order: domain before logic

One plan row is one Scheme script, `scripts/<row>.scm` (`mendixcli-build-loop.md`). Settle the domain model before the logic
that reads it: a rename or a dropped attribute after the microflows exist breaks every flow and page that names it.

1. enumerations, entities, associations **and their access rules, in the same row** (`security-is-not-a-later-script.md`)
2. stubs for external systems (§3)
3. microflows, in dependency order: a called flow before its caller
4. pages, then navigation and page access

Within a feature the design order of §1 still decides the microflow signatures. A domain change found during a later row is
its own small row, gated before the logic goes on, and never an edit slipped into a microflow script.

---

## 3. Stub Pattern for External Integrations

All external calls that cannot be implemented in the POC follow this pattern:

1. Microflow `Module.STUB_ExternalSystem_Operation`, parameter `Request` of type `Module.RequestNPE`, returning `Module.ResultNPE`.
2. Log step, level `warning`, node `'Module'`: `STUB_ExternalSystem_Operation: skipped (POC stub). Key=` plus the key field.
3. Create the `Module.ResultNPE` with `IsSuccess` = true and `ResultCode` = `'STUB-001'`.
4. Return it.

The step forms are in the server skill `mendix-microflows` and `mendixcli-idioms.md`.

**Rules:**
- Name prefix: `STUB_` — makes stubs searchable and distinguishable
- Signature: identical to the real operation (same params + return type) — callers need no changes when the stub is replaced
- Body: warning log + hardcoded happy-path return
- Phase 1 real implementation: replace the body only, callers unchanged

---

## 4. NPE as Form Backing Object (Dto Pattern)

A page that edits data not yet ready to save binds to a non-persistent entity instead of the persistent one:

- name it after the entity it backs with the `_Dto` suffix;
- an init microflow (e.g. `ACT_Entity_InitNew`) creates and fills it, and is the page's data source;
- the page edits it, a `VAL_` flow checks it, and the save action copies it to the persistent entity and commits that;
- the Dto itself is never committed.

### NPE associations

NPEs can have associations to other NPEs or persistent entities. Navigation works the same as for persistent entities in retrieve WHERE clauses and XPath expressions. Cross-module NPE associations are written with `add-association!` like any other.

---

## 5. Microflow Naming Conventions

| Prefix | Purpose | Example |
|--------|---------|---------|
| `ACT_` | Action — creates/modifies persistent state | `ACT_OrderDetail_SaveDraft` |
| `GET_` | Query — returns object(s), no side effects | `GET_OrderDetail_Dto` |
| `VAL_` | Validation — returns Boolean, fires validation feedback | `VAL_PaymentTerm` |
| `CAL_` | Calculation — returns derived value, no side effects | `CAL_AccountGroup` |
| `SUB_` | Sub-flow — internal helper, not called from pages | `SUB_BuildSAPRequest` |
| `STUB_` | Stub — placeholder for external call, same signature | `STUB_SAP_DuplicateCheck` |

---

## 6. Traps That Bite a Migration

The ledger of Mendix CLI errors is `mendixcli-gotchas.md`; the forms agents guess wrong are in `mendixcli-idioms.md`. One
rule belongs here because the source system hides it:

### CE0854: Association set on the wrong entity (direction error)

An association is changed on the entity that **owns it**, the "from" side (the foreign key is there).

| Association `OrderAreaData_OrderDetail`, from `OrderAreaData` to `OrderDetail` | Result |
|---|---|
| change step on `$OrderAreaData`, set the association to `$OrderDetail` | correct |
| change step on `$OrderDetail`, set the association to `$OrderAreaData` | CE0854 |

Read the association in the domain model first to see which entity is "from".

---

## 7. What the CLI Does Not Do for You

| Operation | On this route |
|---|---|
| Generate the scripts from a BRD | No Mendix CLI equivalent; `brd-to-build-plan.md`, then one script per row |
| Access rules stale after a domain change (CE0066) | Done in the row script; form in `mendixcli-gotchas.md` |
| Java action body | A source file, `javasource/<module>/actions/<ActionName>.java` |
| Legacy workflow definitions | Built by hand per row with server skill `mendix-workflows`; nothing converts them |

---

## 8. Security Setup Pattern

1. **Per domain row**: entities and their access rules together, in one apply. Never "security later"
   (`security-is-not-a-later-script.md` has the incident).
2. **Once, early**: module roles, user roles and demo users.
3. **Per logic or page row**: access of the module roles to the microflows and pages the row creates,
   `(allow! 'M.Page 'M.Role)`.
4. **After any domain change**: rerun the check; stale access rules show as CE0066 (`mendixcli-gotchas.md`).

---

## 9. OutSystems 11 Platform Concepts → Mendix Mapping

→ see `skills/source-os11.md` § Concept Mapping: OS 11 → Mendix (plus its Audit Field Standard, Integration Patterns and Message / Error Code Patterns sections) — when the legacy source is OutSystems 11.
