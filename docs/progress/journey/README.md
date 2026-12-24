# Journey

`node tests/journey.js` with `DEMO_PW` set, against the app started by `run/start.sh`.

| Run | Result | File |
|---|---|---|
| 1, on a fresh start | 85 of 85 steps pass, 221 s | `run1-warm.txt` |
| 2, after stop and `run/start.sh --keep-data` | 85 of 85 steps pass, 214 s | `run2-cold.txt` |
| Control: the rule "a Limited member opens only drafts and pending entries" switched off in a throwaway copy, area a2 only | 11 of 12: fails at L-2, the changed step, and nowhere else | `control-broken-rule.txt` |

The app came from a copy with only `app/`, `bin/`, `run/`, `RUN.md` and `sources/`.

Before run 1 there were four tries that did not count: twice the tests held all seats of the licence, once a run was interrupted, and once the browser stalled at step J-2. The same actions were repeated 128 times after that without a stall; the cause was not found.

Checked by hand, outside the journey: a scheduled entry is published by itself (83 s after saving, with a publication time 75 s ahead); times typed in a browser in New York for a weblog in Tokyo stay as typed; `run/start.sh` without `DEMO_PW`, with a wrong option, with port 8080 taken, while the app runs, and with `--keep-data` but no data.

Not run: `mendix app test` (no microflow tests), a load test, a test with real mail, calls to the server that go around the screens with a changed request.
