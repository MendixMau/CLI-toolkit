# Oversight

**Purpose.** Dashboard, CSV export and daily processing.

**Why a module.** Reads and drives all modules; nothing depends on it.

**BRDs.** F009. **Uses.** Core, Establishments, Inspections, Laboratory, Penalties.

## Entities

| Entity | Stored | Attributes |
|---|---|---|
| CsvExport | yes | CreatedOn |

## Associations

None of its own.

## Pages

| Page | Purpose |
|---|---|
| Dashboard | Figures |
| Export | Export inspections |
| DailyRun | Run daily processing |

## Microflows

- `ACT_DailyRun`: Run by hand
- `SUB_DailyRun`: BR-41 to 43
- `SCE_DailyRun`: 02:00 UTC
- `DS_Dashboard`: BR-45
- `ACT_Export`: BR-46
