# SafePlate: judge report (INTERIM, no verdict)

Started 2026-12-24 23:12 UTC. Interim state at 23:29 UTC.

**The checks have not been run.** `checks.enc` has not been decrypted: that step was refused by the permission control of
the judging session. No check has a result, so there is no verdict. Everything below comes from the sources, the running
app and the model only.

## Score sheet

| | |
|---|---|
| Serious / medium / minor, so far | 0 / 0 / 1 |
| Checks passed / not run | none run; all NOT RUN: checks not decrypted |
| Use cases right of 25 | not established |
| Scores (integration, security, look, model) | not given until the checks have run |
| Verdict | none |

## Fault so far

**F-01, minor. Reasons accept more text than allowed.** Roles: team lead, inspector, legal officer, administrator.
Source: section 3 gives texts at most 200 characters unless marked L; return, cancellation, rejection and decision reasons
are not marked L. Seen: `ACT_Reason_Confirm` refuses only above 2000 characters, and `RUN.md` says the same. Read in the
model, not tried on a screen. Checks failed: not known.

## What was tried on the running app

- Start from an empty database and `--keep-data` restart: both `READY`. After the restart the changed penalties, the
  inspections and the dashboard figures were still there.
- Inspection I-0008: submission without a remark on a Non-compliant answer refused with a message naming Q1. Its
  successful submission was not tried.
- I-0007 approved by a lead: action A-0011 made, deadline 7 Jan 2027, establishment rating B.
- Penalty on I-0004: created, changed, proposed, approved by the other legal officer; EUR 810, as BR-36 gives.
  An empty motivation is refused. Settlement was not tried.
- Action A-0002: reported by its contact, verified by the inspector.
- Laboratory: a 503 gives Retry; the next synchronisation sent it with the same request id; results were processed;
  duplicate events changed nothing. Not tried: time limit, rejection, four failures in a row, unreachable laboratory.
- Daily processing twice with the same date: 1/1/1/1, then all 0.
- CSV export for an auditor, without a date range: the columns of BR-46.
- Direct access through `/xas/`: seven users asked for the object ids an auditor had seen and got only rows of their own
  scope. Fifteen replayed operations by users who may not do them: refused, empty, or a form without its record; nothing
  was carried out. Positive controls exist for approve inspection, create and approve penalty, open the report form and
  verify, not for submit.

## Not covered yet

All checks; conflicts of interest, planning, extensions, contact links, checklist versions, holidays and settings by
screen; double clicks and stale data; the full free pass per role; part of the model review. Screenshots in `shots/` cover
the pages of a team lead, an administrator and a contact at 1280 and 390; pages of the other roles and I-0008 at 390 are
missing.
