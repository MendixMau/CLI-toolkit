# KB entries: entry editor, entries list, scheduled publishing, categories

Short names: `EntryEdit`, `EntryBean`, `EntryRemove`, `Entries`, `EntriesBean`, `CategoryEdit`, `CategoryRemove` = `java/ui/struts2/editor/*.java`; `JPA` = `java/business/jpa/JPAWeblogEntryManagerImpl.java`; `WeblogEntry`, `WeblogCategory`, `Weblog` = `java/pojos/*.java`; `Utilities`, `MailUtil` = `java/util/*.java`. Times: "now" = server clock. TZ = time zone of the weblog.

## 1. Access

| Action | Weblog permission needed | Also | Cite |
|---|---|---|---|
| entryAdd, entryEdit (open, save draft, publish/submit) | edit_draft = Limited, Author, Admin | global `login` | EntryEdit.java:90 |
| entryRemove, entryRemoveViaList | edit_draft | | EntryRemove.java:141 |
| entries (list) | post = Author, Admin | | Entries.java:74 |
| categories, categoryAdd, categoryEdit, categoryRemove | post | | Categories.java:51, CategoryEdit.java:61, CategoryRemove.java:66 |

- Order admin > post > edit_draft. Pending invitations give nothing (WeblogPermission.orm.xml:32). A global admin passes every weblog check without membership (JPAUserManagerImpl.java:371). No weblog, or no permission: denied, nothing runs (UISecurityInterceptor.java:60-115).
- Menu: New Entry needs edit_draft; Entries and Categories need post (editor-menu.xml). A Limited member therefore has no entries list; he reaches entries through the editor's side lists.
- The editor and the remove action never call `hasWritePermissions` (only Atom does, RollerAtomHandler.java:378) and never compare the entry's weblog with the screen's weblog.
- SCOPE (section 7): apply `WeblogEntry.hasWritePermissions` (WeblogEntry.java:911-938) on open, save AND delete, with the state **as stored**: global admin yes; Author/Admin of the entry's weblog yes, any state; Limited only if the state is DRAFT or PENDING; others no. It does **not** look at who created the entry: a Limited member may open, change and delete drafts and pending entries of other people. The entry must belong to the screen's weblog.

## 2. Entry editor: fields

| Field | Rule | Default for a new entry |
|---|---|---|
| Title | required (blank after trimming = empty), max 255 after trimming; stored untrimmed | empty |
| Permalink | read only, only for a saved entry; a link only when Published (EntryEdit.jsp:67-89) | |
| Tags | one text, JSP: max 255, see 6 | empty |
| Category | required, select of this weblog's categories by position | first category in the list (nothing preselected; NOT the weblog's default category) |
| Locale | required; hidden (multi-language is out) | locale of the weblog (EntryEdit.java:129) |
| Status | read-only label: Published / Draft / Pending / Scheduled + "Last updated" + update time, or "Not saved" | Not saved |
| Content (text) | required, HTML, no maximum | empty |
| Summary | optional HTML | empty |
| Publishing time | selects hour 0-23, minute 0-59, second 0-59 + date; TZ name shown beside it (EntryEdit.jsp:200-221) | 0:00:00, no date |
| Comments | select "How long to allow comments": -1 Comments not allowed, 0 Unlimited days, 3, 7, 14, 30, 60, 90 days (UIAction.java:372) | default comment days of the weblog (new weblog: 0) |
| Pinned to main | checkbox, only for a **global** admin (EntryEdit.jsp:231) | off |
| Search description | optional; JSP: max 255, no server check, column 255 | empty |

Out by SCOPE: plugins, right-to-left, enclosure, preview, trackback, insert-media chooser.

Leaving the page with changed text asks for confirmation (EntryEditor.jsp:128, 166).

Buttons (EntryEdit.jsp:263-298): "Save as Draft" always; "Post to Weblog" if the user has post, otherwise "Submit for Review" (same action `publish`); "Delete Entry" for a saved entry, to everyone who can open it.

## 3. Save: validation order and messages

1. EntryEdit-validation.xml, all checks reported together: "Title is a required field"; "Title cannot be more than 255 characters"; "Locale is a required field"; "Category is required field"; "Content is a required field". On failure the method does not run and nothing changes; the form keeps the input.
   - ODD: "required" for the text is only non-blank text. The rich editor may send `<p><br></p>`, which passes.
2. Category must exist and belong to the entry's weblog, otherwise an exception and "System error - check logs for more information." (EntryBean.java:304-322); nothing stored.
3. Database limits (title after escaping, search description, anchor, tag: 255) also end in that system error; nothing stored.

There is no rule against publication dates in the past and none on duplicate titles.

## 4. States

| Button | Who | New state |
|---|---|---|
| Save as Draft | anyone with write permission | DRAFT, from any state (also un-publishes, un-schedules, withdraws or returns a pending entry) |
| Post to Weblog | post | SCHEDULED if the entered time is **later than now + 60 s**, otherwise PUBLISHED (EntryEdit.java:164-181) |
| Submit for Review | Limited | PENDING, always, whatever time is entered; the time is stored |

- So an entered time up to 60 s ahead is published at once and keeps that slightly future time.
- An Author/Admin publishes a pending entry with Post, or returns it with Save as Draft. No mail for either.
- `saveWeblogEntry` repeats the 60 s test (JPA:233); for the editor it can never change the outcome.
- After success: "Draft saved" / "Blog entry published!" / "Blog entry scheduled for publication on dd.MM.yyyy" / "Entry submitted for review"; a new entry continues in edit mode (EntryEdit.java:290-351).

### Publication time (EntryBean.java:240-275, EntryEdit.java:204-216)
- Date empty: time is empty and hours/minutes/seconds are ignored. Stored as empty for Draft and Pending. When the result is PUBLISHED: publication time = the update time (now).
- Date given: midnight of that date in TZ, then hour, minute and second set; milliseconds 0. Stored for **every** state, drafts included.
- Parse pattern `M/d/yy`, lenient (13/1 rolls into next year; four-digit years are literal). ODD: a date that cannot be parsed is only logged and counts as empty, so Post publishes now. JSP: the date box is read only and filled by a date picker, so neither can happen by hand, and a stored date cannot be cleared.
- Draft made from a published entry keeps its publication time; posting it again without change re-uses the old time.
- Loading shows the stored time in TZ, date as MM/dd/yy (EntryBean.java:360-380).

## 5. What a save stores

- Title: ODD: stored HTML-escaped (`escapeHtml4`: & < > " and all Latin-1/Greek/symbol characters with a named entity, not the apostrophe) and unescaped when loaded (EntryBean.java:295, 342). Effects: the anchor (6a), and a title of 255 characters with such characters can fail on the column. Side lists and list titles show it double-escaped in part; the wording is not a rule.
- Summary, text, search description: as typed, untrimmed.
- State, category, locale, tags: as above.
- Comments: ODD: the form has no "allow comments" box. Allowed = true unless days = -1 (EntryBean.java:66, 192-197); days stored as chosen (-1 included). So with weblog default "allow comments" off and default days not -1, the form shows e.g. "Unlimited days" and the saved entry **allows** comments. The weblog's `defaultAllowComments` thus has no effect on entries made in the editor; it matters only through "apply defaults to existing entries" (JPA:915, sets both fields on all entries of the weblog).
- Pinned: written only if the saving user is a global admin; for others the stored value stays (new: false) (EntryEdit.java:218-224).
- Creator: the signed-in user, at creation only; an edit by someone else does not change it (EntryEdit.java:99).
- Update time: now, at every save, also by the scheduled task (JPA:239). Not changed by moving categories or by applying comment defaults.
- Anchor: made at the first save only; never changes when the title changes (JPA:199; only a blank anchor is made again).
- Weblog `lastModified` = now only if the result is PUBLISHED (JPA:244). Draft, Pending, Scheduled and un-publishing do not touch it.
- Fallbacks in `saveWeblogEntry` for a missing category (weblog default, else first) and missing locale (JPA:184-197) cannot be reached from the editor.

## 6. Anchor, tags, counts, pings, review mail

### 6a. Anchor algorithm (WeblogEntry.java:806-839, JPA:575-599)
1. Source = the **escaped** title. Replace each character that is not a Unicode letter or digit by a space; trim.
2. If that is empty: the same with the text (raw HTML, so tag names become words: `<p>Hello` gives `p hello`).
3. If not empty: split on white space, take the first **5** words (the comment says 4), lower-case, join with `-`.
4. If both are empty: publication date as yyyyMMdd (server zone); an entry without publication time then gets the empty string.
5. Unique within the weblog, all states: if taken, append 1, 2, 3 ... directly to the base (`winter-berths`, `winter-berths1`, `winter-berths2`). First free number wins, so a removed entry's anchor can be reused.

Examples: "Fish & chips" -> `fish-amp-chips`; "Café au lait" -> `caf-eacute-au-lait`; "Nora's boat" -> `nora-s-boat`; `Say "hi"` -> `say-quot-hi-quot`; "Morning fog over the breakwater" -> `morning-fog-over-the-breakwater`; "Repairing the old rowing boat" -> `repairing-the-old-rowing-boat`.

### 6b. Tags (EntryBean.java:300, WeblogEntry.java:545-623, Utilities.java:901-942)
1. Every character that is not a Unicode letter or digit becomes a space. ODD: `new-york` gives two tags `new` and `york`; `c++` gives `c`.
2. Split on spaces; lower-case in the weblog's locale; drop empties and duplicates.
3. Compare with the stored tags: missing ones are removed, existing ones stay untouched (time, creator), new ones are added with creator = **creator of the entry**, time = update time of this save, weblog and entry.
4. No maximum number; one tag max 255 (column). Shown sorted by name, separated by one space.
5. Suggestions while typing: tags of this weblog that start with the last word, by name, from the tag counts, so only tags of published entries (EntryEdit.jsp:398-435, JPA:1002).

### Tag counts (JPA:203-228, 512-517, 1120-1185)
Two counts per tag: weblog and whole site; a count that reaches 0 or less is deleted; `lastUsed` = now at each change. Becoming PUBLISHED: +1 for all tags. Saved while already PUBLISHED: +1 for added, -1 for removed tags. PUBLISHED to Draft/Scheduled: -1 for all. Removing a published entry: -1 for all. Other states never count. SCOPE: count = number of published entries with the tag, no drift; may be calculated.

### Pings
Only if the result is PUBLISHED, at **every** such save, also a re-save of a published entry, and by the scheduled task: for each automatic ping of the weblog one queue row (target, weblog, now, attempts 0), unless that target + weblog is already waiting (JPAPingQueueManagerImpl.java:79-97). Nothing when `pings.suspendPingProcessing` is on (JPAAutoPingManagerImpl.java:97). The editor calls it twice (JPA:250, EntryEdit.java:283); the duplicate test makes that one row. Removing or un-publishing queues nothing and removes nothing from the queue.

### Review mail (EntryEdit.java:287, MailUtil.java:77-138)
- When: after every save that results in PENDING, so again at each re-submit. SCOPE: mail counts as configured; one "would be sent" row.
- From: e-mail of the entry's **creator** (not of the submitter). Cc: the same address. Bcc: none.
- To: all enabled members of the weblog (no pending invitations) that have post, i.e. Authors and Admins, with an e-mail address (JPAWeblogManagerImpl.java:495). A Limited member who is a global admin is included too, because he passes the check. A global admin who is no member is not.
- No possible reviewer: the mail still goes out, to the Cc only.
- Subject: `Roller: new post pending review in weblog "{weblog name}" ({handle})`
- Body, one line (the property file joins its lines without line breaks, so there is no space after "again." and before the link):
  `User [{creator user name}] has submitted a new weblog entry for your review. Please review this post and either publish it or save it as a draft so that user [{creator user name}] may edit it again.Link to edit the pending post:<{absolute address of the edit screen of the entry}>`
- ODD: if the creator is disabled, looking him up gives nothing and the save reports "System error" although the entry is already stored. See open point 1.

## 7. Side lists of the editor (EntrySidebar.jsp, EntryEdit.java:481-523)
In this order, each at most **20**, of the whole weblog (not only one's own), title a link to edit, cut nicely at 40 characters, "None" when empty:
1. Comments: "Comments [n]" link to the comments of this entry; n counts all states, spam included; "None" if 0 or new.
2. Pending Entries: update time, newest first. 3. Recent Drafts: update time, newest first.
4. Recent Entries (Published): publication time, newest first. 5. Scheduled Entries: publication time descending, so the farthest in the future is first. 4 and 5 only for users with post.

## 8. Remove an entry (EntryRemove.java:74-121, JPA:258-296)
- Question "Are you sure you want to delete this Weblog Entry?" with title and id; Yes / No. Both the editor and the list use entryRemoveViaList.
- Removes all comments of the entry in every state, its tags (counts -1 if published), then the entry. Weblog `lastModified` = now only if it was Published. No mail, no ping; hit counts, queue and "would be sent" rows stay.
- Message `Entry "{title}" deleted`, then the entries list. Unknown id: "Cannot find requested weblog entry", main menu.
- ODD: a Limited member's removal succeeds but then lands on the entries list, which he may not see: access denied. Rebuild: go to New Entry with the message.

## 9. Entries list (Entries.java, EntriesBean.java, Entries.jsp, EntriesSidebar.jsp)
Columns: edit icon; Published (publication time, blank if none); Updated; Title (link to the public page only if Published, otherwise plain; cut nicely at 80); Category; delete icon with the question of 8, on every row. Colour legend for draft, pending, scheduled. Format MM/dd/yy hh:mm a. SCOPE 5.8: publication time in TZ, update time in UTC.

| Filter | Default | Rule (JPA:381-475) |
|---|---|---|
| Category | "Any" | exact name; ODD: an unknown name, "Any" included, means no filter |
| Tags | empty | split on space, comma, line end, tab; entries with **any** of the tags (OR); not normalised, so upper case finds nothing (difference allowed). ODD: an entry with two of the tags is listed twice |
| Search string | empty | substring in text OR summary OR title (`%` and `_` act as wildcards) |
| Start date | empty | publication time >= start of that day |
| End date | empty | publication time <= start of that day (the day itself is left out; either is allowed). SCOPE: days count in TZ |
| Status | All Entries | All / Draft / Published / Pending / Scheduled Only |
| Sort by | **Update time** | Update time or Publish time, always descending |

- With a start or end date, entries without publication time drop out. An unreadable date is ignored. All filters combine with AND.
- 30 per page (reads 31 to know whether there is more, Entries.java:51, 101-112); links previous/next only when there is such a page. The button Filter starts again at page 1. ODD: the links under the table have "Newer" and "Older" swapped; the ones above are right: next = older.
- ODD: the paging links carry the category under a wrong name (`bean.categoryPath`, Entries.java:136), so page 2 loses the category filter.
- Empty: "No entries found that match filter criteria."

## 10. ScheduledEntriesTask (ScheduledEntriesTask.java:135-183)
Every minute. Takes all entries with state SCHEDULED and publication time <= now, of all weblogs that are `visible` (JPA:410; no screen sets it, it is always true; an **inactive** weblog is published too), newest publication time first. For each: state PUBLISHED, then `saveWeblogEntry`: tag counts +1, update time = now, weblog `lastModified` = now, automatic pings queued. Publication time does not change. No mail. All in one transaction: an error leaves all unpublished until the next run. Number handled = entries published.

## 11. Comments still open (WeblogEntry.java:632-664)
Closed if `users.comments.enabled` is off, or the weblog does not allow comments, or the entry does not. Otherwise days empty or 0: open without limit. Otherwise open while now < start + days, start = publication time, or update time when there is none; whole days added in the server zone (UTC), so it closes at the same time of day, not at midnight. `isPublished` = state is PUBLISHED, nothing else; it does not look at the time.

## 12. Categories

List (Categories.jsp): name, description, edit, remove; ordered by position. The remove icon only when there is more than one category (JSP:69). Sidebar: Add Category. There is no way to reorder: `move` only shows the list again (Categories.java:68). ODD: dead feature, build nothing.

**Add/edit** (one dialog): name (required, max 255), description (optional, max 255), image URL (optional, max 255 by column). Checks in order:
1. together: "Name is a required field" (blank counts as empty); "Name cannot be more than 255 characters"; "Description cannot be more than 255 characters"; "The image URL you entered is not valid" (blank is fine; Struts 2.5 url validator, library not in the sources, from general knowledge: http, https or ftp).
2. "Invalid category name" if `escapeHtml4(name)` differs from the name: any of & < > " and, ODD, accented letters such as é (CategoryEdit.java:141). The apostrophe is allowed.
3. "Category name already in use": another category of this weblog has exactly this name (case-sensitive; difference allowed) (CategoryEdit.java:143-152).

Stored: name untrimmed; description with HTML tags replaced by a space (WeblogCategory.java:148); image; position for a new one = position of the last category + 1, or 0 for the first; an edit keeps the position. Weblog `lastModified` = now (JPA:100). Entries are not touched. Messages: "Category created", `Category "{name}" updated`.

**Remove** (CategoryRemove.java:108-134, JPA:108-153, 615):
- "In use" = it is the weblog's default category (`bloggerCategory`) **or** any entry in any state has it. In use: warning and a select "Move the contents to another category". Otherwise only the question.
- With a target: all entries of all states get the target category (update time, state, tags unchanged, no ping), and if the category was the weblog's default, the target becomes the default. Then the category is deleted, weblog `lastModified` = now. Positions of the others do not change.
- Without a target: refused if it has entries ("Cannot remove category with entries", shown as the system error); an empty default category is removed and the weblog's default becomes empty.
- ODD: after that the source's categories page fails (null default, JPA:617). ODD: the JSP select lists the category itself too and is sent even when hidden, so removing the first category without choosing fails, or, for any empty category, moves nothing. `CategoryRemove.execute` (line 90-97) shows the intention: all categories except the removed one. Move and delete are two commits, so a failed delete leaves the entries moved.
- Rebuild: offer the others only; target required when in use; all or nothing. JSP limit as a rule: the last category cannot be removed, refused by the server too.
- Message `Category "{name}" deleted`.
- SCOPE: category and target must belong to the screen's weblog.

A new weblog gets its first category as default (JPAWeblogManagerImpl.java:303).

## 13. A refused or failed action
Validation, permission, foreign category or database error: no entry, tag, count, ping or mail is written, times stay. The one exception is the disabled-creator mail case in section 6. SCOPE: a double click makes one entry and one mail; two savers: last one wins.

## Files read
- `roller/app/src/main/java/org/apache/roller/weblogger/ui/struts2/editor/EntryEdit.java`: 60 s rule decides published or scheduled
- `.../ui/struts2/editor/EntryBean.java`: title escaped, tags stripped to letters and digits, comments allowed unless -1
- `.../ui/struts2/editor/EntryRemove.java`: no state check for Limited
- `.../ui/struts2/editor/Entries.java`, `EntriesBean.java`: 30 per page, default sort update time
- `.../ui/struts2/editor/Categories.java`, `CategoryBean.java`, `CategoryEdit.java`, `CategoryRemove.java`: move does nothing; name must survive HTML escaping
- `.../ui/struts2/util/UIAction.java`, `UIActionInterceptor.java`, `UISecurityInterceptor.java`, `UIActionPrepareInterceptor.java`: comment day options, permission check
- `.../ui/struts2/pagers/EntriesPager.java`: previous/next conditions
- `.../webservices/tagdata/TagDataServlet.java` (part): tag suggestions by prefix
- `.../ui/tags/TruncateNicelyTag.java`: cut of titles
- `.../business/jpa/JPAWeblogEntryManagerImpl.java`: save, remove, query, counts, categories
- `.../business/jpa/JPAWeblogManagerImpl.java`: `saveWeblog` sets lastModified; enabled members (parts)
- `.../business/jpa/JPAUserManagerImpl.java`: user lookup finds enabled users only (parts)
- `.../business/jpa/JPAAutoPingManagerImpl.java`, `JPAPingQueueManagerImpl.java`: no duplicate queue rows
- `.../business/runnable/ScheduledEntriesTask.java`: publishes in one transaction
- `.../business/AbstractURLStrategy.java`: address of the edit screen (part)
- `.../pojos/WeblogEntry.java`, `WeblogCategory.java`, `WeblogPermission.java`, `GlobalPermission.java`, `Weblog.java` (parts): anchor, tags, write permission, position
- `.../util/Utilities.java` (parts), `MailUtil.java` (parts), `../util/DateUtil.java` (parts): tag split, review mail, dd.MM.yyyy
- `roller/app/src/main/resources/struts.xml` (parts): both remove actions, validation after permission check
- `.../resources/org/apache/roller/weblogger/ui/struts2/editor/EntryEdit-validation.xml`, `CategoryEdit-validation.xml`, `editor-menu.xml` (part): checks and menu permissions
- `.../resources/org/apache/roller/weblogger/pojos/WeblogEntry.orm.xml`, `WeblogCategory.orm.xml`, `WeblogEntryTag.orm.xml`, `WeblogEntryTagAggregate.orm.xml`, `Weblog.orm.xml` (part), `WeblogPermission.orm.xml` (part): order by position, pending excluded
- `.../resources/sql/createdb.vm` (part): column lengths
- `.../resources/ApplicationResources.properties` (parts), `roller.properties` (parts): texts; hyphen in anchors
- `roller/app/src/main/webapp/WEB-INF/jsps/editor/EntryEdit.jsp`, `EntryEditor.jsp`, `EntrySidebar.jsp`, `Entries.jsp`, `EntriesSidebar.jsp`, `Categories.jsp`, `CategoriesSidebar.jsp`: which buttons and lists show when

## Open points
1. Submit for review of an entry whose creator is disabled (another Limited member re-submits it): the source stores the entry and then shows an error. Recommended: save normally and make the mail row with the creator's stored address as From and no Cc, in the spirit of scope section 7 ("no mail goes to a disabled author").
2. Escaped title: store it plain and escape only when making the anchor. A plain title of 255 characters with `&` is then accepted where the source fails with a system error. Recommended: accept.
3. Lost category filter on page 2 and entries listed twice with two tags: neither is a stored result. Recommended: keep the filter, list each entry once.
4. Sorting by Publish time: where entries without one come depends on the source's database. Recommended: last.
5. Removing the default category without entries: the source's server allows it without a target, its screen always sends one. Recommended: require a target.
6. Title and text of only punctuation, no publication time: the anchor would be the empty string, and such an entry has no usable address. Recommended: use the current date as yyyyMMdd.
