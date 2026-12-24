# Rules read from the source (working list; step 0 of the POC flow)

`[S]` = MIGRATION-SCOPE wins over the source. Files are under `sources/roller/`. MIN = 60 s.

## A. Permissions
- A1 Default of every weblog action: weblog perm `admin`. Exceptions: entryAdd/entryEdit/entryRemove, memberResign = `edit_draft`; entries, comments, categories(+edit,+remove), all media = `post`. admin implies post implies edit_draft. Global admin passes every weblog check (also on weblogs of which not a member). A **pending** permission counts for nothing.
- A2 Bookmarks, bookmarksImport, themeEdit, stylesheetEdit, templates, weblogConfig, weblogRemove, members, invite, pings, maintenance = weblog `admin`.
- A3 globalConfig, userAdmin, createUser, modifyUser, globalCommentManagement, commonPingTargets, planet = global `admin`.
- A4 No weblog given / unknown → denied. [S] record must belong to the weblog of the screen, always.
- A5 [S] hasWritePermissions on entry open/save/delete: global admin or post/admin → any state; Limited only DRAFT or PENDING.

## B. Register / activate / profile
- B1 Register refused when users.registration.enabled=false and (enabled) user count != 0.
- B2 userName only chars of username.allowedChars (A-Za-z0-9); password not empty; password=confirm; name not in use (any case, any state [S]).
- B3 New user enabled, dateCreated now, role editor; first enabled user of an empty server also admin + enabled + no code.
- B4 user.account.email.activation on → enabled=false, activationCode=UUID, activation mail (row), status text "pending".
- B5 activate(code): missing → error; unknown → error; else enabled=true, code cleared, "active".
- B6 Profile: screenName, fullName, e-mail, locale, timeZone; password changed only when both password fields filled; mismatch → error; tz and locale must be known. userName fixed.

## C. Weblogs
- C1 createWeblog refused when site.allowUserWeblogCreation=false ([S] also on save). Proposes user's locale, tz, e-mail.
- C2 handle only A-Za-z0-9 else refuse; not in use else refuse.
- C3 Defaults: allowComments T, emailComments F, visible T, active T, defaultAllowComments T, defaultCommentDays 0, moderateComments F, entryDisplayCount 15. name, tagline, about: HTML removed (removeHTML).
- C4 addWeblog: creator gets admin perm; categories from newuser.categories (first = default category); bookmark folder `default` with newuser.blogroll; media dir `default`; AutoPing for each ping target with autoEnabled.
- C5 Settings save: entryDisplayCount > site.pages.maxEntries refused; banned words list must parse (regex) else refuse; default category changed; inactive → allowComments=false + message; applyCommentDefaults → all entries get allowComments/commentDays defaults; lastModified now. defaultCommentDays list -1,0,3,7,14,30,60,90.
- C6 Remove weblog: everything (entries, comments, tags, aggregates, queue, autoping, templates, folders, all media dirs [S], categories, permissions, hit count); WouldBeSent rows stay.
- C7 saveWeblog (lastModified=now) on: category save/remove, comment save/remove, PUBLISHED entry save/remove, bookmark/folder save/remove, media create/update/move/delete, template save/remove, settings, reset hits. NOT on draft save, NOT on OPML import's bookmarks.

## D. Entries
- D1 New: comment days/allowed = weblog defaults, creator = me, locale = weblog.
- D2 Save as draft: status DRAFT. Publish (post perm): pubTime > now+1 min → SCHEDULED else PUBLISHED. No post perm → PENDING ("submit for review").
- D3 pubTime = date+h+m+s in weblog tz; empty date → null; PUBLISHED with null pubTime → now. updateTime = now on each save.
- D4 title stored HTML-escaped, shown as typed; display title when blank = first 255 chars of the text without HTML.
- D5 tags: every non-alphanumeric → space, split, normalizeTag; unique; removed/added tags; tag has creator, time=updateTime.
- D6 category must exist and be of this weblog; else refuse.
- D7 commentDays -1 → allowComments=false; otherwise true.
- D8 pinnedToMain only written when user is global admin.
- D9 anchor made once: (escaped) title non-alnum→space, first 5 words lower-cased joined '-'; no title → from text; neither → yyyyMMdd of pubTime. In use in this weblog → base+1, base+2...
- D10 PUBLISHED save → auto pings queued (see P); PENDING save → mail to reviewers.
- D11 Remove entry: its comments and tags go; if published weblog.lastModified.
- D12 Editor side lists: 20 each of drafts (updateTime desc), pending (updateTime desc), published, scheduled (pubTime desc).
- D13 Entries list (post perm): 30 per page; filters category, tags (OR; [S] case free), text (LIKE in text/summary/title), date from/to on pubTime (weblog tz), status, sort pubTime|updateTime (default updateTime) desc.
- D14 commentsStillAllowed: users.comments.enabled AND weblog.allowComments AND entry.allowComments AND (days 0/null OR now < (pubTime or updateTime)+days).

## E. Categories
- E1 name required; must equal its HTML-escape (no < > & " and no accented letters...) else refused; duplicate name in weblog refused (add; edit to other's name). description, image kept; HTML removed from name/description. New: position = last+1. Listed by position (check orm).
- E2 Remove: in use (has entries, or is default category) → choose target; entries moved, default category moved to target. Not in use → removed. removing with entries w/o target refused. Last category: see JSP.

## F. Blogroll
- F1 folder name unique in weblog ignoring case (add, rename); `default` cannot be deleted; delete folder deletes bookmarks.
- F2 bookmark name unique in folder (add or changed name); new priority = last+1. Fields name, url, description, image, feedUrl. (validation xml: see below)
- F3 delete selected, move selected to other folder.
- F4 OPML import: < 4*1024000 bytes; new folder imported-yyyyMMddHHmmss; recursive outlines; leaf needs title(or text) and url(htmlUrl or url); desc falls back to title; truncate 255; feedUrl=xmlUrl or url; bad XML → error, nothing stored.

## G. Comments moderation
- G1 list 30 per page, newest first; filter entry, text (upper-case LIKE), date from / to end of day (UTC), status.
- G2 approve: PENDING→APPROVED sends approval mail; other→APPROVED no mail. spam, disapprove, delete. weblog.lastModified.
- G3 edit text (post perm): state/time same.
- G4 site-wide: spam; un-spam → DISAPPROVED; delete. No approval mail.

## H. Members
- H1 Members page all incl. pending + [S] disabled. Self cannot change own role to non-admin ("noSelfModifications"); at least one non-pending admin must remain, else nothing saved. Remove (-1). Changed role = revoke + new grant (pending becomes real, allowed difference).
- H2 invite: user must exist and be ENABLED (exact name); already invited / already member refused; pending perm (edit_draft|post|admin) + mail row.
- H3 menu accept: pending=false; decline: perm removed. Permission not found → error.
- H4 resign (edit_draft): perm removed; [S] only Admin cannot.

## I. Pings (weblog)
- I1 list common targets with enabled state; enable (if none yet) / disable; ping now: refused when pings.suspendPingProcessing; else a row at once.

## J. Themes
- J1 shared chosen: if different from the current one, the weblog's STYLESHEET-action template is removed; editorTheme=id.
- J2 custom with import: importTheme(theme, skipStylesheet = weblog had an own stylesheet for the shared theme AND selected theme == current); then editorTheme=custom. Custom without import: just editorTheme=custom.(first customization forces import, see JSP)
- J3 Templates list = weblog's templates by name minus the theme's stylesheet template. Available actions: custom theme: CUSTOM + of PERMALINK, SEARCH, WEBLOG, TAGSINDEX those not present; shared theme: CUSTOM + WEBLOG if absent.
- J4 add template: name not empty, ≤255; action given; name unique in weblog; CUSTOM → link=name; WEBLOG → name forced to DEFAULT_PAGE ("Weblog"); hidden F navbar F; text = pageForm.newTemplateContent.
- J5 remove template: refused when required and theme custom. Removing DEFAULT_PAGE also removes the stylesheet template.
- J6 edit: name unique, link unique (when not empty and changed). Contents always; name/action/desc/link/navbar/hidden only if isCustom (action CUSTOM).
- J7 stylesheet: shared theme: "create own stylesheet" = copy of the theme's; save; revert = theme's text; delete = back to the shared one. Custom theme: edit only.

## K. Media (post perm)
- K1 new directory: name not empty, no "/", not `default`, not existing. Delete directory (JSP: not default) deletes files. Move selected, delete selected.
- K2 view sort by name (default), date uploaded, type. Search: at least one of name, tags, type, size; name prefix LIKE name%; tags split by space OR; size >,>=,=,<=,< in bytes/KB/MB; types audio/video/image/others; page size 10; sort name/date/type.
- K3 upload: uploads.enabled; bad path chars / \ .. refused; content type from file name if missing or octet-stream; canSave: size > filemax refused; dir used + size > dirmax refused; checkFileType allow/forbid. Description, copyright, tags, gallery flag same for all uploads.
- K4 image: width/height; thumbnail max MAX_WIDTH/HEIGHT.
- K5 edit: name unique in the target directory; description, copyright, tags, gallery, directory (move), replace file (canSave again, same name). lastUpdated now.

## L. Admin
- L1 config: boolean, integer (parse), float (parse), text trimmed; one bad value → nothing saved.
- L2 createUser: name given + allowed chars; password given; name in use refused [S]; admin flag → role; enabled, activation code fields. modifyUser: password optional; cannot change own admin role (rest of the save is still stored: addError then SUCCESS).
- L3 user list: names or e-mail starting with text; enabled/disabled filter; 50 at a time.
- L4 ping targets: name required + unique; url required + well formed; autoEnabled via enable/disable; delete.

## M. Posting a comment (CommentServlet)
- M1 order of refusals: comments not allowed (D14) or entry not PUBLISHED → closed; e-mail missing or invalid; url given (trim, lower-cased, `http://` put in front when no scheme) invalid; math answer wrong. [S] empty text refused. Refused: form keeps what was typed.
- M2 validators each 100 or 0, total averaged; <100 → SPAM. Validators active: see roller.properties `comment.validator.classnames` (banned words, excess links: `<a href=` count > threshold+1..., excess size).
- M3 banned words: site list + weblog list, one rule per line, `#` = comment line, line starting with `(` = regex (case-sensitive find), else whole-word case-insensitive `\b(rule)\b` (invalid regex → contains); + res/bannedwordslist.txt rules (rule with `(` anywhere = regex). Checked on url, email, name, content.
- M4 score 100 and moderation (weblog.moderateComments or users.moderation.required) → PENDING; 100 → APPROVED; else SPAM (message "marked as spam"). SPAM not stored when comments.ignoreSpam.enabled. Stored → lastModified, mails.
- M5 mails: not pending and users.comments.emailnotify off → none. Owner mail (to entry author) when pending or weblog.emailComments (also for a stored SPAM). Subscriber mail (one row, all in Bcc) when APPROVED and score 100: walk approved comments oldest first: notify and e-mail ≠ poster's → add (regex ^.*@.*[.].{2,}$), else remove that e-mail; sorted.
  Subject: pending `email.comment.moderate.title: `; else `email.comment.title: ` with `RE: ` in front if >1 subscribers or poster's e-mail = author's; + entry title (as stored, escaped). From = weblog e-mail, else author's.
- M6 approval (PENDING→APPROVED): M5 mails for that comment + approval mail to commenter always.
- M7 [S] disabled author: no mail to them, other mails as usual.
- M8 pending-entry mail: from author, cc author, to = e-mails of enabled non-pending members with post right; subject weblogEntry.pendingEntrySubject(name, handle).
- M9 invitation mail: from weblog e-mail, cc same, to invitee; subject inviteMember.notificationSubject(name, handle).
- M10 activation mail: from empty, to user; subject user.account.activation.mail.subject.

## P. Pings, tasks
- P1 queue: on PUBLISHED entry save (also by the scheduler) for each AutoPing of the weblog, unless pings.suspendPingProcessing; not twice for the same target+weblog while waiting.
- P2 process queue: suspended → nothing happens; else per entry in entry-time order a row, entry removed.
- P3 target URL well formed = parses, protocol exactly http, host not blank. targetNameExists case-sensitive. New target autoEnabled=false. Removing a target removes its queue entries and AutoPings. List by name.
- P4 scheduler: SCHEDULED with pubTime <= now, weblog visible (active does not matter) → PUBLISHED, via the normal save (updateTime=now, tags counted, pings queued, weblog.lastModified). A weblog that is inactive is included.
- P5 reset hit counts: all dailyHits=0 (records stay).

## Q. Reader
- Q1 weblog must exist and be visible (inactive weblogs ARE readable by address). Unknown category or a tag without published entry in the weblog → not found. Entry: exists, PUBLISHED, pubTime <= now, else not found.
- Q2 weblog home: PUBLISHED, pubTime <= now, pubTime desc, min(entryDisplayCount, site.pages.maxEntries) per page. Grouped by day in weblog tz (order stays).
- Q3 R1 weblogs: visible AND active, dateCreated desc. R1 entries: PUBLISHED of all visible weblogs (inactive too), pubTime desc (no end-date check). Pinned: pinnedToMain + PUBLISHED, pubTime desc, 5.
- Q4 hot weblogs: visible, active, dailyHits > 0, lastModified > now - N days, dailyHits desc.
- Q5 displayContent on list (_day.vm): see theme.

## R. Theme import (ThemeManagerImpl.importTheme)
- For each theme template: action given and not CUSTOM → match the weblog's template by action, else by name; create if absent. Unless (it is the stylesheet and skipStylesheet): copies action, name, description, link, hidden, navbar, contents (standard; when absent keeps old), lastModified.
- After: every action type (not CUSTOM) that the theme lacks: the weblog's template with that action is removed. editorTheme=custom.
- Template required = name in {Weblog, _day} or link = Weblog. isCustom = action CUSTOM and not required (only then the name, action, description, link, navbar, hidden are saved on edit).

## T. Planet
- T1 groups list hides `all`. Group save: title and handle required, handle `all` reserved; existing handle → update title; else new. (Group `all` cannot be saved, only its subscriptions.)
- T2 delete group: record and links go; subscriptions stay.
- T3 add subscription: url not empty; [S] starts with http:// or https://; an existing subscription with that URL is reused; linked to group. Shown title = url. Delete = unlink from the group; subscription record stays.

## V. Field validations (*-validation.xml; requiredstring = not blank)
- Entry: title required ≤255; locale; category; **text required**. Weblog create: handle, name ≤255, e-mail required+valid ≤255, tagline ≤255, locale, time zone (≤20 chars). Weblog settings: name required ≤255 (tagline ≤255).
- Folder name required ≤255. Bookmark name required ≤255, description ≤255, url required + valid URL, image/feedUrl valid URL when given. Category name required ≤255, description ≤255, image valid URL when given.
- Template name required ≤255, link ≤255, description ≤255. Media file name required ≤255, description ≤255, copyright ≤1023.
- Profile and UserEdit: screenName, fullName, e-mail (valid) required ≤255; locale required ≤20; time zone required ≤20 chars. Register: only e-mail form checked when given.
- Comment validators: banned words, links (count of `<a href=`: 5th link refused: `count++ > 3`), size > 1000 characters. searched fields: text, title, approved comment text (not summary); index holds PUBLISHED entries.
- Defaults: newuser.categories = Technology, Finance, General. Settings defaults: registration F, activation F, userWeblogCreation T, maxEntries 30, comments T, ignoreSpam F, emailnotify F, moderation F, uploads T, allowed '', forbid 'exe', file 2.00 MB, dir 20.00 MB, customtheme T, spam list ''.
- R1: 25 entries, since 365 days (pubTime >= now-365d); hot: since 365 days (lastModified), 25. List content: summary + read-more link if summary not empty and text not empty; summary empty → text. Entry page: text if not empty else summary. Comment count link shown when comments still allowed or count > 0.

## W. Rules that exist only on the screens (JSP)
- W1 Weblog settings form: "e-mail comments" is only on the form when users.comments.emailnotify is on, "moderate" only when users.moderation.required is off. A field not on the form is saved as **false** (source bean default).
- W2 Entry form posts only commentDays: allowComments = (commentDays ≠ -1), also for a new entry on a weblog whose default is "not allowed" (its form shows the default days).
- W3 Categories: remove offered only when more than one category; in use = has entries or is the default → choose where to move; not in use → plain question.
- W4 Side lists: comments count link, pending, drafts for everyone; published and scheduled only with post right. Delete button only on a saved entry. Pinned checkbox only for a site admin.
- W5 Main menu: per weblog New entry; Entries and Comments not for Limited; Theme/Templates (when themes.customtheme.allowed) and Settings for Admin; Resign unless only Admin [S]. Create weblog link when site.allowUserWeblogCreation. Administration link for site admins. Entry count = published; comment count = approved.
- W6 Templates: required ones (name Weblog/_day or link Weblog): name, link, description read-only; delete not offered for a required one on a custom theme.
- W7 Planet groups list without `all`; the default group page shows only subscriptions; new group page: title+handle, subscriptions after saving.
- W8 Approval mail etc. text: see ApplicationResources; accepted "Your comment has been accepted.", moderated "...submitted to the moderator for approval.", spam "...marked as spam and will not be displayed.", closed "Comments are closed for this entry."
- W9 Design menu (theme, stylesheet, templates) hidden when themes.customtheme.allowed off ([S] server refuses too).
- W10 permission counts: members page shows pending ones marked.
