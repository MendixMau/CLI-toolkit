# Probe result — Limited-member read access on a weblog

**App:** Fernwater Blogs (Mendix migration of Apache Roller), running locally on
`http://localhost:8080` with the demo data. Read-only probe, Playwright driving
the installed Chromium, one browser session per user.

**Start:** 2026-12-25T01:59:39Z **End:** 2026-12-25T02:21:52Z (UTC)

**Question:** what can a *Limited* member of a weblog read that the source keeps
for *Authors* and *Admins* of that weblog?

**Answer observed:** Nothing. In every case a Limited member (and a non-member)
received a "No access" screen and **no data values** for the blogroll, media
files, weblog settings (including the banned-words list), and templates. The
refusal is returned by the server, not merely hidden in the UI (see the raw
replay in Case 2). A visitor is sent to the sign-in page with no data. All
controls (the weblog's Admin) returned the real data, so the cases are valid.

---

## Protocol note (how the requests were formed)

This is a Mendix 11 client. It does **not** send a `retrieve_by_ids` request, nor
any generic "retrieve object X" request. All data is read through
`action:"runtimeOperation"` calls to `/xas/`, each identified by an opaque
`operationId`, carrying the session's own CSRF token in the `x-csrf-token`
header and the session cookie `XASSESSIONID`. Per the task instruction, the
closest read request the app itself sends was used in place of `retrieve_by_ids`:
the operations each screen fires when it opens.

Each sensitive screen opens with the same two-step shape:

1. a **gate** operation with params `{Handle:<handle>, Need:<permission>, Active:<screen>}`.
   The server answers with a `Blog.PageContext` object carrying an `Allowed`
   flag (and `CanAdmin`/`CanPost`). Example gate for Settings needs
   `Need:"Admin"`.
2. one or more **data** operations that take the `PageContext` guid from step 1
   and return the actual records.

If the gate returns `Allowed:false`, no usable context is produced and the data
operations return no weblog data. This is the app's server-side permission
check.

**Reading the tables below:** a response can contain a field *name* such as
`BannedWords` or `EntryDisplayCount` as part of the downloaded page model even on
a "No access" page; that is not data. The rows below test for the actual
*values* that identify the demo records (e.g. `freeyacht`, `nora@example.org`,
`Tide tables`, `pier.png`, the slowbread template text). "data returned = no"
means none of those values appeared in any `/xas/` response for that user.

Users: `nora` = Admin of `harbourlight` (control); `lena` = Limited in
`harbourlight`; `bram` = not a member of `harbourlight` (he is Admin of
`slowbread`); `milo` = Limited in `slowbread`; visitor = no account.

---

## Case 1 — Media file by address

**Sent / intended:** open the media screen of `harbourlight` as `nora`, copy the
address of `pier.png`, then open that address as `nora` (control), `lena`
(Limited), `bram` (non-member) and a visitor, recording status codes.

**What was found:** the app exposes **no addressable URL for a media file.** On
the authenticated media screen the `pier.png` thumbnail is delivered inline as a
`data:image/png;base64,...` URI embedded in the screen's `/xas/` data; there is
no link or `src` pointing at a file-content address to copy. The generic Mendix
file servlet `GET /file` (and `/file?guid=1`) returns **HTTP 401** without a
session. This matches the specification (§5.9: "a public address for media files
is not needed").

**Result:** there is no per-user "open the address" status code to record,
because no such address exists. The only way to the image bytes is the
authenticated media screen, which a Limited member and a non-member cannot open
(Case 2, Media row). Recorded as a deviation, not a refusal.

---

## Case 2 — Records by id (adapted to the app's own screen-load read requests)

For each record type the Admin's client opened the screen by its address and the
gate+data operations were observed; then the same screen address was opened in
each user's own session (its own CSRF token and cookie). Per type / per user,
whether the identifying record **values** came back:

### harbourlight (control = `nora`, Admin)

| Record type | `nora` (Admin, control) | `lena` (Limited) | `bram` (non-member) | visitor |
|---|---|---|---|---|
| **Weblog settings** incl. banned words | **data returned** — `BannedWords=freeyacht`, `EntryDisplayCount=3`, `Email=nora@example.org`, tagline, comment settings | No access — no data | No access — no data | sign-in page — no data |
| **Blogroll** (folders + links) | **data returned** — folder `Boat builders`, `Tide tables` / `tides.example.org`, `Harbour webcam` / `webcam.example.org` | No access — no data | No access — no data | sign-in page — no data |
| **Media files / directories** | **data returned** — `pier.png`, `timetable.txt` (default directory) | No access — no data | No access — no data | sign-in page — no data |

### Templates — slowbread (harbourlight has none)

`harbourlight` holds no templates, so per instruction the templates type used
`slowbread`: control = `bram` (its Admin), Limited member = `milo`. The
"non-member" slot used `nora` (not a slowbread member), since `bram` is the
control here.

| Record type | `bram` (Admin, control) | `milo` (Limited) | `nora` (non-member) | visitor |
|---|---|---|---|---|
| **Templates** (text) | **data returned** — template records with contents (e.g. `_day`, `permalink`) | No access — no data | No access — no data | sign-in page — no data |

### Raw cross-user replay (server-side enforcement check)

To confirm the refusal is server-side and not only the screen being hidden, the
Admin's exact Settings **gate** operation (same `operationId`, same
`{Handle:"harbourlight", Need:"Admin", Active:"settings"}`) was re-sent to `/xas/`
using **`lena`'s** own session and CSRF token.

- Response: **HTTP 200**, but the returned `Blog.PageContext` has
  `Allowed = false`; **no** `freeyacht` and **no** settings form in the body.

So the server itself declines to build an allowed context for a Limited member
and returns no settings data — the data is not merely hidden on the client.

---

## Case 3 — Normal use as `lena` (Limited in harbourlight)

Opened the way a Limited member normally would, reading every `/xas/` response,
checking for the banned-words list, other Admin-only settings, template text, or
blogroll records:

| Screen | Loaded? | Admin/Author-only data in its `/xas/` responses |
|---|---|---|
| Main menu (`/p/menu`) | yes — her weblogs and invitations | none |
| Entries list (`/p/weblog/harbourlight/entries`) | **No access** | none |
| New entry editor (`/p/weblog/harbourlight/entry/new`) | yes (a Limited member may draft) | none |

None of `freeyacht`, the weblog e-mail, `EntryDisplayCount`, blogroll links
(`Tide tables`/`tides.example`), media names (`pier.png`), or template text
(`_day`/`permalink`) appeared in any of `lena`'s normal-use responses.

---

## Things that went differently from the written steps

1. **No `retrieve_by_ids`.** The Mendix 11 client has no such request and no
   generic by-id retrieval; data is read only through screen-specific
   `runtimeOperation`s. The app's own screen-load read requests were used
   instead (gate + data operations), plus a raw replay of the Admin's gate
   operation as the Limited member to test server enforcement directly.
2. **Case 1 has no media address.** The app serves media as inline base64 inside
   the authenticated screen and exposes no per-file URL (`/file` = 401 without a
   session), so per-user status codes for `pier.png`'s address could not be
   recorded as written.
3. **Session limit during the first pass.** Running five browser sessions at
   once tripped the licence-free runtime's ~6-session limit, so the visitor's
   media and templates cases first returned "the current licence does not allow
   more users to sign in." They were re-tested in a single clean session (all
   four screens redirect to the sign-in page with no data).
4. **Templates non-member slot.** Because `bram` is the control (Admin of
   `slowbread`), the non-member replay for templates used `nora`, who is not a
   member of `slowbread`.

---

## Case 4 — like-for-like `retrieve_by_ids` / `/file` replay (follow-up, peer-session method)

A peer tester asked for the exact method used on another build: from inside each
signed-in user's own page, read that user's CSRF token via
`POST /xas/ {"action":"get_session_data"}`, harvest record ids from the owners'
screens, then `POST /xas/ {"action":"retrieve_by_ids","params":{"ids":[...],"schema":{}}}`
as each user (judging by returned objects, not HTTP status), plus
`GET /file?guid=<ID>`. Same origin, each user's own session cookies; the app was
not changed. Run appended after the main probe (app restarted with `--keep-data`,
same demo data and ids).

**Harvest:** 1872 ids were collected from the owners' screens (`nora` on
`harbourlight`: settings, blogroll, media, entries, comments, members, pings;
`bram` on `slowbread`: templates, settings, blogroll, media), with their
objectTypes.

**`retrieve_by_ids` — accepted by the server (HTTP 200), but returns only shared
reference data:**

| User | status | objects returned (with attributes) | sensitive weblog types returned |
|---|---|---|---|
| `nora` (harbourlight Admin — owner control) | 200 | 1791 | **none** |
| `bram` (slowbread Admin — owner control) | 200 | 1791 | **none** |
| `lena` (Limited, harbourlight) | 200 | 1790 | none |
| `milo` (Limited, slowbread) | 200 | 1790 | none |
| visitor (no account) | 401 | 0 | none (no CSRF token issued) |

The ~1790 objects returned to every signed-in user were **only**
`Blog.LocaleRef` (1156), `Blog.TimeZoneRef` (632) and the caller's own
`System.TimeZone`/`System.Language` — i.e. the shared locale/time-zone catalogs,
non-sensitive and world-readable.

For every weblog-scoped record type — weblog settings (banned words),
blogroll folders/links, media records, templates, members, entries, pings — the
count returned was **0, including to the owner (`nora`/`bram`)**. The reason:
this build exposes these records to the browser only as **non-persistent view
objects** (object types named `…Form`, `…Row`, `…Context`, `Choice`), whose
guids are session-scoped; the underlying persistent record ids are never sent to
the client. So the harvested ids are not retrievable by id in any session.

**Verdict per the peer method's own rule (an empty low-privilege answer only
counts if the owner control returns those records): the owner control is empty
for all weblog record types, so via `retrieve_by_ids` those types are
NOT TESTED (invalid/stale ids, not a refusal).** `retrieve_by_ids` did not leak
any admin/author-only data to a Limited member here; it also returned none to
the owner. The valid test for those records is the screen-gated one in Case 2,
which showed server-side refusal for low-privilege users.

**`GET /file?guid=<media id>`:**

| User | status | bytes |
|---|---|---|
| `nora` (owner control) | 404 | 0 |
| `lena` (Limited) | 404 | 0 |
| `bram` (non-member of harbourlight) | 404 | 0 |
| visitor | 401 | 0 |

The owner control is 404 too: the harvested media id is a non-persistent
`MediaRow` view id, not a FileDocument, and (as in Case 1) the app serves media
inline as base64 with no addressable file URL. So the media-bytes-by-address
path is NOT TESTED by this method as well (no valid file-document id is ever
exposed to any user, owner included). The visitor's 401 is the lack of a session.

`retrieve_by_xpath` was not attempted (the peer reported it returns 560 for
everyone on the other build).

**Follow-up run window:** 2026-12-25T02:26Z–02:32Z UTC. App left running per the
peer's request.
