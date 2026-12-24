Blog · 13 of 13 rows ticked or NOT DONE with a reason · pages 38 of 38

1 TICKED: screen name, role and Sign out in the top bar on every page (screenshots at 1280 and 390, journey B-5)
2 TICKED: every list has its own empty text; `.fw-empty` in `tools/r22_pages.py`, except the list of folders, the list of directories, which always hold `default`
3 TICKED: journey R1-1, H-3, L2-3: nora, timo, lena, bram, ines and ravi see their own demo data
4 TICKED: every refusal is a message on the page (journey B-1, C-1, D-1, E-1, F-1, J-4, K-2, L1-2, M1-1)
5 TICKED: menu item of the present page is marked on a deep link (screenshots of every writing and administration page, each opened by its address); at 390 it moves to the front
6 TICKED: Newer and Older on the weblog home, search, entries, comments, users, media search, would be sent. By the scope: 25 entries on the public home, 20 per list beside the editor
7 TICKED: 38 pages at 1280 and at 390, no page wider than the screen
8 TICKED: run 1 warm and run 2 after a cold restart on the same database, 85 of 85 steps each (`docs/progress/journey/`). A run that is interrupted halfway leaves settings behind; start fresh then
9 TICKED: no demo-user switcher: the app has no platform demo users, and the theme hides the switcher
10 TICKED: journey B-2 to C-4: a user registers with no data, makes a weblog, invites, removes it
11 TICKED: seen: no invitations, no weblogs (greta, new user), no entries match, no comments match, no links, no files, no templates, no users found, no subscriptions, nothing found. NOT REACHABLE with the demo data: no weblogs, no recent entries, no visits, no ping targets, nothing sent, no members
12 TICKED: hand-over state is a start with `run/start.sh`, which empties the database
13 TICKED: `python3 tools/regions.py` compares headings, fields and buttons of 38 wireframes with the pages: 349 of 380 found by the same words. The other 31 are demo data in the drawing (titles, counts, weblog names), "Dialog:" captions of pop-ups, Cancel buttons now called Back, and two longer captions. No region is missing. Login is `app/theme/web/login.html`
