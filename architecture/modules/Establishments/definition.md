# Establishments

**Purpose.** Establishments, contact links and conflicts of interest.

**Why a module.** Who may see which business is decided here; every other module follows this link for its access rules.

**BRDs.** F002. **Uses.** Core.

## Entities

| Entity | Stored | Attributes |
|---|---|---|
| Establishment | yes | Code, Name, Address, Kind, RiskClass, SizeClass, CurrentRating, NextDueDate, Revision |
| ContactLink | yes | LinkedOn |
| Conflict | yes | Reason, StartDate, EndDate, EndReason, Active |

## Associations

- `Establishments.Establishment` to `Core.District` (n:1): The district decides who sees the establishment (BR-03).
- `Establishments.ContactLink` to `Core.Profile` (n:1): The business contact; a link entity because each pair exists once and is audited.
- `Establishments.ContactLink` to `Establishments.Establishment` (n:1): The linked establishment.
- `Establishments.Conflict` to `Core.Profile` (n:1): The person who declared it.
- `Establishments.Conflict` to `Establishments.Establishment` (n:1): What the person must stay out of (BR-06).

## Pages

| Page | Purpose |
|---|---|
| Establishment_Overview | Find an establishment |
| Establishment_Detail | One establishment |
| Establishment_Edit | Add or change |
| ContactLink_New | Link a contact |
| Conflict_Overview | Conflicts of interest |
| Conflict_New | Declare a conflict |
| Conflict_End | End a conflict |

## Microflows

- `ACT_Establishment_Save`: Add or change an establishment
- `ACT_ContactLink_Save`: Add a link
- `ACT_ContactLink_Remove`: Remove a link
- `ACT_Conflict_Save`: Declare a conflict
- `ACT_Conflict_End`: End a conflict
- `SUB_Conflict_Has`: Does the user have an active conflict with the establishment
