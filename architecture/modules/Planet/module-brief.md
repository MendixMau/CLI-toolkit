# Module Brief — Planet

- **Dependency order:** 5 (depends on: Platform) · **Build status:** in progress
- **Pointers:** BRD F012 · plan rows 37–98 · access: plan section "Role-to-access table" · screens: design/interaction-model.md · tests: docs/progress/TEST-PLAN.md T-121, T-122 · exact rules: analysis/roller/knowledge-base/share/KB_planet.md
- **Write route:** none — every element goes through a row script; Java bodies and theme files are written as files

## Field-level validation & edge cases

The KB files hold the order of checks, limits and defaults per field; they are read before a form is built.

| Field / action | Rule | Error path the user sees |
|---|---|---|
| Administer groups | Custom groups are listed by title without all; title and handle are required, the handle all is refused, at most 32 characters; a group is deleted after confirmation and its subscriptions stay with their other groups (F012/useCases/0/acceptanceCriteria/0; KB_planet) | red block on the form names the cause; nothing is stored, input stays |
| Administer groups | The default group all can be neither renamed nor deleted (F012/useCases/0/acceptanceCriteria/1; KB_planet) | red block on the form names the cause; nothing is stored, input stays |
| Administer subscriptions | A feed URL starting with http:// or https:// is added with itself as title and shared by every group that has it; adding it twice changes nothing; other text is refused; removing takes it only from this group (F012/useCases/1/acceptanceCriteria/0; KB_planet) | red block on the form names the cause; nothing is stored, input stays |

## Golden-path data effects (what each key action must persist)

| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Save group | PlanetGroup | PlanetGroup_Planet |
| Add subscription | Subscription found or made, linked | Subscription_PlanetGroup |

## Open business questions

- [x] none

## Document folder plan

- **Feature groups:** PlanetGroup, PlanetGroupEdit, PlanetGroups, Subscription · plus `Common/`

| Document | Folder |
|---|---|
| ACT_PlanetGroup_Save | `PlanetGroup` |
| ACT_PlanetGroup_Delete | `PlanetGroup` |
| ACT_Subscription_Add | `Subscription` |
| ACT_Subscription_Remove | `Subscription` |
| PlanetGroups | `PlanetGroups` |
| PlanetGroupEdit | `PlanetGroupEdit` |

Form objects and view objects are entities of this module; DS_ and SUB_ flows not listed go into the folder of the page they serve.

## Build steps

| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 38 | scripts/38-planet-groups.scm: PlanetGroups, PlanetGroupEdit | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | — | plan row 38 |
| 39 | scripts/39-planet-subs.scm: Subscriptions of a group | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 39 |

## Ready-check

- [x] Every pointer resolves
- [x] Every action this phase builds has a validation row; no integration calls
- [x] Every create or change action has a golden-path row
- [x] No open business question blocks this phase
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps has a row for every script of this phase
