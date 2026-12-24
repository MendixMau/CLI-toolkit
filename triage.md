# Source Triage: Fernwater Blogs (Apache Roller 6.1.3)

Stage 0 deliverable. Rendered by `bin/triage-report.sh` to `analysis/triage.html`.

## Extraction Approach

| Decision | Chosen? | Which pipeline / what has to be built |
|---|---|---|
| **Reuse existing pipeline** | no | none of the shipped pipelines reads Struts 2 actions, JPA ORM XML and JSP |
| **Build new pipeline** | yes | `analysis/roller/extract.py`: entities from `*.orm.xml`, actions and allowed methods from `struts.xml`, permissions from the action classes, screens from the JSP files, settings from `runtimeConfigDefs.xml`, validation files; ground truth: the 39 screens, 26 entities and 20 settings that MIGRATION-SCOPE.md counts |

Reasoning: the source is structured (XML mappings, one action class per screen), so a small extractor gives the denominators; the rules inside the methods are then read per area into knowledge-base files with source references.

Who chose it, and when: auto-mode, 2026-12-24, recorded in PROJECT.md.

## Business Capability Map

| Business capability | Source components | Rough size (entities/screens) | Owner / team (if known) |
|---|---|---|---|
| Accounts and sign-in | core/Login, Register, Profile; admin/UserAdmin, UserEdit; JPAUserManagerImpl | 2 entities, 6 screens | unknown |
| Server administration | admin/GlobalConfig, JPAPropertiesManagerImpl, new Scheduled tasks and Would be sent pages, MailUtil | 2 entities, 3 screens | unknown |
| Weblogs and members | core/CreateWeblog, MainMenu; editor/WeblogConfig, WeblogRemove, Members, MembersInvite, MemberResign, Maintenance; JPAWeblogManagerImpl | 3 entities, 8 screens | unknown |
| Entries and categories | editor/EntryEdit, Entries, EntryRemove, Categories, CategoryEdit, CategoryRemove; JPAWeblogEntryManagerImpl; ScheduledEntriesTask | 4 entities, 6 screens | unknown |
| Comments and spam | editor/Comments, admin/GlobalCommentManagement, CommentServlet, comment validators, Bannedwordslist | 1 entity, 2 screens | unknown |
| Public reader and search | PageServlet, SearchServlet, pagers, themes basic and frontpage | 0 entities, 4 screens | unknown |
| Media files | editor/MediaFile*, FileContentManagerImpl, JPAMediaFileManagerImpl | 3 entities, 3 screens | unknown |
| Blogroll | editor/Bookmarks, BookmarkEdit, FolderEdit, BookmarksImport; JPABookmarkManagerImpl | 2 entities, 4 screens | unknown |
| Themes and templates | editor/ThemeEdit, StylesheetEdit, Templates, TemplateEdit; ThemeManagerImpl | 3 entities, 4 screens | unknown |
| Pings | editor/Pings, admin/PingTargets, PingTargetEdit; business/pings | 3 entities, 3 screens | unknown |
| Planet administration | planet/ui/PlanetGroups, PlanetGroupSubs | 3 entities, 2 screens | unknown |

## Coverage Matrix

| Capability | Extractable? | Mapper -> BRD? | Reliable? | Verdict |
|---|---|---|---|---|
| Accounts and sign-in | Yes: actions, validation, ORM | No, rules read per method | Yes, counted against scope | **Extract-only** |
| Server administration | Yes: runtimeConfigDefs.xml | No | Yes, 20 of 20 settings | **Extract-only** |
| Weblogs and members | Yes | No | Yes | **Extract-only** |
| Entries and categories | Yes | No | Yes | **Extract-only** |
| Comments and spam | Yes | No | Yes | **Extract-only** |
| Public reader and search | Partly: servlets and Velocity macros | No | Read by hand against scope 5.1 | **Manual** |
| Media files | Yes | No | Yes | **Extract-only** |
| Blogroll | Yes | No | Yes | **Extract-only** |
| Themes and templates | Yes: theme.xml | No | Yes | **Extract-only** |
| Pings | Yes | No | Yes | **Extract-only** |
| Planet administration | Yes | No | Yes | **Extract-only** |

## Recommended Scope Subset

The whole scope is built; the order follows the dependencies.

- Accounts and sign-in, Server administration -> yes -> first, everything needs users, settings and the "would be sent" store
- Weblogs and members -> yes -> second, owns the permission check every writing screen uses
- Entries and categories -> yes -> third, holds the screen to impress
- Comments and spam, Public reader and search -> yes -> fourth, need published entries
- Blogroll, Media files, Themes and templates, Pings -> yes -> fifth, hang under a weblog
- Planet administration -> yes -> last, independent

## Architecture Scale Flag

| Trigger | Fired? | Evidence |
|---|---|---|
| Capabilities with clearly independent release cadences, ownership, or security/regulatory domains | no | one server, one team, one database |
| In-scope entity/screen count large enough that `modularize-domain.md` would still land on 8–10+ modules after its own merge criteria | no | 26 entities, 45 screens, about 6 modules |

Verdict: No concern, one app.

## Sign-off

Confirmed by: auto-mode (kickoff by coordinator-prepared; scope fixed by sources/MIGRATION-SCOPE.md) on 2026-12-24
