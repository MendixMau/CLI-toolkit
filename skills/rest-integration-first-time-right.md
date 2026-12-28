# REST-fed filterable DataGrid in Mendix: first time right

**Applies to:** Mendix CLI 11.16. Any project that shows data from a REST API in a page: search/filter bar →
microflow calls the API → import mapping → non-persistent rows → DataGrid. The "Route List /
Route Detail" shape.

**Status:** v3, converted for Mendix CLI. The method below was measured on the old engine at runtime (not inferred
from a description, a reference check or a build) and the runtime behaviour it rests on belongs to Mendix
itself, so it carries over. The syntax does not: every document below is built from the server skills, not
from the shapes in this file. Load server skill `mendix-integrations` (REST, JSON structures, mappings),
`mendix-microflows` and `mendix-pages` with `(skill 'name)` before the first form, and do not guess a form.

---

## 0. Facts that carry over, read this even if you know the old skill

| Old belief | Measured | Consequence |
|---|---|---|
| Entity name must equal the JSON element name at every level | **False.** Entities named `SearchResponse`/`PageInfo`/`Route` mapped to JSON `(Object)`/`pagination`/`items`, and the runtime import returned root + pagination + 2 items. | **Name entities after the domain.** The mapping binds by explicit element path; name equality was never a Mendix rule. |
| The structure must be patched to occurrence `1..1` | **False** on the later engine: root `0..1`, array items `0..*` imported correctly. | No patch step. If a mapping returns nothing, look at the next row first. |
| *(unknown)* | **Trap: the import-from-mapping activity's range.** If the activity is set to a single occurrence on an object-rooted mapping it **returns EMPTY, throws nothing, logs nothing**, at check, build and runtime. | Set the activity to map **all** occurrences, and read it back (see §3). This one flag explains "array child never populated" and 0-row read-model pages. |

---

## 1. The pattern, end to end

Five documents, one page. Build in this order, one row each (script `scripts/<row>.scm`, dry run through
MCP `read`, then `apply`, `(save!)`, `bin/mendix-gate.sh check`); each step has a read-back.

### 1.1 Filter object: one non-persistent entity per search page

Attributes: the filter fields (a code, enumerations), plus `PageNo` (default 1), `PageSize` (default 20),
`TotalItems`, `TotalPages`. Build it per `mendixcli-idioms.md` ("a new entity") and read it back with
`(entity-view 'Mod.RouteFilter)`.

- Do **not** name it `Filter`: reserved word, the page's data source call silently breaks.
- Paging counters live here so the page footer can show them without a second call.

### 1.2 Response entities: domain names, parent owns the children

A wrapper `SearchResponse` (may have 0 attributes), a `PageInfo` (page, page size, totals) and the row
entity `Route`, all non-persistent. Two associations: wrapper → PageInfo (reference) and wrapper → Route
(reference set), **owned by the wrapper**.

- **Direction matters, names don't.** The wrapper → child direction lets the microflow walk *forward*.
  A child → parent association is walked in reverse, which on non-persistent objects resolves as a
  *database query* and returns nothing, silently.
- A flat `GET /things/{id}` response can map straight onto the real domain entity; the wrapper is only for
  paged or nested responses.
- Reuse the wrapper/PageInfo pair across every paged endpoint in the module.

### 1.3 JSON structure: from a captured payload, never from the contract

- `curl` the real endpoint and paste the bytes. Contracts lie about types and field names.
- Give every field a **typed, non-null sample**: `null` in the snippet infers Unknown.
- Create the structure per server skill `mendix-integrations`; read it back before mapping it.

### 1.4 Import mapping: explicit paths, raw keys on the right

Map the wrapper to the root object, `pagination` to PageInfo through the first association, and `items` to
Route through the second. Each attribute binds to the **raw JSON key as the API sends it**.

- Extend an existing mapping in place, never drop and recreate it: dropping orphans every import activity
  that calls it.
- Form: load server skill `mendix-integrations`.

### 1.5 The search microflow: URL as one string, map all, explicit error path, log ladder

Order of the microflow, each line has a reason:

| Step | Reason |
|---|---|
| Create the empty return list first (`$NoRoutes`) | an error branch that never reaches the retrieve must return something, or the build refuses it |
| Unset enumeration → empty string | any non-blank value is an exact-match filter server-side; stringifying empty poisons the URL |
| Build the whole URL as one string from the base URL constant plus the parameters | a hard-coded `localhost` is the container under Docker; take the base from a constant (`learned-constants-and-secrets.md`) |
| REST call: GET, `Accept: application/json`, timeout 30, error handling that continues | an empty body is how failure presents; read it, do not let it throw |
| Log `[1] url`, `[2] json length` | `[2]` zero means the call failed |
| Import from mapping with **all** occurrences, with an error branch that logs `[3E]` and returns the empty list | distinguishes "threw" from "mapped nothing" |
| If the result is empty, log `[3] EMPTY` and return the empty list | the range flag or a dead structure; the two must never look alike |
| Retrieve rows and PageInfo by walking the wrapper's associations; log `[4] items`; copy `TotalItems` and `TotalPages` onto the filter | counting the rows only sees one page, never the true total |

Rules that hold on any engine:

- A REST call whose body is a variable must substitute the variable, not send its name; a body sent
  as literal `$Var` text passes check and build. Read the call back and test it.
- Pass the response body to the import through a declared String variable, not by member expression.
- **Custom error handlers never go inside a loop.** A retry loop calls a sub-microflow that holds the
  attempt (`learned-microflow-patterns.md` §4).
- A handler you did not write may be filled in for you (rollback swallows the exception). Write the handler,
  read it back with `(microflow-view 'Mod.ACT_Route_Search)`.

Form for every activity: load server skill `mendix-microflows`; for the REST call and the mapping, `mendix-integrations`.

### 1.6 The page: filter bar above the grid, both inside the filter data view

- The grid must sit **inside** the data view that supplies the filter object: a sibling gets a scope error
  (CE1571), which is not a missing argument.
- Put the filter widgets in a layout grid **outside** the grid, not in the grid's control bar: control-bar
  widgets resolve against the *row* entity and fail on every combo box.
- A DataGrid 2 text or dropdown filter filters the rows the data source already returned. For server-side
  filtering the inputs bind to the filter object and the API does the work.
- Search and Reset are a **no-op write that refreshes**: a microflow that sets `PageNo = 1` with refresh.
  There is no "re-run data source" action.
- An opener microflow creates the filter object and shows the page with it as a parameter.
- Binding an action onto an existing button means replacing the whole button; list-view data source
  **arguments** are lost when a page is edited afterwards, so write them at create time.
- Detail page: same shape without the filter object: a data view on `$Route`, and child list views whose data
  source microflows take the row's id.
- Build the page per `mendix-pages` and read it back with `(page-view 'Mod.Route_List)`.

A complete example in Mendix CLI forms, with the error path and the page: `rest-call-example.md`.

## 2. Prove it before the page exists: the 60-second runtime test

Deploy-and-click is the slow oracle. A microflow that runs the mapping on the captured payload and returns
a number is the fast one, and it is the only one that catches the §0 range trap. Return
`items × 100 + totalItems` so every failure is a different number: `-1` root never instantiated (range
flag), `200` pagination branch unbound, `2` items branch unbound, `202` correct.

Run it as a testflow: one `assert` on the returned number, then `bin/warm-app.sh test <Module>`
(form and pitfalls: `mendixcli-gotchas.md`, "Testflows are the unit rung"). A testflow stays in the module
as the regression test; a throwaway test microflow does not ship.

---

## 3. Verification checklist: before calling the integration done

1. `(microflow-view 'Mod.ACT_Route_Search)`: the import activity maps **all** occurrences; a single-occurrence
   marker is the silent-EMPTY flag.
2. `(entity-view 'Mod.SearchResponse)` and the mapping's view: both branches present.
3. `curl -s "$URL" | python3 -m json.tool | head`: the payload still has the shape you modelled.
4. The §2 test returns 202.
5. The page, signed in as the role that uses it: every object between the filter and the rows needs a read right, also one no
   widget shows. *Failure (2026-12-28):* the total read 2 above an empty list, with the §2 test green and no diagnostic.

Then in the running app read `[1]` to `[4]` with `(app-log 'error)` and the info lines. Decision tree: `[2]`
zero → call failed; `[2]` large, `[3]` EMPTY → **range flag** (then a dead structure); `[3]` fine, `[4]` zero →
association direction; all fine, page empty → stale deployment or a different variable.

**A clean build is not a working page.** The gate is blind to every row in that tree.

**Unconfigured is not empty: say which, in the text the feature returns.** An integration with no
credentials answers with a guard string (`GRAPH_NOT_CONFIGURED: … a configuration gap, not an empty
graph`) and a transport failure with `GRAPH_ERROR: <status>`; then one question after a deploy tells
the three states apart, where an empty result cannot (2026-09-16, an app-replacement project).

---

## 4. Things that still hold

- Capture the real payload before modelling anything; only the bytes tell you a "code" field holds an id.
- Deploy before concluding anything: a directory timestamp is not a deploy timestamp.
- One session owns writes to a given project.
- Fixture facts cost hours: an endpoint that genuinely returns 0 children looks exactly like a broken
  mapping. Know which fixture id has data before you debug.
- A **published** REST service: authentication, access for the role and execute rights on each backing
  microflow are part of the row, and the URL includes the resource segment. Load server skill
  `mendix-integrations` and `mendix-security`. Prove that no credentials and a wrong password each answer 401.
  One script owns the service and names every resource, because a re-create replaces the resource list.

## Related

- `upstream/skills/rest-between-mendix-apps.md` (if present in the project): when both ends are your own Mendix apps, the
  contract, consumer honesty (stale, "as of", one owner per fact) and the cross-app test ladder
- `learned-constants-and-secrets.md` Step 1: the call needs Basic or OAuth 2.0. From Mendix 11.18 the
  Authentication document (beta) defines it once, and its secrets stay out of committed files
- `mendixcli-idioms.md`, `mendixcli-gotchas.md`: forms and traps for the calls above
- `tool-output-is-not-ground-truth.md`: why the runtime test, not a view, is the oracle
