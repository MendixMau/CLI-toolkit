# BRD validation report

Nine BRDs (F001 to F009) checked against `sources/SPEC.md`, by reading the whole specification again after writing them.

| Check | Result |
|---|---|
| Mechanical validator (`brd-report.sh`) | 25 of 25 use cases complete, 52 of 52 business rules, every entity and enumeration reference resolves |
| Orphans | none: every use case UC-01 to UC-25 and rule BR-01 to BR-52 sits in exactly one BRD |
| Worked examples recalculated | 63/83 = 75.9 B; Q1 alone 75.9 C; with a failed sample 65.9 C; 1,113.75 gives 1,114; with -10 1,002.375 gives 1,002 |
| Demo data against the rules | a run with today gives 1 action, 1 request, 1 penalty and 1 inspection, as README says |
| State tables | every event of 5.1 to 5.4 has a use case and a microflow |

## Found and corrected while checking

- Enumerations were named and not declared: declared once each, shared ones in F001.
- F006 left out that a lead can hand in a Failed sample again: added.
- F007 left out that a contact also reads the extension requests: added.

## Open points

Twelve points the sources leave open are ASSUMED with the simplest reading (`openQuestions` in the BRDs) and go into `RUN.md`.

## Stop condition

Clean — 0 findings outside the known-gap baseline.
