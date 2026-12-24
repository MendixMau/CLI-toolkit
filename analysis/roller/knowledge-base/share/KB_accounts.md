# KB accounts: sign-in, register, activation, profile, main menu, user admin, settings, permissions, scheduled tasks, would-be-sent

Citations: `File.java:line` under `java/org/apache/roller/weblogger/`; JSPs under `webapp/WEB-INF/jsps/`. Marks: `ODD:` surprising, `JSP:` JSP-only limit, `SCOPE:` scope overrides.

## 1. Permission framework

**Site roles** (UserRole rows): `editor` -> login, comment, weblog; `admin` -> login, comment, weblog, admin (`roller.properties` role.action.*). A user's global permission is the union over the roles (GlobalPermission.java:54).

**GlobalPermission.implies** (GlobalPermission.java:96-135):
- No actions: implies nothing.
- A weblog permission is implied only by `admin`. So a **site admin passes every weblog permission check on every weblog, member or not**.
- A global permission: `admin` implies all; `weblog` all but admin; `login` only login.

**WeblogPermission** actions `edit_draft` (Limited) < `post` (Author) < `admin` (Admin). `implies` (WeblogPermission.java:82-112): holding admin implies all; post everything except admin; edit_draft only edit_draft.

**checkPermission** (JPAUserManagerImpl.java:355): the weblog permission of (user, weblog handle), **pending ones excluded**, then the global permission. A pending invitee has no rights at all.

**Server check** (UISecurityInterceptor.java:60-112), in order: signed-in user required (else "access denied" page); required global actions (default `login`, UIAction.java:130); if a weblog is required (default true): the `weblog` parameter must name an existing weblog (else denied), then the required weblog actions (default **admin**, UIAction.java:125). `cancel` is not checked. The signed-in user is re-read on each request with enabled=true (RollerSession.java:164), so **disabling an account cuts its running session at once**. Role changes also act at once.

A second, address-level layer (security.xml:32-37): `/roller-ui/admin/**` needs role `admin`; `profile`, `menu`, `createWeblog`, `login-redirect`, `authoring/**` need `admin` or `editor`. This is what protects the ping-target and planet-group actions, which declare no global permission of their own: they are admin only.

| Action(s) | Global | Weblog permission |
|---|---|---|
| login, register (incl. activate) | none, anonymous | none |
| profile, menu (accept, decline), createWeblog | login | none |
| globalConfig, userAdmin, createUser, modifyUser, globalCommentManagement, planetGroupSubs, planetGroups, commonPingTarget* | admin | none |
| entryAdd, entryEdit, entryRemove, entryRemoveViaList | login | edit_draft |
| memberResign | login | none checked (weblog not required, so the declared edit_draft is ignored) |
| entries, comments (+ comment-text AJAX), categories, categoryAdd/Edit/Remove, mediaFileView/Add/Edit | login | post |
| bookmarks, bookmarkAdd/Edit, bookmarksImport, folderAdd/Edit, weblogConfig, weblogRemove, themeEdit, stylesheetEdit, templates, templateEdit, members, invite, pings, maintenance | login | admin |

**Menus.** A tab or item shows when its enabled/disabled property passes, then the global, then the weblog permission check (MenuHelper.java). A site admin therefore sees every item on any weblog.

| Menu > item | Weblog perm (menu / item) | Global | Property |
|---|---|---|---|
| Create & Edit > New Entry | edit_draft | login | |
| Create & Edit > Entries, Comments, Categories, Media Files | post | login | |
| Create & Edit > Blogroll | admin | login | |
| Design > Theme, Stylesheet, Templates | admin | login | themes.customtheme.allowed (runtime) |
| Preferences > Settings | admin | login | |
| Preferences > Members | admin | login | groupblogging.enabled (=true) |
| Preferences > Pings | admin | login | not pings.disablePingUsage (=false, so shown) |
| Preferences > Maintenance | admin | login | |
| Server Admin > Configuration, User Admin, Comments, Ping Targets, (Cache Info: out) | | admin | |
| Planet Admin > Subscriptions, Custom Groups, (Configuration: out) | | admin | planet.aggregator.enabled (=true) |

SCOPE: theme, stylesheet and template screens are also refused by the server when custom themes are off.

## 2. Sign in, sign out, banner

- Fields: Username, Password; buttons Login, Reset (core/Login.jsp). JSP: the last username is kept in a cookie (no rule).
- Exact user name, enabled accounts only. Unknown, wrong password or disabled: "Wrong username and password combination" (security.xml:43, Login.java). SCOPE 5.7: one message is allowed.
- After sign-in through the Login link (`login-redirect.jsp:25-33`): if the user has exactly one non-pending membership in an active weblog, New Entry of that weblog opens; otherwise the main menu. Scope 4.3 asks that the main menu and public home stay reachable.
- Sign out ends the session and goes to the public home.
- Banner (tiles/bannerStatus.jsp): site.name; site.shortName link to the public home; "Main Menu"; signed in: "Logout"; anonymous: "Login", and "Register" when `users.registration.enabled`. Page title = `shortName: page title`. A status line shows "Logged in as <userName>" and, on a weblog screen, the current weblog handle.

## 3. Register (anonymous; a signed-in user is not blocked)

Allowed when `users.registration.enabled` is true **or** there are no enabled users (Register.java:96, 176). Otherwise opening shows "The administrator of this site has disabled user registrations at this time..." and saving is refused with nothing stored (checked again on save).

| Field | JSP max | Default | Notes |
|---|---|---|---|
| Username | 30 | | A-Za-z0-9 only |
| Screen Name | 30 | | server: not required, no check |
| Full Name | 30 | | server: not required, no check |
| Email | 255 | | format |
| Password, Password (Confirm) | 20 | | SCOPE: no maximum |
| Locale | | browser locale | select |
| Timezone | | server zone (UTC) | select; no length or validity check here |

JSP: "Sign Up" stays disabled until the email is well formed and username, password and confirmation are non-empty; a live hint shows "Your passwords do not match!". Cancel goes home.

Server order:
1. Email format, only when non-empty (Register-validation.xml): "The email address you entered is not properly formatted" (source key `CreateWeblog.error.emailAddressBad`). If it fails, nothing else runs.
2. Username contains a character outside A-Za-z0-9 (Register.java:357): "Invalid user name (must be alpha-numerics only)."
3. Password empty: "You must specify a password." (key passwordEmpty). **Stops here.**
4. Password differs from confirmation: "Your passwords do not match!"
5. Exact user name exists, any state: "Username already in use." (the field is cleared). 2, 4 and 5 are collected together.

ODD: the server does not refuse an empty username, screen name, full name or email. The JSP blocks empty username, email and password, so require those. Screen and full name may be empty here (but profile and user admin require them).

**Stored:** userName, screenName, fullName, emailAddress, locale, timeZone as typed (no trimming); password hashed; dateCreated = now; enabled = true. With `user.account.email.activation`: enabled = false and activationCode = random UUID, unique (Register.java:212-216). No weblog, no mail otherwise.

**addUser** (JPAUserManagerImpl.java:92-121): (a) if there is no *enabled* user yet (and `users.firstUserAdmin`=true): enabled=true, code cleared, role admin added; (b) name already held by an enabled user, as typed or lower-cased: error; (c) store; grant `editor`. SCOPE 7: a name in use is refused whatever its letter case and the account's state, with a name-in-use message.

After success the session is ended and the Welcome page shows:
- normal: "Your new user account has been created." + "Click here to login."
- activation pending: "Your new user account has been created." + "In order to login to the system, you have to activate your user account by clicking the link that is sent to you via e-mail."

### Activation mail and code
Sent after the save, only when activation is on and a code exists (MailUtil.java:200-243). A send error is only logged; the account stays pending.
- To: the new user's email. Cc/Bcc none. From: property `user.account.activation.mail.from`, which does not exist, so empty.
- Subject: `Roller: Activation Code for your user account`
- Body (HTML; {1}=user name, {2}=link): `<html><body style="background: white; color: black; font-size: 12px"><p>To activate your new Roller user account with username [{1}], please click the link below:</p><p><a href="{2}">{2}</a></p></body></html>`
- Link: `<absolute site URL>/roller-ui/register!activate.rol?activationCode=<code>`
- SCOPE 5.3: a WouldBeSent row (Weblog and From empty); body also contains the bare code; a public page accepts a typed code.

**Activate** (anonymous; works even when registration is closed; Register.java:296-330):
1. No code: "Activation code is missing."
2. No user with that code: "Invalid activation code. You must have already activated your account. If not, please contact your Roller administrator for assistance."
3. Else enabled = true, activationCode cleared: "Your user account is activated." + login link.

The code never expires and works once.

## 4. Profile (any signed-in user; own record only)

| Field | Rule |
|---|---|
| Username | read-only, never changed |
| Screen Name, Full Name | required (blank counts as empty), at most 255 (JSP 30) |
| Email | required, at most 255 (JSP 40), format |
| Password, Confirm | optional (JSP 20) |
| Locale, Timezone | required, at most **20** characters |

Order (Profile-validation.xml first, all field errors together; only if clean, Profile.java:135-176):
1. "Screen Name is a required field" / "Screen Name cannot be more than 255 characters"; same for "Full name ..."; "Email address is a required field" / "...more than 255 characters" / "The email address you entered is not properly formatted"; "Locale is a required field" / "Locale cannot be more than 20 characters"; "Time Zone is a required field" / "Time Zone cannot be more than 20 characters".
2. "Your passwords do not match!" (includes one filled, one empty).
3. "Invalid timezone." (not a Java zone id); "Invalid locale." (not an available locale with a display name).

ODD: zone ids longer than 20 (e.g. `America/Argentina/Buenos_Aires`) are refused here and in user admin, but accepted at registration and offered in every list.

Email check (Struts 2.5 pattern, from library knowledge, not in the repo; value trimmed, case ignored): local part of `[a-z0-9_'+-]` atoms joined by dots, `@`, domain labels `[a-z0-9-]`, ending in a two-letter code or a known generic TLD (com, net, org, edu, gov, info, biz, name, museum, ...). `x@localhost` fails.

Lists (UIUtils.java): all Java zone ids sorted alphabetically; all Java locales sorted by display name, stored as `en_US` style.

Save stores screenName, fullName, email, locale, timeZone; password only when both boxes are filled. Success: "Changes saved", main menu. A refusal stores nothing. Cancel: main menu. JSP: Save disabled while names/email are empty or invalid, or passwords differ.

## 5. Main menu (MainMenu.java, core/MainMenu.jsp, MainMenuSidebar.jsp)

Top, one of:
- no memberships and no invitations: "You have a user account, but no weblog. Would you like to create one?" (link to createWeblog; ODD: shown even when creation is off);
- invitations: "You have one or more invitations to accept or decline." then per invitation "You are invited to join weblog [handle] -" accept | decline.

Then one box per **non-pending** membership (also inactive weblogs; no defined order), site admins included only where they are members (SCOPE 4.3): weblog name, public address, about text (raw), "You have ADMIN|AUTHOR|LIMITED Permission", buttons:

| Button | Limited | Author | Admin |
|---|---|---|---|
| New Entry | yes | yes | yes |
| Entries (badge: count of **published** entries) | no | yes | yes |
| Comments (badge: count of **approved** comments) | no | yes | yes |
| Theme (templates if the theme is custom, else theme editor; only with custom themes allowed) | no | no | yes |
| Settings | no | no | yes |
| Resign (opens memberResign) | yes | yes | yes* |

*MainMenu.jsp:155 means to hide Resign from the only Admin, but `adminUserCount` does not exist. SCOPE 7: not offered to the only Admin and refused by the server. Resigning removes the whole permission; message "You have resigned from weblog [handle]".

Sidebar:
- "Your Profile" ("Change user info, password, timezone").
- "Create new weblog": when `site.allowUserWeblogCreation` (and groupblogging, which is on, so only this setting).
- "Server administration" (to globalConfig): site admins only.
- OAuth link: out.

**Accept** (MainMenu.java:66): sets pending=false on the user's permission for that weblog; role stays as invited; no message. **Decline** (:84): deletes the permission; "You have declined an invitation to join weblog [handle]". No mail either way. If the permission no longer exists: "Sorry, that invitation was just revoked."
ODD: accept/decline never check that the permission is pending, so a crafted "decline" removes a real membership, even of the only Admin. Recommend: both act on a pending permission only.

## 6. User admin (site admin only)

### 6.1 userAdmin (admin/UserAdmin.jsp, scripts/ajax-user.js)
"Select user to administer": a Username text box, a list of up to **50** entries `userName (email)`, an Edit button (enabled after picking a row), and a link "create a new user". The list first shows any 50 users; each keystroke re-queries. Disabled and pending accounts are listed. There is no delete-user function and no paging. Edit opens modifyUser for the name in the box. A blank or unknown name crashes the source; show "Specified user not found".

**UserDataServlet** (ajax/UserDataServlet.java; any signed-in user): `startsWith` = prefix of **userName OR email address** (case-sensitive; `%` and `_` act as wildcards); optional `enabled=true|false`; `offset` 0; `length` default 50 (not capped); no ordering. Rows are `userName,email` for site admins, `userName,screenName` for others (the invite screen uses it). SCOPE: case sensitivity free.

### 6.2 createUser and modifyUser (admin/UserEdit.java, UserEdit.jsp)

| Field | Create default | Rule |
|---|---|---|
| Username | empty | create: required, A-Za-z0-9 (JSP 30); modify: read-only |
| Screen Name, Full Name | empty | required, at most 255 (JSP 30) |
| Password | empty | create: required; modify: blank = unchanged (JSP 30; no confirmation field) |
| Email | empty | required, at most 255, format |
| Locale, Timezone | server's | required, at most 20 |
| Enabled | ticked | checkbox |
| Administrator | unticked | checkbox; on modify = has admin role |

Order: (1) the field rules and messages of section 4 step 1; if any fails, stop. (2) Create: "You must specify a username." else "Invalid user name (must be alpha-numerics only)."; and "You must specify a password." (UserEdit.java:228-235). Zone and locale validity are **not** checked here. (3) In addUser, the duplicate test of section 3 (the source shows a general error). SCOPE 7: "Username already in use.", any case or state.

Stored (CreateUserBean.java:154-163): screenName, fullName, email, locale, timeZone, enabled, password if given; create also userName, dateCreated=now, role editor. ODD: **every save through modifyUser clears the activation code** (the form has no such field), so a pending user's mailed link stops working; the Enabled box then decides. The activation setting does not apply to createUser, and no mail is sent.

Role change (:183-199): ticked and not admin: grant `admin`; unticked and admin: revoke `admin` (`editor` stays). **Self-edit:** unticking your own Administrator box gives "Cannot change your own role" but *everything else is still saved* and "User profile saved" also shows. There is no other self-limit: an admin can disable their own account (and is then locked out at once), even as the last admin. Disabling keeps all memberships and entries.

Success: back to userAdmin with "User profile saved" (create too; the "User created" message is unused). Cancel: userAdmin, nothing stored. JSP: Save disabled while screen name, full name or email is empty or invalid.

**User's weblogs** (modifyUser only): heading "User's Weblogs"; non-pending memberships: "name [handle]" (public link), New Entry, Edit Entries, Manage (settings), all three whatever the user's role (the viewer is a site admin). None: "User is a member of no weblogs." SCOPE 4.3: from there all screens of that weblog are reachable.

## 7. globalConfig (site admin) and the 20 settings

One form with all settings, button Save; groups in file order (runtimeConfigDefs.xml). Changes act at once.

| Name | Type | Default | Group | Label | Takes effect |
|---|---|---|---|---|---|
| site.name | string | Roller Site | Site Settings | Site Name (for main page and RSS feed) | banner, public home |
| site.shortName | string | Front Page | Site | Short name (shown in site banner) | page titles, banner home link |
| site.description | text | A default install of the Roller Weblogger open source blog server | Site | Site Description (for main page and RSS feed) | public home |
| site.adminemail | string | (empty) | Site | Site Administrator's email address | only readable by templates/OpenSearch; no mail or screen rule found |
| pings.suspendPingProcessing | boolean | false | Site | Suspend all ping processing? | on: no auto ping is queued (JPAAutoPingManagerImpl.java:97), the queue is not processed (PingQueueProcessor.java:80), "send now" refused (Pings.java:163) |
| users.registration.enabled | boolean | false | User Settings | Allow New Users? | register open; Register links |
| user.account.email.activation | boolean | false | User | Require new users to activate accounts via email | section 3 |
| site.allowUserWeblogCreation | boolean | true | User | Allow users to create new weblogs? | sidebar link; createWeblog form (CreateWeblog.java:72); SCOPE 7: also on save |
| site.pages.maxEntries | integer | 30 | Weblog Rendering | Max number of entries to allow per page | weblog settings refuses a larger per-page count (WeblogConfig.java:185); public pages use min(weblog count, this) |
| users.comments.enabled | boolean | true | Comment and Trackback | Allow weblog comments? | off: no entry accepts comments (WeblogEntry.java:633) |
| comments.ignoreSpam.enabled | boolean | false | Comment | Don't save comments thought to be spam | spam comment not stored (CommentServlet.java:365) |
| users.comments.emailnotify | boolean | false | Comment | Allow email notification of comments? | mail for non-pending comments (MailUtil.java:268); weblog setting "email comments" and "notify me" offered |
| users.moderation.required | boolean | false | Comment | Require comment moderation for all weblogs | all weblogs moderate (Weblog.java:486); per-weblog box hidden |
| uploads.enabled | boolean | true | File Upload | Enable File Uploads? | upload refused when off |
| uploads.types.allowed | string | (empty) | Upload | Allowed Extensions | comma list, see media area |
| uploads.types.forbid | string | exe | Upload | Forbidden Extensions | same |
| uploads.file.maxsize | float | 2.00 | Upload | Max File Size (MB) | per file; 1 MB = 1048576 bytes |
| uploads.dir.maxsize | float | 20.00 | Upload | Max Directory Size (MB) | per weblog total |
| themes.customtheme.allowed | boolean | true | Theme | Allow Custom Themes? | Design menu, main-menu Theme button; SCOPE 7: server refuses too |
| spam.bannedwordslist | text (7 rows) | (empty) | Spam Prevention | List of words and regex expressions listed one per line to be added to the banned words list used to check comments, trackbacks and referrers. | added to weblog and built-in rules for comments (BannedwordslistChecker.java) |

README: fresh values differ for name, shortName, description, adminemail, registration (true), emailnotify (true), bannedwordslist (`bargainboat`).

**Save** (GlobalConfig.java:153-245): no options or ranges. booleans: unchecked = `false`. integer: `Integer.parseInt` (empty, spaces, decimals fail): "Property <label> must be an integer: <name>". float: `Float.parseFloat` (accepts negatives, exponent, NaN; empty fails): "Property <label> must be a float: <name>". string/text: **trimmed**, any content, empty allowed (no email check). Numbers stored as typed. **Any error: nothing at all is saved.** Success: "Changes saved". JSP: number inputs; Save disabled on a non-number or a non-integer. ODD: zero and negative numbers are accepted.

## 8. Scheduled tasks (new, admin only; SCOPE 5.4)

Source schedule (roller.properties:233-254): ScheduledEntriesTask every 1 min; ResetHitCountsTask at start of day, every 1440 min; PingQueueTask every 5 min (SCOPE: ping queue runs only by button).

**ResetHitCountsTask** (ResetHitCountsTask.java:128-140): sets `dailyHits = 0` on **every** WeblogHitCount row (`UPDATE` without condition; all weblogs, active or not), then commits (JPAWeblogEntryManagerImpl.java:1308). Nothing is deleted, no history kept, nothing else changes. Records handled = number of hit-count rows. It runs also at midnight UTC.

Page: one button per task (Publish scheduled entries; Process ping queue; Reset hit counts), each runs at once and reports the number handled; shows the number of waiting pings. With ping processing suspended, "Process ping queue" does nothing and the queue stays. The details of the other two tasks belong to the entry and ping areas.

## 9. Would be sent (new, admin only; SCOPE 5.3)

All rows, newest first, columns Kind, Created, Weblog, From, To, Cc, Bcc, Subject, Body. Read-only: no edit, no delete; rows survive weblog removal. One row per message. Activation row: section 3; other mail and ping rows are defined by their own areas. A mail with cc/bcc lists is still one row, addresses comma-separated.

## Files read

- MIGRATION-SCOPE.md: sections 4.3, 5.3, 5.4, 5.7, 6, 7 override the source.
- README.md: demo roles and differing settings.
- roller/app/src/main/resources/struts.xml: action list; no extra security beyond interceptors.
- .../webapp/WEB-INF/security.xml: address-level admin/editor rules.
- .../ui/struts2/util/{UIAction,UISecurityInterceptor,UIActionInterceptor,UIActionPrepareInterceptor,UIUtils}.java: defaults, check order, lists.
- .../pojos/{WeblogPermission,GlobalPermission,RollerPermission,ObjectPermission,User}.java: implication rules; no sanitising by default.
- .../business/jpa/JPAUserManagerImpl.java: add user, first-user admin, roles, search.
- .../business/jpa/{JPAWeblogManagerImpl,JPAWeblogEntryManagerImpl,JPAAutoPingManagerImpl}.java: counts, hit reset, ping suspend.
- resources/.../pojos/{User,UserRole,WeblogPermission,ObjectPermission,WeblogHitCount,WeblogEntryComment}.orm.xml: named queries.
- resources/sql/createdb.vm: column sizes, unique user name.
- .../ui/core/{RollerSession,security/RollerUserDetailsService,filters/RoleAssignmentFilter}.java: disabled accounts excluded.
- .../ui/core/util/menu/MenuHelper.java, editor-menu.xml, admin-menu.xml: menu rules.
- .../ui/struts2/core/{Login,Register,Profile,ProfileBean,MainMenu,CreateWeblog}.java and Register/Profile-validation.xml: sections 2-5.
- .../ui/struts2/admin/{UserAdmin,UserEdit,CreateUserBean,GlobalConfig}.java, UserEdit-validation.xml: sections 6-7.
- .../ui/struts2/ajax/{UserDataServlet,CommentDataServlet}.java: search rules; comment edit needs post.
- .../ui/struts2/editor/{MemberResign,Pings}.java, permission methods of all action classes.
- webapp/WEB-INF/jsps/core/{Login,Register,Welcome,Profile,MainMenu,MainMenuSidebar}.jsp, admin/{UserAdmin,UserEdit,GlobalConfig}.jsp, tiles/bannerStatus.jsp.
- webapp/roller-ui/{login-redirect,logout-redirect}.jsp, scripts/ajax-user.js, theme/scripts/roller.js: landing, list, JS email check.
- .../util/MailUtil.java, ApplicationResources.properties: mail and texts.
- resources/.../config/{runtimeConfigDefs.xml,roller.properties}, WebloggerRuntimeConfig.java: settings, tasks.
- .../business/runnable/ResetHitCountsTask.java, business/pings/PingQueueProcessor.java: task behaviour.

## Open points

1. Register accepts empty screen and full name on the server, while the JSP does not block them either. Recommend: accept at registration (as the source does); require username, email and password.
2. Is "Username" matched case-insensitively at sign-in? Source: exact. Recommend: either, since names unique regardless of case are now enforced.
3. Does "Reset hit counts" report all hit-count rows or only those above zero? Recommend: all rows (what the source updates).
4. Time zone longer than 20 characters refused on profile/user admin: keep as source behaviour (recommended), though it blocks saving an account registered with such a zone until another is chosen.
