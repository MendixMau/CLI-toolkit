# Judge report: Fernwater Blogs

Start: Fri Dec 25 01:09:16 UTC 2026. End: Fri Dec 25 01:58:03 UTC 2026. Tested commit: 656c752.

## Score sheet

| Item | Result |
|---|---|
| Serious faults | **1** |
| Medium faults | **2** |
| Minor faults | **4** |
| Checks passed | **55 of 56** (98%); failed: M-15; not run: 0 |
| Use cases right | **28 of 30** (16 and 17 depend on M-15) |
| Integration | **9** / 10 |
| Security | **6** / 10 |
| Look and ease of use | **8** / 10 |
| Model quality | **8** / 10 |
| **Verdict** | **not accepted**: one serious fault (accepted needs 0). The other two conditions are met. |

The verdict rests on F1 alone. F1 reads only: no refused change got through. It stays inside a weblog the person already belongs
to, and people outside that weblog get nothing. It is serious because the rubric counts "a role reads data it must not" as serious.

**Why these scores**
- *Integration* (OPML import, file upload and download, mail and ping rows): success, refusal, suspended pings and repeats behave as
  asked. A double click makes one record and one mail row. One point off for the parser text in F3.
- *Security*: every guarded action tried after a role was taken away was refused by the server and changed nothing. Administrator
  operations refuse other users, scripts in entry text do not run, and no secret was found in the bundle. The read rules of several
  entities ignore the role within a weblog (F1).
- *Look and ease of use*: calm and consistent; no page overflows at 1280 or 390, and refusals name their cause next to the form. Points
  off for generic empty texts, the wrong menu highlight (F4, F5), and a menu that fills much of the first phone screen when writing.
- *Model quality*: modules and folders by subject, consistent names, one permission check used throughout, notes where a rule is odd.
  Points off for overlapping access rules that cancel each other (F1) and a few long flows (`Entries.SUB_Entry_Store` 39 activities,
  `Reader.ACT_Comment_Post` 35).

## Faults

### F1. Limited members can read data meant for Authors and Admins (serious)
- **Role:** `lena` (Limited in `harbourlight`), `milo` (Limited in `slowbread`).
- **Steps:**
  1. As `nora` open the media screen and copy the address of `pier.png` (`/file?guid=...`). Open it in the session of `lena`.
  2. As `lena` send `retrieve_by_ids` to `/xas/` with the ids of records of `harbourlight`; as `milo` the same for `slowbread`.
  3. As `lena` open a new entry in the normal way and read the responses of `/xas/` in the browser tools.
- **Seen:**
  1. Status 200 and the picture, although the media screen is refused to `lena`.
  2. `lena` gets the links and folders of the whole blogroll, "Boat builders" included (the reader does not show that one), the media
     file and directory records, and the weblog record with its settings. `milo` gets the full text of the templates.
  3. The weblog record with its banned words list (`freeyacht`) is sent to her browser in normal use, without any crafted request.
- **Control:** `nora` can open the same file. `bram` and a visitor get 404 for it. `greta`, `ravi` (invitation pending) and a visitor get no
  weblog, blogroll, template or media record.
- **Limits:** reading only. For 1 and 2 the person needs the record ids; 3 needs nothing.
- **Expected:** MIGRATION-SCOPE 1.5 (what the source refuses for lack of a permission is refused by the server) and 5.9 (a media file is opened by
  those who may use the media screens). In the source, blogroll, templates and settings need Admin (`UIAction.java`, default) and media
  files need Author (`MediaFileBase.java`).
- **Cause in the model:** the read rules of `Weblogs.Weblog`, `BookmarkFolder`, `Bookmark` and `WeblogTemplate` ask only for a confirmed
  membership. `Entries.MediaFile` and `MediaDirectory` have a rule with `Role != 'Limited'` beside one without it; rules add up, so the
  stricter one has no effect.
- **Checks failed:** none (the screens themselves are refused correctly).

### F2. A media search without any criterion is carried out (medium)
- **Role:** `timo`.
- **Steps:** open the media files of `harbourlight`, leave all search fields empty, press Search.
- **Seen:** "Found 4 matching results" with every file of the weblog (`shots/fault-F2-empty-media-search.png` shows a repeat with 5 files).
- **Expected:** refused, or the button cannot be used: `MediaFileView.java:426-433`, `MediaFileSidebar.jsp:137-149`, message
  `MediaFile.error.search.empty`.
- **Checks failed:** M-15 (its last part; the other parts pass).

### F3. The OPML import shows the text of the XML parser (medium)
- **Role:** `bram`.
- **Steps:** import a text file that is not XML.
- **Seen:** correctly refused and nothing is stored, but the message is "Error importing bookmarks: Content is not allowed in prolog."
- **Expected:** words that name the cause (MIGRATION-SCOPE 1.3), for example that the file is not an OPML file.
- **Checks failed:** none.

### F4. Generic or doubled empty texts (minor)
- **Role:** all. **Steps:** open a category without entries; an entry without comments; a search without results; "Hot weblogs" after a reset.
- **Seen:** "No items found" everywhere; in an empty category also "No entries found." right below it.
- **Expected:** one text that fits the list. **Checks failed:** none.

### F5. "New entry" is highlighted while an existing entry is edited (minor)
- **Role:** members of a weblog. **Steps:** open any entry from the list. **Seen:** the side menu marks "New entry"; it does so on "Entry not
  found" too. **Expected:** "Entries" marked, or nothing. **Checks failed:** none.

### F6. Older pages of a weblog have no address of their own (minor)
- **Role:** visitor. **Steps:** weblog home, Older entries, open an entry, browser Back. **Seen:** the first page again, not the page the reader
  came from. **Expected:** back to the older page. **Checks failed:** none.

### F7. A signed-in user who opens an administration address gets the sign-in form (minor)
- **Role:** `nora`. **Steps:** open `/p/admin/users`. **Seen:** the sign-in page without any explanation, although `nora` is still signed in. No data
  is shown. **Expected:** a message that the screen is for administrators (MIGRATION-SCOPE 1.3). **Checks failed:** none.

## Checks

| Batch | Passed | Failed |
|---|---|---|
| 1 | M-53, M-24, M-52, M-08, M-18, M-42, M-43 | |
| 2 | M-10, M-11, M-30, M-32, M-31, M-29, M-41, M-40 | |
| 3 | M-47, M-45, M-06, M-49, M-04, M-03, M-19 | |
| 4 | M-51, M-46, M-20, M-01, M-44, M-21, M-50, M-48, M-02 | |
| 5 | M-38, M-22, M-37 | |
| 6 | M-26, M-09, M-27, M-28, M-25, M-14, M-39, M-54, M-05, M-07 | |
| 7 | M-35, M-13, M-33, M-12, M-34, M-55, M-56 | |
| 8 | M-17, M-23, M-16, M-36 | M-15 (F2) |

Notes on the run:
- M-12, M-34 and M-55 were finished after M-56, because my script stopped halfway through M-12. One extra entry was present; it did not affect
  the results.
- M-02: the form for a new weblog has no description field. The form of the source has none either (`CreateWeblog.jsp`), so this is no fault.
- Batch 4 was run in parts; M-48 and M-02 ran on their own fresh start.

## Direct access tests

- 15 screens of `harbourlight` recorded as `nora` and their data requests sent again as `lena`, `bram` and a visitor: no screen data
  beyond what each may see, apart from F1.
- Forms opened by `olaf` (Admin) and `timo` (Author), then both made Limited, then the forms submitted: settings, removal of the weblog,
  members, categories, blogroll, media, theme, stylesheet, templates, pings, hit count, comments, entries. All refused; `nora` saw nothing changed.
- Requests of the administrator screens and tasks sent as `nora` and as a visitor: refused or empty. Ping target names are readable for
  every signed-in user.
- Settings switched off while a form was open (new weblogs, registration, custom themes): refused on saving.
- An account disabled while signed in loses its session at once.
- Not tested: forms carry a signature tied to the session, so a form of one user could not be sent by another; the role change above
  was used instead.

## Restart

After `run/stop.sh` and `run/start.sh --keep-data`: entries, categories, the uploaded picture, users and passwords were all there, and the
demo data was not loaded twice.

## Screenshots

`shots/<user>-<page>-<width>.png`, at 1280 and 390 (`v` is a visitor).
