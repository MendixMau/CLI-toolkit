# REST Between Your Own Mendix Apps: one contract, an honest reader, a test ladder that stays cheap

**Applies to:** two or more Mendix apps that you build yourself and that read each other's data over REST. One app
publishes what it owns, another reads it and keeps a copy.
**Purpose:** what to decide before the first script, the reader's habits that keep a page honest about old data, and how
to test across apps without a full run of all of them on every change.

**Not this file:** the forms, as two apps that ran → `multi-app-example.md`. Mapping and page mechanics →
`rest-integration-first-time-right.md`, `rest-call-example.md`. Where a password or address comes from →
`learned-constants-and-secrets.md`. Who owns which app → `multi-app-system.md`. OData and external entities →
`mendix-service-seam.md`. Forms: server skill `mendix-integrations`.

**Evidence.** SHOWN = ran on Mendix CLI 0.9.0-beta, Mendix 11.18, 2026-12-28 (one record, one reader). FIELD = one of 26
recorded failures of three earlier apps with nine published APIs, built with another CLI on Mendix 11.15; the number is
its row in `rest-between-mendix-apps-register.md`. NOT SHOWN = has not run on the Mendix CLI yet. Names are placeholders.

## 1. Before the first script: write the contract once

One OpenAPI file (JSON) per API version, in the system folder (`multi-app-system.md` §1). Both apps' JSON structures are
made from it with `bin/contract-check.sh form`, never typed twice (SHOWN). Nothing is built until both sides agree on:

| Decision | Default | Why |
|---|---|---|
| **Pull or push** | Pull: each app publishes what it owns, the others read | No outbox, no retry queue, no way in for writes; an app that is down is simply not read. Push needs all three |
| **Versioned path** | `rest/<api>/v1`; every body carries `contractVersion` | Only added fields inside a version, the rest is `/v2` beside it (`multi-app-release.md` §2) |
| **Key and record version** | One key per record, a whole number that goes up by 1 on **every** change of a published field | Repeats, overlaps and a restored backup all end in the same state |
| **Pages** | An opaque `nextCursor`, `null` on the last page; order by `updatedAt`, then key | Stable when rows are added. A row with an empty `updatedAt` never matches a cursor (20). NOT SHOWN |
| **Only what changed** | `since=<ISO time>`, the last processed time minus 2 minutes | Safe only because of the record version. NOT SHOWN |
| **Correlation** | The reader sends `X-Correlation-Id`, the publisher returns it in header and error body, both log it | One id to search in two logs. NOT SHOWN |
| **Errors** | `{"code": "not_found", "message": "…"}`; 401 sign-in, 403 known but not allowed, 404 unknown key, 422 bad parameter | One shape to read. 401 and 404 SHOWN |
| **Sign-in** | One service account per direction, `<reader>-reader`, Basic; HTTPS outside development | `multi-app-system.md` §5 |
| **Owner of each fact** | A table: fact, owning app. A reader stores a copy with an "as of" time and never works out its own version | Rules 13 and 14 below |
| **Dates** | ISO with time zone | The reader's structure made a DateTime of the sample and the mapping stored it (SHOWN). A date without a zone can land a day early (`mendix-service-seam.md` P9) |

## 2. Building it

### The publisher

1. **The service itself checks the sign-in**: `(authentication basic)` and `(roles <Module>.Reader)`, plus `allow!` on the
   operation's microflow (SHOWN: none 401, wrong 401, right 200). Then prove it on the running app. *Failure (3):* an
   earlier service ignored its sign-in setting, and only a call without credentials showed it.
2. **A String query parameter that is not sent may arrive as `''`.** Test `$p != empty and trim($p) != ''`. *Failure (1):*
   22 of 29 tests failed on it. NOT SHOWN here.
3. **Some errors never reach your microflow.** Broken percent-encoding in the path answered 400 from the runtime (SHOWN);
   in a query parameter an earlier version answered 560 (4). Put what you measure in the contract, so the stand-in
   answers the same.
4. **Every change of a published field raises the record version and `changedAt`.** List the published fields and check
   each flow that writes one. *Failure (11):* a version fixed at 1 and a `since` filter on the order date let the reader
   skip a cancellation for good.
5. **An empty field is left out of the answer** by an export mapping, unless its setting says otherwise. A field that may
   be empty is absent for the reader, and `contract-check live` reports it as missing. Decide it per field.
6. **`contractVersion` and `generatedAt` in every body**; signs and units as in the contract's example (19).
7. **The after-startup flow makes the service account** from a constant with an empty default, and says so in the log when
   it stays closed (SHOWN).

### The reader

8. **One feed row per API read**: last success, the source's time of that answer, last error and its time, sign-in
   refused, status text.
9. **Handle the call's error without rollback and read `$latestHttpResponse`.** Empty = not reachable; else its status
   code (both SHOWN: "not reachable", "answered 401"). *Failure (8):* the handler logged a 401 as 0 and rolled the feed
   row back. A 401 means stop until someone changes the password; anything else may be tried again.
10. **`''` is not `empty`.** *Failure (10):* the error was cleared to `''`, the banner asked `!= empty`, and every healthy
    feed said "unreachable". Clear with `empty` and test both.
11. **Say how old the data is, in the source's time**: "Orders as of 2026-12-28 18:39:01, orders app not reachable", and
    keep the last good rows (SHOWN). Before the first good read: "Never read", not 0. Older than 3 times the reading
    interval = stale, worked out on the page. The status comes from the real call, never from a separate probe. *Failure
    (16):* a card said "Reachable" from a probe of three days ago while every call that day failed.
12. **Ignore a version you already have.** Test it as a testflow without the network: first, repeat, newer, late older one
    (SHOWN, one flow).
13. **Never invent the owner's fact.** *Failure (14):* a failed read filled in "Approved, now" while the owner had the order
    Open. Show "never read" instead.
14. **Do not count or work out again what the owner knows.** *Failure (15):* 5 support cases in one app, 6 in the other, for
    the same order. Read the number from the owner.
15. **Remove rows only after a complete, good read** of all pages; a failed or partial read keeps what is there (6).
16. **Keep a full read behind a button.** A cursor can skip a record (11); the full read repairs it.
17. **A check done once needs a second try.** *Failure (18):* it ran at the moment the other app was down, and the page
    said "not reachable" for three days.
18. **Size the columns from real data.** The example had 30 characters, the live feed sent 40 (9).
19. **A structure that knows a field the answer lacks gives an empty value, not an error** (SHOWN: the publisher renamed
    `customer`, the reader reported success and emptied it). Check the fields you cannot do without after the import, and
    run `contract-check`.

## 3. Testing across apps: the ladder

Climb from cheap to dear; a step pays only when the one below is clean.

| Step | What it proves | How |
|---|---|---|
| **1. Publisher alone** | Filters, limits, pages, 404 and 422, the version rule | Testflows on the operation's own microflows (`unit-test.md`, `bin/warm-app.sh test`) |
| **1b. Reader's logic alone** | Version rule, removal, "never read" and "as of", `''` and `empty` | A testflow that builds the message object and calls the storing flow; no network. It does not roll back: delete the test row at its end |
| **2. Reader against a stand-in** | Sign-in, pages, every way to fail, a repeat | A small local server with the contract's example, and a mode for each bad answer: `partial` (page 2 fails), `invalid` (not the contract's JSON), `version` (another `contractVersion`), `cursor-cycle` (a `nextCursor` that comes back: the reader must stop). Faults of the line from `bin/link-proxy.js` between the two (`down`, `refuse`, `reply-lost`). Point the address constant at it for this run only |
| **3. Contract against both apps and the live answer** | That files, models and stand-in still say the same | `bin/contract-check.sh check`, then `live` against the publisher **and** against the stand-in |
| **4. Real address per app** | Sign-in and routing | `curl` per API: none, wrong, each reader, unknown key. Read the body too, not only the status. Every paged API: `limit=1`, then its `nextCursor`: another record, no error |
| **5. Same key, every app** | One record has one status, version and count everywhere | For a fixed list of keys: `(app-query "SELECT …")` in owner and readers, one table, x of y equal. *Failure:* nobody ran this step, and a person found 14 and 15 by eye |
| **6. Journeys across apps** | The few flows that need both: publish, read, act, read back; one app down, then up again | Browser, each app on its own host name. Seldom |

Steps 1b, 3, 4 and 5 ran here by hand on one record, and the "app down" part of 6. Step 2 has not run on the Mendix CLI.

**When.** A change to an API or a reader: 1 or 1b for the app you touched, 2 for that reader, `contract-check check`. End
of a slice: 1 to 4 for the apps you touched. A release or a changed contract: all six.

**Keeping it cheap and true**

- **A missing upstream is SKIPPED, not passed.** Read every verdict: one wrapper read only the first (25).
- **Reset the stand-in first and name its port.** An old process on the port served two old records and failed a count (12).
- **Seed what later tests need outside a test**, and delete by exact key, not by prefix: a prefix also took demo data (2).
- **The order of journeys can matter** when one resets what the next needs (26). Let each make its own state.
- **A script that starts both apps waits for each.** `(start-app!)` may answer `in-progress`; the next call then waits and
  does not run its own forms ("send it again"). *Failure (SHOWN):* a read was taken for done that had never run.

## 4. Done for one API

| Check | Show |
|---|---|
| Contract file agreed by both sides | its path |
| Steps 1 and 1b | passed of all |
| Step 2, every fault | passed of all, faults listed |
| Step 3 | the last line of `check` with its exit code, `live` x of y |
| Step 4 | the table of status codes |
| "As of", stale and "never read" on the page | a picture of each, as a real user role |
| Owner of each fact | the table |

A step not run says `NOT RUN` and why.
