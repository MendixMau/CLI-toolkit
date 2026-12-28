# Unit test: a testflow that can fail

**Applies to:** any Mendix CLI project whose app runs (Mendix 11.18+, testflows). Tried on CLI 0.9.0-beta, 2026-12-28.
**Purpose:** which flow deserves a test, how to write one that goes red when the flow is wrong, and what the test leaves behind.

Whether and when a module gets unit tests is the project's test strategy (`testing-shape.md`). The form and the run
command are in `mendixcli-gotchas.md` ("Testflows are the unit rung"). Which inputs: `testing-shape.md` §3a.

## 1. Pick the flow, or say why not

| Worth a test | Not worth one |
|---|---|
| calculation, money, dates, rounding | a page or layout change: that owes a journey and a look |
| a mapping: captured answer in, one number out | a flow that only retrieves and shows |
| the logic behind a REST or Java call, split from the call itself | wiring: a test cannot see that no button calls the flow |
| a flow where a bug was fixed: the test pins the fix | anything that depends on who is signed in |

A testflow runs as the system: no current user and **no access rules**. *Failure (2026-12-28):* the mapping test of a
route list was green while the planner saw "Routes found: 2" above an empty list, because his role could not read the object
between the filter and the rows. Rights are proven by a journey as that role, never by a testflow.

## 2. Write it

1. Read the flow with `(microflow-view 'M.Flow)`. Note its decisions, and every effect: commit, delete, REST call, file,
   e-mail, log.
2. Split a REST call from the reading of its answer. The reading flow takes the body as a String, so the test needs no
   network (`rest-call-example.md`).
3. The expected value comes from a requirement, not from running the flow. No requirement: still write the test, and mark
   it `UNSPECIFIED` in the report.
4. One expected outcome per assert. Where several parts can break, make each give another number: `rows * 100 + total`
   read 202 when right.
5. A message on every assert, with the real value in it: `"Expected 202, got {1}"`.

An assert that compares an empty value ends as `error` ("should not be empty"), not as `failed`. Both are red.

**A flow that commits owes one check of the stored row.** Asserting the object the flow just changed proves nothing.
*Failure:* a flow set Status to Seen without a commit. `$Booking/Status = 'Seen'` passed; the stored row still said New.
Either retrieve in the testflow with the new value in the XPath (it counted 0), or read it after the run:

    (app-query "SELECT Status FROM Desk.Booking WHERE Reference = 'SEEN-1'")

## 3. Break it once

A test nobody has seen red is a claim. For each testflow, once:

1. Change one thing it should catch: another JSON path in the mapping, `>=` to `>`, the commit removed. `(save!)`.
2. `bin/warm-app.sh test <Module>` must go red **on the assert you expected**. Green: the test is blind, rewrite it. Red on
   another line: read why.
3. Undo the change, save, run again: green. Write `broken once: <what>` in the row's note.

## 4. What a test leaves behind

| Situation | Database afterwards | Tried |
|---|---|---|
| all asserts true | every commit **stays** in the warm app | yes: a test that counted 1 row counted 2 on its second run and failed |
| an assert is false, or an error nobody handles | rolled back: the committed row is gone | yes |
| a REST call was made before the failure | the other system **keeps** it: the row was gone here, the booking was there | yes |
| a file, e-mail, an autonumber, a queued task, a commit in a separate transaction | do not count on a rollback | NOT RUN |

So:

- Give created rows a value of their own per run, or start the test with a retrieve and a delete of its own leftovers. Never
  assert "exactly 1" on a key the previous run also wrote.
- Point a test that really calls out at a mock (`e2e-harness-base.md`, unhappy-path parts), never at a real system.
- An autonumber cannot be set when the test creates the object (CE0852). List a flow that depends on its value, such as a limit on
  the number, as skipped with that reason. (Earlier field builds; not tried again on this route, like the next line.)
- A start-up flow that calls a service nobody answers keeps the app from starting, so no test runs. Put the service's address on
  the mock, or a timeout on the call, before you blame the test.
- List the effects from step 1 that no rollback undoes, in the test's documentation.

**Stale variable.** After a called flow changes an object, a value copied into a variable before the call is still the old
one. Copy it again, or assert on the object.

## Done when

N of N flows picked in §1 have a testflow, each seen red once and green after; flows without one are listed with the reason;
the suite is green **twice in a row** on the same warm app (the second run finds the leftovers).

## Related

- `testing-shape.md`: lanes, inputs, the false-green list
- `mendixcli-gotchas.md`: testflow form, the stale app, the exit codes
