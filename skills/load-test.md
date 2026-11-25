# Skill: load-test — record the real page, replay it, and say what the number does not prove

**Applies to:** any Mendix CLI project with a runnable app. On request only: a
load test is never a build-plan step and never a gate.
**Purpose:** answer "does this page hold up under N at once" without correlating Mendix's
client protocol by hand, and without a report that overclaims.
**Source:** a field implementation on a warehouse demo app (Mendix 11, old-tool route,
traces on), 16 recorded runs from 2026-09-09 to 2026-10-08, bursts of 1000 and
2000 concurrent calls. Every trap below was hit in those runs, except trap 9, which comes from
parallel journey runs against local apps.
UNVERIFIED on Mendix CLI 11.16.

**Instrument:** none ships. Build it in the project's `tests/` on `tests/lib.js` (`login`,
`settle`, `logout`). No Mendix CLI equivalent of the trace probe: the target is chosen by
response size. This file holds the method and every judgement; the script fetches facts only
(`skills-over-scripts.md`).

---

## Why record and replay, not hand-written requests

A Mendix page does not call a public API. The client posts to `/xas/`, and in Mendix 11 every
client-invoked microflow is action `runtimeOperation` with an opaque `operationId`. Writing
that payload by hand is a guess, and it changes between versions. Classic protocol tools hit
the same wall: ids and the CSRF token must be correlated after every release.

The recipe skips correlation entirely:

```
1. Playwright logs a real persona in and opens the page      (lib.js login, a nav click)
2. record every POST to /xas/ while the page loads, and
   each response's size                                      (page.on('request'))
3. pick the biggest response (trap 3); `(page-view 'M.P)` +
   `(microflow-view ...)` of its data-source flows: does it write?
4. replay the chosen call with that session's cookie and the
   token: mx.session.sessionData.csrftoken (Mendix 11 has no
   getCSRFToken), refuse to fire if empty                    (raw node:http)
5. ramp → burst → optional ladder → one lone request after
```

After a release you re-record, one command. Nothing to re-correlate.

A k6 script fed from a HAR export works too, but the HAR carries one live session cookie:
replayed as-is, 1000 virtual users are one session, and the cookie expires mid-run. Each VU
must log in itself. Delete the HAR afterwards; it holds a live session.

## When to run it

| Situation | Run? |
|---|---|
| The user asks "will this hold N users", before a go-live or a sizing talk | **Yes**, on the page they name |
| Journeys for that page are red | No. A broken page under load measures the breakage. |
| As evidence a module is done | **No.** Load is not correctness. |
| Against a shared or production environment | Only with the owner's written yes. A burst is indistinguishable from an attack. |
| The chosen call writes (create, commit, move, submit, import), or step 3 could not show it does not | **Refuse** unless the user explicitly allows writes on a throwaway database |

## The traps, each paid for

**1. HTTP 200 on a failed action.** Mendix answers 200 and puts the failure in the JSON body
under `error`. Counting status codes reported 0% errors over a broken service. Count
transport errors and application errors separately; parse every body.

**2. A caught failure leaves the page green.** A handler that catches an upstream REST
error lets the page render with no `error` body. No Mendix CLI equivalent of the activity-span
walk: read `(app-log 'error)` for the burst window; the report says a failure caught without a
log line is invisible to this run.

**3. The wrong call gets hammered.** Every recorded call reads `runtimeOperation`, so a label
regex cannot tell the grid's data fetch from a keep-alive. Measured: the most frequent call
was a 771-byte no-op; replaying it measured the HTTP dispatcher and reported it as the page.
Choose by the biggest response, and say in the report that the choice was not evidence-backed.

**4. The tape holds the previous page.** Login and the page you parked on fire microflows too.
Measured: without clearing, six dashboard microflows topped the candidate list of a list-page
test. Park on another page, clear the recording, navigate, then prove you landed (a ready
selector, not caption text that sits in the nav on every page).

**5. A server-side read looks on when it is off.** Past incident (old route): two full runs
printed `serverSide: null` because the trace check was "the service name is listed". Here: an
`(app-log 'error)` that cannot be read for the burst window is an **instrument FAULT** (exit 2).

**6. The harness throttles itself.** Node's `fetch` pools sockets, so "1000 concurrent" became
"N concurrent, queued" and the app got the credit. Use `http.Agent({ maxSockets: Infinity })`
and fire the whole burst before awaiting any answer. No socket timeout: a 90 s answer is a
finding, a 30 s cut-off relabels it as a harness error.

**7. Whose limit was hit.** On the ladder, classify every stop:

| Error | Who broke |
|---|---|
| `ECONNRESET`, `ECONNREFUSED`, `EPIPE`, 5xx, error body | **the app** |
| `EADDRNOTAVAIL`, `EMFILE`, `ENFILE` | **the harness** (~28k ports per destination, TIME_WAIT ~60 s carries across rungs) |

After each rung send one lone request. A rung that answered thousands and then cannot answer
one is a server that fell over late, and the rung's percentiles called it a pass.

**8. Requests are not users.** One recorded cookie replayed by every worker is N concurrent
*requests* on one session. For users: log in K separate sessions and round-robin their
cookie and token pairs, from K **distinct** accounts. Two live sessions on one account can
degrade each other (measured: both lost their navigation menu), which reads as "the app got
slow". lib.js `login` refuses a second open session: K sessions need their own login loop.
End every session with lib.js `logout` (the xas logout action); closing the browser context
leaves it alive against the runtime's session cap.

**9. A local app without a licence caps sessions at 6.** A trial runtime allows 6 concurrent
users ("Maximum number of sessions exceeded!") and stops itself after a random 2 to 4 hours
("LicenseService: Maximum run time exceeded"). Both read as the app failing under load. On a
local trial, more than 6 sessions is not a test: use a licensed runtime or a cloud sandbox for
user counts above 6, and check uptime before a long run. Concurrent *requests* on one session
hit no such cap in the field runs: the 1000 and 2000 bursts ran on one session.

**10. The percentiles are the client's.** No Mendix CLI equivalent of server-side percentiles.
An empty `(app-log 'error)` is not "no request failed": trap 1's parsed bodies are the count.

**11. An empty database is a different app.** A p95 on 50 rows says nothing about 5 million.
State the row counts of the entities the page reads, and look at the query plan or missing
indexes before blaming the runtime. This is the honest half of "load testing is theatre".

## Reading the result

| Run says | Verdict |
|---|---|
| 0 transport, 0 app errors, lone request after answers, `(app-log 'error)` empty for the window | **PASS for this call, this data, this host**: nothing more |
| App errors > 0 or 5xx | **FAIL**, name the page, the call and any `(app-log 'error)` line |
| Stopped on `EADDRNOTAVAIL`/`EMFILE` | **Harness limit**, not a finding about the app |
| `(app-log 'error)` not readable for the window | **FAULT**, no server-side claim may be made |
| Target picked by size (always, on this route) | Report it, with that caveat in the first line |

Field numbers, for scale: bursts of 1000 on one session gave p95 between 0.2 s and 4.6 s
across runs with 0 errors; 2000 gave 1.2 to 11.5 s. All local, one account, one replayed call.
That is "the runtime absorbs 1000 calls at once on a laptop", not "1000 people can use it".

## Reporting

Four lines, every time:

```
load · <page> → <call picked by size, bytes> · <host> · <data: rows in the entities read>
  burst <N>: p50/p95/p99 <..> · transport <t> · app errors <a> · lone request after: <ok|fail>
  sessions: <K> on <A> distinct accounts   [or: one session, so concurrent requests, not users]
  Read as: <the PASS row above, verbatim>. Not: production capacity.
```

Write the full run to `tests/e2e/artifacts/loadtest-<timestamp>.json`, with the recorded
calls, their response sizes and the chosen target, so a reader can check what was hammered.

## Related

- `skills/testing-shape.md`: the module shape this sits outside of
- `skills/monkey-test.md`: the same "what a clean run is not allowed to mean" discipline
- `skills/e2e-harness-base.md`: login, persona and the no-unapproved-fix rule
- `skills/tool-output-is-not-ground-truth.md`: why a quiet run is not a passing one
