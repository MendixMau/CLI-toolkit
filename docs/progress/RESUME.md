# RESUME.md

## Where we are

SafePlate, a full requirements-driven build from `sources/`, unattended (interview mode auto), branch `exp/lean-complex-normal`.
Stages P to 5 are done; Stage 6 (test and release) is recorded in `docs/progress/STAGE6-CLOSE.md`. There is no Stage 7 cutover: no old
data exists.

## How to run it

`RUN.md`: `run/start.sh`, `run/stop.sh`, with `DEMO_PW` in the environment. For work on the model: `bin/mendix-serve.sh start`, then
`bin/mcp-call.py`, and `bin/warm-app.sh up` with `MX_Oversight_DemoMode=true` and `MX_Oversight_DemoPassword` set.

## What a person still has to do

- Confirm or overturn the ✋ decisions that auto-mode assumed: `PROJECT.md`, rows marked ASSUMED.
- Read the known limits in `docs/progress/FINDINGS.md`.

## Traps

- Do not rebuild pages while tests run on the warm app: the running app then refuses its own pages ("failed for security reasons").
- The trial licence allows six users at the same time; the tests use at most five.
- T-06, T-15, T-18 and T-20 need fresh demo data (T-09 and T-10 must run before T-06): start on an empty database before a full or smoke run. `FRESH=1` makes T-18
  and T-20 check the exact figures.
