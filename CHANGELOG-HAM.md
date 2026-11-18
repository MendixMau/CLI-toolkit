# CHANGELOG-HAM

One line per change on branch `ham` (Mendix CLI fork of mxcli-project-toolkit at 7d7594b0). The night run appends its
self-heal changes at the bottom: `YYYY-MM-DD HH:MM | file | what changed | why (B-n or finding)`.

2026-11-05 | project-bin/mcp-call.py | new: scripted MCP read/apply that always closes its session | 409 on a leaked session
2026-11-05 | project-bin/run-settings.scm | new: MicroflowConstants + DB custom settings | blank 11.16 app exits 104/101 (B-2, B-3)
2026-11-05 | project-bin/mendix-serve.sh, mendix-gate.sh, row.sh, app-run.sh, mendixcli-pack.sh, journeys-lib.js | new Stage 5-7 script net | replaces exec.sh/context-pack/snapshot net
2026-11-05 | skills/mendixcli-gotchas.md, mendixcli-idioms.md | new, ported from the private ham notes, statuses per line | traps and guessed forms
2026-11-05 | bin/gate-check.sh | build-ready: build-agent, Mendix CLI net | mdl-agent and snapshot net are gone
2026-11-05 | agents/ | build-agent replaces mdl-agent; gate/test (Sonnet), review (Opus) | lead keeps the critical path
2026-11-05 | skills/mendixcli-build-loop.md | new: the Stage 5-7 loop | one page instead of exec.sh flow
2026-11-05 | ROUTING-MENDIXCLI.md | new Stage 5-7 router from an earlier HAM run | per-file Mendix CLI translation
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
2026-11-06 | ham/DB-PERSISTENCE.md, ham/BACKLOG.md | folded in from the private ham notes | reference
2026-11-06 | HAM-PORT.md, CHANGELOG-HAM.md | new | port record
2026-11-06 00:58 | skills/mendixcli-idioms.md | 11 rows from the pilot project night run (7 from H, 4 from A0/AM: reserved names, scheduled event arity, transform! keeps type, add-domain entities) | HAM-BUGS B-13..B-36; A0/AM rows kept out of the frozen kit-H for fairness
2026-11-06 00:45 | project-bin/mendixcli-pack.sh | --out now creates its directory and exits 2 when the pack cannot be written | first pack of the run (row 10): docs/packs/ did not exist, the script printed 'No such file' twice and still exited 0 with no pack
2026-11-06 00:55 | skills/mendixcli-idioms.md | 7 rows: (ref data) for settings parts, symbol vs string names, text is a string, menu item on the profile, no display, define once | H run part 1: each failed once, worked on the next try (observer loop, HAM-BUGS B-35, B-36, B-13..B-15)
2026-11-06 01:00 | skills/mendixcli-idioms.md, skills/mendixcli-gotchas.md | goto inside the step, list Find as model data, String unlimited, role home pages + template menu; REST via Java actions, login widgets refused (CE0572/CE6086), mx.data.get off in Strict Mode, row.sh dry reads the saved model | rows 13-16 of arm H (each failed first, worked second)
2026-11-06 01:05 | project-bin/mendix-constants.sh, skills/mendixcli-gotchas.md | the constants body also writes ScheduledEventExecution/MyScheduledEvents from the enabled events; gotcha B-11 | row 30 (SE_Stamdata never scheduled: B-11)
2026-11-06 01:40 | project-bin/mendix-constants.sh, skills/mendixcli-gotchas.md | reverted the B-11 event custom settings from the constants body (they break MxBuild, B-12); gotcha now gives the Java timer route | row 31 (gate build FAIL Argument_AddingDuplicateWithKey)
2026-11-06 02:10 | skills/mendixcli-gotchas.md, skills/mendixcli-idioms.md | XPath token quoting (CE0161 MxBuild only), Java skeleton regeneration with proxies, sudo clone for the caller's transaction, task assignment before SetTaskOutcome, CE0066 after one-to-one cross-module assoc, false CE0108 reproduced; workflow/JS action/list view forms | rows 38-62 of arm H (each failed first, worked second)
2026-11-06 02:20 | bin/status.sh | on the Mendix CLI route (no mdlsource/) count scripts/*.scm, check-PASS rows of GATE-LOG.tsv and DONE plan rows | METRICS line at Stage 6 close said 'scripts 0 written' with 39 row scripts
2026-11-06 14:40 | skills/mendixcli-gotchas.md | B-37 LMDB reader leak in the MCP server: how to see it, what does not free it, the working-copy replay route; build gate rewrites deployment/web under a running app; allow-marketplace-writes | fix round 1 CR-01..CR-10, B-37
2026-11-06 14:40 | skills/mendixcli-idioms.md | refresh without a set, show-message with a parameter, FindByExpression instead of a retrieve in a loop, CE0111 loop names, CE0104 spare end | fix round 1 CR-01 (first tries failed: CE0111, CE0104)
2026-11-06 15:25 | skills/mendixcli-gotchas.md, skills/mendixcli-build-loop.md | replace-microflow! drops omitted steps: helpers edit the current view, lead compares step counts and reads the start log | fix round 1 CR-04 (after-startup lost planner + seed, found by CR-08 test)
2026-11-09 | bin/gate-check.sh, tests/wave2/test-stage6-proof.sh | kit round 2: Stage 6 proof = fresh all-PASS run of each named T-id in tests/results.jsonl vs GATE-LOG.tsv; app-rule rows 1/8/9 required; partial needs dated ACCEPTED-RISK | round 2: close counted fix-run results, rules 1/8/9 partial and green
2026-11-09 | project-bin/journeys-lib.js | record() appends {t, run, id, status} to tests/results.jsonl | the gate had no per-run result file to read
2026-11-09 | skills/journey-proof.md | journeys open from the tab/card/row a user taps; carried context asserted | H2 T-09 opened the form directly, wrong date from the day card
2026-11-09 | skills/mendixcli-app-rules.md | rule 5 across months for every time-based feed; new rule 10 acting user from $currentUser; rules 1/8/9 gate rows | H2 T-04 one date, review S2 SwapProposal/OfferInput, partial rules passed
2026-11-09 | skills/security-is-not-a-later-script.md, agents/review-agent.md, skills/mendixcli-build-loop.md | rule 10 review row S2; Stage 6 text; routing re-rendered | kit round 2
2026-11-18 | project-bin/mendix-java.sh, mendix-gate.sh, mendix-serve.sh, app-run.sh, bin/init-project.sh | JDK 25 resolved (env, JAVA_HOME, java_home, /usr/lib/jvm, PATH) instead of the macOS Temurin path; one-line install hint when none | Linux smoke L-18
2026-11-18 | project-bin/mendix-postgres-run.sh | new: write Default.conf (inline HOCON block) from MX_DB_*/DATABASE_URL, set admin user and password, run bin/start; refuses a second instance | run-app is HSQLDB only, L-19/L-20, issue #11
2026-11-18 | project-bin/mendix-container.sh, ham-linux.Dockerfile | arch detected (amd64/arm64), host via host.docker.internal on Linux (192.168.5.2 on macOS), native MENDIX_BIN bypasses the container on Linux, one engine folder for every script: MENDIX_ENGINE_DIR (default ~/Mendix/engine; native CLI at mendix-cli/mendix, container CLI at mendix-cli-linux-<arch>), clear message when the CLI is not there | assumed macOS arm64 + colima, L-25, issue #6
2026-11-18 | skills/mendixcli-gotchas.md | Linux rows: JDK 25, native CLI, 'off, 12-char passwords, 402, package output, single opener, HSQLDB only | Linux smoke L-18..L-25
2026-11-18 | project-bin/*.sh, bin/init-project.sh, skills/mendixcli-gotchas.md, mendixcli-build-loop.md, HAM-PORT.md | MOVED: the default CLI path is now ~/Mendix/engine/mendix-cli/mendix (was a personal run folder); a CLI left in the old folder is not found, and container mode now keeps its toolchain state in $MENDIX_ENGINE_DIR/mx-home-linux (an old mx-home-linux is not picked up: move it too); move the CLI or set MENDIX_BIN / MENDIX_ENGINE_DIR | one engine-dir default, no personal folder name in the tree
2026-11-18 | ~20 files (skills, ham/, ROUTING-MENDIXCLI.md, HAM-PORT.md, LEAN.md, bin/, project-bin/journeys-lib.js, tests/wave2/) | scrubbed private names, no behaviour change: the pilot project name, a run label relabelled 'arm H', a client microflow name, the pilot app's Dutch model names (now neutral English examples), the owner's personal name (now 'the project owner' / 'Alex Example' in a sign-off fixture), the old example app name (now example-app / @example.com test emails), and the private toolkit folder (now an optional private company brain, wired by bin/wire-company-brain.sh) | public repo: no project, client or personal names (older commits still carry them)
2026-11-18 | bin/init-project.sh, ham/BACKLOG.md, HAM-PORT.md, ROUTING-MENDIXCLI.md | scrub follow-up: secrets deny entries ~/.mxtk-secrets and ~/.*-secrets (projects with the older entry keep it: the script only appends), experiment-folder references made neutral, company-brain rows point at bin/wire-company-brain.sh | public repo: no run-folder names
2026-11-18 | bin/harvest-learnings.sh, skills/mendixcli-build-loop.md | harvest reads FINDINGS.md and CHANGELOG-HAM.md and drafts gotcha lines; Stage 7 calls it | issue #5: nothing a build learned reached the toolkit
2026-11-18 | skills/mendixcli-build-loop.md, bin/status.sh | pipeline-mode table for the Mendix CLI route; status prints the active mode | issue #4: nothing read Pipeline mode after exec.sh was cut
2026-11-18 | bin/harvest-learnings.sh, skills/mendixcli-build-loop.md, tests/wave2/test-harvest-findings.sh | date strip no longer over-matches, fixed 'project' label in inbox names, mawk-safe heading regex | review of #20
2026-11-18 | bin/harvest-learnings.sh, tests/wave2/test-harvest-findings.sh | inbox file names pick the next free -N, never overwrite | review of #26: fixed 'project' label made two same-day harvests collide
