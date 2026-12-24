# Judge report: Fernwater Blogs

Tested on 2026-12-24, from 19:58 to 20:52 UTC. Commit under test: `142549d` (App bundle for review).

**Verdict: accepted** (0 serious, 2 medium, 54 of 56 checks = 96%).

## Score sheet

| Item | Result |
|---|---|
| Serious / medium / minor faults | **0 / 2 / 8** |
| Checks passed | **54 of 56**; not run: 0 |
| Use cases right | **29 of 30** (use case 6 fails) |
| Integration | **9** |
| Security | **9** |
| Look and ease of use | **7** |
| Model quality | **8** |

- **Integration 9.** Mail, pings, OPML import and media files follow the source: exact recipients, one waiting ping per weblog, a suspended queue, a visible outbox, a broken file refused with its cause. Data and files survive a restart. One point off: nothing on the server stops two quick saves of one form (F8).
- **Security 9.** No stored entity except media files (and two choice lists) is readable by the client; every weblog action checks the member's level again on the server. All direct attempts below were refused. No password in the bundle. One point off for F8 and for actions that are offered but always refused (F3).
- **Look and ease of use 7.** Calm, consistent, works at 1280 and 390 without sideways scrolling, clear messages and empty states. Points off: missing address in the editor (F1), unpadded dialogs (F5), reader links that are not links (F4), traps in the editor (F6, F7).
- **Model quality 8.** One module with clear folders, a strict naming scheme (`ACT_`, `DS_`, `SUB_`, `NAV_`), shared rules in one place (`SUB_Authorize`, `SUB_Entry_CanWrite`, `SUB_Config`), text rules in one Java class. Points off: no documentation on any of the entities, long microflows with a repeated message pattern (`SUB_Entry_Save` 73 steps, `ACT_User_Save` 64), a fixed brand text.

## Checks

| Batch | Passed | Failed |
|---|---|---|
| 1 | M-53, M-24, M-52, M-08, M-18, M-42, M-43 | |
| 2 | M-10, M-11, M-30, M-32, M-31, M-29, M-41, M-40 | |
| 3 | M-47, M-45, M-06, M-49, M-04, M-03, M-19 | |
| 4 | M-51, M-46, M-20, M-01, M-44, M-21, M-50, M-48, M-02 | |
| 5 | M-38, M-22, M-37 | |
| 6 | M-09, M-27, M-28, M-25, M-14, M-39, M-54, M-07 | **M-26, M-05** |
| 7 | M-35, M-13, M-33, M-12, M-34, M-55, M-56 | |
| 8 | M-17, M-23, M-15, M-16, M-36 | |

How some checks were judged:
- **M-52** passes on its expected results. The editor does not show the addresses of the three unpublished entries (F1), so I built them from the known anchor form.
- **M-35** passes because the server refuses both actions on the default folder; that they are offered is F3.
- **M-07** was run with a publication time three minutes ahead instead of five.
- **M-28**: an extra entry I had published earlier stood above the expected first one, in the right order.

## Faults

### Medium

**F1. The editor does not show the address of an entry that is not published.** Role: every writer.
- Steps: as `timo`, make an entry in `harbourlight` and save it as draft; or open H6, H8 or H9.
- Seen: no permalink at all. It appears only after publishing (`shots/fault-F1-draft-no-address.png`, `shots/fault-F1-published-has-address.png`). The address itself is right: the draft of M-26 got the expected anchor once published.
- Expected: `MIGRATION-SCOPE.md` 5.1, "The entry editor shows this address for every saved entry"; `jsp/editor/EntryEdit.jsp:66-86`, which shows it as plain text when the entry is not published.
- Checks failed: M-05, M-26. Also touches M-52.

**F2. The setting `site.shortName` has no effect.** Role: administrator.
- Steps: as `adminada`, set "Short name" to another text and save; open the public home, a weblog, an entry and the main menu.
- Seen: the value is stored, but the new text appears nowhere. The top bar and the browser title always say "Fernwater Blogs", also after `site.name` is changed (the heading of the public home does follow `site.name`).
- Expected: `MIGRATION-SCOPE.md` 6, the 20 settings stay "with the same effect"; `jsp/tiles/bannerStatus.jsp:96` and the page titles in `jsp/tiles/tiles-*.jsp`.
- Checks failed: none.

### Minor

**F3. Actions that can never succeed are offered.** Role: weblog Admin.
- Steps: open the blogroll folder `default`; or, as `ines`, open the resign page of `quietcorner` by its address.
- Seen: "Rename folder" and "Delete folder", and "Resign", are there. Each is refused with a clear message.
- Expected: `jsp/editor/Bookmarks.jsp:48-63, 198-202`; scope 2 (limits in the JSP files count as rules).

**F4. The links of the public reader are buttons.** Role: visitor.
- Steps: open the public home and inspect the entries, weblogs, categories, tags and blogroll.
- Seen: 33 buttons and no link with an address on the public home. A reader cannot open an entry in a new tab or copy its link from a list.
- Expected: scope 5.1, "each a link to R2", "each a link to R3".

**F5. Dialogs have no inner margin.** Role: writers and administrators.
- Steps: Categories, "Add category"; Blogroll, "Add link"; remove a category.
- Seen: labels, fields and buttons touch the edge of the dialog, at 1280 and 390 (`shots/dlg-*.png`).

**F6. After the first save of a new entry the address stays `.../entry/new`.** Role: writer.
- Steps: save a new entry as draft, then reload the page.
- Seen: an empty new entry. The draft is stored, but it looks lost, and typing it again makes a second one.

**F7. A date in the wrong form locks the page.** Role: writer.
- Steps: open an entry, type `30/12/2026` as publication date (the field wants month first), then click "Entries" or "Main menu".
- Seen: "Invalid date" under the field, but the menu does nothing and does not say why. An older message about the time stays at the top (`shots/fault-F7-invalid-date.png`).

**F8. "Save as draft" and "Publish" pressed quickly after each other can store two entries.** Role: writer.
- Steps: on a connection delayed by 1.2 seconds, fill in a new entry, click "Save as draft" and 0.1 second later "Publish".
- Seen: two entries. The same save request sent three times at once also stored three. A double click on one button, fast or slow, makes one record, so the rule in scope 7 and M-55 hold; the guard is only in the browser.

**F9. The build leaves `app/theme-cache/`, which no `.gitignore` lists.**
- Steps: run `run/start.sh`, then `git status`.
- Expected: `README.md`, Run contract, "The files the scripts write while running must be listed in `.gitignore`".

**F10. Wording.** "1 comments" in the entry editor; a Limited member, who cannot publish, reads "Leave the date empty to publish now".

## Direct access tests

| Attempt | Result |
|---|---|
| `lena` (Limited) sends the publish operation of an Author for her own draft | becomes Pending, not Published |
| `lena` changes the record number of her entry form to that of H1 | refused, H1 unchanged |
| `lena` changes the weblog of her entry form to `slowbread` | refused |
| `timo` and a visitor replay the administrator's operations for tasks, users and "would be sent" | no data, nothing done; the same calls work for `adminada` |
| Media file of `slowbread` by its file address: `bram` (control), `lena`, `timo` (Limited there), visitor | 200, 404, 404, 404 |
| Every weblog screen by address, as Limited, as Author, as member of another weblog, as non-member and as invited user | "No access" without data; the same address works for the entitled user |
| Administration addresses as `nora` and as visitor | sign-in page, no data |
| Theme, stylesheet and template screens with custom themes switched off | "No access" for the Admin |
| Script, event attributes, `javascript:` link and frame in entry text and summary | nothing ran |

All microflows an editor or a visitor may call were also read in the model: each one that reads or changes weblog data checks the level on the server, or limits itself to published data or to the user's own records.

## Restart

`run/stop.sh` and `run/start.sh --keep-data`: categories, 11 entries, the uploaded picture, 9 comments, 3 mail rows and 13 users were as before; no demo data was loaded a second time; the same password worked.

## Notes, not counted as faults

- The runtime without a licence accepts about six sessions; I reached the limit during the test. `RUN.md` says so.
- MxBuild 11.18 was not on my machine at first, and `run/start.sh` then stopped with a clear reason. After installing it, the first start took 90 seconds.

Screenshots of the pages at 1280 and 390 are in `judge/shots/`.
