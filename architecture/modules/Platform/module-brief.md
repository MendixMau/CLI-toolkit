# Module Brief — Platform

- **Dependency order:** 1 (depends on: none) · **Build status:** in progress
- **Pointers:** BRD F001, F002 · plan rows 1–9 · access: plan section "Role-to-access table" · screens: design/interaction-model.md · tests: docs/progress/TEST-PLAN.md T-01, T-02, T-03, T-04, T-06, T-08 · exact rules: analysis/roller/knowledge-base/share/KB_accounts.md, KB_pings.md
- **Write route:** none — every element goes through a row script; Java bodies and theme files are written as files

## Field-level validation & edge cases

The KB files hold the order of checks, limits and defaults per field; they are read before a form is built.

| Field / action | Rule | Error path the user sees |
|---|---|---|
| Register and activate an account | Register is offered and accepted only while users.registration.enabled is on; otherwise opening it says registration is closed and nothing is stored (F001/useCases/0/acceptanceCriteria/0; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Register and activate an account | User name must be letters and digits and unused whatever the letter case or state of the account; password and its confirmation must match; e-mail must be well formed; each refusal names the cause and keeps the form (F001/useCases/0/acceptanceCriteria/1; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Register and activate an account | A new account is enabled, has the editor role and today as registration date, and can sign in (F001/useCases/0/acceptanceCriteria/2; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Register and activate an account | With user.account.email.activation on the account is disabled until the code of the one would-be-sent activation mail (empty From and Weblog, link and bare code in the body) is entered; the code works once (F001/useCases/0/acceptanceCriteria/3; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Sign in and sign out | A correct user name and password opens the main menu; a wrong password, an unknown name and a disabled account are refused with one message (F001/useCases/1/acceptanceCriteria/0; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Sign in and sign out | Sign out ends the session and shows the public home (F001/useCases/1/acceptanceCriteria/1; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Change my own profile | Screen name, full name, e-mail, locale and time zone are required (255, 255, 255, 20, 20 characters) and stored; the user name is read only (F001/useCases/2/acceptanceCriteria/0; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Change my own profile | Password changes only when both boxes are filled and equal; one filled box is refused as not matching (F001/useCases/2/acceptanceCriteria/1; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Administer users | The list finds at most 50 users by the start of user name or e-mail, disabled ones included, and opens the user for editing (F001/useCases/3/acceptanceCriteria/0; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Administer users | Creating a user needs a free user name of letters and digits, a password and the profile fields; the editor role is always given, the administrator role when ticked (F001/useCases/3/acceptanceCriteria/1; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Administer users | Editing can change names, e-mail, password, enabled and the administrator role; taking the administrator role from yourself is refused while the other changes are stored; saving clears an activation code (F001/useCases/3/acceptanceCriteria/2; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Administer users | Disabling an account ends its running session and keeps its memberships and entries (F001/useCases/3/acceptanceCriteria/3; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Administer users | The user page lists the confirmed weblogs of the user with links to new entry, entries and settings, from where every screen of that weblog is reachable for the administrator (F001/useCases/3/acceptanceCriteria/4; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Administer users | A user without the administrator role cannot open any administration page by its address nor run its actions (F001/useCases/3/acceptanceCriteria/5; KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Change the server settings | All 20 settings are shown with the defaults of the source or of README.md and a change works at once (F002/useCases/0/acceptanceCriteria/0; KB_accounts, KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Change the server settings | A maximum that is not a whole number, or a size that is not a number, is refused by name and then nothing at all is stored; texts are trimmed (F002/useCases/0/acceptanceCriteria/1; KB_accounts, KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Read what would be sent | All rows are listed newest first with kind, created, weblog, from, to, cc, bcc, subject and body; nobody can change or delete a row (F002/useCases/2/acceptanceCriteria/0; KB_accounts, KB_pings) | red block on the form names the cause; nothing is stored, input stays |

## Golden-path data effects (what each key action must persist)

| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Register | Account with user role Editor; WouldBeSent row with activation on | System.UserRoles |
| Activate | Account enabled, code cleared | — |
| Save user | Account, roles; sessions ended when disabled | System.UserRoles |
| Save settings | the one SiteSettings record | — |

## Open business questions

- [x] none

## Document folder plan

- **Feature groups:** Accounts, Activate, Administration · plus `Common/`

| Document | Folder |
|---|---|
| ACT_Register_Save | `Accounts` |
| ACT_Account_Activate | `Accounts` |
| ACT_Profile_Save | `Accounts` |
| ACT_UserAdmin_Save | `Accounts` |
| ACT_SiteSettings_Save | `Administration` |
| ACT_Task_PublishScheduled | `Administration` |
| ACT_Task_ProcessPings | `Administration` |
| ACT_Task_ResetHits | `Administration` |
| Register | `Accounts` |
| Activate | `Activate` |
| Profile | `Accounts` |
| UserAdmin | `Accounts` |
| UserEdit | `Accounts` |
| SiteSettings | `Administration` |
| WouldBeSent | `Administration` |

Form objects and view objects are entities of this module; DS_ and SUB_ flows not listed go into the folder of the page they serve.

## Build steps

| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 2 | scripts/02-domain.scm: roles, all entities, enumerations, associations, indexes, access rules: domain model of six modules, user roles Guest, Editor, Administrator | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | — | plan row 2 |
| 3 | scripts/03-shared.scm + javasource: Java helpers, SUB_Weblog_Check, SUB_Mail, layouts, theme: shared logic, layouts App and Reader, theme from design/ds.css | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 3 |
| 5 | scripts/05-demo.scm + run/start.sh, run/stop.sh: DemoData.ACT_Demo_Load, start scripts, RUN.md | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 5 |
| 6 | scripts/06-site-admin.scm: SiteSettings, WouldBeSent pages and flows | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 6 |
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
