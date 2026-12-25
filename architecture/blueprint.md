# Architecture blueprint: Fernwater Blogs

One Mendix 11.18 app, built-in database, no integrations. Sources: the BRDs F001 to F013.

## Principles

1. **All writing goes through microflows.** No user role has create, change or delete rights on a persistent entity. A form edits an object that is not stored; the save microflow checks the right, validates everything, then stores. A refused action therefore leaves everything unchanged and the form keeps what was typed.
2. **One permission check.** `Weblogs.SUB_Weblog_Check(Weblog, NeededRole)` answers for the signed-in user: confirmed membership with a sufficient role, or site administrator. Every weblog page source and every weblog action calls it. Records are always looked up through the weblog of the screen.
3. **The reader gets view objects only.** Guests have no right on any persistent entity; the reader pages show texts made on the server (time zone, comment count, HTML without scripts).
4. **Times** are stored in UTC and shown in the time zone of the weblog where scope 5.8 says so, by two Java actions.
5. **Java only for what microflows cannot do**, listed with reasons in `docs/progress/DECISIONS.md`.

## Modules

| Module | Purpose | Depends on | Entities | Pages |
|---|---|---|---|---|
| [Platform](modules/Platform/definition.md) | Accounts, server settings, would-be-sent rows, shared Java helpers, the app layouts | — | 3 | 7 |
| [Weblogs](modules/Weblogs/definition.md) | A weblog and what an Admin sets up: members, settings, categories, blogroll, themes, pings, hit count | Platform | 12 | 19 |
| [Entries](modules/Entries/definition.md) | Writing: entries, tags, comments, media files | Weblogs, Platform | 7 | 11 |
| [Reader](modules/Reader/definition.md) | What everyone sees without an account, search, and the scheduled tasks page | Entries, Weblogs, Platform | 1 | 5 |
| [Planet](modules/Planet/definition.md) | Planet groups and subscriptions | Platform | 3 | 2 |
| [DemoData](modules/DemoData/definition.md) | Loads the demo data once into an empty database | Reader, Entries, Weblogs, Planet, Platform | 1 | 0 |

## Layers

```mermaid
flowchart TB
  subgraph Pages
    RD[Reader pages, no account]
    WR[Writing pages, side menu per weblog]
    AD[Server administration pages]
  end
  subgraph Logic
    CK[SUB_Weblog_Check: one permission check]
    ACT[ACT_ microflows: check, validate, store]
    DS[DS_ microflows: check, load view objects]
    TK[Scheduled events]
  end
  subgraph Data
    PE[(Persistent entities, read-only for users)]
    NP[Form and view objects, not stored]
  end
  WR --> DS --> CK
  WR --> ACT --> CK
  AD --> ACT
  RD --> DS
  ACT --> PE
  TK --> PE
  DS --> NP
  DS --> PE
```

## Wiring and build order

```mermaid
flowchart LR
  Weblogs --> Platform
  Entries --> Weblogs
  Entries --> Platform
  Reader --> Entries
  Reader --> Weblogs
  Reader --> Platform
  Planet --> Platform
  DemoData --> Reader
  DemoData --> Entries
  DemoData --> Weblogs
  DemoData --> Planet
  DemoData --> Platform
```

Build order: Platform, Weblogs, Entries, Reader, Planet, DemoData.

## States of an entry

```mermaid
stateDiagram-v2
  [*] --> Draft: save as draft
  [*] --> Pending: submit (Limited)
  [*] --> Published: post, time empty or at most 60 s ahead
  [*] --> Scheduled: post, time later
  Draft --> Pending: submit (Limited)
  Draft --> Published: post (Author, Admin)
  Draft --> Scheduled: post with later time
  Pending --> Published: post (Author, Admin)
  Pending --> Draft: save as draft
  Published --> Draft: save as draft
  Scheduled --> Published: task every minute
  Scheduled --> Draft: save as draft
```

No Mendix workflow: a review is one decision by any Author or Admin on the entry itself, with no task, deadline or path to model.

## Journeys over roles

See `design/process-map.html`: six processes with a lane per role (P2 write, review, publish; P3 read, comment, moderate; P4 invite, accept, resign).

## Roles and access

User roles: Guest (anonymous), Editor, Administrator (always together with Editor). Weblog roles Admin, Author, Limited live in `Weblogs.Membership`.

| Entity group | Guest | Editor | Administrator |
|---|---|---|---|
| Weblog, Category | none | name and handle of the weblog, name of the category: every confirmed member (XPath). Settings, banned words included, never leave the server as a record | read |
| Media file, media folder | none | read by a confirmed Author or Admin of the weblog, not by a Limited member | read |
| Blogroll folder | none | name only, by a confirmed Admin of the weblog | read |
| Links, templates, entries, comments, pings | none | none: the screens show view objects that microflows fill after the check of the weblog role | none (ping targets: read) |
| Account | none | read own record | read |
| SiteSettings, WouldBeSent, ping targets, planet | none | none | read |
| Shared theme | none | name | read |
| Form objects (one per form) | read and write on public forms | read and write own | read and write own |
| View objects (one per list or page) | read on public pages | read | read |
| Any create, change or delete of a persistent record | none | none, only through microflows | none, only through microflows |

The rules of one entity add up, so the widest one decides. `node tests/access.js` (T-137) asks for every stored record by its id as each role.

## Fit-gap

See [fit-gap.md](fit-gap.md).

## Volumes and quality

See [nfr.md](nfr.md).
