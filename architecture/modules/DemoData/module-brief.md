# Module Brief — DemoData

- **Dependency order:** 6 (depends on: Reader, Entries, Weblogs, Planet, Platform) · **Build status:** in progress
- **Pointers:** BRD F013 · plan rows 5–9 · access: plan section "Role-to-access table" · screens: design/interaction-model.md · tests: docs/progress/TEST-PLAN.md T-131 · exact rules: analysis/roller/knowledge-base/share/KB.md
- **Write route:** none — every element goes through a row script; Java bodies and theme files are written as files

## Field-level validation & edge cases

The KB files hold the order of checks, limits and defaults per field; they are read before a form is built.

| Field / action | Rule | Error path the user sees |
|---|---|---|
| Start with the demo data | After run/start.sh exactly the records of README.md exist, with dates relative to the day of the start, and every enabled demo user signs in with DEMO_PW (F013/useCases/0/acceptanceCriteria/0; KB) | red block on the form names the cause; nothing is stored, input stays |
| Start with the demo data | run/start.sh --keep-data keeps every record that users made or changed (F013/useCases/0/acceptanceCriteria/1; KB) | red block on the form names the cause; nothing is stored, input stays |
| Start with the demo data | run/stop.sh stops the app and ends with 0, also when nothing runs (F013/useCases/0/acceptanceCriteria/2; KB) | red block on the form names the cause; nothing is stored, input stays |

## Golden-path data effects (what each key action must persist)

| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Load | all records of sources/README.md, DemoState | as the modules above |

## Open business questions

- [x] none

## Document folder plan

- **Feature groups:** Demo · plus `Common/`

| Document | Folder |
|---|---|
| ACT_Demo_Load | `Demo` |

Form objects and view objects are entities of this module; DS_ and SUB_ flows not listed go into the folder of the page they serve.

## Build steps

| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 6 | scripts/06-site-admin.scm: SiteSettings, WouldBeSent pages and flows | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | — | plan row 6 |
| 7 | scripts/07-register.scm: Register, Activate, Welcome, sign-in page | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 7 |
| 8 | scripts/08-users.scm: Profile, UserAdmin, UserEdit | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 8 |

## Ready-check

- [x] Every pointer resolves
- [x] Every action this phase builds has a validation row; no integration calls
- [x] Every create or change action has a golden-path row
- [x] No open business question blocks this phase
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps has a row for every script of this phase
