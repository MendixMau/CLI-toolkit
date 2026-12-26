# Checklists

**Purpose.** Checklist versions and their questions.

**Why a module.** Own life cycle (draft, active, retired) and own users (administrators).

**BRDs.** F003. **Uses.** Core.

## Entities

| Entity | Stored | Attributes |
|---|---|---|
| ChecklistVersion | yes | VersionNumber, State, ActivatedOn |
| Question | yes | Code, QuestionText, Severity, Points, SortOrder, Revision |

## Associations

- `Checklists.Question` to `Checklists.ChecklistVersion` (n:1): Questions live and die with their version.
- `Checklists.ChecklistVersion` to `Core.Profile` (n:1): Last edited by and activated by: two people by rule BR-19.

## Pages

| Page | Purpose |
|---|---|
| Checklist_Overview | List of versions |
| Checklist_Detail | Questions of a version |
| Question_Edit | Add or change a question |

## Microflows

- `ACT_Draft_Start`: Copy the Active version to a Draft
- `ACT_Question_Save`: Add or change a question
- `ACT_Question_Remove`: Remove a question
- `ACT_Version_Activate`: Activate the Draft
