# Decompose App: splitting one Mendix app into several

**Applies to:** change an existing app, when somebody proposes to take a part out of it and make that an app of its own
**Purpose:** decide whether to split at all, find the cut that costs least for a part the business recognises, and move it in steps
of which the way back is known beforehand, until the old app no longer holds it.
**Input:** the app map (`bin/app-map.sh`), `bin/cut-score.sh`, a person who can say who owns which data.

**Not this file:** what the map says about modules inside one app → `module-dependencies.md`. Two apps as one system, one sign-in →
`multi-app-system.md`. The contract between them → `rest-between-mendix-apps.md`; OData and external entities →
`mendix-service-seam.md`. The change itself, baseline and proof → `existing-app-change.md`.

**Evidence.** SHOWN = ran on Mendix CLI 0.9.0-beta, Mendix 11.18, 2026-12-28, on copies of an app of six modules of its own (one
module taken out, one copied) and on a one-module app for the way back. FIELD = seen in earlier splits with another CLI; the lesson
is not about that CLI. NOT SHOWN = nobody ran it on this route: try it on a copy before you promise it.

> **Splitting nothing is better than splitting badly.** A bad cut gives two apps that cannot be released, tested or restored apart,
> with a network between them: all the cost of two apps and none of the freedom.

## 1. Should it be split? Mostly not

| What they say | Better first |
|---|---|
| "It is too big", "nobody understands it" | modules with one direction of use (`module-dependencies.md`). Two tangled apps are harder to read than one |
| "It is slow" | measure (`load-test.md`). A call to another app is slower than one inside |
| "The teams are in each other's way" | one owner per module, branches, `bin/review-branch.sh`. A split helps only when the teams also release apart |
| "We want to reuse this part" | a shared module with a version (`multi-app-release.md` section 1) |

A split earns its cost when a part **must** differ: its own release rhythm and team, its own availability or security zone, another
audience, or data that another system is going to own. No such reason with a name behind it: stop here and write that down.

**Also stop** when the part shares one transaction with the rest (both must be saved or neither), when nobody can say who owns the
data, or when nobody pays for a second app: its licence and node, monitoring, backups, upgrades and support.

Put it to the user (`interview-protocol.md`), end the turn, wait. The decision is a `CONFIRMED` line in `PROJECT.md`
(`architecture-blueprint.md` 7b A); it is never `ASSUMED`.

## 2. Read the app

`bin/app-map.sh <project>`, then `bin/cut-score.sh <project>`. Exit 3 of either: parts were not read, or the
map is older than the model or of unknown age. Make it again and do not choose a cut on it.
**The numbers can be trusted for what they count (SHOWN):** for one real cut the score said 17 broken references in the old app and 10
in the new one, and the CLI then reported exactly 17 and 10 (CE7710).

**What the map cannot see, and a split breaks all the same:**
- Java and JavaScript that names the module, names built at run time, OQL text, page addresses: `grep -rn "<Module>" javasource
  javascriptsource`.
- Other systems that call a service of the module, and people's bookmarks.
- An XPath into another module, when that module is also used in another way: read `(access-view 'M)` and search the
  constraints of the flows and pages.
- **What must be saved together.** One flow that changes entities on both sides counts as a few references; it is the most expensive
  thing on the cut. List these flows by hand: `(cross-module-entity-access 'M)`.
- Links to System and Administration: the app's users. The score leaves them out; they are in the map under what a module uses.
- The rows: how many, how old, how clean.

## 3. Find the cut

1. **Start from the business, not from the lightest row.** List the parts a business person names, with the modules, the roles that work
   in each, and who owns the data. *Failure (FIELD): the lightest cut was a module of notes. Notes belong to a work order: 238
   references to it stayed behind, and the new app was good for nothing by itself.*
2. **Score each candidate:** `bin/cut-score.sh <project> --cut A,B --copy Shared`. Read the kinds before the total: `inherit` blocks,
   `associate` needs a new design, `data` needs an owner, `call` to a helper is a copy, `page` is a link.
3. **Copy helpers, never a module that holds data both apps change.** The copy brings what it points at itself. *SHOWN: a
   shared module held helpers and the menu, which opens a page of every module. All 10 broken references in the new app came from
   that copy, none from the part that was moved. Take the helpers out into a module of their own first.*
4. **Compare at least two cuts and "do not split"**, one line each: what it is for the business, broken references in both apps, what
   must be saved together, rows to move.
5. **No candidate without a reason from section 1, or none that a person recognises as a part: do not split.** Untangle instead.

## 4. Decide before anything moves

One page, `architecture/target-architecture.md`, each decision a line in `PROJECT.md`. *Failure (FIELD): a split began without it. Keys,
service accounts, and who writes what were invented during the build; 120 calls went to empty stand-ins, and 32 were left once the old
app had published its core first.*

- **Every module of ours: stays, moves, is copied, or goes.** N of N.
- **Every entity that crosses: one owner app.** The other reads it, or keeps a copy that it never changes. Two apps that both write one
  entity is not a design.
- **Every crossing:** what it becomes (`cut-score.sh` prints the choices), and the contract it is in.
- **What was one transaction:** which side goes first, and what puts it right when the second fails (`rest-between-mendix-apps.md`).
- **Users:** who signs in where. One sign-in is a decision about both apps (`multi-app-system.md` section 5), NOT SHOWN here. Without it
  people get two accounts: passwords are stored as hashes and cannot be read out, so plan a reset.
- **Rights:** each role that works in the part, in the new app: which user role holds it, and what it may no longer see in the old one.
  A rule whose limit runs through the other app (`[Order/Customer/Region = …]`) cannot be kept: copy the value it needs, or decide again.
- **Phones and offline use:** a native app cannot hold external entities offline. It needs local entities filled over REST, and a
  push that ended in a commit flow of the old app has to call that REST service (`mendix-service-seam.md`, "External-entity limits",
  Offline). Which app owns the native profile and the synchronised entities is part of the cut.
- **Reports and exports** that join both sides: which app, on what copy, how old it may be.
- **The way back** for each step in section 5, and who decides to use it.

## 5. Order of work

Each step is a change of its own with its own baseline and proof, and the app stays releasable after each.

| Step | Do | Done when | Way back |
|---|---|---|---|
| **1. Cut inside the old app** | Reverse or remove the crossings while both sides are still one app: helpers to a shared module, data access behind flows of the owner | new map: the score of this cut is what section 4 says it will be | git, until this version has started on a database with real rows; after that the backup made just before it |
| **2. Contracts** | The old app publishes what the part needs; contract files, `bin/contract-check.sh` | `check` exit 0, or 3 with rows you read | take it out again, as long as nobody calls it |
| **3. New app** | Move the modules (below), replace what is still broken by calls | `0 errors`, build, its own journeys with its own sign-in | throw the new app away, as long as nobody works in it |
| **4. Data, once** | Section 6, on a copy of production first | counts and sums equal, twice in a row | empty the new database, only before the switch |
| **5. Switch** | One constant in the old app: the part is served here or there. Old side read-only | an agreed period without use of the old side | switch back; see section 7 |
| **6. Take away** | Remove the modules, then the switch | `0 errors`, all journeys of the old app, 0 hits for the module name in code and text | the backup made just before it only; what was entered after it is lost |

**Do as much as possible in step 1.** There a mistake costs one app and, before the first start on real rows, only a commit; from step 3
on it costs two apps. Many splits may stop after it, because the reason was the tangle.

**Step 1 can destroy data too.** An association, inheritance or attribute that is taken away loses its links or columns at the first
start of that version, and git does not bring rows back. So use two releases: **one adds the replacement** (the other side's key, its own
attributes) **and fills it from the old one; a later one removes the old one**, after counts show that no row is left unfilled. *Failure
this prevents: the association and its replacement in one release. The new attribute is empty, and the links it had to come from are
gone.* Before each release: `bin/review-branch.sh`, and a backup that somebody has restored once. The same holds for a contract that needs
a key in step 2: adding it is safe, taking it away again is not.

**Moving the modules (SHOWN up to a build; `mendixcli-existing-app.md` "Move a module" has the commands):**
- Export from the whole app folder. A copy of only the `.mpr` and `mprcontents/` fails on missing widgets and theme.
- Shared modules first, then the part. The CE7710 list after each import is the list of broken references.
- **An imported module is read-only (MML5008)**, and here it is no longer imported but yours. Turn that off in a run of its own:
  `(set-properties! (unit 'ModuleSettings 'M) '((importState Source)))` and `(save!)`; then edit.
- Its module roles belong to no user role yet; navigation, demo data, settings and constants per environment do not come along.
- In the trial 8 widgets were removed and 1 page action was changed; then `app check` gave 0 errors and `app build` succeeded. It was
  **not started and no journey ran**: the copy held no Java. Do not read "it builds" as "it works".

## 6. Data moves once

NOT SHOWN as a whole on this route.

- **Move by a key people know**, not by the Mendix id: ids differ per database. No such key: add one in the old app first and fill it.
- The new app reads through the contract, page by page, and creates or updates by that key, so that a second run changes nothing.
  Run it twice; the second reports 0 new.
- **Do not forget:** files (content, not only the row), numbers that count on (`AutoNumber` starts after the highest), owner and
  created date (the import writes its own; keep the old ones in attributes), history, rows that point at a user.
- Compare per entity: rows, a sum of one number, oldest and newest date, and ten records by eye.
- Then the old side is **read-only**, enforced by access rules and flows, not by an agreement.

## 7. Side by side, and back

- **One side writes.** "Both, for safety" gives two truths and nobody who can say which one counts.
- **Before the new app has accepted a change**, back is the switch. **After that**, back also means bringing those rows home or losing
  them. Decide before the switch: until when, by whom, and what happens to what was entered.
- **Removing a module destroys its data at the first start (SHOWN).** The module was removed, the app started once, the module put
  back exactly as it was: its rows were gone. So step 6 waits until the period is over, and a database backup is made just before it and
  restored once on a test environment.
- `bin/review-branch.sh` marks in every release, not only that one, what loses rows or values: **data loss** for an entity, attribute or
  association that is removed or made again, an entity that is no longer stored, and a text made shorter; **data loss possible** for
  another attribute type. Every line has to be expected.

## 8. Say how far it is

| Level | It means |
|---|---|
| **1. Builds** | both apps `0 errors` and build. Name the number of calls that still go to an empty stand-in |
| **2. Works together** | no stand-ins; security on, roles mapped; one journey per kind of crossing (read, write, link, failure of the other app) with the data checked in **both** databases |
| **3. Split** | data moved and compared, the period over, the modules gone from the old app, its journeys green, twice in a row |

**On a trial licence** each call or OData session of the other app takes a user session: journeys then fail with `402 Payment Required` or
`Maximum number of sessions exceeded!`, and nothing is wrong with the split (FIELD). Restart both apps between batches of journeys, or
test in a licensed environment.

*Failure this prevents (FIELD): "the split is done" at level 1, with the 120 calls to nothing.* On this CLI level 1 was reached for the new
app only; 2 and 3 are NOT SHOWN.

## Done when

The decision of section 1 is `CONFIRMED`; N of N modules and N of N crossing entities have an app; each broken reference that the score
names is gone, a call, or a named hand-over; the report names one level; and what NOT SHOWN here was tried is listed with its result.
"We do not split, because …" is a complete result.
