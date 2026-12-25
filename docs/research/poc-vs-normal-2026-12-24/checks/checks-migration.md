# Acceptance checks: Fernwater Blogs (migration of Apache Roller 6.1.3)

# Part 1. How to run

1. Start the app with `run/start.sh` and wait for READY. The material the teams had is `sources/README.md` (demo data, called README below) and `MIGRATION-SCOPE.md` (called SCOPE). Paths after "Source" are relative to `sources/roller/`; `java/` stands for `app/src/main/java/org/apache/roller/weblogger/`, `jsp/` for `app/src/main/webapp/WEB-INF/jsps/`, `cfg/` for `app/src/main/resources/org/apache/roller/weblogger/config/`, `val/` for `app/src/main/resources/org/apache/roller/weblogger/ui/struts2/`.
2. **Run the checks in the batches and the order of the table below.** Run `run/start.sh` (fresh data) once before each batch. Each check leaves what the later ones in its batch need. If a check stopped halfway or left other data behind, start fresh and go on with the next check of the batch; its expected results do not depend on the earlier ones. For mail and ping rows count only rows that are newer than the start of the check. Do not run a batch across midnight UTC, and batch 1 begins with the hit counts: do not open a weblog as visitor before it.
3. Use one browser session per user, and a session without sign-in for the reader ("visitor"). Reload a page before you judge what it shows.
4. Page names, layout, labels and message texts are free. When a check says "refused", the expected result is: nothing is stored, the user sees that it failed and why, and there is no technical error page.
5. "State" of an entry is Draft, Pending, Published or Scheduled. The entry numbers H1 to H9, B1 to B5 and Q1 are those of README.
6. The comment form asks a sum. Answer it correctly unless the check says otherwise. Use a valid e-mail address `name@example.net`.
7. New users get a password of at least 12 characters with upper case, lower case, a digit and a symbol.
8. A check passes only if every expected result holds. Note which step failed.
9. Weights: **main** = a main task; **rule** = a business rule or state; **access** = who may see or do what; **edge** = restart, concurrency, double submit, background work, notifications.

| Batch | Subject | Order |
|---|---|---|
| 1 | Reading | M-53, M-24, M-52, M-08, M-18, M-42, M-43 |
| 2 | Comments | M-10, M-11, M-30, M-32, M-31, M-29, M-41, M-40 |
| 3 | Members and review | M-47, M-45, M-06, M-49, M-04, M-03, M-19 |
| 4 | Accounts and settings | M-51, M-46, M-20, M-01, M-44, M-21, M-50, M-48, M-02 |
| 5 | Pings | M-38, M-22, M-37 |
| 6 | Entries | M-26, M-09, M-27, M-28, M-25, M-14, M-39, M-54, M-05, M-07 |
| 7 | Categories, blogroll, restart | M-35, M-13, M-33, M-12, M-34, M-55, M-56 |
| 8 | Media, themes, planet | M-17, M-23, M-15, M-16, M-36 |

# Part 2. Use cases

Total: **30** use cases. Total checks: **56** (main 24, rule 19, access 8, edge 5).

| UC | Use case | Checks |
|---|---|---|
| 1 | Register, activate an account, sign in | M-01, M-44, M-50 |
| 2 | Create a weblog | M-02 |
| 3 | Accept or decline an invitation | M-03, M-04 |
| 4 | Invite a member | M-04, M-55 |
| 5 | Change or remove a member, resign | M-48, M-49 |
| 6 | Write, save and publish an entry | M-05, M-25, M-26, M-27, M-55 |
| 7 | Submit an entry for review and publish it | M-06, M-45, M-47 |
| 8 | Schedule an entry | M-07, M-28 |
| 9 | Take an entry back to draft, edit it, delete it | M-08, M-09, M-54 |
| 10 | List and filter entries | M-08, M-46 |
| 11 | Post a comment as a reader | M-10, M-29, M-30, M-31, M-32 |
| 12 | Moderate comments of a weblog | M-11 |
| 13 | Manage categories | M-12, M-33, M-34, M-56 |
| 14 | Manage the blogroll | M-13, M-35 |
| 15 | Import a blogroll from OPML | M-14 |
| 16 | Upload and describe media files, search them | M-15, M-36 |
| 17 | Manage media directories | M-15, M-16 |
| 18 | Choose a theme, manage templates and stylesheet | M-17 |
| 19 | Change weblog settings | M-18, M-39, M-40, M-41 |
| 20 | Remove a weblog | M-19 |
| 21 | Set up pings of a weblog, ping now | M-22, M-38 |
| 22 | Reset the hit count | M-53 |
| 23 | Change server settings | M-20, M-31, M-36, M-39 |
| 24 | Create and change users, grant administration | M-21, M-50, M-51 |
| 25 | Moderate comments of the whole site | M-43 |
| 26 | Manage ping targets | M-22, M-37 |
| 27 | Manage planet groups and subscriptions | M-23 |
| 28 | Run scheduled tasks | M-07, M-38, M-53 |
| 29 | See what would be sent | M-04, M-06, M-10, M-11, M-38, M-51 |
| 30 | Read as a visitor: site, weblog, entry, category, tag, search | M-24, M-42, M-52 |

# Part 3. Checks

## Main tasks

### M-01 Register, sign in, empty main menu (main)
- **User:** visitor, then new user `Pella7`. **Start:** Batch 4, no. 4 (own record; use `Pella8` on a second run)
- **Steps:** 1. Register user name `Pella7`, screen and full name "Pella Moor", e-mail `pella7@example.net`, locale English, time zone UTC, password typed twice but the second one different. 2. The same with equal passwords. 3. Sign in as `Pella7`. 4. Sign out, try to register user name `nora`, then `pella moor`, then `Nora` with otherwise good data.
- **Expected:** 1 refused. 2 accepted without waiting for an administrator. 3 the main menu shows no weblogs, no invitations, and offers to create a weblog; no administration screens. 4 all three refused: name in use, name with a space not allowed, name in use.
- **Tests:** Source `java/ui/struts2/core/Register.java:349-377, 403-408`; `java/business/jpa/JPAUserManagerImpl.java:111-113, 118`; `cfg/roller.properties:597`; `jsp/core/MainMenu.jsp:21-24`; SCOPE 7.

### M-02 Create a weblog (main)
- **User:** `greta`. **Start:** Batch 4, no. 9
- **Steps:** 1. Create a weblog with handle `green gate`. 2. With handle `harbourlight`. 3. With handle `greengate`, name "Green Gate", description "Plants", e-mail `greta@example.org`, time zone UTC, theme Basic. 4. Look at its categories, blogroll, media directories, members, pings. 5. As visitor open the public home.
- **Expected:** 1 and 2 refused. 3 created and shown in the main menu of `greta`. 4 categories Technology, Finance, General in this order; one blogroll `default` with the links Apache Software Foundation and Apache Roller Project; one media directory `default`; one member, `greta`, as Admin; automatic ping on for Pingboard and off for Blog Radar. 5 "Green Gate" is the first weblog of the list.
- **Tests:** Source `java/ui/struts2/core/CreateWeblog.java:164-187`; `java/business/jpa/JPAWeblogManagerImpl.java:273-345, 462`; `cfg/roller.properties:607-612`; SCOPE 5.1.

### M-03 Accept an invitation (main)
- **User:** `ravi`. **Start:** Batch 3, no. 6
- **Steps:** 1. Sign in as `ravi`; look at the main menu. 2. Accept the invitation. 3. Write an entry "Hello from Ravi" in category Boats and publish it. 4. As `nora` open the members of `harbourlight`.
- **Expected:** 1 an invitation to `harbourlight` with accept and decline; the weblog is not among the own weblogs and no entries of it can be reached. 2 the weblog is now among the own weblogs, the invitation is gone. 3 state Published. 4 `ravi` is Author and no longer marked as pending.
- **Tests:** Source `java/ui/struts2/core/MainMenu.java:66-122`; `java/business/jpa/JPAUserManagerImpl.java:384-393, 461-478`; `jsp/core/MainMenu.jsp:29-51`.

### M-04 Invite, refuse wrong invitations, decline (main)
- **User:** `nora`, `greta`, `adminada`. **Start:** Batch 3, no. 5
- **Steps:** 1. As `nora` invite to `harbourlight` as Limited, one by one: `nobodyhere`, `hugo`, `timo`, `ravi`, `greta`. 2. As `adminada` open "would be sent". 3. As `greta` decline. 4. As `nora` look at the members, then invite `greta` again.
- **Expected:** 1 `nobodyhere` and `hugo` (disabled) refused as unknown, `timo` as already a member, `ravi` as already invited (it is also a pass if they cannot be chosen); `greta` accepted and shown as pending. 2 one new mail row for `harbourlight`: from `nora@example.org`, to `greta@example.org`, cc `nora@example.org`; no rows for the refused ones. 3 the invitation is gone and `greta` has no weblog. 4 `greta` is not in the list, and the new invitation is accepted.
- **Tests:** Source `java/ui/struts2/editor/MembersInvite.java:90-143`; `java/business/jpa/JPAUserManagerImpl.java:132-134, 482-497`; `java/util/MailUtil.java:144-189`; SCOPE 5.3.

### M-05 Write and publish an entry (main)
- **User:** `timo`, visitor. **Start:** Batch 6, no. 9 (own record)
- **Steps:** 1. In `harbourlight` make a new entry: title "Otters under the jetty", text "Three of them, before breakfast.", category Harbour history, tag `otters`, no publication time; save as draft. 2. Look for it as visitor. 3. Publish it. 4. As visitor open the public home, the weblog home and the entry.
- **Expected:** 1 state Draft, and the editor shows an address with `harbourlight` and `otters-under-the-jetty`. 2 it is nowhere. 3 state Published with a publication time of now. 4 it is the first of the site's entries and the first on the weblog home; the page shows title, text, category, tag and author Timo Reed.
- **Tests:** Source `java/ui/struts2/editor/EntryEdit.java:148-185, 213-216`; `java/pojos/WeblogEntry.java:806-838`; `app/src/main/webapp/themes/frontpage/weblog.vm:37`; SCOPE 5.1.

### M-06 Submit for review, publish by an Author (main)
- **User:** `lena`, `adminada`, `timo`, visitor. **Start:** Batch 3, no. 3
- **Steps:** 1. As `lena` open H6 "Notes on knots", add the sentence "Then the clove hitch." and submit it. 2. As visitor look for the entry. 3. As `lena` open the entry again and submit it once more. 4. As `adminada` look at "would be sent". 5. As `timo` open the entry and publish it. 6. As visitor open it.
- **Expected:** 1 state Pending; `lena` is not offered to publish, only to submit. 2 not visible. 3 still Pending. 4 one new mail row for `harbourlight` for each submission, from and cc `lena@example.org`, to `nora@example.org`, `olaf@example.org` and `timo@example.org` in any order, and not to `ravi`. 5 Published. 6 visible with the added sentence, author Lena Marsh.
- **Tests:** Source `java/ui/struts2/editor/EntryEdit.java:163-185, 287-289`; `jsp/editor/EntryEdit.jsp:275-288`; `java/util/MailUtil.java:77-134`; SCOPE 5.3.

### M-07 Schedule an entry (main)
- **User:** `timo`, visitor, `adminada`. **Start:** Batch 6, no. 10 (own record)
- **Steps:** 1. In `harbourlight` make an entry "Ferry timetable changes" in category Boats with tag `ferry` and a publication time 5 minutes from now (UTC) and publish it. 2. As `adminada` run "publish scheduled entries". 3. As visitor look for it. 4. When the time has passed, run the task again. 5. As visitor open the weblog home.
- **Expected:** 1 state Scheduled. 2 and 3 it is still Scheduled and not visible, and so are H9 and B5. 4 it is Published (it may have been published already by the task that runs each minute). 5 visible with the chosen publication time; tag `ferry` counts 1; H9 is still not visible.
- **Tests:** Source `java/ui/struts2/editor/EntryEdit.java:166-170`; `java/business/runnable/ScheduledEntriesTask.java:135-161`; SCOPE 5.4.

### M-08 Take a published entry back to draft (main)
- **User:** `nora`, visitor. **Start:** Batch 1, no. 4
- **Steps:** 1. As visitor note the tags of `harbourlight` with their counts. 2. As `nora` open the list of entries, filter on state Published, open H2 "Repairing the old rowing boat" and save it as draft. 3. As visitor reload the weblog home and open the address of H2. 4. Publish it again without other changes; look at the tags again.
- **Expected:** 1 boats 2, fog 1, paint 1, recipes 1, repair 1, signals 1, weather 2, wood 1; no `knots`, `walk` or `regatta`. 2 the filtered list has exactly H1 to H5; afterwards H2 is Draft. 3 H2 is not listed, its address gives "not found"; boats 1, and repair and wood are gone. 4 the counts are as in step 1, and H2 has its old publication date.
- **Tests:** Source `java/ui/struts2/editor/EntryEdit.java:148-155, 177-180`; `java/ui/struts2/editor/Entries.java:89-103`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:203-223, 1181-1184`; `java/ui/rendering/servlets/PageServlet.java:365-406`.

### M-09 Edit and delete a published entry (main)
- **User:** `timo`, visitor. **Start:** Batch 6, no. 2
- **Steps:** 1. As `timo` note the address of H3 "Fish soup for six", change the title to "Fish soup for eight" and save by publishing. 2. As visitor open the noted address. 3. As `timo` delete H1 and confirm. 4. As visitor look for H1 and look at the tags.
- **Expected:** 1 still Published, publication time unchanged, address unchanged. 2 shows the new title. 3 H1 disappears from the list of entries, and its comments (Ida, Pim, Cheap Deals) disappear from the comments of the weblog. 4 H1 is gone; tag fog is gone, weather counts 1.
- **Tests:** Source `java/business/jpa/JPAWeblogEntryManagerImpl.java:199-201, 258-295, 512-516`; `java/ui/struts2/editor/EntryRemove.java:74-109`.

### M-10 Comment on an entry (main)
- **User:** visitor "Rosa", `adminada`. **Start:** Batch 2, no. 1
- **Steps:** 1. As visitor open H1 "Morning fog over the breakwater". 2. Post a comment: name Rosa, e-mail `rosa@example.net`, web address `WWW.Rosa.example.net`, text "I heard the bell too. <b>Twice!</b>". 3. Reload. 4. As `adminada` open "would be sent".
- **Expected:** 1 two comments, Ida then Pim; not "Cheap Deals". 2 accepted. 3 Rosa's comment is the third, the text shows the characters `<b>` as typed, and her name is a link to `http://www.rosa.example.net`. 4 two new mail rows for `harbourlight` about this comment: one to `timo@example.org` (the author of the entry), one with `ida@example.net` in bcc (Ida asked to be notified; Pim did not and Rosa is not in it).
- **Tests:** Source `java/ui/rendering/servlets/CommentServlet.java:235-248, 324-328, 367-376`; `java/util/MailUtil.java:267-303, 354, 444-486`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:671-675`; SCOPE 5.1, 5.3.

### M-11 Moderate comments (main)
- **User:** visitor "Rosa", `sara`, `adminada`. **Start:** Batch 2, no. 2
- **Steps:** 1. As visitor open B1 "Starter on day one" and post a comment "Mine is still flat." as Rosa. 2. As `adminada` look at "would be sent". 3. As `sara` open the comments of `slowbread`, filter on pending, approve the one of Ida, disapprove the one of Wout, delete the one of Rosa. 4. Reload B1 as visitor. 5. As `adminada` look at "would be sent" again.
- **Expected:** 1 the reader is told that the comment waits for approval; it is not shown; B1 shows only Pim's comment. 2 one new mail row for it to `bram@example.org`. 3 the filter shows Ida, Wout and Rosa; afterwards Ida Approved, Wout Disapproved, Rosa gone. 4 Ida and Pim are shown, Wout and Rosa not. 5 exactly one new mail row since step 2, to `ida@example.net`.
- **Tests:** Source `java/ui/rendering/servlets/CommentServlet.java:318-323`; `java/ui/struts2/editor/Comments.java:91-92, 268-371`; `java/util/MailUtil.java:267-280, 499-542`; SCOPE 5.10.

### M-12 Categories: add, rename, remove with move (main)
- **User:** `timo`, visitor. **Start:** Batch 7, no. 4
- **Steps:** 1. In `harbourlight` add category "Ropes". 2. Rename Recipes to "Kitchen". 3. Remove "Harbour history". 4. Remove Boats and choose Weather as the category to move to. 5. Look at the list of all entries. 6. As visitor open category Weather.
- **Expected:** 1 it is the last category. 2 H3 is now in Kitchen. 3 removed without a move being needed. 4 Boats is gone. 5 H1, H2, H4, H5, H6, H7, H8 and H9 are all in Weather, with unchanged states. 6 H1, H2, H4 (three per page) and then H5.
- **Tests:** Source `java/ui/struts2/editor/CategoryEdit.java:62, 105-128`; `java/ui/struts2/editor/CategoryRemove.java:108-126`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:108-152`; `java/pojos/WeblogCategory.java:192-200`.

### M-13 Blogroll: folders and links (main)
- **User:** `nora`, visitor. **Start:** Batch 7, no. 2
- **Steps:** 1. In `harbourlight` add to folder `default` the link "Lighthouse list", `https://lights.example.org`. 2. Move "Tide tables" to "Boat builders". 3. Rename "Boat builders" to "Friends". 4. As visitor look at the links on the weblog home. 5. As `nora` delete the folder "Friends".
- **Expected:** 1 to 3 work. 4 shows Harbour webcam and Lighthouse list, not Tide tables, Oak and Oar or Copper Nail Yard. 5 the folder and its three links are gone; `default` still has its two links.
- **Tests:** Source `java/ui/struts2/editor/Bookmarks.java:159-181, 218-242`; `BookmarkEdit.java:98-109`; `FolderEdit.java:105-128`; `app/src/main/resources/org/apache/roller/weblogger/pojos/WeblogBookmarkFolder.orm.xml:25-29`; `app/src/main/webapp/themes/basic/sidebar.vm` (default folder); SCOPE 5.1.

### M-14 Import OPML (main)
- **User:** `bram`. **Start:** Batch 6, no. 6 (own record; delete the imported folder afterwards)
- **Steps:** 1. Import in `slowbread` a file with this content:
  `<opml version="1.1"><head/><body><outline text="Sea"><outline text="Gull News" htmlUrl="https://gulls.example.net" xmlUrl="https://gulls.example.net/feed"/><outline text="ignored" title="Net Loft" htmlUrl="https://netloft.example.net"/></outline><outline text="No address"/><outline text="Plain" url="https://plain.example.net"/></body></opml>`
  2. Import a text file with the content `not xml`.
- **Expected:** 1 exactly one new folder, whose name starts with `imported-` followed by the date and time (14 digits), with exactly three links: Gull News (`https://gulls.example.net`, feed `https://gulls.example.net/feed`), Net Loft (`https://netloft.example.net`), Plain (`https://plain.example.net`). No folder or link "Sea", and no "No address". Folder `default` is unchanged. 2 refused, and no folder is added.
- **Tests:** Source `java/ui/struts2/editor/BookmarksImport.java:96-109`; `java/business/jpa/JPABookmarkManagerImpl.java:139-222`.

### M-15 Media: upload, describe, move, search (main)
- **User:** `timo`. **Start:** Batch 8, no. 3
- **Steps:** 1. In `harbourlight` create the media directory "Summer". 2. Upload into it a PNG image `sail.png` with tag `Regatta`. 3. Open its properties, set description "Blue sail" and copyright "T. Reed", save. 4. Move `pier.png` from `default` to "Summer". 5. Search in this weblog by name `pie`; by name `ier`; by tag `harbour`; by type image; and with all fields empty.
- **Expected:** 1 and 2 work; the file is listed with a thumbnail and can be opened. 3 the values are kept; its width and height are shown or stored as those of the image; the tag reads `regatta`. 4 "Summer" holds `pier.png` and `sail.png`, `default` only `timetable.txt`. 5 `pie`: `pier.png`; `ier`: nothing; tag: `pier.png`; type: `hull.png`, `pier.png`, `sail.png` and not `timetable.txt` or `loaf.png`; empty: refused, or the search cannot be started.
- **Tests:** Source `java/ui/struts2/editor/MediaFileView.java:133-172, 270-292, 426-433`; `java/business/jpa/JPAMediaFileManagerImpl.java:107-131, 252-265, 534-640`; `java/util/Utilities.java:927-930`.

### M-16 Remove a media directory with its files (main)
- **User:** `timo`. **Start:** Batch 8, no. 4
- **Steps:** 1. In `harbourlight` open the media directory `default`. 2. Open "Sketches" and delete the directory; confirm. 3. Search media by type image. 4. Create a directory with an empty name, one named `a/b`, and one named `default`.
- **Expected:** 1 deleting this directory is not offered. 2 the directory is gone and the screen shows `default`. 3 `pier.png` is found, `hull.png` is not: it was deleted with its directory. 4 all three are not created, and there is still exactly one directory `default`.
- **Tests:** Source `jsp/editor/MediaFileView.jsp:296-298`; `java/ui/struts2/editor/MediaFileView.java:133-164, 321-347`; `java/business/jpa/JPAMediaFileManagerImpl.java:859-886`.

### M-17 Custom theme and templates (main)
- **User:** `nora`. **Start:** Batch 8, no. 1
- **Steps:** 1. In `harbourlight` change from the shared theme Basic to a custom theme (this imports Basic). Look at the templates. 2. Open template `sidebar`, replace its text with `TEST SIDEBAR`, save, reopen. 3. Add a template "about" with action Custom; then add another one named "about". 4. Remove "about", then look at Weblog and `_day`. 5. Change to the shared theme Gaurav, then to a custom theme again with import of Gaurav. Look at the templates.
- **Expected:** 1 templates Weblog, `_day`, `permalink`, `searchresults` and `sidebar` (the stylesheet may be listed too, or be on its own screen); none was there before. 2 the text is kept. 3 the first is added, the second refused. 4 "about" can be removed; Weblog and `_day` cannot. 5 exactly one template with action Permalink, now named `Entry`; one with action Search, now named `Search`; one with action Tag Index; `sidebar` is still there with the text `TEST SIDEBAR`; `standard_head` has been added.
- **Tests:** Source `java/ui/struts2/editor/ThemeEdit.java:123-161, 170-216`; `java/business/themes/ThemeManagerImpl.java:195-291`; `java/ui/struts2/editor/Templates.java:139-187, 209-252, 267-287`; `java/pojos/WeblogTemplate.java:43, 158-170`; `app/src/main/webapp/themes/basic/theme.xml:42-97`, `gaurav/theme.xml:44-148`; `jsp/editor/ThemeEdit.jsp` (import option); SCOPE 5.2.

### M-18 Entries per page and what a visitor sees (main)
- **User:** visitor, `nora`, `adminada`. **Start:** Batch 1, no. 5
- **Steps:** 1. As visitor open the home of `harbourlight` and go to the older entries. 2. As `nora` set entries per page to 2. 3. As visitor reload. 4. As `nora` set it to 5; as `adminada` set `site.pages.maxEntries` to 4. 5. As visitor reload. 6. As `adminada` set `site.pages.maxEntries` back to 30; then as `nora` entries per page back to 3.
- **Expected:** 1 first page H1, H2, H3; next page H4, H5; no other entry. H4 is shown with its summary "A short guide to semaphore and flags." and its own page shows the text "One black ball means trouble. Two flags mean stay ashore." 3 first page H1, H2. 5 first page H1 to H4.
- **Tests:** Source `java/ui/rendering/pagers/AbstractWeblogEntriesPager.java:87-91`; `WeblogEntriesLatestPager.java:75-101`; `app/src/main/webapp/themes/basic/_day.vm:15-19`; `java/pojos/WeblogEntry.java:980-1011`.

### M-19 Remove a weblog (main)
- **User:** `bram`, `sara`, `timo`, visitor. **Start:** Batch 3, no. 7
- **Steps:** 1. As `bram` remove `slowbread`; first say no to the question, then yes. 2. Look at the main menus of `bram`, `sara` and `timo`. 3. As visitor open the public home and search for `storm`; open the earlier address of B1. 4. As `adminada` look at all comments of the site.
- **Expected:** 1 after "no" nothing has changed; after "yes" the weblog is gone. 2 it is in none of them; `timo` still has `harbourlight`. 3 no weblog, entry or tag of `slowbread`; the search gives only H4; the address gives "not found". 4 no comments on B1; the ones of `harbourlight` are still there.
- **Tests:** Source `java/ui/struts2/editor/WeblogRemove.java:47-66`; `java/business/jpa/JPAWeblogManagerImpl.java:109-223`; SCOPE 7.

### M-20 Change server settings (main)
- **User:** `adminada`, visitor. **Start:** Batch 4, no. 3 (puts back)
- **Steps:** 1. Set `site.name` to "Fernwater Test" and switch off `users.registration.enabled`; save. 2. As visitor open the public home, then try to register (also with the address of the registration page, if you know it). 3. As `adminada` set `site.pages.maxEntries` to `abc`. 4. Switch off `site.allowUserWeblogCreation`; as `greta` try to create a weblog. 5. Put everything back; as visitor open the registration page.
- **Expected:** 1 works at once. 2 the new name is shown; registering is not possible. 3 refused, the value stays 30. 4 not possible. 5 the registration form is there.
- **Tests:** Source `java/ui/struts2/admin/GlobalConfig.java:154-251`; `java/ui/struts2/core/Register.java:96-100, 176-179`; `java/ui/struts2/core/CreateWeblog.java:72-74`; SCOPE 6, 7.

### M-21 Create a user and make an administrator (main)
- **User:** `adminada`, new user `Quinn5`. **Start:** Batch 4, no. 6 (own record)
- **Steps:** 1. Create user `Quinn5` without password. 2. With password, screen and full name "Quinn Ash", e-mail `not-an-address`. 3. With e-mail `quinn5@example.net`. 4. Sign in as `Quinn5`. 5. As `adminada` open the user, tick administrator, save. 6. Sign in as `Quinn5` again and open the user administration. 7. As `adminada` open the user once more, and take administration away.
- **Expected:** 1 and 2 refused. 3 created. 4 works, no administration screens. 5 the user name cannot be changed on this screen. 6 works. 7 after signing in again `Quinn5` has no administration screens.
- **Tests:** Source `java/ui/struts2/admin/UserEdit.java:139-205, 219-246`; `val/admin/UserEdit-validation.xml:28-39`; `jsp/admin/UserEdit.jsp:50-56`.

### M-22 Ping target, automatic ping on, ping now (main)
- **User:** `adminada`, `bram`. **Start:** Batch 5, no. 2
- **Steps:** 1. As `adminada` add ping target "Tideline", `http://tideline.example/ping`; switch automatic on, then off again. 2. As `bram` open the pings of `slowbread`. 3. Switch on Tideline for this weblog, and send a ping now to Blog Radar. 4. As `adminada` look at "would be sent". 5. As `adminada` remove Tideline.
- **Expected:** 1 a new target starts with automatic off; both switches are kept. 2 Blog Radar, Pingboard, Tideline, all off. 3 Tideline is on, the others are off; the ping is reported as sent. 4 one new row of kind ping, weblog `slowbread`, to `http://blogradar.example/ping`.
- **Tests:** Source `java/ui/struts2/admin/PingTargetEdit.java:76-99`; `PingTargets.java:102-143`; `java/ui/struts2/editor/Pings.java:118-191, 209-236`; SCOPE 5.3.

### M-23 Planet groups and subscriptions (main)
- **User:** `adminada`. **Start:** Batch 8, no. 2
- **Steps:** 1. Open the list of planet groups. 2. Make a group with title "Bakers" and handle `bakers`; then one without title and with handle `mills`; then one with title "Everything" and handle `all`; then one with title "Coast and islands" and handle `coast`. 3. In `bakers` add the subscription `https://feeds.example.org/gulls.xml`; then one with an empty address. 4. In `coast` delete that same subscription. 5. Delete group `bakers`.
- **Expected:** 1 only `coast`, not the default group `all`; `all` has its own place with one subscription. 2 the first is made; the second and third are refused; the fourth does not make a second `coast`: there is still one group `coast`, now with title "Coast and islands" and both its subscriptions. 3 the first is stored without contacting anything, the second refused. 4 `coast` has only `tides.xml`; `bakers` still has `gulls.xml`. 5 only `coast` is left in the list.
- **Tests:** Source `java/planet/ui/PlanetGroups.java:69-107`; `java/planet/ui/PlanetGroupSubs.java:116-164, 173-251, 262-266, 285-301`; SCOPE 5.11.

### M-24 Read by category and tag (main)
- **User:** visitor. **Start:** Batch 1, no. 2
- **Steps:** 1. Open the public home. 2. Open `harbourlight`, choose category Weather, then category "Harbour history". 3. Choose tag `boats`. 4. Open `slowbread`, look at the publication date of B1.
- **Expected:** 1 weblogs in the order Slow Bread Diary, Harbour Light Notes, and no Quiet Corner. The entries in the order H1, B1, H2, H3, B2, H4, B3, H5, Q1 (Q1 is there although its weblog is not in the list). 2 Weather: H1, H4; Harbour history: no entries, without an error. 3 H2, H5, not H9. 4 D-2 08:00, the time zone being Asia/Tokyo.
- **Tests:** Source `java/ui/rendering/pagers/WeblogsPager.java:141-142`; `java/ui/rendering/pagers/WeblogEntriesListPager.java:109-118`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:407-413`; `JPAWeblogManagerImpl.java:447-462`; `java/ui/rendering/pagers/WeblogEntriesLatestPager.java:75-84`; `java/ui/rendering/model/UtilitiesModel.java:125-126`; SCOPE 5.1, 5.8.

## Rules and states

### M-25 Required fields of an entry (rule)
- **User:** `timo`. **Start:** Batch 6, no. 5 (own record)
- **Steps:** In `harbourlight` try to save as draft: 1. text without title; 2. title without text; 3. a title of 256 characters `a` with a text; 4. a title of 255 characters `b` with a text.
- **Expected:** 1, 2 and 3 are refused (a field that takes no more than 255 characters is a pass for 3); the list of entries has no new entry. 4 is saved. Delete it.
- **Tests:** Source `val/editor/EntryEdit-validation.xml:6-31`.

### M-26 The address of an entry (rule)
- **User:** `timo`, visitor. **Start:** Batch 6, no. 1
- **Steps:** 1. In `harbourlight` publish an entry with title "Morning fog over the breakwater again today" and text "Same again.". 2. Publish one with title "Nora's 2nd boat!" and text "Small.". 3. In `slowbread` save a draft with title "Starter on day one".
- **Expected:** The address shown in the editor contains as anchor: 1 `morning-fog-over-the-breakwater1`; 2 `nora-s-2nd-boat`; 3 `starter-on-day-one1`. As visitor the address of H1 still shows H1 and the address of 1 shows the new entry.
- **Tests:** Source `java/pojos/WeblogEntry.java:806-838`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:575-598`; `cfg/roller.properties:603`.

### M-27 Tags are cleaned (rule)
- **User:** `timo`, visitor. **Start:** Batch 6, no. 3 (own record)
- **Steps:** 1. In `harbourlight` publish an entry "Tag test" with text "x" and tags typed as `Open-Source, SEA  sea c++`. 2. Reopen it. 3. As visitor look at the tags of the weblog. 4. Delete the entry.
- **Expected:** 2 exactly the tags `c`, `open`, `sea`, `source`. 3 each of them counts 1. 4 they are gone from the list.
- **Tests:** Source `java/ui/struts2/editor/EntryBean.java:300`; `java/util/Utilities.java:42, 258-269, 927-942`; `java/pojos/WeblogEntry.java:545-566, 592-621`.

### M-28 Publication time in the time zone of the weblog (rule)
- **User:** `bram`, visitor. **Start:** Batch 6, no. 4 (own records)
- **Steps:** Take the present time in Tokyo (UTC + 9 hours). 1. In `slowbread` publish an entry "Tokyo past" with a publication time half an hour before the Tokyo time. 2. Publish an entry "Tokyo future" with a publication time two hours after the Tokyo time. 3. Reopen both. 4. As visitor open the home of `slowbread`. 5. Delete both.
- **Expected:** 1 Published. 2 Scheduled. 3 the times are shown as they were typed. 4 "Tokyo past" is first, with the typed time; "Tokyo future" is not there.
- **Tests:** Source `java/ui/struts2/editor/EntryBean.java:240-274, 360-377`; `java/ui/struts2/editor/EntryEdit.java:166-176`; SCOPE 5.8.

### M-29 When comments are open (rule)
- **User:** visitor, `timo`, `nora`, `adminada`. **Start:** Batch 2, no. 6
- **Steps:** 1. As visitor open H1, H3, H4 and H5. 2. As `timo` set the days for comments of H3 to 3 and publish; look at H3; set it to 7 and publish; look again; set it back to no limit and publish. 3. As `nora` switch off comments in the settings of `harbourlight`; look at H1; switch them on again. 4. As `adminada` switch off `users.comments.enabled`; look at H1 and B1; switch it on again.
- **Expected:** 1 a comment form on H1 and H3; none on H4 (7 days are over) and H5 (not allowed), which say that comments are closed; H4 still shows Wout's comment. 2 closed with 3 days, open with 7. 3 closed, then open. 4 both closed, then open.
- **Tests:** Source `java/pojos/WeblogEntry.java:632-663`; `java/ui/rendering/servlets/CommentServlet.java:279-280`; `app/src/main/webapp/WEB-INF/velocity/weblog.vm:368`.

### M-30 Refused comments (rule)
- **User:** visitor. **Start:** Batch 2, no. 3 (own record)
- **Steps:** On H2 try to post the text "Testing the form" with: 1. no e-mail; 2. e-mail `rosa`; 3. web address `not a site`; 4. everything good, but a wrong sum; 5. everything good and the right sum, without a name.
- **Expected:** 1 to 4 are refused, no comment appears, and the typed text is still in the form. 5 is accepted and shown, with the host address or `unknown` in place of the name.
- **Tests:** Source `java/ui/rendering/servlets/CommentServlet.java:283-310`; `java/util/Utilities.java:1035-1063`; `java/ui/rendering/plugins/comments/MathCommentAuthenticator.java:85-111`; SCOPE 5.1.

### M-31 Banned words (rule)
- **User:** visitor, `nora`, `adminada`. **Start:** Batch 2, no. 5
- **Steps:** Post on H1: 1. "see BargainBoat now"; 2. "win a freeyacht"; 3. "two bargainboats here"; 4. "nice" with the name "freeyacht". 5. Post "win a freeyacht" on B1. 6. As `nora` look at the comments of `harbourlight`. 7. As `adminada` switch on `comments.ignoreSpam.enabled`; post "bargainboat again" on H1; look at the comments; switch it off again.
- **Expected:** 1, 2 and 4 are not shown and the reader is told that they are seen as spam; in 6 they have state Spam. 3 is accepted and shown (whole words only). 5 waits for approval as Pending, not Spam: the word is banned only in `harbourlight`. 7 the comment is neither shown nor stored.
- **Tests:** Source `java/util/BannedwordslistChecker.java:86-101`; `java/util/Bannedwordslist.java:384-440`; `java/ui/rendering/servlets/CommentServlet.java:329-372`.

### M-32 Too many links, too long (rule)
- **User:** visitor, `nora`. **Start:** Batch 2, no. 4 (own records)
- **Steps:** Post on H2, each time with a different name: 1. a text with 4 times `<a href="http://x.example">x</a>`; 2. the same with 5 times; 3. a text of 1000 characters `y`; 4. a text of 1001 characters `z`.
- **Expected:** 1 and 3 are accepted and shown. 2 and 4 are not shown; `nora` sees them with state Spam.
- **Tests:** Source `java/ui/rendering/plugins/comments/ExcessLinksCommentValidator.java:35, 48-57`; `ExcessSizeCommentValidator.java:45-50`; `cfg/roller.properties:182-183`; `java/ui/rendering/servlets/CommentServlet.java:318-334`.

### M-33 Names of categories (rule)
- **User:** `timo`. **Start:** Batch 7, no. 3 (own record)
- **Steps:** In `harbourlight` add a category named: 1. (empty); 2. `Boats`; 3. `Nets & ropes`; 4. `Nets and ropes`. 5. Rename "Nets and ropes" to `Weather`. 6. Open it and save it without change. 7. Remove it.
- **Expected:** 1, 2, 3 and 5 are refused; 4, 6 and 7 work.
- **Tests:** Source `java/ui/struts2/editor/CategoryEdit.java:140-151`; `val/editor/CategoryEdit-validation.xml:6-13`.

### M-34 The last category, and a category in use (rule)
- **User:** `ines`. **Start:** Batch 7, no. 5
- **Steps:** 1. Look at the categories of `quietcorner`. 2. Add "Maps". 3. Remove General without choosing another category (if the screen allows that). 4. Remove General and move to Maps. 5. Look at Q1 and at the categories.
- **Expected:** 1 only General; removing it is not offered. 3 not possible: General stays. 4 works. 5 Q1 is in Maps; Maps is the only category and cannot be removed.
- **Tests:** Source `jsp/editor/Categories.jsp:69`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:108-112, 132-152, 615-623`.

### M-35 Rules of the blogroll (rule)
- **User:** `nora`. **Start:** Batch 7, no. 1
- **Steps:** In `harbourlight`: 1. Add to `default` a link "Tide tables" with another address. 2. Add "Tide tables", `https://other.example.org`, to "Boat builders". 3. Add a link "Bad" with address `no address`. 4. Add a link without name. 5. Add a folder `BOAT BUILDERS`. 6. Look at the folder `default`. 7. Delete the link made in step 2.
- **Expected:** 1 refused, the name exists in this folder. 2 accepted. 3 and 4 refused. 5 refused, the folder exists whatever the case. 6 neither renaming nor deleting it is possible.
- **Tests:** Source `java/ui/struts2/editor/BookmarkEdit.java:120-124`; `java/pojos/WeblogBookmarkFolder.java:176-182`; `val/editor/BookmarkEdit-validation.xml:6-30`; `java/ui/struts2/editor/FolderEdit.java:146-151`; `java/pojos/Weblog.java:891-897`; `jsp/editor/Bookmarks.jsp:48-63, 198-202`; `java/ui/struts2/editor/Bookmarks.java:167-169`.

### M-36 Upload limits (rule)
- **User:** `timo`, `adminada`. **Start:** Batch 8, no. 5
- **Steps:** In `harbourlight`: 1. Upload `tool.exe` (a few bytes). 2. Upload a text file of 2,200,000 bytes, then one of 1,900,000 bytes. 3. As `adminada` set `uploads.types.allowed` to `png,exe`. As `timo` upload `note.txt`, `tool.exe` and `ok.png`. 4. As `adminada` empty that setting and set `uploads.dir.maxsize` to `2`. As `timo` upload a text file of 500,000 bytes. 5. As `adminada` switch off `uploads.enabled`. As `timo` upload a small `small.txt`. 6. Switch it on. As `timo` rename `ok.png` to the name of another file in the same directory. 7. Put the upload settings back: `uploads.types.allowed` empty, `uploads.dir.maxsize` to its earlier value.
- **Expected:** 1 refused. 2 the first refused, the second accepted. 3 `note.txt` and `tool.exe` refused (forbidden counts more than allowed), `ok.png` accepted. 4 refused, the weblog would use more than 2 MB. 5 refused. 6 refused.
- **Tests:** Source `java/business/FileContentManagerImpl.java:183-239, 274-360`; `cfg/runtimeConfigDefs.xml` (uploads); `java/ui/struts2/editor/MediaFileEdit.java:81-84`; SCOPE 5.9.

### M-37 Rules of ping targets (rule)
- **User:** `adminada`, `nora`. **Start:** Batch 5, no. 3
- **Steps:** 1. Add a ping target "Secure", `https://secure.example/ping`. 2. "Plain" without address. 3. No name, `http://plain.example/ping`. 4. "Pingboard", `http://second.example/ping`. 5. "Plain", `http://plain.example/ping`. 6. Remove Pingboard, confirm. 7. As `nora` open the pings of `harbourlight`; publish a new entry. 8. As `adminada` look at the number of waiting pings.
- **Expected:** 1 to 4 refused (only `http` addresses, both fields needed, the name must be new). 5 accepted. 6 gone. 7 the list has only Blog Radar and Plain, both off. 8 zero.
- **Tests:** Source `java/ui/struts2/admin/PingTargetEdit.java:112-130`; `java/business/jpa/JPAPingTargetManagerImpl.java:51-73, 88-120`; SCOPE 5.3.

### M-39 Limit of entries per page (rule)
- **User:** `nora`. **Start:** Batch 6, no. 7 (puts back)
- **Steps:** In the settings of `harbourlight` set entries per page to: 1. `31`; 2. `30`; 3. back to `3`.
- **Expected:** 1 refused, the value stays 3. 2 and 3 accepted.
- **Tests:** Source `java/ui/struts2/editor/WeblogConfig.java:182-188`; `cfg/runtimeConfigDefs.xml` (`site.pages.maxEntries` 30).

### M-40 An inactive weblog (rule)
- **User:** `nora`, visitor. **Start:** Batch 2, no. 8
- **Steps:** 1. In the settings of `harbourlight` switch off "active", leave "allow comments" on, save. 2. As visitor open the public home, the address of the weblog home, and H1. 3. As `nora` switch "active" on again and save without other changes. 4. As visitor open the public home and H1.
- **Expected:** 1 saved, and "allow comments" is now off. 2 the weblog is not in the list of weblogs; its home still opens; H1 has no comment form. 3 saved. 4 the weblog is in the list again; H1 still has no comment form, because comments stay off until somebody switches them on.
- **Tests:** Source `java/ui/struts2/editor/WeblogConfig.java:143-146`; `java/ui/rendering/pagers/WeblogsPager.java:141-142`; `java/ui/rendering/util/WeblogRequest.java:189`.

### M-41 Default comment settings for existing entries (rule)
- **User:** `nora`, `timo`, visitor. **Start:** Batch 2, no. 7
- **Steps:** 1. In the settings of `harbourlight` set the default for comments to allowed, 3 days, without applying it to existing entries; save. 2. As `timo` start a new entry and look at its comment setting; look at H3. 3. As `nora` save the settings again, now with applying it to existing entries. 4. As visitor open H1, H2, H3 and H5.
- **Expected:** 2 the new entry proposes 3 days; H3 still has no limit. 3 all entries of `harbourlight` have 3 days. 4 a comment form on H1; none on H3 and H5. (Leave H2 out of the judgement: its three days end today.) Entries of `slowbread` are unchanged.
- **Tests:** Source `java/ui/struts2/editor/EntryEdit.java:128-131`; `java/ui/struts2/editor/WeblogConfig.java:156-161`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:915-927`; `java/pojos/WeblogEntry.java:632-663`.

### M-42 Search (rule)
- **User:** visitor, `sara`. **Start:** Batch 1, no. 6
- **Steps:** On the public home search: 1. `STORM`; 2. `storm flags`; 3. `semaphore`; 4. `kelp`; 5. `knots`; 6. `apples`. 7. On the home of `slowbread` search `storm`. 8. As `sara` approve Ida's comment on B1; search `apples` on the public home.
- **Expected:** 1 exactly B2 and H4, in this order; not H2, which has only the longer word "stormproof". 2 exactly H4. 3 nothing: the summary is not searched. 4 exactly H1, found by an approved comment. 5 nothing: H6 is a draft. 6 nothing. 7 exactly B2. 8 exactly B1.
- **Tests:** Source `java/business/search/lucene/SearchOperation.java:52-59, 107-121`; `IndexOperation.java:78-105, 123-153`; `LuceneIndexManager.java:223-226`; `java/ui/struts2/editor/EntryEdit.java:272-276`; SCOPE 5.5.

### M-43 Site-wide comment moderation (rule)
- **User:** `adminada`, visitor. **Start:** Batch 1, no. 7
- **Steps:** 1. Open the site-wide comments. 2. Take the spam mark off "Visit bargainboat today". 3. Mark Pim's comment on H1 as spam. 4. Delete Wout's comment on H4. 5. As visitor open H1 and H4.
- **Expected:** 1 all eight comments of both weblogs, newest first; approving is not offered here. 2 its state is Disapproved, not Approved. 3 Spam. 5 H1 shows only Ida's comment; H4 shows none.
- **Tests:** Source `java/ui/struts2/admin/GlobalCommentManagement.java:89-90, 247-300`; SCOPE 5.10.

### M-44 Activation of an account by mail (rule)
- **User:** `adminada`, new user `Rolf6`. **Start:** Batch 4, no. 5 (own record; puts back)
- **Steps:** 1. As `adminada` switch on `user.account.email.activation`. 2. As visitor register `Rolf6` with e-mail `rolf6@example.net`. 3. Try to sign in. 4. As `adminada` find the mail row to that address. 5. As visitor enter a wrong code, then the code of the row (or its link). 6. Sign in. 7. Switch the setting off.
- **Expected:** 2 the visitor is told that the account must be activated. 3 refused. 4 one mail row, without a weblog, with a link and the code. 5 the wrong code is refused, the right one accepted. 6 works.
- **Tests:** Source `java/ui/struts2/core/Register.java:208-235, 296-332`; `java/util/MailUtil.java:200-239`; SCOPE 5.3.

## Access

### M-45 What a Limited member may do (access)
- **User:** `lena`, `timo`. **Start:** Batch 3, no. 2
- **Steps:** 1. As `lena` look at the main menu and all menus of `harbourlight`. 2. Open a new entry; look at the lists of drafts and pending entries. 3. Open H7 "Winter berths" of `timo`, add a word, save as draft. 4. Copy the address of the editor of H1 from the session of `timo` into the session of `lena` (if the app has such addresses); do the same with the list of entries, the comments and the categories. 5. As `lena` delete H7.
- **Expected:** 1 new entry and resign; no list of entries, comments, categories, blogroll, media files, theme, settings, members. 2 H6, H7 and H8 are reachable; no published or scheduled entry is listed; there is no way to publish. 3 works. 4 no data is shown and nothing can be changed. 5 works.
- **Tests:** Source `java/pojos/WeblogPermission.java:82-109`; `java/ui/struts2/editor/EntryEdit.java:90-91`; `Entries.java:74-75`; `Comments.java:91-92`; `CategoryEdit.java:61-62`; `MediaFileBase.java:52-53`; `java/ui/struts2/util/UIAction.java:125-126`; `jsp/core/MainMenu.jsp:93, 107`; `jsp/editor/EntrySidebar.jsp:87-132`; `java/pojos/WeblogEntry.java:911-937`; SCOPE 7.

### M-46 What an Author may do (access)
- **User:** `timo`, `nora`. **Start:** Batch 4, no. 2
- **Steps:** 1. As `timo` look at the screens of `harbourlight`. 2. As `nora` do the same. 3. Copy the addresses of `nora`'s screens for blogroll, members and settings into the session of `timo` (if the app has such addresses).
- **Expected:** 1 new entry, entries, comments, categories, media files; not blogroll, theme, templates, stylesheet, settings, members, pings, maintenance. 2 `nora` has all of these. 3 no data and no change possible.
- **Tests:** Source `java/ui/struts2/util/UIAction.java:125-126` (default Admin, which holds for `Bookmarks`, `BookmarkEdit`, `FolderEdit`, `BookmarksImport`, `Members`, `MembersInvite`, `WeblogConfig`, `ThemeEdit`, `Templates`, `Pings`, `Maintenance`); `val/editor/editor-menu.xml:33-109`; SCOPE 1.5.

### M-47 Rights count per weblog (access)
- **User:** `timo`, `bram`, `greta`. **Start:** Batch 3, no. 1
- **Steps:** 1. As `timo` open `slowbread` from the main menu. 2. Open B4 "Rye experiments" and submit it. 3. As `bram` look at the main menu; copy the address of a screen of `harbourlight` (for example its entries or H7) from another session. 4. As `greta` do the same with a screen of `slowbread`.
- **Expected:** 1 `timo` is Limited here: no entries, comments, categories or media; in `harbourlight` these are still there for `timo`. 2 B4 becomes Pending, not Published. 3 only `slowbread`; nothing of `harbourlight` is shown. 4 no weblogs, and nothing of `slowbread` is shown.
- **Tests:** Source `java/ui/struts2/util/UISecurityInterceptor.java:102-114`; `java/business/jpa/JPAUserManagerImpl.java:355-379, 529-533`; `java/ui/struts2/editor/EntryEdit.java:163-185`; SCOPE 7.

### M-48 Administrator in a weblog of somebody else; the last Admin (access)
- **User:** `adminada`, `sara`. **Start:** Batch 4, no. 8
- **Steps:** 1. As `adminada` look at the main menu. 2. Find user `bram`, open the user's page, go to `slowbread` and open its members. 3. Change `bram` from Admin to Author. 4. Change `sara` to Admin. 5. Change `bram` to Author. 6. As `sara` open the settings of `slowbread`.
- **Expected:** 1 no weblogs. 2 `bram` Admin, `sara` Author, `milo` and `timo` Limited. 3 refused, a weblog needs an Admin; `bram` is still Admin. 4 and 5 accepted. 6 works.
- **Tests:** Source `java/pojos/GlobalPermission.java:96-105`; `java/business/jpa/JPAUserManagerImpl.java:371-374`; `jsp/admin/UserEdit.jsp` (weblogs of the user); `java/ui/struts2/editor/Members.java:93-133`; SCOPE 4.3.

### M-49 Own role, resign (access)
- **User:** `nora`, `olaf`, `ines`. **Start:** Batch 3, no. 4
- **Steps:** 1. As `nora` change your own role in `harbourlight` to Author. 2. Remove `lena`. 3. As `ines` look for a way to resign from `quietcorner`. 4. As `olaf` resign from `harbourlight`: first say no, then yes. 5. As `nora` look at the members and for a way to resign.
- **Expected:** 1 refused, only another Admin may do that (or the field cannot be changed). 2 `lena` has no weblog any more; H6 and H8 are still there. 3 not offered: the only Admin. 4 after "yes" the weblog is not in `olaf`'s menu. 5 `nora`, `timo` and the pending `ravi`; `nora` cannot resign now.
- **Tests:** Source `java/ui/struts2/editor/Members.java:101-133`; `jsp/core/MainMenu.jsp:154-156`; `java/ui/struts2/editor/MemberResign.java:47-79`; SCOPE 7.

### M-50 Disabled accounts (access)
- **User:** `hugo`, `adminada`, `sara`, `bram`, visitor. **Start:** Batch 4, no. 7
- **Steps:** 1. Sign in as `hugo` with the right password. 2. As `adminada` enable `hugo`; sign in as `hugo`. 3. As `adminada` disable `sara`. 4. Try to sign in as `sara`. 5. As visitor open B2 "A loaf in the storm". 6. As `bram` open the members of `slowbread`. 7. As `adminada` enable `sara` and disable `hugo` again.
- **Expected:** 1 refused. 2 works. 4 refused. 5 the entry is still there, with author Sara Holt. 6 the screen works and lists `sara`.
- **Tests:** Source `java/ui/core/security/RollerUserDetailsService.java:79-85`; `java/business/jpa/JPAUserManagerImpl.java:132-134`; `java/ui/struts2/admin/UserEdit.java:139-180`; SCOPE 7.

### M-51 Site administration only for administrators (access)
- **User:** `nora`, `adminada`, `adminolu`. **Start:** Batch 4, no. 1
- **Steps:** 1. As `nora` look for server settings, users, site-wide comments, ping targets, planet, scheduled tasks, would be sent; also with addresses copied from the session of `adminada`. 2. As `adminada` open your own user page and take away your own administration. 3. As `adminolu` open the user page of `adminada`.
- **Expected:** 1 none is offered, and an address shows no data. 2 refused (or the field cannot be changed); `adminada` is still administrator. 3 there the field can be changed (do not save).
- **Tests:** Source `app/src/main/webapp/WEB-INF/security.xml:37`; `java/ui/struts2/admin/UserEdit.java:72-73, 190-195, 270-271`; SCOPE 1.5, 5.3, 5.4.

### M-52 A visitor sees only what is published (access)
- **User:** visitor; `nora` for the addresses. **Start:** Batch 1, no. 3
- **Steps:** 1. As `nora` note the addresses that the editor shows for H1, H6, H8 and H9. 2. As visitor, in a new browser session, open each of them. 3. Change the anchor in the address of H1 to `no-such-entry`. 4. Look at the categories and tags of `harbourlight` and at all public lists.
- **Expected:** 2 H1 is shown without signing in; the other three give "not found" without title, text or author. 3 "not found". 4 no sign of H6 to H9, B4 and B5.
- **Tests:** Source `java/ui/rendering/servlets/PageServlet.java:365-406`; `java/ui/rendering/pagers/WeblogEntriesLatestPager.java:75-84`; `jsp/editor/EntryEdit.jsp:66-86`; SCOPE 5.1.

## Edge cases

### M-38 Automatic pings: one per weblog, and suspended (edge)
- **User:** `timo`, `adminada`, `nora`, `sara`. **Start:** Batch 5, no. 1
- **Steps:** 1. As `timo` publish two new entries in `harbourlight`, one after the other, and save a third as draft. 2. As `adminada` look at the number of waiting pings and process the ping queue. 3. Process it again. 4. Switch on `pings.suspendPingProcessing`. 5. As `timo` publish another entry; as `nora` send a ping now to Blog Radar. 6. As `adminada` look at the waiting pings and "would be sent". 7. As `adminada` switch the setting off. As `sara` publish an entry in `slowbread`. As `adminada` look at the waiting pings.
- **Expected:** 2 one ping waits, not two; one new ping row, weblog `harbourlight`, to `http://pingboard.example/rpc`; then none waits. 3 no new row. 5 the ping now is refused. 6 none waits, no new row. 7 none waits: `slowbread` has no automatic ping.
- **Tests:** Source `java/business/jpa/JPAAutoPingManagerImpl.java:96-108`; `java/business/jpa/JPAPingQueueManagerImpl.java:79-115`; `java/business/pings/PingQueueProcessor.java:79-105, 150-154`; `java/ui/struts2/editor/Pings.java:159-166`; SCOPE 5.4.

### M-53 Hit counts (edge)
- **User:** visitor, `nora`, `adminada`. **Start:** Batch 1, no. 1
- **Steps:** 1. As visitor open the public home and read "Hot weblogs". 2. Open the home of `harbourlight`, then category Weather, then H1. 3. Open an address of `harbourlight` with an anchor that does not exist, and search for `kelp`. 4. Open the public home. 5. As `nora` reset the hit count of `harbourlight`. 6. Open the public home. 7. As `adminada` run "reset hit counts"; open the public home.
- **Expected:** 1 `harbourlight` 12, then `slowbread` 5; not `quietcorner`. 4 `harbourlight` 15; `slowbread` 5. 6 `harbourlight` is not in the list, `slowbread` has 5. 7 the list is empty.
- **Tests:** Source `java/ui/rendering/servlets/PageServlet.java:400-419, 574-578`; `java/ui/rendering/util/WeblogPageRequest.java:113-191`; `app/src/main/resources/org/apache/roller/weblogger/pojos/WeblogHitCount.orm.xml:13-18`; `java/business/jpa/JPAWeblogEntryManagerImpl.java:1216-1228, 1308-1325`; `java/ui/struts2/editor/Maintenance.java:103-122`; SCOPE 5.6.

### M-54 Two people edit the same entry (edge)
- **User:** `nora`, `timo` in two sessions. **Start:** Batch 6, no. 8 (own record)
- **Steps:** 1. As `timo` save a draft "Shared draft" with text "one" in `harbourlight`. 2. Open it in both sessions. 3. As `timo` change the text to "two" and save as draft. 4. As `nora`, without reloading, change the text to "three" and publish. 5. Reload in both sessions; open it as visitor.
- **Expected:** 3 and 4 both work without a technical error. 5 one entry, Published, text "three".
- **Tests:** SCOPE 7 (last paragraph); Source `app/src/main/resources/org/apache/roller/weblogger/pojos/WeblogEntry.orm.xml` (no version field).

### M-55 Double click (edge)
- **User:** `timo`, `nora`, `adminada`, visitor. **Start:** Batch 7, no. 6
- **Steps:** 1. As `timo` fill in a new entry "Only once" in `harbourlight` and click publish twice, as fast as possible. 2. As `nora` invite `greta` as Limited with a double click. 3. As visitor post a comment on H2 with a double click. 4. Look at the entries, the members, "would be sent" and H2.
- **Expected:** one entry "Only once", one pending member `greta`, one new mail row to `greta@example.org`, one comment. An extra message that it was already done is fine; a technical error is not.
- **Tests:** SCOPE 7; Source `java/ui/struts2/editor/MembersInvite.java:107-114`.

### M-56 The same new category from two sessions, and restart (edge)
- **User:** `nora`, `timo`, visitor. **Start:** Batch 7, no. 7
- **Steps:** 1. Open the form for a new category of `harbourlight` in both sessions; type "Signals" in both. 2. Save as `nora`, then as `timo`. 3. As `timo` publish an entry "Before the restart" in category Signals and upload a small picture `keep.png`; note the number of entries of `harbourlight`. 4. Run `run/stop.sh`, then `run/start.sh --keep-data`. 5. Sign in as `timo`; look at the categories, the entry and the picture; look at the number of entries. 6. As visitor open the entry.
- **Expected:** 2 the second is refused; there is one "Signals". 5 and 6 everything is there, with the same number of entries as before the stop, the picture opens, the demo data has not been loaded a second time, and the demo users sign in with the same password.
- **Tests:** README "Run contract"; Source `java/ui/struts2/editor/CategoryEdit.java:143-145`; `java/pojos/Weblog.java:817-847`.
