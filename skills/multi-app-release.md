# Releasing a Change That Crosses Mendix Apps: shared modules, release order, one-time data changes

**Applies to:** a system of two or more Mendix apps (`multi-app-system.md`) when a published contract changes, a shared
module gets a new version, or reference data must change in more than one app.
**Purpose:** an order in which no reader ever points at something its publisher stopped serving, every app ends on the
same shared module, and each data change runs once per database.

**Not this file:** the register → `multi-app-system.md`. Designing a contract → `rest-between-mendix-apps.md`. A change
inside one app → `existing-app-change.md`. SHOWN, FIELD and NOT SHOWN mean what they mean in `multi-app-system.md`.

**When this fires:** before the first app is changed and before anyone writes the release order.

## 1. A shared module is one package with a version, not a copy per app

1. **One app owns it.** Set the version there, package it, import the package in the others (all SHOWN; server stopped):

   ```bash
   mendix legacy set-module-version order-app/app/OrderHub.mpr SharedKit 1.2.0
   mendix legacy create-module-package order-app/app/OrderHub.mpr SharedKit --package-dir packages/
   mendix legacy module-import packages/SharedKit.mpk stock-app/app/StockHub.mpr     # an update: add --import-mode replace
   mendix legacy show-module-version stock-app/app/StockHub.mpr SharedKit
   ```

   Without `--import-mode replace` a second import stops with exit 47. The version travels with the package.
2. **Write version and content hash per app** in `SYSTEM.md`, Shared assets. The version alone proves nothing: after a
   forced edit in one app it still said 1.2.0, and only the hash differed (SHOWN). This gave the same hash in two apps
   with the same package:

   ```bash
   mendix script run <app>.mpr --dry-run --value -e "(import (scheme base) (mendix))
   (list (domain-view 'SharedKit) (access-view 'SharedKit) (map (lambda (d) (elements (list d) 'all))
     (sort (documents 'Document 'SharedKit) (lambda (a b) (string<? (symbol->string (qualified-name a))
                                                                   (symbol->string (qualified-name b)))))))" | sha256sum
   ```

   Same version, other hash = a local edit. Record it or import again with `replace`, which gave the equal hash back.
3. **No edits in the imported module.** The CLI refuses them (MML5008) until `allow-marketplace-writes` is set. Extend it
   from a module of your own: `replace` throws local edits away.
4. **Check the Mendix version of every app** before the first import. A module made in a newer Mendix forces an upgrade or
   a second line of packages.

*Failure (FIELD):* a shared look was "reused" by cutting pieces from one app's stylesheet. Five apps later one design
change had to be made five times by hand, and two apps had drifted.

## 2. The release order comes from the contracts: expand, switch, take away

List the publisher and **every** reader of the contract from `SYSTEM.md`, not from memory. All three steps are SHOWN, on
two apps with one reader.

| Step | Who | What | Done when |
|---|---|---|---|
| **1. Expand** | publisher | A new contract file `orders-v2.openapi.json` with its own `x-json-structure` name; `rest/orders/v2` beside `v1`; `v1` unchanged | `contract-check.sh check` OK for the publisher, both paths answer |
| **2. Switch** | each reader, one at a time | Reads `v2` when a constant (`OrderApi_Use`, default `v1`) says so. The switch chooses **address and mapping together** | the reader stored a record through `v2`; its name moves from `x-consumers` of `v1` to that of `v2` |
| **3. Take away** | reader, then publisher | The reader drops the switch, the `v1` address, mapping and structure. When `x-consumers` of `v1` is `[]` and no app holds its address, the publisher removes the service and the contract file goes | `check` exit 0, or 3 with only the request body rows; `v1` answers 404, the reader still reads |

- **Added fields stay inside a version; anything else is a new version**: a field removed, renamed or of another type, a
  parameter or a field of a request body that became required.
- **Enums and optional fields are yours to judge.** `contract-check.sh` compares examples: it does not see a new enum value
  in an answer, or a field that may now be absent. Both can break a reader that has no case for them. Ask each reader, or
  make it a new version.
- **Taking `v1` away is a release of its own**, after every reader ran on `v2` in production. In one release with the
  switch there is no way back.
- **Nothing in the CLI stops a breaking change.** A renamed field under the same version left both apps at 0 errors, and
  the reader emptied the customer in its copy while it reported success (SHOWN). `contract-check.sh check` says
  `VIOLATION` or `BROKEN`.
- **The damage outlives the repair.** A reader that ignores a version it already has does not refill the emptied field
  when the publisher is put right: it stays empty until that record changes again. Repair = clear the stored version of
  the affected copies, then read all (not run here).
- **Two contracts, one structure name:** the check refuses it, because the second would overwrite the first in the app.
- **The switch is the way back.** It is a plain constant, set per environment; `v2` to `v1` and back worked with a
  restart and no change to the model. Keep `v1` until step 3.
- **Mendix Catalog keeps one definition per version**: a breaking change under an old version overwrites the contract for
  every environment (<https://support.mendix.com/hc/en-us/articles/28518124661532>, behind a login).

*Failure (FIELD):* the right order was written once by hand, for one contract. The next one had none, and a reader was
built and tested against a mock of an API its publisher did not have.

## 3. A data change runs once per database

Mendix has no versioned data migrations. The Marketplace has a module for the pattern, Act_Migrate
(<https://marketplace.mendix.com/link/component/120423>; check that it takes your Mendix version). The convention (NOT SHOWN on the Mendix CLI yet as one piece; a flow at startup
that creates a missing row only once is SHOWN):

- A named, ordered microflow per change, called from the after-startup flow. It writes its id in a log entity and returns
  at once when the id is there.
- Running it again changes nothing. Prove it with a testflow that calls it twice (`unit-test.md`).
- Each app has its own list. Shared rows belong to their owner app; the others read them through the contract.
- It ships after "expand" and before the switch that needs the new data.

## Checklist before the release

Post it in chat and fill each count from the register and the apps.

- [ ] **Apps touched:** N of N, each with its owner session.
- [ ] **Shared module:** N of N apps on the target version **and** the same hash, or a waiver line with a reason.
- [ ] **Mendix versions:** N of N apps can take the package.
- [ ] **Contracts:** C of C changed ones have a new version or only added fields; `contract-check.sh check --baseline
      <last release>` quoted with its exit code and its `NOT CHECKED` rows; enum values and optional fields read by a person.
- [ ] **Order:** expand, switch and take-away rows written for each contract, K of K readers.
- [ ] **Switches:** each with its default per environment.
- [ ] **Removal:** every version that goes has `x-consumers: []`.
- [ ] **Data changes:** M of M named, ordered, run twice, logged per app.
- [ ] **Across apps:** the release row of the cadence in `rest-between-mendix-apps.md`. `NOT RUN` with a reason is legal,
      silence is not.
- [ ] **Decision:** a `SYS-D` row, mirrored in each app's `PROJECT.md`.
