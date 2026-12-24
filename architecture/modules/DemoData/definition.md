# Module: DemoData

**Purpose:** Loads the demo data once into an empty database.

## Entities

| Entity | Attributes | Associations | Source |
|---|---|---|---|
| DemoState | LoadedOn | — | README.md |

Forms and views that are not stored are listed in the module brief.

## Key microflows

| Microflow | Does |
|---|---|
| ACT_Demo_Load | Loads the demo data once into an empty database |

## Pages / snippets

| Page | Purpose |
|---|---|

## Security

Module roles: none (after-startup only). No create, change or delete right on a persistent entity for any role; microflows check the weblog role.

## Dependencies

Reader, Entries, Weblogs, Planet, Platform
