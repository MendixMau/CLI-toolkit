# Mendix Service Seam — OData and REST Between Two Mendix Apps

**Applies to:** any Mendix CLI project where one Mendix app publishes a service another Mendix app
consumes.
**Purpose:** Which seam to choose, and the failure each choice prevents, when one Mendix
app publishes OData/REST and another consumes it as external entities and REST calls.
**Evidence:** a public field-service template split on 2026-10-12 on the old route (mxcli): a
monolith (Mendix 10.24) publishing its core to a slice app on 11.13 (*core run*), then the slice's
modules deleted from the monolith, which reads the slice back (*strangled run*). Error texts are
verbatim; captures not in this toolkit. The `CE…` errors and runtime behaviour are Mendix's
own; **nothing here was run on Mendix CLI 11.16.1**.

**Not this skill:** a third-party REST API with JSON structures and mappings →
`rest-integration-first-time-right.md`.

---

## Forms on Mendix CLI — names recorded, shapes and runtime UNVERIFIED

Each app is its own project with its own MCP server. Load server skill `mendix-integrations` first.

Names this repo records (`CLI-11.16.1-DIFF.md`; `mendixcli-gotchas.md` § "Found in arm H"):
- `create-published-rest-service!`, `create-consumed-rest-service!` + `send-rest`, and, only where
  P3 fails, `create-json-structure!`, `create-import-mapping!`, `create-export-mapping!`: ran clean
  in `run-lisp` on 11.16.1; runtime UNVERIFIED.
- `create-consumed-odata-service!`: listed by `apropos`; never run.
- Published OData service, external entities, Send External Object: none recorded. `(apropos "odata")`,
  `(apropos "external")`; nothing returned = No Mendix CLI equivalent: hand-off, or use REST.

No argument shape is recorded: `(apropos "…")`, then `(describe '…)` of a returned name, in one
`read`; never guess a form.

---

## Patterns

Each: do this → the failure it prevents → where it was captured (old route).

**P1 Key: an AutoNumber attribute `PublicID`, default 1,** on each published entity — accepted as
the OData key without a unique rule (core run). The default is mandatory (CE7247). **Grant read on `PublicID` to every module role with an access rule on
the entity** — page-created objects fail on commit otherwise: `Failed to commit: Value of
auto-number attribute 'PublicID' not available, could be caused by insufficient access rights …`
(strangled run). A unique rule on an existing attribute only when every create path fills it.
*Anti:* a key with no unique rule passed the model check, then `CE6624` in the build; no key →
`CE6585 "Published entity '…' must have a key defined."`

**P2 Machine role only, on both services.** One machine user role with one
read-only module role per published module, granted exactly the published members; create/delete
only where a REST action writes. Measure all three:
```
GET odata/core/v1/Technician (machine role)      HTTP 200
GET odata/core/v1/Technician (no credentials)    HTTP 401
GET odata/core/v1/Technician (human role)        HTTP 404
```
Basic auth with the password in each app's local constant store is the minimal route the field runs
proved; over TLS only. For production prefer token-based service auth via the OIDC SSO module (client
credentials); the Mendix SSO module is deprecated as of 1 May 2026. The publisher picks the method,
the consumer matches it (https://docs.mendix.com/refguide/consumed-odata-services/).
401 = no or bad credentials; 404 = authenticated, but the role has no access. *Anti:* a human role on the service exposes the API to every user login.

**P3 REST action: primitive query params, String result, no mappings.** Behaviour-carrying writes
go to a published REST operation backed by an upsert microflow: the caller POSTs to
`<base>/rest/core/v1/rosters?AssetSystemID=…&…` and reads a String. Between Mendix apps
no JSON structure or mapping is needed. Base URL in a per-environment constant.

**P4 Every REST call has an error handler:** custom, without rollback, + log + user message.
*Anti 1:* the first seam call had none, so a far-side outage rolled back the caller's own commit.
*Anti 2:* **OData-backed widgets have no error path.** With the owner stopped, opening an asset
raised `Exception while retrieving data for 'AssetManagement.Snippet_Asset_DataTabs…'` dialogs and
the page was unusable (core run). Mitigate with lazy tabs, or REST-fed local copies for pages that
must survive an outage; else record an availability-coupling hand-off.

**P5 Cross-app join via a published mirror** — see recipe B.
*Anti:* XPath over local ↔ external: `[CE0161] "Error(s) in XPath constraint."`
(core run); grid columns over the same path passed the model check silently. An XPath error can
pass `mendix check` and fail MxBuild: `bin/mendix-gate.sh build` on every seam row.

**P6 One consumer module per service where navigations are needed.** Navigation associations
exist only inside one module. *Anti:* the same remote set in a second module:
`[CE6609] "External entity with the same remote source already exists."` (core run).

**P7 Delete through the owner's own delete flow** (a REST action calling e.g. `Roster_Delete`), so
its cascades and side effects still run. *Anti:* a raw delete skips them. Never delete-and-recreate
under the same key; soft-delete instead.

**P8 Enumerations arrive as `Edm.String`.** Consumers compare strings, not enum values.

**P9 DateTime as UTC ISO** (`2026-10-11T22:00:00.000Z`), or an agreed date-only convention.
*Anti:* a zone-less `yyyy-MM-dd` string was shifted by the runtime timezone and landed a day early
(core run).

**P10 Version the path.** A new or changed published member is a contract change: publish
`…/v2/`, keep `v1` until every consumer moved.
The Catalog keeps **one definition per version**: a breaking change deployed under an unchanged
version overwrites the contract every environment sees — bump and redeploy
(https://support.mendix.com/hc/en-us/articles/28518124661532).
No Mendix CLI equivalent for a contract check: read the published service back before removing
or renaming a member.

**P11 Secrets.** Basic-auth password only in each app's machine-local constant store (one secret,
two stores); model default `__SET_ME__` plus a guard wherever code acts on it; the API account
password meets the Mendix password policy (`learned-constants-and-secrets.md`).
*Anti:* a generated password with no symbol failed inside the after-startup account create —
`This requires the password to contain non-alphanumeric characters` →
`M2EE: Starting Mendix Runtime failed.` (core run).

**P12 Consumer auth on 11.x: a headers microflow, not a configuration microflow.**
*Anti:* `[CE6808] "The microflow that configures a consumed OData service should return a
System.ConsumedODataConfiguration"` (core run, 11.13; the same model passed on 10.24). Fix there:
recreate the consumed service with the headers microflow only; external entities survived.

**P13 Ownership.** A slice-owned association to an external entity loses the owner's delete
cascade: when the far side deletes, local rows orphan. The same holds from the monolith side: its
delete cascades into slice rows are lost once those rows move. Fix: a published REST delete-for-parent action on the owner (P7), or an
orphan hand-off row. A local save next to a REST write is a dual write — a hand-off until one side
goes.

---

## External-entity limits

What re-pointing a consumer at an external entity costs — `mendix check` will not tell you all of it:

- **Associations:** local → external only with the **local entity as owner**; an external entity
  cannot own one (hand-off). A reference set local → external works, but entity-path widgets over it
  fail `[CE6634] "An association to or from an external entity is not allowed in an entity path
  source."` (strangled run). A slice-owned association to a monolith entity cannot be
  published — publish a key copy (B′).
- **XPath:** cannot traverse local ↔ external — retrieves, access rules, pages and nanoflows using
  one break. Also CE0161: comparing the local entity's own local → external association with an
  object (`[TicketManagement.Ticket_Asset = $Asset]`), and retrieving an external entity by reverse
  association. Retrieve over the navigation instead. Access-rule disjuncts that walk such a path
  become `[false()]` or need a local owner entity (recipe B, P5).
- **Writes:** Commit/Change/Delete on an external entity do not work — rewrite to Send External
  Object (Insertable/Updatable/Deletable publish) or a REST action (P3). The consumer cannot create
  an external object: post a non-persistent draft.
- **Aggregates:** count works; sum/avg/min/max run in memory or not at all; no OQL or datasets.
  Totals need a published aggregate or a local copy.
- **Offline:** native offline profiles cannot hold external entities — REST-fed local copies.
  Push chains that ended in the owner's commit flows die when those flows move: rebind each to the
  REST write and add a pull entry.
- **Security:** external entities need read grants to a consumer module role. Granting a module
  role of one module on another module's entity → `[CE0007] "Please re-select module roles."`
  (core run).

Source: https://docs.mendix.com/refguide/external-entities/ and `published-odata-entity/`.

---

## Recipe A — Replace a stub by an external entity

Pages and flows rebind by qualified name, so the external entity takes the stub's name. Order
matters: deleting an entity silently took every cross-module association pointing at it (and their
member rights) with it, and navigations exist only within one module (P6).

1. Record every association the stub had (`(entity-view 'M.E)`), and which side owned it.
2. Delete the stub's owned associations.
3. Delete the stub entities.
4. Create the external entities for the whole service in **one** consumer module.
5. Re-create the slice-owned associations (local entity as owner).
6. Rewire consumers by name; `bin/mendix-gate.sh check <row>` after every apply, `build` last.


## Recipe B — Cross-app join via a published mirror

The consumer needs "tickets of this asset"; the asset lives in the consumer, the tickets in the owner.

1. The owner keeps (or upserts) a mirror of the consumer entity keyed by the **consumer's** key —
   `MonoAsset` keyed `SystemID` with a unique rule — and publishes it.
2. The consumer filters on the key, not on an association across apps:
   `[Ticket_Asset/MonoAsset/SystemID = $Asset/SystemID]`.
3. Consumer writes reach the owner via REST, which upserts the mirror (dual owner — hand-off row).
4. Where an access rule must walk the join, a local owner entity carries it.

The mirror is **temporary**: it lives in the module being deleted. **B′:** the owner-side entity
carries a copy of the consumer's key, set before commit and published; the consumer filters on it. Removing the mirror from a published service is a breaking change (P10).

---

## Completion criteria

Bound for a seam: every line below holds, each with its count stated.

- Every published service grants **exactly one** machine role, measured 200 / 401 / 404 per
  service (N of N services captured).
- Every published key is `PublicID` AutoNumber or an attribute with a unique rule filled by every
  create path, readable by every module role with an access rule on its entity (N of N keys named
  with their kind).
- Every REST call has an error handler (0 of N without; count in each flow's `microflow-view`).
- Every external entity on a page is listed with its outage behaviour — lazy tab, local copy, or
  availability-coupling hand-off (N of N pages; "not probed" is legal, silence is not).
- Every external entity has a read grant; `bin/mendix-gate.sh check` and `build` pass on both apps.
- Every form used was `describe`d first (N of N); its 11.16.1 result is in `docs/progress/FINDINGS.md`.
- Every slice-owned association to an external entity has an orphan hand-off row or a reason
  it cannot orphan.
- Every DateTime crossing the seam is UTC ISO or under a written date-only convention.
