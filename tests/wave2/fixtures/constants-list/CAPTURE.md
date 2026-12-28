# mendix-constants.sh list captures (Mendix CLI 0.9.0-beta, Linux x64, 2026-12-28)

Read by `tests/wave2/test-constants-list.sh`. Sample app: a blank app (`mendix app create --target-version 11.18`), then
`sample.scm`: one constant per verdict, known by construction, with made-up values that must never be printed, a start-up flow and
one scheduled event. The two
`FeedbackModule` constants and the two demo users came with the blank app.

| File | Command |
|---|---|
| `run.txt` | `mendix script run <App.mpr> bin/handover-facts.scm --dry-run --lines-only --fuel 4000000000 --time-limit 300 --output-limit 1000000`, exit 0 |
| `run-renamed.txt` | the same after the configuration `Default` was renamed to `Local` (`transform!`, `(with x 'name "Local")`), exit 0; the first version of the script raised MML5014 there |
| `run-noconfig.txt` | the same after every configuration was removed (`remove-element!`), exit 0 |
| `run-credential.txt` | the same after `sample-credential.scm`: Case1 to Case7 hold a credential in the value, Case8 to Case15 do not |
| `run-fuel.err` | stderr of the same with `--fuel 1000`, exit 64 (path of the script shortened to `bin/`) |
