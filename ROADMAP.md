# Mendix Agent Harness roadmap

Release 2026-12-15 ships `main` at `d815c69` ([release note](ham/RELEASE-2026-12-15.md)). What comes next, in order.
A phase starts when the one before it has evidence, not on a date.

## Next (two weeks)

- **Lean reading set.** Branch `trim/lean-baseline` cuts what the lead reads at Stage 5 from 46,660 to about 27,000 words
  (7 baseline files that no field build cited move to on-demand; the lead reads only its stage's runbook slice).
  It merges only if an A/B rebuild of a field app keeps its quality.
- **Parallel work through git worktrees.** Mendix CLI 0.0.7-beta documents `git worktree add` plus
  `mendix merge BASE MINE THEIRS` for merging two git branches of an app. Trial on two copies of one app first; the
  merge-marker gate already stops a merge that needs Studio Pro.
- **One standard demo sign-in** for every build, and a **hard gate on secrets** in the model, test state and package.

## Then (January)

- An honest end state for unattended runs (release candidate plus the decisions a person must confirm).
- Close the Mendix CLI gaps the field builds logged (91 of 262 findings: REST, task queues, security, demo users, locking).
- Multi-app support in one project root (per-app server, gate and Stage 6), and a gate for the system. One project per app
  works since 2026-12-28 (`skills/multi-app-system.md`).
- Runs on macOS and Windows.
- Adopt `show-conversion-diagnostics`, `export-security-overview` and `mendix agents setup` where they replace our own scripts.

## Later (with Mendix 11.18)

- Follow the Mendix CLI for 11.18.
- Measure which gate or review catches each real defect, and drop what never catches anything.
- Existing-app migrations end to end, and a Studio Pro round-trip.
