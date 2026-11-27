# Testing shape: field cases and the container route (on demand)

**Applies to:** Mendix CLI 11.16, read beside `testing-shape.md`.
**Purpose:** the field cases behind `testing-shape.md`'s rules and its old-route container section, moved here
verbatim (2026-11-27) so the shape table, the false-green register and the controls read on their own. Open it
before running the app in Docker or any container, or when you need the case behind a rule.

## §1: the non-persistent module case (moved from the Data note)
>
> Confirmed 2026-08-06 on a live build: one module was entirely the second shape — every entity it
> owns is non-persistent, the screens are read-only over REST, and its spec already compared the
> rendered row count against the upstream `pagination.totalItems`. Forcing a count onto it would
> have added a check that could only ever pass.

## §2: why Trace mattered (moved)
> **Why Trace mattered.** In the 2026-08-05 per-module fan-out, 3 real model bugs were found and **2 of
> the 3 were found by Trace alone**. `(app-trace 100)` reaches activity level with
> `(failed ...)` (V 11.16.1, probeC 31).

## §4a: the case behind the failure mode (moved)
Found 2026-07-30 in a warehouse-management project: twelve "Route List" failures, an entire theory
about a missing module and a dead mock service — all one nav click that never happened. Caught by a
human looking at the screenshot, not by the suite.

## §5: the container route (moved)
> ### Old route: Docker or any container is NOT a safe default if the app calls host services by `localhost`
>
> **Confirmed the hard way, 2026-08-06.** Inside a container, `localhost` is **the container**, not your
> machine: `http://localhost:3001/...` (the mock API) was unreachable (000) while
> `http://host.docker.internal:3001/...` returned 200. A microflow with the URL hardcoded to `localhost` never
> makes the REST call, and the same applies to an OTel endpoint (`localhost:4318`).
>
> **How it presents, and why it is dangerous:** an empty grid *and* an empty span set. Every trace assertion
> would pass **vacuously** on zero spans, leaving only a row-count failure, which sends you debugging the page.
> The correct verdict is ***the run is invalid***, not *the feature failed*.
>
> **Before running in a container, check whether the app calls anything on the host** (a mock, a collector, a
> database, any integration). If the URLs are hardcoded to `localhost`, run natively with `(start-app!)` or
> parameterise those URLs to `host.docker.internal` (**a model write**, ask first). Do not "fix" the resulting
> emptiness in the test.

## Moved from testing-shape.md (2026-11-27, word budget)

The session-pool case (§4a Platform notes): Measured 2026-08-31 on a Mendix 11.13 app: a narrated tour of 16 steps
scored 0, with each step labelled `(as (not signed in))`, and the only honest evidence was one line in
`(app-log 'error)` — `ERROR - Connector: ... Maximum number of sessions exceeded! (You are currently using a trial
license)`. Sixteen "defects" that were one leaked session pool.

**Why scoped (#274):** unscoped regression re-proved each UI-only change 5-10x, and **143 minutes** of unit tests
(no Unit default set) found stale strings, not one logic bug.

Two §4 register rows for an old engine (no Mendix CLI unit runner):

| Part | How it goes green while broken | Guard |
|---|---|---|
| **Unit** | **A unit runner can silently drop the first test** when the file opens with a header comment. The count looks plausible and nothing warns (2026-08-05, old engine). | No Mendix CLI equivalent (no unit runner). If a project has one: compare the listed count against the file's test count before trusting a run. |
| **Unit** | **Expectation forms other than plain equality can be dropped silently** — `length(...)`, `!= empty`, `> 0` parsed to no visible assertion, 8 of 14 tests in the only file in existence (2026-08-05, old engine). | No Mendix CLI equivalent. If a project has a unit runner: write every expectation as plain equality and confirm each test lists its expectation. |
