# Journey output, final build (commit 156b8ae, independent copy)

## Run 1 fresh data
```
PASS J40 UC-10 refusals: name unique (case), days 1 to 365, fee 0.00 to 15.00 with two decimals
PASS J41 UC-10 add a category, shown with two decimals
PASS J01 UC-01 name, role and desk in the top bar, Start active on first landing
PASS J30 BR-12 refusals: spaces, no category, future lost date; typed values stay
PASS J31 UC-05 register with a double click: one report, serial of four digits, newest first
PASS J42 BR-03 a new retention period leaves the keep-until date of existing items
PASS J32 BR-11 an agent sees only own reports, in the list, by search and by address
PASS J33 UC-05 correct a report
PASS J02 UC-01 every count opens a list with exactly that many rows (clerk, supervisor)
PASS J43 BR-08 a fee that changed meanwhile is shown again before anything is written
PASS J03 BR-02 refusals: blank title, no category, future date, no place; typed values stay
PASS J34 BR-12 withdraw asks first; a stale tab is refused; a withdrawn report is closed
PASS J04 BR-02 31 days back refused, 30 accepted; inactive category not offered
PASS J35 BR-11 an agent reads items of every desk without actions or handover, and opens only own reports
PASS J05 BR-01 numbers count up by one; the refused tries used none; BR-15 a double click makes one item
PASS J44 BR-05 an item may keep a category that became inactive; a new item cannot choose it
PASS J06 BR-05 edit: new category sets a new keep-until date and one Edited line; date 31 days before registration refused
PASS J45 BR-04 the maximum fee is EUR 15.00 (wallet, 20 days)
PASS J07 BR-06 only fitting reports are offered (category, lost date)
PASS J08 UC-06 reserve, then cancel: both go back, history names the report
PASS J09 BR-08 hand over: receiver and document mandatory, no waiver for a clerk, fee EUR 3.00 at 8 days
PASS J10 BR-15 a hand-over whose reservation was cancelled meanwhile is refused, nothing is written
PASS J11 UC-07 hand over with a double click: one handover, fee kept, report Returned, history tells no receiver
PASS J12 BR-08 a valuable item is handed over only with a reservation
PASS J13 BR-08 waiver: supervisor only, reason mandatory, calculated fee kept, EUR 0.00 charged; no waiver at 7 days
PASS J14 BR-02 a supervisor must choose the desk
PASS J15 UC-08 send: own desk not offered, a desk is mandatory; in transit nobody at the sending desk can act
PASS J16 UC-08 the target desk sees it, confirms receipt twice (stale tab refused); the number stays; the old desk no longer sees it
PASS J17 BR-09 disposal: not on the keep-until date, not for a clerk, outcome mandatory; list oldest first
PASS J18 BR-09 a valuable item cannot be destroyed (Gold ring)
PASS J19 UC-03 search: case-insensitive in number, title, description, place; % and _ are plain characters; filters work together
PASS J20 BR-11 a clerk gets no desk filter, no categories page, no other desk by address
PASS J50 a user with little or no data gets empty states, not blank areas
PASS J51 BR-11 a clerk sees Open reports of others but cannot change them
PASS J52 Sign out ends the session: an address without a session shows the sign-in page
PASS J60 no errors in the browser console
journey: 36 of 36 steps passed in 87 s
```

## Run 2 after a --keep-data restart
```
PASS J40 UC-10 refusals: name unique (case), days 1 to 365, fee 0.00 to 15.00 with two decimals
PASS J41 UC-10 add a category, shown with two decimals
PASS J01 UC-01 name, role and desk in the top bar, Start active on first landing
PASS J30 BR-12 refusals: spaces, no category, future lost date; typed values stay
PASS J31 UC-05 register with a double click: one report, serial of four digits, newest first
PASS J42 BR-03 a new retention period leaves the keep-until date of existing items
PASS J32 BR-11 an agent sees only own reports, in the list, by search and by address
PASS J43 BR-08 a fee that changed meanwhile is shown again before anything is written
PASS J02 UC-01 every count opens a list with exactly that many rows (clerk, supervisor)
PASS J33 UC-05 correct a report
PASS J03 BR-02 refusals: blank title, no category, future date, no place; typed values stay
PASS J34 BR-12 withdraw asks first; a stale tab is refused; a withdrawn report is closed
PASS J04 BR-02 31 days back refused, 30 accepted; inactive category not offered
PASS J05 BR-01 numbers count up by one; the refused tries used none; BR-15 a double click makes one item
PASS J35 BR-11 an agent reads items of every desk without actions or handover, and opens only own reports
PASS J44 BR-05 an item may keep a category that became inactive; a new item cannot choose it
PASS J06 BR-05 edit: new category sets a new keep-until date and one Edited line; date 31 days before registration refused
PASS J45 BR-04 the maximum fee is EUR 15.00 (wallet, 20 days)
PASS J07 BR-06 only fitting reports are offered (category, lost date)
PASS J08 UC-06 reserve, then cancel: both go back, history names the report
PASS J09 BR-08 hand over: receiver and document mandatory, no waiver for a clerk, fee EUR 3.00 at 8 days
PASS J10 BR-15 a hand-over whose reservation was cancelled meanwhile is refused, nothing is written
PASS J11 UC-07 hand over with a double click: one handover, fee kept, report Returned, history tells no receiver
PASS J12 BR-08 a valuable item is handed over only with a reservation
PASS J13 BR-08 waiver: supervisor only, reason mandatory, calculated fee kept, EUR 0.00 charged; no waiver at 7 days
PASS J14 BR-02 a supervisor must choose the desk
PASS J15 UC-08 send: own desk not offered, a desk is mandatory; in transit nobody at the sending desk can act
PASS J16 UC-08 the target desk sees it, confirms receipt twice (stale tab refused); the number stays; the old desk no longer sees it
PASS J17 BR-09 disposal: not on the keep-until date, not for a clerk, outcome mandatory; list oldest first
PASS J18 BR-09 a valuable item cannot be destroyed (Gold ring)
PASS J19 UC-03 search: case-insensitive in number, title, description, place; % and _ are plain characters; filters work together
PASS J20 BR-11 a clerk gets no desk filter, no categories page, no other desk by address
PASS J50 a user with little or no data gets empty states, not blank areas
PASS J51 BR-11 a clerk sees Open reports of others but cannot change them
PASS J52 Sign out ends the session: an address without a session shows the sign-in page
PASS J60 no errors in the browser console
journey: 36 of 36 steps passed in 87 s
```

## Run broken control, one expected text changed
```
PASS J01 UC-01 name, role and desk in the top bar, Start active on first landing
PASS J02 UC-01 every count opens a list with exactly that many rows (clerk, supervisor)
FAIL J03 BR-02 refusals: blank title, no category, future date, no place; typed values stay: text not on the page: "The found date must be a Tuesday."
PASS J04 BR-02 31 days back refused, 30 accepted; inactive category not offered
PASS J05 BR-01 numbers count up by one; the refused tries used none; BR-15 a double click makes one item
PASS J06 BR-05 edit: new category sets a new keep-until date and one Edited line; date 31 days before registration refused
PASS J07 BR-06 only fitting reports are offered (category, lost date)
PASS J08 UC-06 reserve, then cancel: both go back, history names the report
PASS J09 BR-08 hand over: receiver and document mandatory, no waiver for a clerk, fee EUR 3.00 at 8 days
PASS J10 BR-15 a hand-over whose reservation was cancelled meanwhile is refused, nothing is written
PASS J11 UC-07 hand over with a double click: one handover, fee kept, report Returned, history tells no receiver
PASS J12 BR-08 a valuable item is handed over only with a reservation
PASS J13 BR-08 waiver: supervisor only, reason mandatory, calculated fee kept, EUR 0.00 charged; no waiver at 7 days
PASS J14 BR-02 a supervisor must choose the desk
PASS J15 UC-08 send: own desk not offered, a desk is mandatory; in transit nobody at the sending desk can act
PASS J16 UC-08 the target desk sees it, confirms receipt twice (stale tab refused); the number stays; the old desk no longer sees it
PASS J17 BR-09 disposal: not on the keep-until date, not for a clerk, outcome mandatory; list oldest first
PASS J18 BR-09 a valuable item cannot be destroyed (Gold ring)
PASS J19 UC-03 search: case-insensitive in number, title, description, place; % and _ are plain characters; filters work together
PASS J20 BR-11 a clerk gets no desk filter, no categories page, no other desk by address
PASS J60 no errors in the browser console
journey: 20 of 21 steps passed in 85 s
```
