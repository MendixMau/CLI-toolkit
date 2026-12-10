# fresh-clone-files: captured, not hand-written

`init-written.gitignore` is the first 9 lines of a field build's `.gitignore` (build commit e2ebe6f, 2026-12-09):
exactly the block `bin/init-project.sh` wrote before field round 3 (no `theme-cache/`). The build later added
`sources/`, `.demo.env` and `app/theme-cache/` by hand; those lines are left out. Read by
tests/wave2/test-fresh-clone-files.sh.
