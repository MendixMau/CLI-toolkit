# KB weblogs: create, settings, remove, members, invite, resign, maintenance, hit counts

Paths relative to `sources/roller/app/src/main/`. CW=CreateWeblog.java, WC=WeblogConfig.java, WCB=WeblogConfigBean.java, WMI=JPAWeblogManagerImpl.java, UMI=JPAUserManagerImpl.java.

## 0. Access rules for all screens here
- Signed in plus global permission `login` (roles editor and admin both give login,comment,weblog; roller.properties:359-360).
- Weblog screens need the handle of an existing weblog with `visible=true`; else "access denied" (UIActionInterceptor.java:78, UISecurityInterceptor.java:88-99).
- Default required weblog permission is Admin (UIAction.java:125): weblogConfig, weblogRemove, members, invite, maintenance. A site administrator passes without membership (UMI:370-373).
- Menu group "Website": Settings, Members (only if group blogging on, which it is), Pings, Maintenance; Admin only (editor-menu.xml).
- `active=false` does not block any writing screen. `visible=false` would deny them all, but no screen ever sets `visible` (dead state; always true).

## 1. createWeblog

### 1.1 Who and when
- Any signed-in user; no weblog needed. Opening the form when `site.allowUserWeblogCreation` is off shows "Sorry, the blog administrator has disabled creation of new blogs." (CW:72-75).
- The save action does not check that setting. SCOPE 7: check it on save too.
- Main menu sidebar link "Create new weblog" only when the setting is on (MainMenuSidebar.jsp:47). ODD: the "You have a user account, but no weblog ... create one?" link in MainMenu.jsp shows regardless of the setting (then the form refuses).
- One-weblog limit applies only with group blogging off (dead).

### 1.2 Fields (form order)
| Field | Required | Server max | JSP maxlength | Prefill |
|---|---|---|---|---|
| Name | yes | 255 | 30 | empty |
| Handle | yes | 255 | 30 (live URL preview) | empty |
| Email Address | yes, email format | 255 | 50 | user's e-mail |
| Locale (select) | yes | 20 | | user's locale |
| Timezone (select of Java zone IDs) | yes | **20** | | user's time zone |
| Theme (select, sorted by name, with description and preview image) | none | none | | first theme |

There is no tagline/description field on the form (the bean property and its 255 rule are never used from the UI).
ODD: a time zone ID longer than 20 characters (e.g. `America/Argentina/Buenos_Aires`) is refused here, with the message "Time Zone cannot be more than 64 characters", although the settings screen accepts it (CreateWeblog-validation.xml).
SCOPE 5.2: themes offered are Basic and Gaurav (Basic first).

### 1.3 Validation order
1. Field rules, all evaluated and reported together (CreateWeblog-validation.xml). "Required" and length are judged on the trimmed value, but the value is stored untrimmed. Messages: "Name is a required field", "Name cannot be more than 255 characters", the same pattern for Handle and Email address, "The email address you entered is not properly formatted" (standard Struts email validator), "Locale is a required field", "Time Zone is a required field". Any failure: stop.
2. Handle characters: only `A-Z a-z 0-9` (`username.allowedChars`, CW:166-176). "The handle you specified is not valid"; stops here. No trimming, so a space, hyphen or underscore is refused.
3. Handle unused: lookup among visible weblogs, inactive ones included (CW:181-193). "A weblog with that handle already exists", and the handle field is emptied. Database comparison is case sensitive (SCOPE 7: case is free; recommend case-insensitive). The DB also has a unique constraint on handle.
The theme value is not validated; accept only catalogue themes.

### 1.4 Stored weblog (CW:127-145; Weblog.java:60-90)
| Field | Value |
|---|---|
| handle, name, emailAddress, locale, timeZone | as typed |
| creator | user name of the signed-in user |
| tagline, about, icon, bannedwordslist | empty |
| editorTheme | chosen theme id (shared theme; no template or stylesheet records are created) |
| active, visible | true |
| dateCreated, lastModified | now |
| allowComments, defaultAllowComments | true |
| defaultCommentDays | 0 (unlimited) (the DB column default 7 is never used) |
| moderateComments, emailComments | false |
| entryDisplayCount | 15 |
| bloggerCategory (default category) | the first category, "Technology" |
Out of scope fields: enableBloggerApi=true, editorPage=first configured editor, multi-language false/true, analytics empty.

Name is later passed through `removeHTML` whenever the record is loaded or saved (Weblog.java:198). Rule (Utilities.java:153-195): if the text has no `<`, unchanged; else each `<...>` is replaced by one space (none for a tag at position 0), an unclosed `<` keeps the rest, result trimmed. Recommend applying it at creation too.

### 1.5 Also created (WMI:267-347), in one transaction
1. WeblogPermission: creator, `admin`, not pending.
2. Categories from `newuser.categories`: **Technology** (position 0), **Finance** (1), **General** (2); no description or image.
3. Default category = Technology.
4. Blogroll folder **default** with two bookmarks (`newuser.blogroll`), description empty: "Apache Software Foundation" `http://apache.org` (priority 0), "Apache Roller Project" `http://roller.apache.org` (priority 1).
5. Media directory **default** (description "default directory").
6. One AutoPing per ping target with automatic on (all targets are common ones).
No hit count row, entries, templates or mail.
Success: "New weblog [<handle>] has been successfully created." then the main menu.

## 2. weblogConfig (settings)

Form is loaded from the weblog on open. On save, the form is redisplayed with the submitted values.

### 2.1 Fields
| Field (label) | Type / limit | Effect |
|---|---|---|
| Title (name) | required; server 255; JSP 40 | removeHTML applied |
| Tagline | 255 (DB only); JSP 255 | removeHTML; empty becomes "" |
| Icon | JSP 40; DB 255 | stored text |
| About your blog | textarea, DB 255 | shown on main menu as raw HTML |
| Email address of weblog owner | JSP 40; DB 255; **no required or format check** | From and Cc of mails |
| Number of entries to display | number | see 2.2 |
| Weblog is active (and should be included in community listings) | checkbox | see 2.4 |
| Locale, Timezone | selects, no length rule here | stored; time zone drives entry times |
| Allow comments for your weblog? | checkbox | false closes comments on every entry of the weblog |
| Email notification of posted comments | checkbox, shown only if `users.comments.emailnotify` | mail to entry author |
| Moderate comments before posting | checkbox, shown only if NOT `users.moderation.required` | new comments Pending. Effective rule: weblog flag OR site setting (Weblog.java:486) |
| Default time to allow comments for new entries (the JSP wrongly labels it "Apply comment defaults...") | select: -1 "Comments not allowed", 0 "Unlimited days", 3, 7, 14, 30, 60, 90 "N days" (UIAction.java:372-383) | prefills new entries. -1 makes an entry's window end a day before publication, i.e. closed |
| By default, allow comments for new entries | checkbox | prefills new entries (EntryEdit.java:130-131) |
| Apply comment defaults to existing entries (this time only)? | checkbox, never stored | see 2.3 step 5 |
| Category for posts received via clients (default category) | select of this weblog's categories | SCOPE 3: kept |
| Spam prevention word list | textarea, unlimited text (label wrongly "Tracking code") | see 2.2 |
Out of scope: editor, multi-language, client-support switch, default formatters, analytics code.

ODD: a checkbox that is not shown is saved as false. With `users.comments.emailnotify` off, saving clears emailComments; with `users.moderation.required` on, saving clears moderateComments (WCB:294-316, bean defaults false).

### 2.2 Validation order
1. Name required ("WeblogConfig.error.nameNull/nameSize": name is required, max 255). The XML's other rules concern a non-existent field and analytics code. A non-numeric entry count is refused as a type error. Failure here: nothing else runs.
2. Both of the following run and both report (WC:182-200):
   - entry count > `site.pages.maxEntries` (default 30): "You have chosen a value too high for 'number of entries to display'". ODD: no lower bound; 0 and negatives are saved. The reader uses min(count, maxEntries), so 0 shows no entries (treat negatives like 0).
   - Word list: split on newline; each token trimmed; tokens starting `#` skipped; tokens starting `(` compiled as regex; others are plain string rules (Bannedwordslist.java:426-443). An invalid regex gives "Error processing banned-words list: <detail>". Otherwise the message "Accepted {n} string and {m} regex banned-words list rules" is added (even when the count check failed).
     ODD (matters for spam matching): each string rule is matched case-insensitively as `\b(rule)\b`. Browser line ends are CRLF, so a blank line in the middle yields an empty rule, which matches any text containing a word character. Recommend ignoring blank lines and record this decision.
Any error: nothing is stored.

### 2.3 Save (WC:119-177)
1. Copy all fields to the weblog.
2. If the submitted default category differs from the current one, set it. The source does not check the category belongs to this weblog (SCOPE 7: check). If the weblog has no default category (possible after category removal without a target), the source fails with "Error updating configuration"; do not copy that crash, just set the choice.
3. If not active: force allowComments=false and add "Turned comments off for inactive weblog" (every such save).
4. Save, lastModified=now.
5. If "apply comment defaults": every entry of the weblog, in every state, gets allowComments=defaultAllowComments and commentDays=defaultCommentDays (the values just saved). Entry update time and state are unchanged (WeblogEntry.orm.xml `updateAllowComments&CommentDaysByWebsite`).
6. "Saved changes to weblog settings".

### 2.4 Inactive weblog
Left out of the weblog lists of active weblogs, hot weblogs and `getUserWeblogs` (WMI:479-492); still in the member's main menu and fully editable; its own pages still resolve. Reactivating does not switch comments back on. What the public lists show is the reader's area (the site entry query filters only `visible`, JPAWeblogEntryManagerImpl.java:408-413).

## 3. weblogRemove
- Admin of the weblog or site administrator. Button "Remove Weblog" on settings; confirmation "Are you sure you want to remove the weblog <name>?" with warning "removing a weblog will remove everything: all of the weblog entries, comments, blogroll and settings. Weblog removal is NOT REVERSIBLE." "Yes, remove" / "Cancel" (back to settings).
- Order (WMI:109-227): entry tags; site-wide tag counts reduced by this weblog's counts; its tag aggregates deleted, then every aggregate with total <= 0; ping queue entries; auto pings; templates; blogroll folders with bookmarks; default media directory with files and thumbnails; entries (each with comments, tags); categories; confirmed permissions; the weblog (cascades remaining categories, folders, media directory records and their media file records).
- Success "Successfully removed weblog [<name>]", to main menu. Failure "Error removing weblog [<name>]", confirmation again.
- ODD: the source leaves behind pending invitations (only confirmed permissions are revoked), the hit count row, and stored files of non-default media directories. A re-created handle would inherit the old invitations. SCOPE 7: remove all of these; only "would be sent" rows stay.
- Users are never removed.

## 4. members

### 4.1 List
All permissions of the weblog, pending included (UMI:545-550); no defined order (recommend by user name). Columns: Username; radios Admin / Author / Limited / Remove, current role preselected. Pending rows are highlighted and marked "pending". Sidebar: "Invite new member"; help "Admin: Full control including posting, user management, and weblog design. Author: Can post entries and moderate comments. Limited: No posting ability, can save draft entries and submit them for review." Stored values: `admin`, `post`, `edit_draft`.
JSP: the confirmation "Are you sure you want to remove members from this weblog?" never appears (string compared with number); recommend asking it.
SCOPE 7: a disabled member crashes the source (lookup returns enabled users only); list them like others.

### 4.2 Save (Members.java:68-155); one submit for all rows
Checks over the whole submission, before any change:
1. numAdmins = non-pending rows submitted as Admin.
2. Own row submitted as anything but Admin (incl. Remove): "Only another admin may alter your role."
3. numAdmins = 0: "Blog must have at least one admin."
Any error: nothing changes (both messages may appear). A pending invitee set to Admin does not count. This also binds a site administrator who is not a member.
Then per row whose selected value differs from the current role: Remove deletes the permission (for a pending one this withdraws the invitation); a role replaces the permission with a new non-pending one. SCOPE 7 (allowed either way): so changing a pending invitee's role makes them a member at once; unchanged pending rows stay pending.
Messages: "Removed {n} user(s)", "Changed permission for {n} user(s)"; none if nothing differs. Failure: "Error saving permissions". No mail.

## 5. invite
- Admin of the weblog or site admin; "Invite new member" from members.
- Fields: Username (JSP maxlength 30); Permissions radios Admin (`admin`), Author (`post`, preselected), Limited (`edit_draft`). The server does not validate the value; accept only these three. Buttons "Send Invitation", "Cancel" (back to members).
- User picker (UserDataServlet): a list filled with **enabled** users whose user name or e-mail address starts with the typed text (case-sensitive; no text = all), max 50, unordered. Line "userName (e-mail)" if the viewer is a site admin, otherwise "userName (screen name)". Members and oneself are not filtered out. Choosing a line fills Username. JSP: the button starts disabled until a choice or refocus. Any signed-in user can call the servlet by address; recommend restricting it to weblog admins and site admins.
- Checks (MembersInvite.java:80-118): (1) an enabled user with exactly that user name, else "User not found system" (empty name and disabled users too); stop. (2) pending permission exists: "User already invited to this weblog"; (3) confirmed permission: "User already a member of this weblog" (also when inviting oneself as a member). A site admin who is not a member can invite themselves.
- Success: permission stored pending with the role; "User successfully invited"; mail; then the members screen. A mail failure shows its message but keeps the invitation.

### 5.1 Invitation mail (MailUtil.java:144-193), plain text
- From: the weblog's e-mail address. To: the invitee's e-mail. Cc: the weblog's e-mail address. Bcc: none.
- Subject: `Roller: Invitation to join weblog "{name}" ({handle})`
- Body (one line):
`You have been invited to join weblog "{name}" ({handle}). Click the following link and login as user [{userName}] to accept or decline this invitation <{url}>.`
- url = absolute site URL + `/roller-ui/menu.rol` (the app's main menu address). The angle brackets and final full stop are literal.
- If the weblog e-mail is empty, the source cannot build the message: invitation stored, nothing sent, "ERROR: Notification email(s) not sent, ..." shown. Recommend: no "would be sent" row in that case.
- SCOPE 5.3: mail counts as configured; one row per invitation.

### 5.2 Accept / decline (main menu, the other end)
A pending user sees "You have one or more invitations to accept or decline." and per invitation "You are invited to join weblog [{handle}] -" accept | decline. Accept sets pending=false (no message). Decline deletes the permission, "You have declined an invitation to join weblog [{handle}]". If revoked meanwhile: "Sorry, that invitation was just revoked." A pending permission grants no access.

## 6. memberResign
- Link "Resign" per weblog on the main menu. JSP intends to hide it from the only Admin but `adminUserCount` does not exist, so it always shows (MainMenu.jsp:155). SCOPE 7: the only Admin is not offered it and the server refuses. Recommend: refuse when the user holds a confirmed Admin permission and no other confirmed Admin whose account is enabled exists.
- Confirmation "Are you sure you wish to resign from weblog [{handle}]?" Yes / No (main menu).
- Yes: the user's permission is deleted (MemberResign.java:67-80); "You have resigned from weblog [{handle}]". Entries and comments stay. No mail.
- ODD: the declared permission check is skipped (`isWeblogRequired` false). A non-member gets "Resignation failed - check system logs"; a pending invitee who calls it deletes the invitation. Require a confirmed membership in the app.

## 7. maintenance (only hit count reset in scope)
- Admin of the weblog or site admin. "Reset the hit count for your Roller weblog." button "Reset Hit Count".
- Sets this weblog's hit count row to 0 (nothing to do without a row), sets weblog lastModified=now (Maintenance.java:103-122). Message "Successfully reset the hit count of your Roller weblog". The screen itself shows no number in the source; SCOPE 5.6: show it.

## 8. WeblogHitCount
- One row per weblog (dailyHits), created at the first counted hit (JPAWeblogEntryManagerImpl.java:1272-1302); not at weblog creation.
- Source: hits are queued and added every 180 s; SCOPE 5.6: add 1 at once, only for R2 and R3 views.
- "Today's hits" = dailyHits, 0 without a row (Weblog.java:750-761). All rows are set to 0 daily at start of day (ResetHitCountsTask; lastModified not touched). SCOPE 5.4: midnight UTC and a button.
- Hot weblogs (frontpage theme; max 25, "since 365 days"): rows with dailyHits > 0 whose weblog is visible, active and lastModified newer than now-365 days, highest first (WeblogHitCount.orm.xml; themes/frontpage/weblog.vm:3-4,151). Counting a hit does not change lastModified.

## Files read
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/core/CreateWeblog.java: save checks and their order
- roller/app/src/main/resources/org/apache/roller/weblogger/ui/struts2/core/CreateWeblog-validation.xml: time zone max 20
- roller/app/src/main/webapp/WEB-INF/jsps/core/CreateWeblog.jsp: no tagline field
- roller/app/src/main/java/org/apache/roller/weblogger/business/jpa/JPAWeblogManagerImpl.java: creation contents, removal order
- roller/app/src/main/java/org/apache/roller/weblogger/pojos/Weblog.java: new-weblog defaults
- roller/app/src/main/resources/org/apache/roller/weblogger/pojos/Weblog.orm.xml: cascades on removal
- roller/app/src/main/resources/sql/createdb.vm: column sizes; no hit count foreign key
- roller/app/src/main/resources/org/apache/roller/weblogger/config/roller.properties: handle characters, default categories and blogroll
- roller/app/src/main/resources/org/apache/roller/weblogger/config/runtimeConfigDefs.xml: max entries 30
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/WeblogConfig.java: save steps
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/WeblogConfigBean.java: hidden checkboxes save false
- roller/app/src/main/webapp/WEB-INF/jsps/editor/WeblogConfig.jsp: settings fields
- roller/app/src/main/java/org/apache/roller/weblogger/util/Bannedwordslist.java: word list parsing and matching
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/WeblogRemove.java: removal flow
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/Members.java: self and last-admin checks
- roller/app/src/main/webapp/WEB-INF/jsps/editor/Members.jsp: remove confirmation never fires
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/MembersInvite.java: invitation checks
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/ajax/UserDataServlet.java: picker filter, limit 50
- roller/app/src/main/java/org/apache/roller/weblogger/util/MailUtil.java: invitation recipients
- roller/app/src/main/resources/ApplicationResources.properties: subject, body, messages
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/MemberResign.java: permission check skipped
- roller/app/src/main/webapp/WEB-INF/jsps/core/MainMenu.jsp: resign limit not effective
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/core/MainMenu.java: accept and decline
- roller/app/src/main/java/org/apache/roller/weblogger/business/jpa/JPAUserManagerImpl.java: pending and admin override
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/util/UISecurityInterceptor.java: server permission checks
- roller/app/src/main/resources/struts.xml: validation runs before save
- roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/Maintenance.java: hit count reset
- roller/app/src/main/java/org/apache/roller/weblogger/business/jpa/JPAWeblogEntryManagerImpl.java: hit count increment, comment defaults
- roller/app/src/main/java/org/apache/roller/weblogger/business/runnable/ResetHitCountsTask.java: daily reset of all rows
- roller/app/src/main/webapp/themes/frontpage/weblog.vm: hot weblog limits

## Open points
- Blank lines in the banned words list: source turns them into match-all rules. Recommend ignoring blank lines (lead to decide, since "odd is still the rule").
- Time zone max 20 on create only: recommend keeping the refusal (rule of the source) with a correct message.
- Does a disabled Admin count as "another Admin"? Recommend no for resign; for members save the acting admin's own row covers the normal case.
- Unused handle test against case variants: recommend case-insensitive.
