# row-output: captured, not hand-written

`dry-run-2-errors.txt`: stdout and stderr of `mendix script run app/Try.mpr scripts/02-warn.scm --dry-run --output-limit 72000`,
exit 64. Mendix CLI 0.9.0-beta, Linux x64, blank 11.18 app, 2026-12-23. The script makes a module, a page and a microflow
with an unknown variable, and ends with `(find-name "al")`, which gives the long answer. Unedited.

Read by tests/wave2/test-row-restore.sh.
