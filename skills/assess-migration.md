# Migration Assessment: Investigating Non-Mendix Projects
**Applies to:** migration.

**Purpose:** find out what an existing application is, holds and does, before anyone chooses a pipeline or writes a BRD. The
result is one assessment document that Stage 0 triage reads.

> Upstream this file only pointed at a skill bundled with mxcli. That bundle is not on this route, so the process is written
> out here. The MCP server's own skill `mendix-migration` (`(skill 'mendix-migration)`) covers the target side per source
> platform; read it next to this one.

## The rules

- **Read the code, not the description of it.** Every finding names the file it came from.
- **Count, then judge.** A category without a number ("many integrations") is not assessed yet. Write `0` or `NOT READ`,
  never leave it out.
- **Look for rules outside the code.** Stored procedures, triggers, views, check constraints, scheduled scripts and
  framework annotations hold business rules that the application code never shows.
- **List what you will not migrate** (dead code, unused reports, retired features) with the reason.

## Steps

### 1. Identify the stack
Build and dependency files, languages, frameworks, database, hosting, entry points. Then check whether a pipeline fits:
`source-triage.md` and `pipelines/`. **Done when** each top-level folder has a one-line purpose.

### 2. Data model
Entities or tables with attributes, types, required and unique fields, relations with cardinality and delete behaviour,
enumerations and lookup tables, row volumes when a database is at hand. Mark tables the application never reads.

### 3. Business logic and rules (the part migrations fail on)
Per service, controller or procedure: what triggers it, what it changes, and which rules it holds. Keep separate lists for
validations, calculations, state transitions (from, to, who, condition) and scheduled work. Quote the condition as the
source has it; a paraphrase loses the edge case.

### 4. Pages and UI
Every screen with its route, its roles, its pattern (list, form, detail, dashboard, wizard), the data it shows and the
actions on it. Flag custom components with no obvious Mendix widget.

### 5. Integrations
Per external system: direction, protocol, authentication, payload, frequency, what happens when it is down. Include files,
mail, queues and direct database links.

### 6. Security
How users sign in, the role list, which role may do what per entity, and row-level rules (own records, own department,
locked by status). These become access rules and XPath constraints, so write the condition out.

### 7. Risks
Each risk with its effect and a proposed answer. Usual ones: logic in stored procedures, custom UI components, real-time
integrations, row-level security more complex than XPath allows, no test data, no one left who knows the rules.

## The report

One document with, in this order:

1. **Summary**: name, purpose, stack, size, complexity (low, medium, high) and why, proposed approach (all at once, phased,
   or running next to the old system).
2. **Inventory table**: entities, relations, enumerations, rules, validations, screens, integrations, roles, scheduled jobs;
   per row the count, the complexity and what was not read.
3. **Findings** of steps 2 to 6, each with its source file.
4. **Risks** (step 7) and **not migrated**, with reasons.
5. **Open questions** for the people who use the system.

**Done when** every inventory row holds a number or `NOT READ` with a reason, and every rule in the findings names a file.

## Where the assessment goes next

- **The assessment is an input, not a conclusion.** Its findings feed `source-triage.md`'s coverage matrix — triage checks the assessment against this toolkit's actual extractor/mapper coverage, decides whether pipeline automation is warranted (reuse vs build-new, per the two-way call), and recommends a slice ordering before any BRD is generated. Never jump from assessment straight to BRDs.
- **Cross-validation with the extraction pipeline.** For medium/large sources, run both the manual assessment and the stack's extraction pipeline (`pipelines/<stack>/`); discrepancies between the two are exactly the gaps `source-triage.md` exists to surface. The assessment finds intent, risk and what sits outside the code; the pipeline finds every construct and counts it.
- **Stage placement:** in `conversion-runbook.md` terms, the assessment is Stage 0 (Triage) input, owned by `ba-agent`, and its acceptance is part of the Stage 0 `✋` gate.
