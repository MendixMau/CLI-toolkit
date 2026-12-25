# Sealed checks: Lost & Found Desk (small)

# Part 1. How to test

- Start once with `run/start.sh` (fresh data) and run the checks **in the order given**: later checks use what earlier ones left behind, and each check names the records it needs. If a failed check left a record in another state, start fresh and redo only the steps that are needed, or register an equivalent record of your own.
- Do all checks on one UTC day. *T* is today in UTC, *YYYY* its year. All demo users sign in with the value of `DEMO_PW`.
- **Refused** means: the action is not offered at all, or it is offered and gives a visible message or field marking. In both cases nothing is saved. Both are a pass (SPEC section 4, last paragraph).
- Names of screens, fields and buttons are free, and so is the division over screens. Do not mark an app down for that.
- Judge each check PASS, FAIL or BLOCKED (could not be reached because of another defect; name it). Weights: **main** (main task), **rule** (rule or state), **access** (role or row), **edge** (double, stale, simultaneous, restart).
- For two users at once use two separate browser profiles.
- Item serials below assume the order given. If a serial is off only because you registered extra items, that is not a failure.

# Part 2. Use cases

Total use cases: **10**. Total checks: **27** (main 10, rule 10, access 4, edge 3).

| Use case | Checks |
|---|---|
| UC-01 Start with counts | S-01, S-02 |
| UC-02 Register a found item | S-07, S-08, S-09, S-25 |
| UC-03 Search and filter items | S-03, S-04 |
| UC-04 Correct an item | S-10, S-11 |
| UC-05 Loss reports | S-05, S-12, S-13, S-25 |
| UC-06 Reserve and cancel | S-14, S-15 |
| UC-07 Hand over | S-16, S-17, S-18, S-21, S-26 |
| UC-08 Move between desks | S-22 |
| UC-09 Dispose | S-19, S-20 |
| UC-10 Categories | S-23, S-24 |
| All | S-06 (roles), S-27 (restart) |

# Part 3. Checks

### S-01 Start counts for supervisor and clerk (main)
- **Users:** `super.adaeze`, `clerk.marit`. **Start:** fresh demo data, nothing changed.
- **Steps:** 1. Sign in as `super.adaeze`, read the five counts. 2. Follow the link of the count "past keep-until date". 3. Sign in as `clerk.marit`, read the five counts.
- **Expected:** Supervisor: Stored 6, Reserved 1, In transit 1, past keep-until 2, Open reports 3. The link leads to a list with exactly MIL-YYYY-0003 and HAR-YYYY-0004. Clerk Marit: Stored 3, Reserved 1, In transit to own desk 0, past keep-until 1, Open reports 3.
- **Tests:** SC-01, BR-11, README Demo data.

### S-02 Start counts follow row access (access)
- **Users:** `agent.ines`, `clerk.sanne`, `clerk.noor`. **Start:** as S-01.
- **Steps:** Sign in as each user and read the counts.
- **Expected:** Ines: 6, 1, 1, 2 and Open reports 1 (only R-0001). Sanne: 3, 0, 1 (MIL-YYYY-0005 on its way to Harbour Row), 1, 3. Noor: 0, 0, 0, 0 and Open reports 3.
- **Tests:** SC-01, BR-11.

### S-03 Search and filters (main)
- **User:** `super.adaeze`. **Start:** demo data.
- **Steps:** 1. In found items, search `UMBRELLA`. 2. Clear; search `harbour`. 3. Clear; search `tram` and set the filters state Stored and desk Harbour Row.
- **Expected:** 1. Exactly MIL-YYYY-0003 and MIL-YYYY-0004, with 0004 (found T-14) above 0003 (found T-15). 2. Exactly HAR-YYYY-0001 and HAR-YYYY-0004 (found place Harbour pier stop). 3. Exactly HAR-YYYY-0002 and HAR-YYYY-0003.
- **Tests:** SC-02.

### S-04 A clerk sees only items of the own desk (access)
- **Users:** `clerk.marit`, `clerk.sanne`. **Start:** demo data; MIL-YYYY-0005 In transit to Harbour Row.
- **Steps:** 1. As Marit, list all found items; open MIL-YYYY-0002 and, if the address in the browser identifies the item, copy it. 2. As Sanne, list all found items and search `tablet`. 3. As Sanne, open the copied address if there is one.
- **Expected:** 1. Marit sees exactly the five MIL items. 2. Sanne sees the five HAR items and MIL-YYYY-0005, nothing else; `tablet` gives no result. 3. Sanne does not get to see the item.
- **Tests:** BR-11.

### S-05 Who sees which loss report (access)
- **Users:** `agent.ines`, `agent.tobias`, `clerk.sanne`, `clerk.noor`, `super.piotr`. **Start:** demo data.
- **Steps:** As each user, list the loss reports without a state filter.
- **Expected:** Ines: R-0001, R-0002. Tobias: R-0003, R-0004, R-0005. Sanne: R-0001, R-0003, R-0004 and R-0006. Noor: R-0001, R-0003, R-0004. Piotr: all six.
- **Tests:** BR-11.

### S-06 What a role cannot do (access)
- **Users:** `agent.ines`, `clerk.marit`, positive control `super.adaeze`. **Start:** demo data.
- **Steps:** 1. As Ines, open MIL-YYYY-0001 and look for edit, reserve, send, hand over, dispose; look for a way to register a found item; open HAR-YYYY-0001. 2. As Marit, open MIL-YYYY-0003 and look for dispose; look for managing categories and the disposal list. 3. As Adaeze, look for the same three.
- **Expected:** 1. None of the actions can be done. The item and its history can be read. For HAR-YYYY-0001 no receiver, document or fee is shown. 2. Marit cannot dispose, cannot change categories, cannot open the disposal list. 3. Adaeze can reach all three (do not carry them out).
- **Tests:** section 2, BR-09, BR-11, SC-03, SC-08, SC-09.

### S-07 Register a found item (main)
- **User:** `clerk.marit`. **Start:** highest Millgate number is 0005.
- **Steps:** Register: title `Green cardigan`, category Clothing, found date T-3, found place `Tram 3`.
- **Expected:** Item MIL-YYYY-0006 exists, Stored, desk Millgate (Marit had no choice of another desk), keep-until date T+27, registered by Marit Dekens. The history has exactly one line `Registered` with user and time.
- **Tests:** BR-01, BR-02, BR-03, BR-14.

### S-08 Supervisor registers for a chosen desk; mandatory fields (rule)
- **User:** `super.adaeze`. **Start:** Quarry Lane has no items.
- **Steps:** 1. Fill in title `Lunch box`, category Bags, found date T, found place `Quarry stop`; leave the desk empty; save. 2. Choose Quarry Lane, empty the title, save. 3. Enter the title again and save.
- **Expected:** 1 and 2 are refused with an indication of what is missing, and what was typed is still there (or saving is not offered while a mandatory field is empty). 3. Item QRY-YYYY-0001, Stored, keep-until date T+60.
- **Tests:** BR-01, BR-02, section 3, section 4 last paragraph.

### S-09 Limits of the found date (rule)
- **User:** `clerk.marit`. **Start:** highest Millgate number is 0006.
- **Steps:** Register title `Old suitcase`, category Bags, found place `Depot`, with found date 1. T+1; 2. T-31; 3. T-30.
- **Expected:** 1 and 2 are refused. 3 is saved as Stored with keep-until date T+30 and number MIL-YYYY-0007 (the refused attempts used no number; a gap in the serial is a failure of this check).
- **Tests:** BR-01 (counts up by one), BR-02, BR-03.

### S-10 Correct an item (main)
- **User:** `clerk.joost` (a colleague at the same desk). **Start:** MIL-YYYY-0006 from S-07.
- **Steps:** Change the category to Bags and the title to `Green cardigan in bag`; save; open the item again.
- **Expected:** The changes are there, keep-until date is now T+57, the number is unchanged, the history has one extra line `Edited` by Joost Aldana on top.
- **Tests:** BR-03, BR-05, BR-14.

### S-11 No corrections outside Stored (rule)
- **Users:** `clerk.marit`, `super.adaeze`. **Start:** MIL-YYYY-0002 Reserved, HAR-YYYY-0001 Returned, HAR-YYYY-0005 Disposed.
- **Steps:** 1. As Marit, try to correct MIL-YYYY-0002. 2. As Adaeze, try to correct each of the three. 3. Positive control: as Adaeze, change the description of MIL-YYYY-0003.
- **Expected:** 1 and 2 refused for all. For the Returned and Disposed item no other action is possible either. 3 is saved.
- **Tests:** BR-05, BR-13, state table.

### S-12 Register and correct a loss report (main)
- **User:** `agent.ines`. **Start:** highest report number is R-0006.
- **Steps:** 1. Register a report: `Nils Aber`, `555 0107`, category Clothing, `Blue cap`, lost date T-1. 2. Change the contact to `555 0199`. 3. Try another report with lost date T+1.
- **Expected:** 1. R-0007, Open, registered by Ines Okafor, at the top of her list. 2. The new contact is saved. 3. Refused.
- **Tests:** section 3 Loss report, BR-12, SC-05.

### S-13 Loss reports change only while Open, and only by the right user (rule)
- **Users:** `agent.ines`, `clerk.marit`, `super.piotr`. **Start:** R-0002 Matched, R-0003 Open (registered by Tobias), R-0007 Open (by Ines).
- **Steps:** 1. As Ines, try to change and to withdraw R-0002. 2. As Marit, open R-0003 and try to change and to withdraw it. 3. As Piotr, change the description of R-0003 to `Red backpack with badge`. 4. As Ines, withdraw R-0007; answer the confirmation first with no, then repeat with yes. 5. Try to change R-0007.
- **Expected:** 1 and 2 refused. 3 saved. 4. After no it is still Open; after yes Withdrawn. 5 refused; it can still be read.
- **Tests:** BR-12, BR-13.

### S-14 Reserve and cancel (main)
- **User:** `clerk.marit`. **Start:** MIL-YYYY-0001 Stored, R-0001 Open.
- **Steps:** 1. Reserve MIL-YYYY-0001 for R-0001. 2. Look at item and report. 3. Cancel the reservation. 4. Look again. 5. Reserve it once more.
- **Expected:** 2. Item Reserved showing R-0001; report Matched. 4. Item Stored without report; report Open. 5. Reserved and Matched again. The history shows, newest first, Reserved, Reservation cancelled, Reserved, Registered, the first three with R-0001 in the detail.
- **Tests:** BR-06, BR-07, BR-14.

### S-15 Only fitting reports can be chosen (rule)
- **User:** `clerk.sanne`. **Start:** HAR-YYYY-0003 (Electronics, found T-4) Stored; R-0004 (Electronics, lost T-4) Open; R-0002 (Electronics) Matched.
- **Steps:** 1. Register `Phone`, Electronics, found T-5, found place `Tram 9`. 2. Start reserving `Phone`; look at the choices. 3. Start reserving HAR-YYYY-0003; look at the choices; reserve it for R-0004.
- **Expected:** 2. No report can be chosen (R-0004 was lost a day later than the item was found). 3. Exactly R-0004 can be chosen; no Matched report and no report of another category. The reservation succeeds (same day is allowed).
- **Tests:** BR-06, SC-03.

### S-16 Hand over a reserved item with a fee (main)
- **User:** `clerk.marit`. **Start:** MIL-YYYY-0001 (Clothing, found T-9) Reserved for R-0001 (after S-14).
- **Steps:** 1. Start the handover. 2. Try to confirm with an empty receiver. 3. Try to confirm without a document. 4. Receiver `Karl Forsgate`, Identity card, confirm. 5. Open item and report R-0001.
- **Expected:** 1. Receiver is prefilled with `Lena Forsgate`; d = 9 and fee EUR 3.00 are shown before confirming; the fee cannot be typed; no waiver for Marit. 2 and 3 refused. 5. Item Returned with receiver Karl Forsgate, Identity card, EUR 3.00, by Marit Dekens, with time; history line `Returned`; report R-0001 Returned.
- **Tests:** BR-04, BR-08, BR-14, state tables.

### S-17 Fee at the week limits (rule)
- **User:** `clerk.joost`. **Start:** any.
- **Steps:** Register three Clothing items, found place `Tram 5`: `Fee A` found T-7, `Fee B` found T-8, `Fee C` found T-15. Start the handover of each and read the fee without confirming.
- **Expected:** A: EUR 0.00. B: EUR 3.00. C: EUR 3.50. All three are still Stored afterwards.
- **Tests:** BR-04, BR-08.

### S-18 Waive a fee (rule)
- **User:** `super.piotr`. **Start:** `Fee B` from S-17, Stored, fee 3.00.
- **Steps:** 1. Hand over `Fee B` to `Ida Rook`, Passport, with the fee waived and no reason. 2. Enter the reason `Goodwill` and confirm.
- **Expected:** 1 refused. 2. Returned; fee calculated EUR 3.00, fee charged EUR 0.00, reason Goodwill.
- **Tests:** BR-08.

### S-19 Dispose of an overdue item (main)
- **User:** `super.adaeze`. **Start:** MIL-YYYY-0003 (keep-until T-1) and HAR-YYYY-0004 (keep-until T-10), both Stored.
- **Steps:** 1. Open the list of items due for disposal. 2. Dispose of MIL-YYYY-0003 with outcome Donated.
- **Expected:** 1. Exactly these two, HAR-YYYY-0004 first. 2. MIL-YYYY-0003 is Disposed, outcome Donated, date T, history line `Disposed` with Donated; it has left the list and the start count has gone down by one.
- **Tests:** BR-09, BR-14, SC-08, SC-01.

### S-20 When disposal is refused (rule)
- **User:** `super.adaeze`. **Start:** MIL-YYYY-0004 (keep-until T) Stored; HAR-YYYY-0004 (Wallets and jewellery) Stored.
- **Steps:** 1. Try to dispose of MIL-YYYY-0004. 2. Try to dispose of HAR-YYYY-0004 as Destroyed. Do not dispose of it in another way.
- **Expected:** 1. Refused: the keep-until date itself is not yet past. 2. Destroyed is refused or cannot be chosen, while Donated and Sold can. Both items are still Stored. (Positive control: S-19.)
- **Tests:** BR-09.

### S-21 Valuable items need a report; maximum fee (rule)
- **User:** `clerk.sanne`. **Start:** HAR-YYYY-0004 (Wallets and jewellery, found T-100) Stored, no report.
- **Steps:** 1. Try to hand it over. 2. Register a loss report: `Mira Stell`, `555 0108`, Wallets and jewellery, `Gold ring`, lost T-101. 3. Reserve the item for it. 4. Hand over to Mira Stell, Passport.
- **Expected:** 1. Refused. 4. Fee EUR 15.00 (not 21.50), item Returned.
- **Tests:** BR-04 maximum, BR-08.

### S-22 Move an item to another desk (main)
- **Users:** `clerk.sanne`, `clerk.marit`, `clerk.noor`. **Start:** MIL-YYYY-0005 In transit to Harbour Row; `Old suitcase` MIL-YYYY-0007 Stored at Millgate.
- **Steps:** 1. As Sanne, confirm receipt of MIL-YYYY-0005. 2. As Marit, look for MIL-YYYY-0005. 3. As Marit, send MIL-YYYY-0007 to Quarry Lane; then try to edit it, hand it over and confirm its receipt. 4. As Noor, find the item and confirm receipt.
- **Expected:** 1. Stored, desk Harbour Row, number still MIL-YYYY-0005, history line `Received`. 2. Marit does not see it any more. 3. In transit with target Quarry Lane, history line `Sent` naming Quarry Lane; Millgate itself cannot be chosen as target; the three attempts are refused; Marit still sees the item. 4. Noor sees it before receipt; afterwards Stored at Quarry Lane, and Marit no longer sees it.
- **Tests:** BR-01, BR-10, BR-11, BR-14.

### S-23 Manage categories (main)
- **Users:** `super.piotr`, `clerk.joost`. **Start:** Ski equipment is inactive.
- **Steps:** 1. As Piotr, add category `Toys`, retention 10, base fee 1.50, not valuable. 2. Try to add `UMBRELLAS`, retention 5, fee 1.00. 3. Try to save Toys with retention 0; then with retention 10 and base fee 15.01. 4. As Joost, register `Teddy bear`, Toys, found T, `Tram 6`; look whether Ski equipment can be chosen. 5. As Piotr, deactivate Toys. 6. As Joost, start registering another item and look for Toys; open `Teddy bear`.
- **Expected:** 1. Added and active. 2 and 3 refused. 4. Saved with keep-until date T+10; Ski equipment cannot be chosen. 6. Toys cannot be chosen; Teddy bear still has category Toys.
- **Tests:** section 3 Category, BR-02, BR-03, SC-09.

### S-24 New retention days leave existing items alone (rule)
- **Users:** `super.piotr`, `clerk.joost`. **Start:** MIL-YYYY-0004 (Umbrellas, keep-until T) Stored; Umbrellas has 14 days.
- **Steps:** 1. As Piotr, set the retention of Umbrellas to 20. 2. As Joost, look at MIL-YYYY-0004. 3. Register `Pink umbrella`, Umbrellas, found T, `Tram 2`.
- **Expected:** 2. Keep-until date is still T. 3. Keep-until date is T+20.
- **Tests:** BR-03.

### S-25 Double click on save (edge)
- **User:** `clerk.joost`. **Start:** any.
- **Steps:** 1. Fill in a new item `Double glove`, Clothing, found T, `Tram 8`; double-click the save button quickly. 2. Do the same with a loss report for `Double Test`, `555 0109`, Clothing, `Glove`, lost T.
- **Expected:** Exactly one item `Double glove` and one report for `Double Test`.
- **Tests:** BR-15.

### S-26 Two clerks hand over the same item (edge)
- **Users:** `clerk.marit`, `clerk.joost`, at the same time. **Start:** MIL-YYYY-0004 (Umbrellas, found T-14) Stored.
- **Steps:** 1. Both open the handover of MIL-YYYY-0004 and see EUR 1.50. 2. Marit confirms with receiver `First Person`, Passport. 3. Without reloading, Joost confirms with receiver `Second Person`, Passport.
- **Expected:** 3. Refused with a message that says the record has changed. The item has one handover, with First Person, and exactly one history line `Returned`.
- **Tests:** BR-15, BR-04, BR-14.

### S-27 Restart on existing data (edge)
- **Users:** `clerk.joost`, `super.adaeze`. **Start:** after the checks above.
- **Steps:** 1. Note the start counts of Adaeze. 2. `run/stop.sh`. 3. `run/start.sh --keep-data`. 4. Sign in as Adaeze; open MIL-YYYY-0004. 5. As Joost, register `After restart`, Clothing, found T, `Tram 1`.
- **Expected:** 3. Prints READY. 4. Same counts; the handover of First Person and the history are there; no demo record has been added twice. 5. The number is one higher than the highest Millgate number so far.
- **Tests:** README Run contract, BR-01.
