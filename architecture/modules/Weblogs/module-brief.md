# Module Brief — Weblogs

- **Dependency order:** 2 (depends on: Platform) · **Build status:** in progress
- **Pointers:** BRD F003, F009, F010, F011 · plan rows 10–19 · access: plan section "Role-to-access table" · screens: design/interaction-model.md · tests: docs/progress/TEST-PLAN.md T-11, T-12, T-13, T-14, T-15, T-16, T-17, T-18, T-19, T-91, T-92, T-93, T-101, T-102, T-103, T-104, T-111, T-112 · exact rules: analysis/roller/knowledge-base/share/KB_accounts.md, KB_blogroll.md, KB_pings.md, KB_themes.md, KB_weblogs.md
- **Write route:** none — every element goes through a row script; Java bodies and theme files are written as files

## Field-level validation & edge cases

The KB files hold the order of checks, limits and defaults per field; they are read before a form is built.

| Field / action | Rule | Error path the user sees |
|---|---|---|
| Use the main menu | The main menu lists only weblogs with a confirmed membership, with name, address, role, published entry and approved comment counts and the links the role allows; a user without any sees an invitation to create one (F003/useCases/0/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Use the main menu | Accepting a pending invitation makes the membership real; declining deletes it; an invitation withdrawn meanwhile says so (F003/useCases/0/acceptanceCriteria/1; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Create a weblog | Creating is offered, opened and accepted by the server only while site.allowUserWeblogCreation is on (F003/useCases/1/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Create a weblog | Name, handle, e-mail, locale and time zone are required; the handle has only letters and digits and is unused; each refusal names the cause and stores nothing (F003/useCases/1/acceptanceCriteria/1; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Create a weblog | A new weblog has the creator as Admin, categories Technology, Finance and General with Technology as default, blogroll default with two links, media directory default, 15 entries per page, comments allowed without limit, no moderation, and an automatic ping for every target that is automatic by default (F003/useCases/1/acceptanceCriteria/2; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Change the weblog settings | Every setting of the source in scope is stored; the title is required; an entry count above site.pages.maxEntries or an invalid regular expression in the word list is refused and nothing is stored (F003/useCases/2/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Change the weblog settings | Making a weblog inactive switches its comments off and leaves it out of the public directory and the hot weblogs (F003/useCases/2/acceptanceCriteria/1; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Change the weblog settings | Applying the comment defaults changes allow comments and comment days of every existing entry of the weblog once, and nothing else of the entries (F003/useCases/2/acceptanceCriteria/2; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Change the weblog settings | E-mail notification is offered only while users.comments.emailnotify is on, moderation only while users.moderation.required is off; a box that is not offered is stored as off (F003/useCases/2/acceptanceCriteria/3; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Remove a weblog | After confirmation the weblog and everything of it is gone (entries, comments, tags, categories, blogroll, media files, templates, members and invitations, pings, hit count); its would-be-sent rows and the users stay (F003/useCases/3/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Manage members | All members are listed, pending and disabled ones included; roles are changed and members removed in one save, with the number of each (F003/useCases/4/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Manage members | Changing or removing your own Admin role and leaving no Admin are refused and then nothing changes (F003/useCases/4/acceptanceCriteria/1; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Invite a user | An enabled user who is neither member nor invited is stored as pending with the chosen role, and one mail row (From and Cc weblog address, To the user, subject Roller: Invitation to join weblog "name" (handle)) is made; every other user name is refused with the reason (F003/useCases/5/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Resign from a weblog | A member resigns after confirmation and loses all rights while entries and comments stay; the only Admin is not offered it and the server refuses it (F003/useCases/6/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Reset the hit count | Maintenance shows the hit count of today and resets it to 0 for this weblog only (F003/useCases/7/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Keep weblog screens closed for others | A user without the needed role on the weblog gets no data and changes nothing on any weblog screen: Limited only the entry editor, Author also entries, comments, categories and media files, Admin everything; a site administrator passes everywhere (F003/useCases/8/acceptanceCriteria/0; KB_weblogs, KB_accounts) | red block on the form names the cause; nothing is stored, input stays |
| Maintain blogrolls | A blogroll name is required (255) and unused in the weblog without regard to case; default can be neither renamed nor deleted; deleting removes its links after confirmation (F009/useCases/0/acceptanceCriteria/0; KB_blogroll) | red block on the form names the cause; nothing is stored, input stays |
| Maintain links | Name and URL are required, the URLs valid with http, https or ftp, the name unused in the folder; a new link comes last; links are listed by priority (F009/useCases/1/acceptanceCriteria/0; KB_blogroll) | red block on the form names the cause; nothing is stored, input stays |
| Maintain links | Selected links are moved to another blogroll of the weblog or deleted after confirmation (F009/useCases/1/acceptanceCriteria/1; KB_blogroll) | red block on the form names the cause; nothing is stored, input stays |
| Import OPML | A well-formed OPML file under 4 MB makes a new folder imported-date-time with a link for every leaf outline that has a title and an address, nested ones included; any other file is refused with the reason and nothing is stored (F009/useCases/2/acceptanceCriteria/0; KB_blogroll) | red block on the form names the cause; nothing is stored, input stays |
| Choose a theme | Basic and Gaurav are offered; a change to another shared theme or from custom to shared deletes the own stylesheet and keeps the other templates (F010/useCases/0/acceptanceCriteria/0; KB_themes) | red block on the form names the cause; nothing is stored, input stays |
| Choose a theme | A change to custom imports the templates of the shared theme when the weblog has no Weblog template, otherwise only when asked; importing overwrites the templates by action or name and removes action templates the theme lacks (F010/useCases/0/acceptanceCriteria/1; KB_themes) | red block on the form names the cause; nothing is stored, input stays |
| Edit the stylesheet | With a shared theme the stylesheet can be copied, saved, reverted to the text of the theme and deleted; with a custom theme only saved (F010/useCases/1/acceptanceCriteria/0; KB_themes) | red block on the form names the cause; nothing is stored, input stays |
| Maintain templates | A template is added with a name (required, 255, unused) and an action that is still free (custom theme: Weblog, Permalink, Search, Tag index, Custom; shared: Weblog, Custom) (F010/useCases/2/acceptanceCriteria/0; KB_themes) | red block on the form names the cause; nothing is stored, input stays |
| Maintain templates | The text of every template can be edited; name, description, link, hidden and navbar only of a custom template, with unused name and link (F010/useCases/2/acceptanceCriteria/1; KB_themes) | red block on the form names the cause; nothing is stored, input stays |
| Maintain templates | Weblog and _day cannot be removed while the theme is custom; others can after confirmation (F010/useCases/2/acceptanceCriteria/2; KB_themes) | red block on the form names the cause; nothing is stored, input stays |
| Switch custom themes off | While custom themes are not allowed the theme, stylesheet and template screens are not offered and refused by the server; stored themes and templates stay (F010/useCases/3/acceptanceCriteria/0; KB_themes) | red block on the form names the cause; nothing is stored, input stays |
| Set up pings of a weblog | All targets are listed by name with automatic on or off for this weblog; enabling twice makes one automatic ping (F011/useCases/0/acceptanceCriteria/0; KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Set up pings of a weblog | Send ping now makes one would-be-sent ping row (To the target, Subject the weblog name, Body its public address) at once, and is refused while ping processing is suspended (F011/useCases/0/acceptanceCriteria/1; KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Administer ping targets | Name (required, unused) and URL (required, http with a host) are checked; the automatic default matters only for weblogs created later (F011/useCases/1/acceptanceCriteria/0; KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Administer ping targets | Removing a target after confirmation also removes its automatic pings and waiting pings (F011/useCases/1/acceptanceCriteria/1; KB_pings) | red block on the form names the cause; nothing is stored, input stays |

## Golden-path data effects (what each key action must persist)

| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Create weblog | Weblog, Membership (Admin), 3 Category, BookmarkFolder with 2 Bookmark, MediaDirectory, AutoPing per automatic target | Membership_Weblog, Membership_Account, Weblog_DefaultCategory, Category_Weblog, BookmarkFolder_Weblog, Bookmark_BookmarkFolder, MediaDirectory_Weblog, AutoPing_* |
| Send invitation | Membership pending, one WouldBeSent | Membership_Weblog, Membership_Account |
| Accept | IsPending false | — |
| Save members | roles; removed memberships deleted | — |
| Save settings | Weblog; entries when defaults are applied | Weblog_DefaultCategory |
| Remove weblog | deletes everything of the weblog; WouldBeSent rows stay | — |
| Import theme | WeblogTemplate per theme template | WeblogTemplate_Weblog |
| Add link, import OPML | Bookmark, BookmarkFolder | Bookmark_BookmarkFolder, BookmarkFolder_Weblog |
| Enable ping | one AutoPing | AutoPing_PingTarget, AutoPing_Weblog |
| Send ping now | one WouldBeSent of kind Ping | — |

## Open business questions

- [x] none

## Document folder plan

- **Feature groups:** AutoPing, Bookmark, BookmarkEdit, Bookmarks, BookmarksImport, Folder, FolderEdit, HitCount, Invitation, Invite, MainMenu, Maintenance, Member, MemberResign, Members, MembersInvite, Opml, Ping, PingTarget, PingTargetEdit, PingTargets, Pings, Stylesheet, StylesheetEdit, Template, TemplateEdit, Templates, Theme, ThemeEdit, Weblog, WeblogCreate, WeblogRemove, WeblogSettings · plus `Common/`

| Document | Folder |
|---|---|
| SUB_Weblog_Check | `Weblog` |
| ACT_Weblog_Create | `Weblog` |
| ACT_WeblogSettings_Save | `WeblogSettings` |
| ACT_Weblog_Remove | `Weblog` |
| ACT_Members_Save | `Members` |
| ACT_Invite_Send | `Invite` |
| ACT_Member_Resign | `Member` |
| ACT_Invitation_Accept | `Invitation` |
| ACT_Invitation_Decline | `Invitation` |
| ACT_HitCount_Reset | `HitCount` |
| ACT_Folder_Save | `Folder` |
| ACT_Folder_Delete | `Folder` |
| ACT_Bookmark_Save | `Bookmark` |
| ACT_Bookmarks_Move | `Bookmarks` |
| ACT_Bookmarks_Delete | `Bookmarks` |
| ACT_Opml_Import | `Opml` |
| SUB_Theme_Import | `Theme` |
| ACT_Theme_Update | `Theme` |
| ACT_Stylesheet_Copy | `Stylesheet` |
| ACT_Stylesheet_Save | `Stylesheet` |
| ACT_Stylesheet_Revert | `Stylesheet` |
| ACT_Stylesheet_Delete | `Stylesheet` |
| ACT_Template_Add | `Template` |
| ACT_Template_Save | `Template` |
| ACT_Template_Remove | `Template` |
| ACT_AutoPing_Enable | `AutoPing` |
| ACT_AutoPing_Disable | `AutoPing` |
| ACT_Ping_SendNow | `Ping` |
| SUB_Pings_Queue | `Pings` |
| SUB_Pings_Process | `Pings` |
| ACT_PingTarget_Save | `PingTarget` |
| ACT_PingTarget_Remove | `PingTarget` |
| MainMenu | `MainMenu` |
| WeblogCreate | `WeblogCreate` |
| WeblogSettings | `WeblogSettings` |
| WeblogRemove | `WeblogRemove` |
| Members | `Members` |
| MembersInvite | `MembersInvite` |
| MemberResign | `MemberResign` |
| Maintenance | `Maintenance` |
| Bookmarks | `Bookmarks` |
| BookmarkEdit | `BookmarkEdit` |
| FolderEdit | `FolderEdit` |
| BookmarksImport | `BookmarksImport` |
| ThemeEdit | `ThemeEdit` |
| StylesheetEdit | `StylesheetEdit` |
| Templates | `Templates` |
| TemplateEdit | `TemplateEdit` |
| Pings | `Pings` |
| PingTargets | `PingTargets` |
| PingTargetEdit | `PingTargetEdit` |

Form objects and view objects are entities of this module; DS_ and SUB_ flows not listed go into the folder of the page they serve.

## Build steps

| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 11 | scripts/11-mainmenu.scm: MainMenu, WeblogCreate, weblog side menu | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | — | plan row 11 |
| 12 | scripts/12-settings.scm: WeblogSettings, WeblogRemove | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 12 |
| 13 | scripts/13-members.scm: Members, MembersInvite, MemberResign, Maintenance | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 13 |
| 14 | scripts/14-blogroll.scm: Bookmarks, BookmarkEdit, FolderEdit | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 14 |
| 15 | scripts/15-opml.scm: BookmarksImport | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 15 |
| 16 | scripts/16-themes.scm: ThemeEdit, StylesheetEdit | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 16 |
| 17 | scripts/17-templates.scm: Templates, TemplateEdit | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 17 |
| 18 | scripts/18-pings.scm: Pings, PingTargets, PingTargetEdit | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 18 |

## Ready-check

- [x] Every pointer resolves
- [x] Every action this phase builds has a validation row; no integration calls
- [x] Every create or change action has a golden-path row
- [x] No open business question blocks this phase
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps has a row for every script of this phase
