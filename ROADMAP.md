# Mendix Agent Harness roadmap

As of release [v2026.12.30](docs/releases/v2026.12.30.md). What comes next, in order. A phase starts when the one before it has
evidence, not on a date.

## Done since mid-December

- **Lean reading set.** What every session loads is trimmed and capped (#63, #75). An A/B rebuild of one app showed no speed-up from
  it. Most of what the lean cut took by mistake is back, read only when needed ([`LEAN.md`](LEAN.md), "Restored").
- **Mendix CLI 0.9.0-beta and Mendix 11.18 LTS** for new apps (#96, #97).
- **Safe merges.** `bin/mendix-merge.sh` names what `mendix merge` silently loses (#124).
- **Existing apps.** Change one (#208), map it (#228), review a branch in words (#229), or split it (#229).
- **Migration** pipelines and guides for OutSystems, Java with Angular, and Node with React (#200).
- **Several apps in one system,** one toolkit project per app, with a contract check between them (#226, `skills/multi-app-system.md`).
- **Small-app mode** with an independent judge (#186, #189, #225).
- **Fewer repeated tests** (#192, #193, #196), after internal build studies showed that repeats of a build's own suite found about 0 defects.
- **Secrets.** A commit with a value from the project's `.env` files is refused (#111). The release package holds no dev passwords (#68).

## Next: proof on real cases

- **macOS and Windows.** Build one real app on each. Today both have only an automatic smoke run
  ([latest result](README.md#support-matrix), [what it covers](ham/CI-CROSS-PLATFORM.md)). Building on macOS needs Studio Pro 11.18. On macOS that run does not build or start a real release package.
- **First-time users.** Fix what people outside the team meet on their first run ([`docs/TRY-HAM.md`](docs/TRY-HAM.md)).
- **An existing app, end to end.** One real change on an app in use, and one real migration through the restored route.
- **Delivery.** One deployment to a sandbox, one Team Server round trip, and one hand-over opened in Studio Pro.
- **Other coding tools.** One run with a model other than Claude ([what was checked](docs/harness-field-run-2026-12.md)).

## Then

- **A gate for the whole system** when several apps work together. Today each app has its own.
- **Parallel work through git worktrees,** tried on two copies of one app, with `bin/mendix-merge.sh`.
- **Secrets that stand in the model only.** `bin/mendix-constants.sh list` names suspect constants; no gate stops them yet.
- **Mendix CLI gaps.** Of our 18 observations, 10 are still there on 0.9.0-beta and 4 changed
  ([`ham/VENDOR-ISSUES.md`](ham/VENDOR-ISSUES.md)). Drop a workaround when the CLI no longer needs it.
- **Use the CLI's own commands** where they replace our scripts: `show-conversion-diagnostics` and `export-security-overview`.

## Later

- Follow the Mendix CLI out of beta, and new Mendix versions.
- Measure which gate or review catches each real defect, and drop what never catches anything.
- Several apps in one project root (server, gate and Stage 6 per app).
- What the comparison with the older toolkit still lists as missing: `bin/parity-check.sh` and [`LEAN.md`](LEAN.md).
