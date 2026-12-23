# fixtures/journeys-uptime: captured, not hand-written

Read by `tests/wave2/test-journeys-uptime.sh`. Captured 2026-12-23 from `app/.mendix-cache/cli/run/runtime.log` of the canary
app (Mendix CLI 0.9.0-beta, runtime 11.18.0, Linux x64), whole lines, nothing edited.

| File | What |
|---|---|
| `runtime-trial.log.txt` | a start with no licence, from the licence block to "Container start took", then a reload 18 s later ("Application model has been updated"), which writes no second start line |
| `runtime-shutdown.log.txt` | the end of the log after `(stop-app!)`, "Mendix Runtime is now shut down" last |

The test moves the times: every stamp shifts by one amount, so the start lies N minutes back, and the file's mtime becomes
the time of its newest line. NOT captured (no licence here): a licensed runtime's log. The test derives it by deleting the
trial WARNING line.

Also seen on that app: `bin/warm-app.sh up` after a domain change (`applied restart`) empties the log and writes a new start
line; under `TZ=Asia/Singapore` the log's times are Singapore time.
