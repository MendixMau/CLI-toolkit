# Several Mendix Apps as One System: one register, one writer per app, sign-in across apps

**Applies to:** two or more Mendix apps built as one system: apps that call each other, share a module or a sign-in, or
are built by agent sessions at the same time. Any entry mode, Stages P to 7.
**Purpose:** what one app's `PROJECT.md` cannot hold: who owns which app, which contracts exist and how far each one is,
which assets are shared, and which decisions bind more than one app.

**Not this file:** split or not → `architecture-blueprint.md` 7b A; taking a part out of an app that runs → `decompose-app.md`. One contract, the reader's side and the test ladder →
`rest-between-mendix-apps.md`. A complete pair of apps to copy → `multi-app-example.md`. A change that crosses apps →
`multi-app-release.md`. Keys and roles of one OData or REST seam → `mendix-service-seam.md`.

**Evidence.** SHOWN = ran on Mendix CLI 0.9.0-beta, Mendix 11.18, 2026-12-28, with the two apps of `multi-app-example.md`.
FIELD = happened in earlier builds of three to five apps, mostly with another CLI; the lesson is not about that CLI.
A line marked NOT SHOWN has not run on the Mendix CLI yet: try it before you promise it.

## When this fires

- Several apps are planned as one system: before the first app's intake.
- A second Mendix app joins, before its first script.
- A decision (identity provider, contract, shared module version, list of personas) binds more than one app.
- More than one session builds apps of the same system.
- You decide how many apps to build at once, or an app that could start is waiting.

## 1. The folder: one toolkit project per app, one system folder

```
system/                         its own git repository, owned by no app
  SYSTEM.md                     the register, section 2
  system.tsv                    app <TAB> path <TAB> publisher|consumer|both <TAB> url
  contracts/orders-v1.openapi.json    one file per API version, written once, read by both sides
  architecture/  design/        blueprint, shared fit-gap rows, design system, plan and test plan across apps: made once
  order-app/                    bin/init-project.sh project: own repository, own PROJECT.md, own gate, own server
  stock-app/                    the same
  .gitignore                    order-app/  stock-app/  reader.pw  curlrc
```

- **The system repository ignores the app folders.** Each app is a repository of its own; without the `.gitignore` a
  `git add` in the system folder fails or stores the app as an empty link.

- **One toolkit project per app** (SHOWN). Gate, Stage 6 proof, obligations, tests and `bin/mendix-serve.sh` give one
  verdict and keep one server per project root, so each app needs a root of its own. Two apps under
  `apps/<App>/` in one root get one verdict together (issue #9).
- **The toolkit has no gate for the system.** `bin/contract-check.sh` (section 3) and the counts at the end of this file
  are what stands in for it. Say so in a report: "each app passed its own gate" is not "the system works".
- **Already one root with `apps/<App>/<App>.mpr`?** It keeps working: run every script with
  `MENDIX_PROJECT=apps/<App>/<App>.mpr`, give each app its own server port and state folder with a small wrapper
  script of your own, and record `ASSUMED: several apps under one gate verdict (#9)` in `PROJECT.md`. A
  module close row must still spell `mendix-gate.sh build <Module>` beside the wrapper, or Stage 4 fails.
- **Each app's `architecture/integration-contracts.md`** (Stage 3) names the contract file and does not copy its fields.
- **Ports: a runtime and an admin port per app**, in the Apps table and in the app's own run configuration (form in
  `multi-app-example.md`). *Failure:* a wrong app on a shared port answers 200 with the wrong body.
- **A host name per app in the browser** (`order-app.localhost`, `stock-app.localhost`). *Failure (FIELD):* two apps on one
  host share the session cookie; signing in to one signed the other out.

## 2. The register: `SYSTEM.md`, four tables

| Table | Columns | Status |
|---|---|---|
| **Apps** | app, repository, owner (person or session), Mendix version, ports, `PROJECT.md` path, lane | `building` · `paused` · `waiting: <reason>` |
| **Contracts** | id, publisher, readers, path and version, status, evidence | `spec` · `mock` · `built` · `verified` |
| **Shared assets** | module, design, seed or persona list; owner app; version and hash per app | |
| **Decisions across apps** | `SYS-D<n>`, decision, apps, status | `CONFIRMED` · `ASSUMED` |

1. **A contract's status is earned one step at a time.** `spec`: the file is in `contracts/`. `mock`: a reader builds
   against a stand-in made from it. `built`: `bin/contract-check.sh check` says OK for the publisher. `verified`: `live`
   ran against the running publisher and the reader stored the record. *Failure (FIELD):* a reader's journey was green
   against a mock for days while the publisher's model had no such API. No new contract between two apps while one of
   theirs stands at `mock` without a date for the publisher.
2. **Mirror every decision.** Each app it binds gets a row in its own `PROJECT.md`: `SYS-D4: one identity provider, groups
   to roles (see SYSTEM.md) | CONFIRMED | mirrored`. The gate reads `PROJECT.md` only; a decision without a mirror row
   does not exist for it.
3. **Every app is in the register before its first script.** *Failure (FIELD):* a list of three apps named one; the other
   two existed in chat.
4. **A shared asset has one owner app.** "Read by both, owned by neither" gave two apps their own copy of the same seed
   rows. No owner, no change until one is named.
5. **List, do not remember.** Services per app come from its model: `(map service-view (documents 'PublishedRestService))`,
   and `contract-check` prints a published REST service that no contract names as `UNLISTED`.

### Plan the system once, not once per app

One pass for the system: one blueprint, design system, prototype look and test plan, and one approval question that names
each app's part. An app adds only its own rows, screens and use cases. *Failure (FIELD):* Stages 0 to 4 ran again for every
app, each with its own look and second look, while no app was being built.

The gate still reads each app's own folder (`bin/gate-check.sh <app>`). What it needs there:

| In the app | Content |
|---|---|
| `intake.md`, `triage.md`, BRDs | one interview for the system; here this app's own sources, sign-off and requirements |
| `design/process-model.json`, `design/process-map.html`, `analysis/brd-report.html` | this app's own steps and questions, rendered in the app; a process that crosses apps is drawn once in the system folder and each app holds its part |
| `design/ds.css`, `design/design-system.html` | an unchanged copy, not a link (the floor check reads the app's own `design/`); owner and hash in Shared assets |
| `architecture/fit-gap.md`, `blueprint.md` and its render | this app's own rows and modules, plus every Buy row this app installs, shared ones too (the install check reads only this file), and one line that names the system file for the rest |
| `design/wireframes/`, `design/prototype.html` | this app's screens only |
| `design/ui-reviews/prototype-look-<date>.html` | the base's screens first, so that the base need not wait for the slowest app; then **one reviewer, one sitting over all other apps**. One report per app (it carries that app's prototype hash and screenshots); the fixes are one batch |
| `architecture/build-plan.md`, module briefs, `docs/progress/TEST-PLAN.md` | this app's own rows; proofs that cross apps are planned once, in the system plan, and each names the app that runs it |
| Stage 3 and Stage 4 decisions in `PROJECT.md` | mirror rows of the one answer (rule 2) in the Decisions table, first column `3` or `4`; only for an app the question named. Under `Interview mode: auto` the row also carries `consentBy: auto-mode` and `consentAt: <timestamp>` |

## 3. `bin/contract-check.sh`: the join the CLI does not make

`mendix app check` reads one model. When the publisher renamed a field, both apps stayed at 0 errors, the reader reported
success, and the customer in its copy became empty (SHOWN). The check reads the contract files, their last commit and every
app's saved model:

```bash
bin/contract-check.sh form contracts/orders-v1.openapi.json getOrder Stock   # the JSON structure form, per app
bin/contract-check.sh check                                                  # files against git, models against files
bin/contract-check.sh live contracts/orders-v1.openapi.json getOrder <url>   # one real answer; sign-in from the environment
```

Run `check` from the system folder after every row that touches a contract, and before each release. It lives in the
toolkit, not in the app. Exit 3 with `NOT CHECKED` is not a pass: something was compared with nothing (no `example` under
the 200 answer, a request body, a contract nobody committed).

**It compares the `example`, not the `schema`.** It does not see a new or removed value of an enum, or a field that
became optional or required in an answer. Put every field in the example, the optional ones too, and write enum values and
"may be absent" in the file's `description`, where a person reviews the change. It does not see either: a publisher that
lost its sign-in, an operation that points to another microflow, OData, business events. The full list is in its header.

## 4. One writer per app

| Session | Writes | Never writes |
|---|---|---|
| **App session**, one per app | its own `.mpr`, repository and `PROJECT.md` | another app's repository or model |
| **Coordinator** (optional) | `SYSTEM.md`, `contracts/`, `architecture/`, `design/`, briefs, `handoffs/` | any `.mpr` |

- **Name the owner in the Apps table**, not in chat. *Failure (FIELD):* two sessions were found working on one `.mpr`.
- **The publisher is not ready:** build the reader against a stand-in that serves the contract's example, and wait for
  `built`. Do not edit the publisher.
- **One checkout per app session.** Git worktrees only inside one app's repository. Agents that share one working folder
  (a team of helpers) are not for two sessions that write a model. Every agent tool reads the app's `PROJECT.md`, so that
  file names `SYSTEM.md` and the owner; a rule kept in one tool's own memory does not reach the others.
- **Stop only your own app**: `bin/mendix-serve.sh stop` in that app's folder. Never `pkill -f mendix`: it stops every app
  and every server on the machine. *Failure (FIELD):* it did.
- **Handoffs.** What another session must know goes to `handoffs/<date>-<topic>.md` in the system folder: addressed to an
  app, "verify rather than trust" on top, what changed, the commit to check, what to do. The receiver deletes it when
  done. A file older than a week is work nobody owns.

### Which app when, and how many at once

1. **Contracts and the shared base first, and the base kept small**: what another app needs to START, which is sign-in,
   roles, shell, API contracts and one slice proven end to end. Hand it over the moment that slice is proven, with version
   and hash (`multi-app-release.md` section 1). The rest of the base (sign-out, idle warning, audit, its full module close)
   goes on beside the apps and arrives as the next version; all of it stays owed (counts below).
   *Failure (FIELD):* the base was handed over only when all of it was closed, and the other apps' models waited for it.
   Meanwhile each other app does what does not need the base, as far as its own gates allow: its contracts, domain model,
   seed data plan and test plan.
2. **Slice proven: every remaining app is ready.** None waits for a neighbour to finish: build against the contract or a
   stand-in, and prove the real connection later (section 2, rule 1).
   One thing they do wait for before their own **screens**: the independent check of the first app's first screens (`independent-check.md`, moment 1), fixes in.
   Contracts, domain model, flows and seed go on meanwhile. *Failure (FIELD):* all four apps shared the first one's wrong controls.
3. **One lane per app**: own model, ports, database and tool server (`bin/mendix-serve.sh`). Start the next lane as long
   as the machine has room; measure that, do not set a number beforehand:
   - *One lane* = memory available before it starts, minus the lowest value during its build with its app running.
   - *Read it* every few seconds during a build and keep the lowest. Linux: `free -m`, column `available`. Windows:
     `(Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory` (KB). macOS: `memory_pressure`, free percentage times the total.
   - *More lanes* = (available at that lowest point − 1 GB reserve) / one lane, rounded down. Measure again after each start.
   - *Example, one measurement (FIELD):* 16 GB, three apps running and two builds: 12.1 GB used, 3.9 GB available. Estimated
     lane: 2 GB for the build + 1.5 GB for the app = 3.5 GB. (3.9 − 1) / 3.5 = 0 more; a third would leave 0.4 GB.
   - *Trial licence:* the 6 sessions are per running app, so a lane does not cost its neighbour one. A call from another
     app does (`parallel-journeys.md`, `decompose-app.md` section 7): count those before journeys run in both.
4. **More ready apps than lanes: add a machine before you make a queue.** Where the tool offers separate machines or cloud
   sessions, give each app its own session there. Each clones the system repository and that app's own
   repository; the coordinator merges `contracts/` and `SYSTEM.md`, and proves each connection where both apps run.
5. **No second machine: the longest app first**, not the easiest; the longest one started last sets the end date. A lane
   that waits for a review or a fix saves, stops its app and gives its place to the next app.
6. **An app that is ready and waits has its reason in the Apps table**: the memory figures, the licence, or the dependency
   by name. *Failure (FIELD):* the brief capped it at two builds before anything was measured. The machine was indeed full
   at two, but the cap became a queue: ready apps waited, the biggest one third in line, and nobody asked for a second
   machine. "At most two" is not a reason; "3.9 GB free, a lane takes 3.5, no second machine" is.

## 5. Sign-in and secrets across apps

- **People: one identity provider, decided once** (a `SYS-D` row) before any app builds its own login. *Failure (FIELD):*
  the plan said single sign-on on day one; several apps later none had it, and it became a retrofit in all of them.
  The route is the Marketplace module OIDC SSO (needs User Commons): it maps the token's `roles` claim to user roles; any
  other claim needs a microflow of your own that reads the access token
  (<https://docs.mendix.com/appstore/modules/oidc/>). One mapping table per app: every user role is in it or marked
  local. Check the module versions against **each** app's Mendix version first. Without a
  provider in the company, one Mendix app can be it, with the OIDC Provider module
  (<https://docs.mendix.com/appstore/services/oidc-provider>). NOT SHOWN: no single sign-on across apps
  has run on this route.
- **App to app: a service account per direction** (`stock-reader`), with a user role that holds one module role, which may
  run the published operations and nothing else. SHOWN with Basic sign-in: none 401, wrong 401, right 200. Basic over
  HTTPS is the minimum; tokens from the identity provider are the target for production (NOT SHOWN).
- **Register per account**: direction, role, where the secret lives (the place, never the value), last changed.
- **Never print a secret.** The password is a constant with an empty default in both apps; each machine supplies it
  (`learned-constants-and-secrets.md`), and an empty one leaves the account closed (SHOWN). Without that test in the code the default is `__SET_ME__`
  (that guide, Step 3). Not on a command line either:
  the process list shows arguments. To prove a sign-in, print the HTTP status. *Failure (FIELD):* a password in a
  transcript had to be changed in two apps and on every machine.
- **Demo sign-in buttons stay on the builder's own machine** (`bin/demo-login-tiles.sh`).

## Done, with counts

- **N of N apps** in the register with owner, repository, Mendix version and ports; an app missing there counts in N.
- **Base: N of N apps on its last version and the same hash**; its module close and review done, sign-out, idle warning and
  audit included. Before that the system is not ready.
- **W of W waiting apps** with a reason that holds a figure or names a dependency.
- **M of M contracts** with publisher, readers and status; `built` and `verified` name their evidence; the last line of
  `contract-check.sh check` is quoted with its exit code. `NOT CHECKED` rows are listed, never dropped.
- **K of K decisions** across apps mirrored in every app they bind.
- **S of S service accounts** with direction, role and place of the secret; 0 secrets in committed files.
- **R of R user roles** mapped to the identity provider or marked local.
- **Independent check**: moment 1 in the first app, moment 2 in N of N apps, moment 3 once for the system: journeys across apps, and I of I integrations
  with the other side stopped, slow and late (`independent-check.md`).
- **Handoffs open: H**, none older than a week, or the reason.
