# Migration scope: Apache Roller 6.1.3 to a new Mendix app

Paths are relative to `roller/`, which is `sources/roller/` in the project. `java/` stands for `app/src/main/java/org/apache/roller/weblogger/`, `jsp/` for `app/src/main/webapp/WEB-INF/jsps/`, `res/` for `app/src/main/resources/`.

## 1. What "same behaviour" means

1. For everything in scope, the app accepts what the source accepts, refuses what the source refuses, and leaves the same stored result: the same records, states, field values, dates and counts. Where a refused action in the source leaves everything unchanged, it does so here.
2. The rules are in the source; this document does not repeat them. A rule that looks odd is still the rule, unless section 7 lists it.
3. Not part of "same": page layout, the way screens are split (a separate page may become a dialog, or the reverse), web addresses, the wording of messages, database structure, and speed. A user must always be able to see whether an action worked or why it was refused, in words that name the cause.
4. The defaults and limits in `res/org/apache/roller/weblogger/config/roller.properties` and `runtimeConfigDefs.xml` are part of the behaviour.
5. What the source refuses because a user lacks a permission must be refused by the server, not only hidden on the screen. Screens a user may not use are not offered to that user, and opening one by its address shows no data and changes nothing.
6. The migration starts with an empty database plus the demo data in `README.md`. There is no data to convert from an existing Roller installation.

## 2. Where to look

| Subject | Look in |
|---|---|
| Which actions exist, which method each may run | `res/struts.xml` |
| Who may do what | `requiredWeblogPermissionActions` and `requiredGlobalPermissionActions` in each action class, their defaults in `java/ui/struts2/util/UIAction.java`, the check in `UISecurityInterceptor.java`; `java/pojos/WeblogPermission.java`, `GlobalPermission.java`; `app/src/main/webapp/WEB-INF/security.xml`; the menus `res/.../ui/struts2/editor/editor-menu.xml` and `admin/admin-menu.xml` |
| What a form does | the action classes in `java/ui/struts2/core`, `editor`, `admin` and `java/planet/ui`, their `*Bean.java` classes, and the `*-validation.xml` files with the same name in `res/` |
| What a screen offers and when | the JSP files; several limits exist only there (for example when a delete or resign button is shown). These count as rules |
| What saving and deleting does to other records | `java/business/jpa/JPA*ManagerImpl.java`, the classes in `java/pojos`, and the `cascade` elements in `res/org/apache/roller/weblogger/pojos/*.orm.xml`; for planet, `app/src/main/java/org/apache/roller/planet/` |
| User lists on `userAdmin` and `invite`, editing a comment's text | `java/ui/struts2/ajax/` |
| Work done in the background | `java/business/runnable/`, `java/business/pings/` |
| What a reader sees, and comments | `java/ui/rendering/servlets/PageServlet.java`, `CommentServlet.java`, `SearchServlet.java`; `java/ui/rendering/pagers/`, `model/`, `plugins/comments/`; `java/pojos/WeblogEntry.java`; the themes `app/src/main/webapp/themes/basic` and `frontpage` and the macros in `WEB-INF/velocity/weblog.vm` |
| Spam rules | `java/util/Bannedwordslist.java`, `BannedwordslistChecker.java`, `res/bannedwordslist.txt` |
| Uploads | `java/business/FileContentManagerImpl.java`, `JPAMediaFileManagerImpl.java` |
| Mail | `java/util/MailUtil.java` and the places that call it |
| Message texts, to understand a rule | `res/ApplicationResources.properties` |

## 3. Entities

These 26 entities carry the data. Names are the source's; you may name and split them as you like, and merge a user and its roles into the platform's account and role model, as long as nothing in scope is lost.

| No. | Entity | Remarks |
|---|---|---|
| 1 | User | without OpenID |
| 2 | UserRole | `admin`, `editor` |
| 3 | Weblog | without editor page, the switch that enables the Blogger API, analytics code, multi-language switches, default plugins. The choice of the default category (`bloggerCategory`, on the settings screen under "Blogger API") stays, with its effect on removing a category |
| 4 | WeblogPermission | includes pending invitations |
| 5 | WeblogEntry | without text plugins, right-to-left, enclosure |
| 6 | WeblogCategory | |
| 7 | WeblogEntryTag | |
| 8 | WeblogEntryTagAggregate | the count per tag and weblog, and per tag for the whole site. The count is the number of published entries with the tag. It may be calculated instead of stored. In rare cases the stored count of the source drifts away from this number (a tag changed in the same save that takes an entry back to draft); the app does not follow that |
| 9 | WeblogEntryComment | |
| 10 | WeblogBookmarkFolder | the screens call it "blogroll" |
| 11 | WeblogBookmark | |
| 12 | MediaFileDirectory | |
| 13 | MediaFile | with the file itself |
| 14 | MediaFileTag | |
| 15 | WeblogTemplate | with its contents as one text field; see 5.2 |
| 16 | SharedTheme | new record type for what the source reads from the theme folders; see 5.2 |
| 17 | SharedThemeTemplate | as above |
| 18 | PingTarget | |
| 19 | AutoPing | |
| 20 | PingQueueEntry | |
| 21 | RuntimeConfigProperty | the server settings; see section 6 |
| 22 | WeblogHitCount | |
| 23 | Planet | one record, handle `default` |
| 24 | PlanetGroup | |
| 25 | Subscription | |
| 26 | WouldBeSent | new; see 5.3 |

Not migrated: `WeblogEntryAttribute`, `CustomTemplateRendition` as a separate record, `SubscriptionEntry`, `TaskLock`, both OAuth entities.

## 4. Screens

### 4.1 Screens of the source (39)

| No. | JSP | Action(s) |
|---|---|---|
| 1 | `core/Login.jsp` | login |
| 2 | `core/Register.jsp` | register |
| 3 | `core/Welcome.jsp` | the result of register, and the activation of an account |
| 4 | `core/Profile.jsp` | profile |
| 5 | `core/CreateWeblog.jsp` | createWeblog |
| 6 | `core/MainMenu.jsp`, `MainMenuSidebar.jsp` | menu (also accept and decline) |
| 7 | `editor/EntryEdit.jsp`, `EntrySidebar.jsp` | entryAdd, entryEdit |
| 8 | (dialog in `EntryEdit.jsp` and `Entries.jsp`) | entryRemove, entryRemoveViaList |
| 9 | `editor/Entries.jsp`, `EntriesSidebar.jsp` | entries |
| 10 | `editor/Comments.jsp`, `CommentsSidebar.jsp` | comments |
| 11 | `editor/Categories.jsp`, `CategoriesSidebar.jsp` | categories |
| 12 | (dialog in `Categories.jsp`) | categoryAdd, categoryEdit |
| 13 | (dialog in `Categories.jsp`) | categoryRemove |
| 14 | `editor/Bookmarks.jsp` | bookmarks |
| 15 | (dialog in `Bookmarks.jsp`) | bookmarkAdd, bookmarkEdit |
| 16 | (dialog in `Bookmarks.jsp`, `BookmarksSidebar.jsp`) | folderAdd, folderEdit |
| 17 | `editor/BookmarksImport.jsp` | bookmarksImport |
| 18 | `editor/MediaFileView.jsp`, `MediaFileSidebar.jsp` | mediaFileView, with its search |
| 19 | `editor/MediaFileAdd.jsp`, `MediaFileAddSuccess.jsp` | mediaFileAdd |
| 20 | `editor/MediaFileEdit.jsp` | mediaFileEdit |
| 21 | `editor/ThemeEdit.jsp` | themeEdit |
| 22 | `editor/StylesheetEdit.jsp` | stylesheetEdit |
| 23 | `editor/Templates.jsp`, `TemplatesSidebar.jsp` | templates |
| 24 | `editor/TemplateEdit.jsp` | templateEdit |
| 25 | `editor/WeblogConfig.jsp` | weblogConfig |
| 26 | `editor/WeblogRemoveConfirm.jsp` | weblogRemove |
| 27 | `editor/Members.jsp`, `MembersSidebar.jsp` | members |
| 28 | `editor/MembersInvite.jsp` | invite |
| 29 | `editor/MemberResign.jsp` | memberResign |
| 30 | `editor/Pings.jsp` | pings |
| 31 | `editor/Maintenance.jsp` | maintenance, only the reset of the hit count |
| 32 | `admin/GlobalConfig.jsp` | globalConfig |
| 33 | `admin/UserAdmin.jsp` | userAdmin |
| 34 | `admin/UserEdit.jsp` | createUser, modifyUser |
| 35 | `editor/Comments.jsp` in its site-wide form | globalCommentManagement |
| 36 | `admin/PingTargets.jsp` | commonPingTargets, with its removal question |
| 37 | (dialog in `PingTargets.jsp`) | commonPingTargetAdd, commonPingTargetEdit |
| 38 | `admin/PlanetGroups.jsp`, `PlanetGroupSidebar.jsp` | planetGroups |
| 39 | `admin/PlanetGroupSubs.jsp`, `PlanetGroupSubsSidebar.jsp` | planetGroupSubs |

### 4.2 New screens (6)

| No. | Screen | See |
|---|---|---|
| R1 | Public home | 5.1 |
| R2 | Public weblog home, with category and tag filter | 5.1 |
| R3 | Public entry page with comments | 5.1 |
| R4 | Public search results | 5.1 |
| N1 | Scheduled tasks | 5.4 |
| N2 | Would be sent | 5.3 |

### 4.3 Finding your way

- The app opens on the public home (R1). It has a link to sign in, and one to register when registration is open. A signed-in user gets from there to the main menu, and from everywhere in the writing screens back to the main menu and to the public home.
- As in the source, the main menu lists only the weblogs a user is a member of, also for an administrator. An administrator reaches any other weblog through the user's page (`modifyUser`), which lists that user's weblogs with links to new entry, entries and settings; from there every screen of that weblog must be reachable.

### 4.4 Out of scope

The Velocity template engine and every page rendered from a template; previews; mobile renditions; RSS and Atom feeds in and out; Atom publishing, XML-RPC and Blogger interfaces; OAuth, OpenID, LDAP, single sign-on, remember-me; trackbacks; the installer, database upgrader and first-time set-up page (`install`, `setup`); page and other caches with their screens and buttons (`cacheInfo`, "flush cache", "rebuild index"); `planetConfig`; fetching feeds; `mediaFileImageDim`, `mediaFileImageChooser`, `mediaFileAddExternalInclude`, `entryAddWithMediaFile`; text plugins for entries and comments; podcast enclosures; day and month archives and the calendar; the front-page weblog setting; robots, referrer checks and the comment throttle; languages other than English.

## 5. Behaviour that is replaced by something simpler

### 5.1 Rendered weblogs become a plain public reader

Four pages, open to everyone without an account, with one fixed design. The theme and templates of a weblog have no influence on them.

**R1, public home**, takes the place of the Frontpage theme. It shows:
- the site name and description from the settings;
- the list of weblogs with name, handle and tagline, each a link to R2: those the source's weblog directory without a chosen letter shows (`WeblogsPager.java`), newest weblog first;
- the entries of the whole site, newest publication time first, with title, weblog name and publication date, each a link to R3: those `themes/frontpage/weblog.vm` lists, at most 25 (a further page is optional);
- above them the pinned entries: at most 5, newest first, always shown (the template hides them when there is a further page);
- "Hot weblogs" with their hit count of today, as in that template;
- a search box for the whole site.

**R2, weblog home**, shows the name and tagline; the entries the source would list on the weblog's home page in the same order, with the same number per page and links to newer and older pages; per entry the title, publication date and time in the weblog's time zone, the author's screen name, the category, the tags, the number of approved comments, and the summary or text as in `themes/basic/_day.vm`; the list of categories; the list of tags of this weblog, each with its count from WeblogEntryTagAggregate; the links of the blogroll `default`; a search box for this weblog. Choosing a category or a tag shows only the entries with it, paged in the same way. One category or one tag at a time is enough.

**R3, entry page**, shows the whole text of the entry, the same facts as on R2, its approved comments (oldest first, with name, date and text), and the comment form when comments are open; otherwise the text that comments are closed. Previous and next links are optional.

**R4, search results**, see 5.5.

Further:
- Each weblog home and each published entry has its own address that contains the weblog's handle, and for an entry also its anchor. The entry editor shows this address for every saved entry (the source calls it "permalink"). Opening it in a new browser without signing in shows the entry if the source would show it, and otherwise a "not found" page that reveals nothing about the entry. The form of the address is yours to choose.
- Entry text and summary are HTML as in the source; the reader shows at least paragraphs, line breaks, bold, italic, lists and links as such. Scripts in entry text must not run (the source leaves this to its set-up).
- Comment text is always shown as plain text with its line breaks. HTML in it appears as typed.
- The comment form has name, e-mail, web address, comment text, "notify me" (only when `users.comments.emailnotify` is on) and the simple arithmetic question of the source (`MathCommentAuthenticator`), with a new question for each comment. The preview button and "remember me" are dropped. An empty comment text is refused. A refused comment leaves what the reader typed in the form.
- A comment without a name is accepted. It is shown with the host address or `unknown` in place of the name. If a web address was given, the name is a link to it.
- The host address of a comment is stored if the platform gives it; otherwise it stays empty.

### 5.2 Themes and templates become records

- The theme catalogue holds two shared themes, **Basic** and **Gaurav**, with the name and description from their `theme.xml`. Their templates are the ones that file lists, the stylesheet included, each with name, action, description, link, navbar and hidden from the file, and with the text of the *standard* contents file. The `<resource>` files of a theme (images, scripts, fonts, style sheets) are not imported, and importing a theme makes no media files or directories. The `<stylesheet>` element of `theme.xml` is imported as a template. A user cannot change the catalogue. Everywhere the source offers the list of themes, these two are offered.
- Per weblog, choosing a shared theme, changing to a custom theme with or without import, adding, editing and removing templates, and the own stylesheet of a weblog follow `ThemeEdit.java`, `ThemeManagerImpl.importTheme`, `Templates.java`, `TemplateEdit.java` and `StylesheetEdit.java`. Only the standard rendition remains. Template language and content type are dropped.
- A template is only stored text. Nothing is rendered from it.

### 5.3 Mail and pings become "would be sent" rows

No mail leaves the app and no ping is transmitted. Instead the app stores a row. Treat mail as configured in every place where the source asks.

One row is made at each moment the source would hand one message to the mail server, or transmit one ping: one row per message, however many recipients it has.

| Column | For a mail | For a ping |
|---|---|---|
| Kind | Mail | Ping |
| Created | date and time | date and time |
| Weblog | the handle, empty for an activation mail | the handle |
| From | sender address; empty for an activation mail (the source reads it from a setting that does not exist) | empty |
| To | the addresses in "to" | the URL of the ping target |
| Cc, Bcc | the addresses, separated by commas | empty |
| Subject | subject as in the source | the name of the weblog |
| Body | the text, with links that lead to this app | the public address of the weblog |

- N2 shows all rows, newest first, with all columns; only administrators may see it. Nobody can change or delete a row.
- The mail events are: invitation, entry submitted for review, new comment (to the author of the entry, and to those who asked to be notified), comment approved, activation of an account. Conditions, recipients and subjects are in `MailUtil.java` and its callers.
- The body of the activation mail contains the activation link, and also the bare activation code. The app has a public page where that code can be entered.
- When a ping target is saved, the address is checked for its form as in the source, but its host name is not looked up.
- A ping always succeeds. "Send ping now" makes a row at once.

### 5.4 Background work becomes the page "Scheduled tasks"

Page N1, for administrators only, has a button for each of these tasks. Each runs the task at once and says how many records it handled.

| Task | Does | Also runs by itself |
|---|---|---|
| Publish scheduled entries | what `ScheduledEntriesTask` does | every minute |
| Process ping queue | makes a "would be sent" row for each waiting ping and removes it from the queue, unless ping processing is suspended | no |
| Reset hit counts | what `ResetHitCountsTask` does | at midnight UTC |

The page shows how many pings are waiting in the queue. To see a scheduled entry being published, a tester sets its publication time a few minutes ahead, or changes the time of a scheduled entry, and presses the button once that time has passed.

### 5.5 Search

The Lucene index is replaced by a search in the database. What remains the same:
- the fields that are searched (`SearchOperation.java` and `IndexOperation.java`), and which entries can be found;
- all words must occur, each in any of these fields; only whole words count, upper and lower case do not matter;
- a search from a weblog finds only entries of that weblog, a search from the public home those of all weblogs;
- newest publication time first, ten per page.

Not needed: the query syntax of Lucene (quotes, `OR`, `*` and so on), leaving out very common words, the category option, the limit on the number of words per entry. The result is up to date at once.

### 5.6 Hit counts

A view of R2 (home, category or tag) or R3 (existing, published entry) by anyone adds one to the count of that weblog, at once instead of through a queue. R1, R4, "not found" pages and the writing screens do not count. Showing the entry again after a comment was posted may or may not count. The count is shown under "Hot weblogs" on R1 and on the maintenance screen, where it can be reset for one weblog.

### 5.7 Accounts

- The platform stores the passwords (as a hash) and signs users in. No password rule applies beyond "not empty" and the rules of the source; users who set a password in a test will use at least 12 characters with upper case, lower case, digit and symbol. The maximum of 20 characters in the registration form does not apply.
- The rule that the first user of an empty server becomes an administrator stays in the code, but the demo data is there from the first moment, so nobody gets it by registering.
- A wrong password, an unknown user name and a disabled account may give the same message.
- The user name cannot be changed after the account is made.
- The locale and time zone fields stay on the user and weblog forms and are stored. The locale has no effect, except that a new weblog proposes it. The time zone of a user is only proposed for a new weblog.

### 5.8 Time zones

This is the exception to "one time zone, UTC" in the run contract: the publication time of an entry is entered and shown in the time zone of its weblog, in the writing screens and in the reader, as in the source. The screens where it is entered show the name of that time zone. Publication dates on R1 and R4 are in the time zone of the weblog of the entry too, and the date filter of the entries list counts days in the time zone of the weblog. Everything else is in UTC.

### 5.9 Uploads

Five files at a time, or one at a time repeated, both are fine. The limits follow `FileContentManagerImpl.java`. The size a weblog uses is the sum of its media files; thumbnails do not count. Thumbnails of images are shown in the media screen. A media file can be opened or downloaded from the media screens by those who may use them; a public address for media files is not needed.

### 5.10 Moderating comments

In the source, one form sets the state of all comments on the page at once, and a comment without a tick becomes disapproved. Here, an action per comment (approve, mark as spam, disapprove, delete) is enough, and leaves the other comments as they were. The states, who may set them, and what follows from a change stay the same. For the site-wide comment screen this means: mark as spam, take the spam mark away, delete.

Editing the text of a comment on the comment screen of a weblog stays, as in `java/ui/struts2/ajax/CommentDataServlet.java`; state and time of posting do not change. The site-wide screen has no editing. The link that deletes all comments matching the filter does not work in the source and is not needed.

### 5.11 Planet

What remains is the administration of groups and subscriptions. Adding a subscription does not fetch the feed: the subscription is stored with the given address as its feed URL and as its title. Any text that starts with `http://` or `https://` is a good address; other text is refused.

## 6. Server settings in scope

These 20 settings stay on `globalConfig`, with the names, types and defaults of `runtimeConfigDefs.xml`, and with the same effect. All others are dropped. `README.md` lists the values that differ after a fresh start.

`site.name`, `site.shortName`, `site.description`, `site.adminemail`, `pings.suspendPingProcessing`, `users.registration.enabled`, `user.account.email.activation`, `site.allowUserWeblogCreation`, `site.pages.maxEntries`, `users.comments.enabled`, `comments.ignoreSpam.enabled`, `users.comments.emailnotify`, `users.moderation.required`, `uploads.enabled`, `uploads.types.allowed`, `uploads.types.forbid`, `uploads.file.maxsize`, `uploads.dir.maxsize`, `themes.customtheme.allowed`, `spam.bannedwordslist`.

A changed setting works at once, without a restart. The options in `roller.properties` are fixed at the value in that file; group blogging is therefore on.

## 7. Where the app must differ from the source

These are weaknesses of the source. The right-hand column is the requirement.

| In the source | In the app |
|---|---|
| A Limited member who knows the address can open, change and delete an entry in any state | The rule in `WeblogEntry.hasWritePermissions` holds on all entry screens, for opening, saving and deleting |
| Several screens do not check that a record (entry, category, bookmark, folder, media file, template) belongs to the weblog of the screen | A user can never see or change a record of a weblog through rights in another weblog |
| Switching off "allow users to create weblogs" is checked only when the form opens | It is also checked when the form is saved |
| The main menu means to hide "resign" from the only Admin of a weblog, but the count it asks for does not exist, so the only Admin can resign and leave the weblog without one | The only Admin cannot resign: it is not offered, and the server refuses it |
| A disabled member breaks the members screen | The members screen lists disabled members like others |
| Removing a weblog leaves the stored files of its other media directories behind | Everything that belongs to the weblog is removed, its media files included; only its "would be sent" rows stay |
| A second click on a save button can store a record twice | A double click on a button never makes two records or sends two messages |
| Registering a user name that differs only in upper or lower case from an existing one, or creating a user (`createUser`) with a name in use, ends in a general error or a second account | Both screens refuse it with a message that the name is in use, whatever the case of the letters and the state of the existing account |
| The author of an entry is not found any more once the account is disabled: no name in the reader, and an error when a comment is posted | The screen name is still shown and commenting works. No mail goes to a disabled author; other mails about the comment are made as usual |
| The setting `themes.customtheme.allowed` only hides menu items | When it is off, the theme, stylesheet and template screens are not offered and are refused by the server. Existing themes and templates stay as they are |

These differences are **allowed**: do as you like, nobody relies on either behaviour.

- Changing the role of someone whose invitation is still pending: the source turns it into a real membership.
- The end date in the filter of the entries list: the source leaves out the end day itself.
- Upper and lower case in weblog handles, category names, tags in a filter, and text filters in the administration lists.
- The order of records with the same time.
- Saving the form of a planet group with another handle than it had.

Two users who save the same record one after the other: as in the source, there is no lock and the last save wins; the app must not show a technical error.
