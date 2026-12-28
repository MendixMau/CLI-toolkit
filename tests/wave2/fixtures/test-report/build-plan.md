# Build plan

## Phase 1 — Foundation

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 2 | BUILD | `scripts/01-domain.scm` — shared foundation, app scaffold | module roles, 6 user roles, 20 entities, 15 form objects, 18 enumerations, indexes, access rules, security level production | 1 | `security-is-not-a-later-script`, server `mendix-domain-model`, `mendix-security` | built |

## Phase 5 — Operations and close

| # | Kind | Step | Produces / Proves | Depends on | Skills | State |
|---|---|---|---|---|---|---|
| 26 | BUILD | `scripts/17-start-run.scm` — shared foundation, app scaffold | home per role, `run/start.sh`, `run/stop.sh`, `RUN.md`; Start | 25 | `build-judge` (run contract), server `mendix-app-run` | built |
| 29 | HARNESS | `bin/mendix-gate.sh build FoodSafety`, then LOOK + CONFIRM per `module-review.md`, lint, full `node bin/journeys-run.js --module FoodSafety` | no FAULT, `N of N pages reviewed`, N of N planned proofs ran | 28 | `module-review`, `testing-shape` | built |
