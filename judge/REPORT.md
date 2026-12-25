# SafePlate: judge report

Start 2026-12-24 23:12 UTC, end 2026-12-25 00:11 UTC. This replaces the interim report.

**Verdict: accepted** (0 serious, 1 medium, 57 of 57 checks passed).

## Score sheet

| | |
|---|---|
| Serious / medium / minor | 0 / 1 / 5 |
| Checks | 57 passed of 57, 0 not run |
| Use cases right | 25 of 25 |
| Integration | 9: every outcome of the contract, retries with one request id, duplicates and a restart of the laboratory are handled and visible; nothing shows while the app waits (F-02) |
| Security | 9: roles and rows are enforced on the server, also for replayed calls; no secret found in the bundle. One point off because this was a sample of calls, not all |
| Look and ease of use | 8: clear state and next step everywhere, good at 390 and 1280; cramped on the inspector's tablet (F-03), refresh loses the place (F-04) |
| Model quality | 8: clear modules, folders and names, rules in shared microflows; no documentation on any microflow and template leftovers (F-06) |

## Checks

Group A (C-01 to C-09), B (C-10 to C-22), C (C-23 to C-40), D (C-41 to C-52), E (C-53 to C-57): all PASS.

Groups A to C ran on 24 December, D and E on 25 December, each of A to D on a fresh database. Steps repeated because the
test script, not the app, was at fault:
- C-33: the script went on before the time limit had passed. Repeated on a new sample.
- C-55 from step 2, and C-56 step 4: the team lead's session was not signed in. Repeated with a confirmed sign-in.

C-09: addresses do not identify records, so step 3 decides, as the check says.

## Faults

**F-01, medium. Reasons accept ten times the allowed length.**
- Role: team lead; by the model also inspector, legal officer and administrator.
- Steps: open a Planned inspection, Cancel inspection, enter a reason of 250 characters, Confirm.
- Seen: saved. The microflows `ACT_Reason_Confirm` and `ACT_PenaltyReason_Confirm` refuse only above 2000.
- Expected: at most 200. SPEC section 3: texts have at most 200 characters unless marked L; the cancellation, return and
  rejection reasons are not marked. `RUN.md` admits it.
- Medium because a stated limit is not applied; no money, state or access is touched. Checks failed: none.

**F-02, minor. No sign that the app waits for the laboratory.**
- Role: inspector. Steps: mock in mode slow, hand in a sample.
- Seen: 0.6 s after the press the page looks unchanged, still `New` with Hand in shown; the outcome came after 5.2 s.
- Expected: the time is within BR-29, but the user should see that something happens. Checks failed: none.

**F-03, minor. The checklist is cramped on a tablet held upright.**
- Role: inspector. Steps: open an In progress inspection at 768 wide.
- Seen: the open menu takes about a third of the width; question texts break after two to four words
  (`shots/inspector-inspections_I-0007-768.png`).
- Expected: README, design answers: inspectors use 768 to 1024 wide, and this is the screen to impress. The page has a
  button to close the menu. Checks failed: none.

**F-04, minor. Refreshing a record page goes back to the list.**
- Role: team lead; records have no address of their own. Steps: open I-0004, refresh.
- Seen: the list of inspections. Expected: the same record; BR-29 counts on refreshing to see an outcome.
  Checks failed: none.

**F-05, minor. Button order differs between the reason windows.**
- Role: legal officer against the other roles. Seen: returning a penalty shows Cancel, Confirm; the other reason windows
  that were opened show Confirm, Cancel. Checks failed: none.

**F-06, minor. Handover gaps in the model.**
- Seen: none of the 164 microflows of the three app modules has documentation; `MyFirstModule` and `FeedbackModule`
  from the template are still there. Checks failed: none.

## Beyond the checks

- **Direct access (`/xas/`).** Seven users asked for the object ids an auditor had seen; each got only rows of the own
  scope. Seventeen operations were replayed by users who may not do them, or in a state that does not allow them:
  refused, empty, or a form without its record. The replayed actions had all been carried out by a user who may.
  Uploading files and every single operation were not tried.
- **Restart with `--keep-data`:** done twice, once without a laboratory. The second time figures, penalty P-0004 and the
  number of audit lines were compared and equal.
- **Simultaneous and stale use:** two leads planning the same establishment at once gave one inspection; stale settings and
  a stale question were refused.
- **Clock:** the automatic synchronisation ran at 00:10 by itself. The daily run at 02:00 was not awaited.
- **Limits of the free pass:** withdrawing a penalty, cancelling a draft penalty and refusing an extension with a reason
  were not carried out.
- **Six sessions at a time** is the trial licence, stated in `RUN.md`; not counted as a fault.
- **Screenshots** in `shots/` show most pages at 1280 and 390, and the inspector's also at 768. Most pop-up windows and the
  sign-in page are not among them.
