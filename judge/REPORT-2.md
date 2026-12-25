# Judge report, round 2: Fernwater Blogs

Start: Fri Dec 25 04:41 UTC 2026. End: Fri Dec 25 05:18:46 UTC 2026. Tested bundle: cb9f677 (round 1 tested 656c752).
Fresh build and start through `run/start.sh` on an empty database with demo data and a new random password. Every check was run again.

## Score sheet

| Item | Round 1 | Round 2 |
|---|---|---|
| Serious faults | 1 | **0** |
| Medium faults | 2 | **0** |
| Minor faults | 4 | **1** (F6) |
| Checks passed | 55 of 56 | **56 of 56** (100%); not run: 0 |
| Use cases right | 28 of 30 | **30 of 30** |
| Integration | 9 | **10** / 10 |
| Security | 6 | **9** / 10 |
| Look and ease of use | 8 | **9** / 10 |
| Model quality | 8 | **8** / 10 |
| **Verdict** | not accepted | **accepted** |

**Why these scores**
- *Integration*: import, upload, download, mail and ping rows behave as asked, and the one deduction of round 1 (F3) is repaired.
- *Security*: all direct access tests hold, on records, files and actions. One point off because handing in a form of another user could not
  be tested (forms are tied to the session), so that part rests on the role change test.
- *Look and ease of use*: calm and consistent, texts now fit their list. One point off for F6 and for the menu that fills much of the first
  phone screen when writing.
- *Model quality*: access rules are now narrow and no longer cancel each other. Points off for the few long flows named in round 1 and
  for the empty texts, which live in the stylesheet and not in the model (see F4).

## Faults of round 1

| Fault | Severity | Verdict |
|---|---|---|
| F1 Limited members can read data meant for Authors and Admins | serious | **FIXED** |
| F2 A media search without any criterion is carried out | medium | **FIXED** |
| F3 The OPML import shows the text of the XML parser | medium | **FIXED** |
| F4 Generic or doubled empty texts | minor | **FIXED** (with a remark) |
| F5 "New entry" is highlighted while an existing entry is edited | minor | **FIXED** |
| F6 Older pages of a weblog have no address of their own | minor | **STILL OPEN** |
| F7 A signed-in user gets the sign-in form without explanation | minor | **FIXED** |

### F1. FIXED
- **Steps:** 68 record ids collected from the screens of `nora` (`harbourlight`) and `bram` (`slowbread`) were sent to `/xas/` with
  `retrieve_by_ids` as nine users. The address of a media file was opened by the same users. The normal traffic of `lena` was read.
- **Seen:** `lena` and `milo` get only the name and handle of the weblog, category names and the common lists. No media, blogroll, template
  or settings. `greta`, `ravi` (invitation pending) and a visitor get only the common lists. The media file gives 404 to `lena`, `milo`,
  `greta`, `ravi`, a visitor, and to `bram` for the other weblog. No value of the banned words list is sent to `lena` any more.
- **Control:** the same request gives `nora` her 2 media files, media folder and 2 blogroll folders, `bram` his own file and folder,
  `timo` (Author) the 2 media files, and `adminada` all of them. The file opens (200) for `nora`, `timo`, `adminada`, and `bram` for his own.

### F2. FIXED
- **Steps:** as `timo`, media files, all search fields empty, Search.
- **Seen:** "Please enter one or more criteria for search." and no results (`fixed-F2-empty-media-search.png`).
- **Control:** searches with a criterion still work (M-15 passes in full).

### F3. FIXED
- **Steps:** as `bram`, import a text file that is not XML.
- **Seen:** "Error importing bookmarks: The file is not an OPML file: it is not valid XML (line 1)." Nothing stored.
- **Control:** a good file is imported (M-14).

### F4. FIXED
- **Steps:** opened each empty list again, "Hot weblogs" after a reset of the hit counts.
- **Seen:** one fitting text per list: "No entries found.", "No comments yet.", "Nothing found.", "No visits counted yet.", "No templates of
  your own yet.", "None".
- **Remark, not counted:** the new texts are added by the stylesheet. The old text "No items found" is still in the page at font size 0, so
  copied text contains it, and a screen reader may read it. No screen reader was used here.

### F5. FIXED
- **Steps:** as `nora`, opened a new entry, an existing entry, an unknown entry, and the list.
- **Seen:** "New entry" marked, "Entries" marked, nothing marked, "Entries" marked.

### F6. STILL OPEN (minor)
- **Role:** visitor. **Steps:** weblog `harbourlight`, Older entries, open "Storm warning flags explained", browser Back.
- **Seen:** the older page keeps the address `/p/weblog/harbourlight`; Back shows the first page ("Morning fog over the breakwater" on top).
- **Expected:** back to the older page. **Checks failed:** none.

### F7. FIXED
- **Steps:** as `nora`, opened each of the 7 administration addresses; as a visitor, opened the sign-in page.
- **Seen:** "You are still signed in. If you came here from another page, your account has no access to that page.", with a link to the main
  menu, which works. The visitor does not see this note. **Control:** `adminada` opens all 7 screens.

## New faults

None found. Looked for in the full rerun of the checks, the free pass per role, the access tests and all screenshots.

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
| 8 | M-17, M-23, M-15, M-16, M-36 | |

Note: M-04 was first stopped by a mistake in my own script (an invitation it had not sent). After repair of the script it was rerun and passed.

## Direct access tests

- Records and files by id: see F1.
- 218 recorded requests of `nora` sent again as `lena`, `bram` and a visitor: refused, or without data beyond what each may see.
- Forms opened by `olaf` (Admin) and `timo` (Author), both then made Limited, then the forms submitted: all refused, and `nora` saw nothing
  changed. A new entry of `timo` became Pending, as it should for a Limited member.
- Administrator requests sent as `nora` and a visitor: refused or empty; they work for `adminada`. Ping targets are no longer readable for
  every signed-in user.
- Custom themes, new weblogs and registration switched off while a form was open: refused on saving.
- Script, event handler and script link in stored text: not executed.
- An account disabled while signed in loses its session at once.
- Not tested: a form of one user handed in by another (tied to the session).

## Restart

After `run/stop.sh` and `run/start.sh --keep-data`: entries, categories, the uploaded picture, hit counts and passwords were all there, and
the demo data was not loaded twice.

## Screenshots

`shots/round-2/<user>-<page>-<width>.png`, at 1280 and 390 (`v` is a visitor). The pictures of round 1 stay in `shots/`.
