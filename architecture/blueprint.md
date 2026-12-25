# Architecture blueprint: SafePlate

One Mendix app, three modules, one responsive web profile, six user roles.

## Layers

```mermaid
graph TD
  Oversight[Oversight: start pages, dashboard, daily processing, export, demo data] --> Inspections
  Oversight --> Core
  Inspections[Inspections: checklists, inspections, samples, actions, penalties] --> Core
  Core[Core: establishments, conflicts, settings, audit, shared rules]
  Inspections -->|REST| Lab((LabLink))
```

## How a state change works

1. The client passes the object or a form object to one microflow.
2. `SUB_Lock` writes the single lock row, so changes run one after another.
3. The microflow reads the record fresh, checks role, district, conflict, state and conditions.
4. It writes the change and exactly one audit line, or returns a sentence that says what is wrong; then nothing is written.

## Modules

| Module | Layer | Definition |
|---|---|---|
| Core | Common | modules/Core/definition.md |
| Inspections | Domain+Logic | modules/Inspections/definition.md |
| Oversight | UI | modules/Oversight/definition.md |

## State machines

Enumerations, not workflows: the four tables of SPEC section 5 are short, every step is one click by one role, and the state must live on the record for lists, filters and the export.

## Journeys across roles

The process map (`design/process-map.html`) holds the six processes with one lane per role.

## Role model

One user role per role of SPEC section 2; the table of rows per role stands in `build-plan.md`.

## Fit-gap

Marketplace review done against `marketplace-catalogue.md`, 2026-12-25. Nothing is bought: no capability needs a module the blank app does not carry.

| Source capability | Mendix approach | Verdict | Reason |
|---|---|---|---|
| Roles, sign-in, row access (BR-03 to 06) | module and user roles, entity access with XPath | **Config** | platform security |
| Lists with search and filters (SC-03, 05, 11, 12, 15) | Data Grid 2 with text and dropdown filters | **Native** | ships with the app |
| State changes (section 5) | microflows with a lock and a fresh read | **Build** | rules are specific to this app; a workflow would keep a second state beside the record |
| Working days, score, penalty amount | microflows with Decimal | **Build** | BR-01, 02, 17, 36 |
| Laboratory link | Call REST, JSON structures, import mappings | **Native** | contract in mock/README.md |
| Outcome stored before and after a slow call | Java action that ends the running transaction | **Build** | Marketplace: Community Commons not used because it needs a manual download and brings about 100 unused actions for one call |
| Daily processing, 10-minute rhythm | scheduled events | **Native** | BR-32, 40 |
| CSV export | microflow builds the text, a Java action writes it into a file document | **Build** | Marketplace: Community Commons (StringToFile) not used because it needs a manual download; Excel Exporter writes no CSV |
| Dashboard | figures and state bars built from standard widgets | **Native** | Marketplace: Charts not used because BR-45 asks for numbers, not series |
| Audit trail | one entity written by one microflow | **Build** | BR-48 fixes the exact lines |
| Demo data and users | after-startup microflow, password from the environment | **Build** | README run contract |
