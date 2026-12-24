# Module: Weblogs

**Purpose:** A weblog and what an Admin sets up: members, settings, categories, blogroll, themes, pings, hit count.

## Entities

| Entity | Attributes | Associations | Source |
|---|---|---|---|
| Weblog | Handle, Name, Tagline, About, Icon, EmailAddress, LocaleCode, TimeZoneId, EditorTheme, IsActive, AllowComments, DefaultAllowComments, DefaultCommentDays, ModerateComments, EmailComments, EntriesPerPage, BannedWords, CreatorName, CreatedOn, LastModified | Weblog_DefaultCategory | Weblog |
| Membership | Role, IsPending | Membership_Weblog, Membership_Account | WeblogPermission |
| MemberRole (enumeration) | Admin, Author, Limited | — | — |
| HitCount | DailyHits | HitCount_Weblog | WeblogHitCount |
| Category | Name, Description, ImageUrl, Position | Category_Weblog | WeblogCategory |
| BookmarkFolder | Name | BookmarkFolder_Weblog | WeblogBookmarkFolder |
| Bookmark | Name, Url, FeedUrl, Description, ImageUrl, Priority | Bookmark_BookmarkFolder | WeblogBookmark |
| WeblogTemplate | Name, ActionKind, Description, Link, IsHidden, InNavbar, Content, ModifiedOn | WeblogTemplate_Weblog | WeblogTemplate |
| TemplateAction (enumeration) | Weblog, Permalink, Search, TagsIndex, Stylesheet, Custom | — | — |
| SharedTheme | ThemeKey, Name, Description | — | theme.xml |
| SharedThemeTemplate | Name, ActionKind, Description, Link, IsHidden, InNavbar, Content | SharedThemeTemplate_SharedTheme | theme.xml and theme files |
| PingTarget | Name, PingUrl, AutoEnabled | — | PingTarget |
| AutoPing | CreatedOn | AutoPing_PingTarget, AutoPing_Weblog | AutoPing |
| PingQueueEntry | EntryTime | PingQueueEntry_PingTarget, PingQueueEntry_Weblog | PingQueueEntry |

Forms and views that are not stored are listed in the module brief.

## Key microflows

| Microflow | Does |
|---|---|
| SUB_Weblog_Check | The one permission check: weblog, needed role, current user |
| ACT_Weblog_Create | Creates a weblog with its standard content |
| ACT_WeblogSettings_Save | Checks and stores the settings |
| ACT_Weblog_Remove | Removes a weblog with everything |
| ACT_Members_Save | Role changes and removals in one step |
| ACT_Invite_Send | Stores an invitation with its mail row |
| ACT_Member_Resign | Ends the own membership |
| ACT_Invitation_Accept | Accepts |
| ACT_Invitation_Decline | Declines |
| ACT_HitCount_Reset | Sets the count to 0 |
| ACT_Folder_Save | Adds or renames |
| ACT_Folder_Delete | Deletes with links |
| ACT_Bookmark_Save | Adds or changes a link |
| ACT_Bookmarks_Move | Moves the selection |
| ACT_Bookmarks_Delete | Deletes the selection |
| ACT_Opml_Import | Imports a file |
| SUB_Theme_Import | ThemeManagerImpl.importTheme |
| ACT_Theme_Update | Changes the theme |
| ACT_Stylesheet_Copy | Copies |
| ACT_Stylesheet_Save | Saves |
| ACT_Stylesheet_Revert | Reverts |
| ACT_Stylesheet_Delete | Deletes |
| ACT_Template_Add | Adds |
| ACT_Template_Save | Saves |
| ACT_Template_Remove | Removes |
| ACT_AutoPing_Enable | Switches on |
| ACT_AutoPing_Disable | Switches off |
| ACT_Ping_SendNow | Makes the row |
| SUB_Pings_Queue | Queues on publishing |
| SUB_Pings_Process | Empties the queue |
| ACT_PingTarget_Save | Adds or changes |
| ACT_PingTarget_Remove | Removes with its pings |

## Pages / snippets

| Page | Purpose |
|---|---|
| MainMenu | Weblogs and invitations |
| WeblogCreate | Create form |
| WeblogSettings | Settings form |
| WeblogRemove | Removal question |
| Members | Members and roles |
| MembersInvite | Invite form |
| MemberResign | Resign question |
| Maintenance | Hit count |
| Bookmarks | Blogroll |
| BookmarkEdit | Dialog |
| FolderEdit | Dialog |
| BookmarksImport | Import |
| ThemeEdit | Theme choice |
| StylesheetEdit | Own stylesheet |
| Templates | List with add |
| TemplateEdit | Edit |
| Pings | Pings of a weblog |
| PingTargets | Targets |
| PingTargetEdit | Dialog |

## Security

Module roles: User, Administrator. No create, change or delete right on a persistent entity for any role; microflows check the weblog role.

## Dependencies

Platform
