# fresh-clone-files: captured, not hand-written

`init-written.gitignore` is the first 9 lines of a field build's `.gitignore` (build commit e2ebe6f, 2026-12-09):
exactly the block `bin/init-project.sh` wrote before field round 3 (no `theme-cache/`). The build later added
`sources/`, `.demo.env` and `app/theme-cache/` by hand; those lines are left out. Read by
tests/wave2/test-fresh-clone-files.sh.

`dispute-blanket.gitignore` is the whole `.gitignore` of the 5-app field build (ham-build-dispute-orchestration,
commit 58b7ab8, 2026-12-09), verbatim: the granular `apps/*/…` lines plus the blanket `apps/` line (line 20) that left a
clone with no models (field round 4). The build itself later dropped that line by hand (08e895c9).
