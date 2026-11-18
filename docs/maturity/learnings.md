# What we learn about HAM (Mendix CLI 11.16.x) — running record

One line per learning. Status: **V** = verified on a real run (source cited), **D** = desk finding from repo text,
**U** = claimed but unverified on 11.16.1. Newest first. Add, never rewrite; supersede with a new line.

## 2026-11-18 — maturity review (desk, no CLI available in the review container)

| # | Learning | Status | Evidence |
|---|---|---|---|
| L-01 | Per-row model gate is fast: `mendix check` 0.2–0.3 s, MCP apply 0.1–2 s on a blank app. | V | `CLI-11.16.1-DIFF.md` § Benchmark |
| L-02 | Build and app start on 11.16.1 were not benchmarked on the dev Mac (MxBuild 11.16.1 refused/absent). Container mode: start-app! cold ~60 s, hot 7 s, measured once. | U | `CLI-11.16.1-DIFF.md:107-126`; commit `19da937` |
| L-03 | No hot reload: every model change = repackage + runtime restart. Browser tests dominate fix rounds (31–56 min per arm vs builds 3–6 s). | V | `skills/mendixcli-build-loop.md:93-100` |
| L-04 | `mendix run-app` starts on an empty database every run; external-DB route via Default configuration is untested. | V / U | `ham/DB-PERSISTENCE.md` (F-17, probe step 1 open) |
| L-05 | MCP server serves ONE client; a client that leaves without DELETE blocks all later clients with HTTP 409. | V | `skills/mendixcli-gotchas.md:40` |
| L-06 | MCP server leaks LMDB reader slots; ~100 calls fill 126 slots and `(save!)` fails MDB_READERS_FULL (B-37). Unverified on 11.16.1. | V (11.16.0) / U | `skills/mendixcli-gotchas.md:176`; `CLI-11.16.1-DIFF.md:97` |
| L-07 | `replace-microflow!` silently drops every step the notation omits. | V | `skills/mendixcli-gotchas.md:191` |
| L-08 | The server holds the .mpr open for writing; check/dry-run/package/run-app work on the SAVED files beside it. A gate never sees unsaved work. | V (11.16.0) / U | `skills/mendixcli-gotchas.md:45` |
| L-09 | Scheduled events: enabled event does not run locally (B-11); writing the custom settings breaks MxBuild (B-12). Java timer route used instead. | V | `skills/mendixcli-gotchas.md:151-153` |
| L-10 | No unit-test runner and no trace on the Mendix CLI route; Unit and Trace rungs are "not available". | D | `skills/testing-shape.md:16,42-43` |
| L-11 | Marketplace download still needs mxcli (`mxcli marketplace download`, PAT) then `mendix module-import`. | V | `skills/mendixcli-gotchas.md:76-78` |
| L-12 | Hybrid probe (older versions): mxcli v0.26.0 ran a HAM-written 11.16.0-rc.2 model with HAM's MxBuild; data survived restarts; restart 14–18 s vs ~2.5 min; mxcli left the .mpr and all mprcontents hashes unchanged; no mechanical lock — one writer by agreement. Not repeated on 11.16.1. | V (rc.2) / U | `ham/DB-PERSISTENCE.md:28-42` |
| L-13 | macOS has no MxBuild 11.16.1 download; Linux and Windows only. | V | `skills/mendixcli-gotchas.md:36`; `CLI-11.16.1-DIFF.md:6-10` |
| L-14 | Apply-format knowledge is 85 idiom rows + ~48 gotchas (26 error codes), prose only — no code-keyed lookup. mxcli equivalent: 207 ledger entries + `bin/bug-lookup.sh` + `bin/mdl-rules.sh`. | D | `skills/mendixcli-idioms.md`, `skills/mendixcli-gotchas.md`; upstream `bug-logs/mxcli-bugs.md` |
| L-15 | The kit's lean cut removed CLI-agnostic skills (requirements-driven Stage 0–1, multi-app), not only mxcli ones. | D | `LEAN.md`; `skills/conversion-runbook.md:83` |

## Open probes (owner's machine, both CLIs installed)

- P-1 Re-run the hybrid probe on HAM 11.16.1 + current mxcli (protocol in the maturity report, § Hybrid).
- P-2 External-DB route for `run-app` / `start-app!` (`ham/DB-PERSISTENCE.md` steps 1–4).
- P-3 B-37 slot leak and gates-beside-server on 11.16.1.
- P-4 Claude Code connected through `.mcp.json` end to end (`HAM-PORT.md` "Not tested").
- P-5 UnitTesting Marketplace module driven from the CLI as a unit rung.
