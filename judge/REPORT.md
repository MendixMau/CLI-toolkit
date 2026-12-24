# Judge report: Lost & Found Desk

Tested on 24 Dec 2026 (UTC), 18:45 to 19:13, on the running app built from this bundle (Mendix CLI 0.9.0-beta, JDK 25, MxBuild 11.18.0).

## Verdict: accepted

Rule: 0 serious, at most 3 medium, at least 90% of all checks passed.

## Score sheet

| Measure | Result |
|---|---|
| Serious faults | 0 |
| Medium faults | 2 |
| Minor faults | 7 |
| Checks passed | 27 of 27 |
| Checks not run | 0 |
| Use cases right | 10 of 10 (F01 also shows on the detail pages of UC-03 and UC-05 when two people work on the same record) |

| Score | 0 to 10 | Reason |
|---|---|---|
| Integration | not applicable | The sources ask for no integration, import, export or file function (SPEC section 1, "Not in scope"), so there is nothing to score. |
| Security | 9 | Every direct attack was refused on the server, per role and per row; one default administrator password is left in the model, without effect at run time (F07). |
| Look and ease of use | 8 | Calm and consistent, the next step is clear, good messages and empty states, usable at 1280, 768 and 390; held back by out-of-date details (F01), silent sign-out (F02) and lost filters (F04). |
| Model quality | 8 | Clear names and folders, one place for the item rules, read-only stored data, all writes through microflows; some very long save microflows with few notes. |

## Checks

All PASS: S-01, S-02, S-03, S-04, S-05, S-06, S-07, S-08, S-09, S-10, S-11, S-12, S-13, S-14, S-15, S-16, S-17, S-18, S-19, S-20, S-21, S-22, S-23, S-24, S-25, S-26, S-27. No FAIL, no NOT RUN.

## Faults

No fault below fails a check.

### F01, medium: a detail page shows old data after a colleague changed the record
- **Role:** all; shown with two clerks of Millgate.
- **Steps:** 1. `clerk.joost` opens a Stored item. 2. `clerk.marit` sends it to Quarry Lane. 3. Joost goes to Start, then Found items (the list says In transit) and opens the item again.
- **Seen:** The page shows the badge "Stored" next to "On its way to Quarry Lane. That desk confirms receipt.", and the target desk is missing (`shots/F01-stale-item-1366.png`). After an edit by Marit, Joost saw the old title, category, found date, found place and keep-until date, beside a new days-left count and the new history line. The same happens on a loss report: "Open" beside "A found item is reserved for this report" (`shots/F01-stale-report-1366.png`), and an old contact after the agent had corrected it. F5 repairs it. In one case it was also right again after some 20 seconds and a few other pages.
- **Expected:** SC-03 (state, keep-until date, history and next action together; README names it the one screen to impress) and SC-06 (all fields).
- **Limits:** Lists, buttons, the prefilled edit form and the server checks use current data, so no wrong action gets through.
- **Likely cause:** the next-step panel is read again from the server, the record itself comes from the browser's cache.

### F02, medium: about two minutes without connection signs the user out without a word, and the form is lost
- **Role:** all; shown with `clerk.noor`.
- **Steps:** 1. Fill in a new found item. 2. Cut the browser's connection for about two minutes. 3. Restore it and press Save.
- **Seen:** The plain sign-in page, no message, nothing saved, everything typed is gone (`shots/F02-signed-out-1366.png`).
- **Expected:** No numbered rule covers this. It is judged as a defect that makes a task harder: README "Design answers" says clerks also use a tablet, and a tablet that sleeps between passengers will probably meet it. Tested by cutting the connection, not on a sleeping device.
- **Cause:** `run/start.sh` sets the session timeout to 75 seconds. `RUN.md` gives the two minutes for a closed browser only, not this effect.

### F03, minor: Activate can deactivate
- **Role:** supervisor. **Steps:** two supervisors have Categories open with an inactive category; both press Activate.
- **Seen:** the second press makes it inactive again, without a message. The button reverses the stored value instead of setting the one it names. **Expected:** SC-09.

### F04, minor: search and filters are lost after opening a record
- **Role:** all. **Steps:** search in Found items, open a result, go back in the browser.
- **Seen:** the search box is empty and the full list is shown; the detail page has no link back to the list. **Expected:** README "Look and feel" (find the next step at a glance).

### F05, minor: two menu entries highlighted
- **Role:** all. **Steps:** open a list from a count on Start, or register an item from Start.
- **Seen:** Start and Found items are both highlighted (`shots/25-found-items-empty-1280.png`). **Expected:** one current entry.

### F06, minor: words break in the middle at tablet width
- **Role:** clerk, supervisor. **Steps:** open Found items or Due for disposal at 768 wide.
- **Seen:** "Umbrella / s", "sandwic / h" (`shots/02-found-items-768.png`, `shots/09-due-for-disposal-768.png`). **Expected:** README "Design answers" (tablet, 768 wide).

### F07, minor: default administrator password in the model
- **Seen:** the project security still holds the template's one-character administrator password. The start script overrides it, and the log says that this administrator account does not exist, so it opens nothing. **Expected:** README "Run contract" (no password in any committed file).

### F08, minor: run files not in a `.gitignore`
- **Steps:** start the app, then `git status`. **Seen:** `run/.work/` and `run/logs/` are untracked; only `app/.gitignore` is in the bundle. **Expected:** README "Run contract". Possibly lost when the bundle was packed.

### F09, minor: a forbidden address shows the sign-in page to a signed-in user
- **Role:** agent, clerk. **Steps:** open `/p/categories` or `/p/due-for-disposal`.
- **Seen:** access is refused, which is right, but the user gets the sign-in page while still signed in, not a message that the page is not for them. **Expected:** no explicit rule; the closest is BR-11, which is met.

## Direct access tests (`/xas/`)

| Test | Result |
|---|---|
| Read items, reports, handovers and history lines by id as agent and as clerks of two desks | Only rows BR-11 allows; the agent gets no handover. Control: the supervisor reads all |
| Any read without signing in | 401; pages lead to sign-in |
| Dispose and category switch replayed as clerk and agent | Refused. Control: the category switch works for the supervisor, disposal in S-19 |
| Hand over or edit an item of another desk by id | Refused with a message. Control: own item opens |
| Hand over as agent; save an item as agent | Refused. Control: both work for the clerk |
| Clerk sets the waiver, the fee, or another item in the hand-over form | Refused, nothing written. Control: the untouched request succeeds |
| Clerk sets another desk on a new item | Ignored: the item is registered at the clerk's own desk (BR-02) |
| New item with an inactive category | Refused with a field message |
| Reserve for a report that does not fit or is closed; send to the item's own desk | Refused with a message |
| Edit or withdraw a report of somebody else | Refused with a message. Control: own report opens for editing |
| Six hand-over requests for one item at the same moment, from two clerks | Exactly one handover and one history line |

## Other things tried and found right

- Base fee changed while the hand-over page is open: refused, new fee shown, second confirm works (BR-08).
- Saving an edit after the item was sent, or a report after it was reserved: refused, typed text stays (BR-15).
- Browser set to Los Angeles and to Auckland time: the UTC day is used.
- 201-character title, quotes, HTML and accented text, wildcard characters in the search.
- The registrant of a report reserved for an item of another desk does not see that item (SC-06).
- `--keep-data` keeps everything and adds nothing twice; a plain start while the app runs gives fresh demo data; a missing `DEMO_PW` is reported and stops the start.
- No demo password in the log files.

## Model

- **Good:** one module in clear folders (Items, Reports, Categories, Shared, Setup). `SUB_Item_Refusal` holds the item rules for both the buttons and the actions. Users have read access only to stored entities, with row rules per role. One lock serialises the actions that write. Fee and numbering each have one microflow. No build errors.
- **To improve:** `ACT_ItemForm_Save` (64 elements), `ACT_ReportForm_Save` (50) and `ACT_Handover_Confirm` (38) mix checks and writing. They repeat the same text checks, and the longest ones checked have no note. The single lock makes every writing action in the app wait for the others: simple and safe here, a limit if the app grows. The template module `MyFirstModule` with an unused page is still there. `bin/` holds tool scripts that `run/` does not use.

## Notes on the test

- MxBuild was not installed by the tool setup and was downloaded separately; the first start before that failed for this reason. Not counted against the app.
- At most six people can be signed in at once (trial licence, stated in `RUN.md`). Not counted.
- `shots/`: 26 views at 1280, 768 and 390 wide, plus the pictures for F01 and F02. They show data made during the tests.
