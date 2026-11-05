# CHANGELOG-HAM

One line per change on branch `ham` (Mendix CLI fork of mxcli-project-toolkit at 7d7594b0). The night run appends its
self-heal changes at the bottom: `YYYY-MM-DD HH:MM | file | what changed | why (B-n or finding)`.

2026-11-05 | project-bin/mcp-call.py | new: scripted MCP read/apply that always closes its session | 409 on a leaked session
2026-11-05 | project-bin/run-settings.scm | new: MicroflowConstants + DB custom settings | blank 11.16 app exits 104/101 (B-2, B-3)
2026-11-05 | project-bin/mendix-serve.sh, mendix-gate.sh, row.sh, app-run.sh, mendixcli-pack.sh, journeys-lib.js | new Stage 5-7 script net | replaces exec.sh/context-pack/snapshot net
2026-11-05 | skills/mendixcli-gotchas.md, mendixcli-idioms.md | new, ported from personal-toolkit/ham, statuses per line | traps and guessed forms
2026-11-05 | bin/gate-check.sh | build-ready: build-agent, Mendix CLI net | mdl-agent and snapshot net are gone
2026-11-05 | agents/ | build-agent replaces mdl-agent; gate/test (Sonnet), review (Opus) | lead keeps the critical path
2026-11-05 | skills/mendixcli-build-loop.md | new: the Stage 5-7 loop | one page instead of exec.sh flow
2026-11-05 | ROUTING-MENDIXCLI.md | new Stage 5-7 router from procureflow-ham-b3 | per-file Mendix CLI translation
2026-11-05 | 72 files | cut mxcli/MDL/Studio Pro-only skills and scripts | no dead routes
2026-11-05 | bin/lib/skill-routing.tsv, render-routing.sh, README, ROUTING.md | re-rendered without cut files, mdl token -> build | routing check green
2026-11-05 | bin/gate-check.sh, skills/brd-to-build-plan.md | module close row = bin/mendix-gate.sh build <Module> | verify-module.sh was mxcli
2026-11-05 | skills/mendixcli-gotchas.md | HAM-BUGS B-1..B-10 folded in; harness owns blank-fix | coordinator facts
2026-11-05 | project-bin/mendix-serve.sh | defers to a server it did not start (port answers, or a process holds the .mpr) | harness serve.sh owns arm H on 7363
2026-11-05 | project-bin/* | find app/*.mpr as well as ./*.mpr | harness layout app/App.mpr
2026-11-05 | project-bin/mendix-constants.sh | new: constants re-sync forms, harness tools/mfconst-sync.scm first | B-2 after every constant change
2026-11-05 | CLAUDE.md, README, runbook, ba/architect agents, intake Q13 | fork banners, no .test.mdl | Stages P-4 unchanged
2026-11-06 | bin/init-project.sh | rewritten without mxcli init; --blank; merges .mcp.json/settings.json | brief
2026-11-06 | skills/mendixcli-idioms.md | add-entity! name is a symbol (MML5009) | smoke test
2026-11-06 | ham/DB-PERSISTENCE.md, ham/BACKLOG.md | folded in from personal-toolkit/ham | reference
2026-11-06 | HAM-PORT.md, CHANGELOG-HAM.md | new | port record
2026-11-06 00:58 | skills/mendixcli-idioms.md | 11 rows from the Roostercommissie night run (7 from H, 4 from A0/AM: reserved names, scheduled event arity, transform! keeps type, add-domain entities) | HAM-BUGS B-13..B-36; A0/AM rows kept out of the frozen kit-H for fairness
2026-11-06 00:45 | project-bin/mendixcli-pack.sh | --out now creates its directory and exits 2 when the pack cannot be written | first pack of the run (row 10): docs/packs/ did not exist, the script printed 'No such file' twice and still exited 0 with no pack
