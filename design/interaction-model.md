# Interaction model

## Role homes

| Role | Home page | Comes to do |
|---|---|---|
| Reader without account | `Reader.Home` | Read weblogs, search, comment |
| Signed-in user | `Weblogs.MainMenu` | Open a weblog, or create one |
| Weblog member | `Weblogs.MainMenu` | Go to a weblog |
| Limited member | `Weblogs.MainMenu` | Write drafts and submit them |
| Author | `Weblogs.MainMenu` | Write, publish, moderate |
| Weblog admin | `Weblogs.MainMenu` | As an Author, plus the set-up of the weblog |
| Site administrator | `Weblogs.MainMenu` | As a user, plus server administration |
| System | `none — the app itself` | Background work |
| Operator | `none — start scripts` | Starts and stops the app |

All signed-in roles share the main menu on purpose (platform user roles Editor and Administrator): scope 4.3 says the main menu lists the memberships, also for an administrator.

## Inboxes and object hubs

| User task | Who | Where | A row opens |
|---|---|---|---|
| Review a pending entry | Author, Weblog admin | Pending list in `Entries.EntryEdit` and status filter in `Entries.Entries` | `Entries.EntryEdit` with that entry |
| Moderate a comment | Author, Weblog admin | `Entries.Comments` | actions on the row |
| Answer an invitation | invited user | `Weblogs.MainMenu` | accept or decline on the row |

F004 UC002 none — submitting is no task of its own; the review it asks for is the first row above

Hub: the weblog. Every weblog screen takes the weblog as its parameter; the side menu passes it on.

## Per-page table

| Page | How reached | Page parameter / context object | Data view source | Nav entry | Role(s) |
|---|---|---|---|---|---|
| `Reader.Home` | start of the app; site name in every bar | none — home | microflow `DS_Home` | — | Reader (no account) |
| `Reader.WeblogHome` | weblog link on Home; category and tag links | none — address holds the handle, category or tag, and page | microflow `DS_WeblogHome` | — | Reader (no account) |
| `Reader.EntryView` | title on Home, WeblogHome, SearchResults; permalink in the editor | none — address holds the handle and anchor | microflow `DS_EntryView` | — | Reader (no account) |
| `Reader.SearchResults` | search box on Home and WeblogHome | none — address holds the words, handle and page | microflow `DS_SearchResults` | — | Reader (no account) |
| `Reader.NotFound` | any reader address that shows nothing | none — message page | microflow `DS_NotFound` | — | Reader (no account) |
| `Platform.Login` | Sign in on the reader | none — sign-in page of the platform | microflow `DS_Login` | — | Reader (no account) |
| `Platform.Register` | Register on the reader, while registration is open | none — form page | microflow `DS_Register` | — | Reader (no account) |
| `Platform.Welcome` | Sign up on Register; activation | none — message page | microflow `DS_Welcome` | — | Reader (no account) |
| `Platform.Activate` | link in the activation mail; Welcome | none — form page | microflow `DS_Activate` | — | Reader (no account) |
| `Platform.Profile` | Your profile in the top bar and on the main menu | none — singleton | microflow `DS_Profile` | Your profile | Signed-in user |
| `Weblogs.MainMenu` | after sign-in; Main menu in the top bar | none — home | microflow `DS_MainMenu` | Main menu | Signed-in user |
| `Weblogs.WeblogCreate` | Create new weblog on MainMenu | none — form page | microflow `DS_WeblogCreate` | — | Signed-in user |
| `Weblogs.MemberResign` | Resign on MainMenu | `Weblogs.Weblog` | page parameter | — | Weblog member |
| `Entries.EntryEdit` | New entry in the side menu, MainMenu and UserEdit; title on Entries; side lists; link in the review mail | `Entries.EntryForm` | page parameter | — | Limited member, Author, Weblog admin |
| `Entries.Entries` | Entries in the side menu, MainMenu, UserEdit | `Weblogs.Weblog` | page parameter | — | Author, Weblog admin |
| `Entries.Comments` | Comments in the side menu, MainMenu; Comments link in EntryEdit; link in comment mails | `Weblogs.Weblog` | page parameter | — | Author, Weblog admin |
| `Entries.CommentEdit` | Edit on Comments | `Entries.CommentForm` | page parameter | — | Author, Weblog admin |
| `Entries.Categories` | Categories in the side menu | `Weblogs.Weblog` | page parameter | — | Author, Weblog admin |
| `Entries.CategoryEdit` | Add category and Edit on Categories | `Entries.CategoryForm` | page parameter | — | Author, Weblog admin |
| `Entries.CategoryRemove` | Remove on Categories | `Entries.CategoryRemoveForm` | page parameter | — | Author, Weblog admin |
| `Entries.MediaFiles` | Media files in the side menu | `Weblogs.Weblog` | page parameter | — | Author, Weblog admin |
| `Entries.MediaFileAdd` | Add media file on MediaFiles | `Weblogs.Weblog` | page parameter | — | Author, Weblog admin |
| `Entries.MediaFileEdit` | file on MediaFiles | `Entries.MediaFileForm` | page parameter | — | Author, Weblog admin |
| `Weblogs.Bookmarks` | Blogroll in the side menu | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.BookmarkEdit` | Add link and Edit on Bookmarks | `Weblogs.BookmarkForm` | page parameter | — | Weblog admin |
| `Weblogs.FolderEdit` | New blogroll and Rename on Bookmarks | `Weblogs.FolderForm` | page parameter | — | Weblog admin |
| `Weblogs.BookmarksImport` | Import OPML on Bookmarks | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.ThemeEdit` | Theme in the side menu, MainMenu | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.StylesheetEdit` | Stylesheet in the side menu | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.Templates` | Templates in the side menu, MainMenu | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.TemplateEdit` | name on Templates | `Weblogs.TemplateForm` | page parameter | — | Weblog admin |
| `Weblogs.WeblogSettings` | Settings in the side menu, MainMenu, UserEdit | `Weblogs.SettingsForm` | page parameter | — | Weblog admin |
| `Weblogs.WeblogRemove` | Remove weblog on WeblogSettings | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.Members` | Members in the side menu | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.MembersInvite` | Invite member on Members | `Weblogs.InviteForm` | page parameter | — | Weblog admin |
| `Weblogs.Pings` | Pings in the side menu | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Weblogs.Maintenance` | Maintenance in the side menu | `Weblogs.Weblog` | page parameter | — | Weblog admin |
| `Platform.SiteSettings` | Configuration in the administration menu | none — singleton | microflow `DS_SiteSettings` | Configuration | Site administrator |
| `Platform.UserAdmin` | Users in the administration menu | none — list page | microflow `DS_UserAdmin` | Users | Site administrator |
| `Platform.UserEdit` | Create user and user name on UserAdmin | `Platform.UserForm` | page parameter | — | Site administrator |
| `Entries.SiteComments` | Comments in the administration menu | none — list page | microflow `DS_SiteComments` | Comments | Site administrator |
| `Weblogs.PingTargets` | Ping targets in the administration menu | none — list page | microflow `DS_PingTargets` | Ping targets | Site administrator |
| `Weblogs.PingTargetEdit` | Add ping target and Edit on PingTargets | `Weblogs.PingTargetForm` | page parameter | — | Site administrator |
| `Planet.PlanetGroups` | Planet groups in the administration menu | none — list page | microflow `DS_PlanetGroups` | Planet groups | Site administrator |
| `Planet.PlanetGroupEdit` | Create group, Default group and title on PlanetGroups | `Planet.GroupForm` | page parameter | — | Site administrator |
| `Reader.ScheduledTasks` | Scheduled tasks in the administration menu | none — singleton | microflow `DS_ScheduledTasks` | Scheduled tasks | Site administrator |
| `Platform.WouldBeSent` | Would be sent in the administration menu | none — list page | microflow `DS_WouldBeSent` | Would be sent | Site administrator |

47 of 47 screens have a row.

## Walk with two objects and two roles

- As `timo` (Author of harbourlight, Limited in slowbread): main menu, card Harbour Light Notes, Entries, second row "Lantern walk on the pier", editor with that entry, Post to weblog. Back to the main menu, card Slow Bread Diary: only New entry is offered; the editor shows the draft "Rye experiments" of that weblog, not of the other.
- As `bram` (Admin of slowbread): main menu, card Slow Bread Diary, Comments, second pending comment, Approve on that row; the first stays pending.
- As `adminada` (administrator without weblogs): main menu without cards, Server administration, Users, `ines`, row The Quiet Corner, Settings of that weblog; the side menu reaches all its screens.

No route goes through "the first one" or a menu stage.
