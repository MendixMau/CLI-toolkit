# BRD validation report

Checked: 13 BRDs, 50 use cases, 110 acceptance criteria, 33 entities and enumerations, 46 screens, 68 microflows (script `analysis/roller/check_brds.py`).

| Check | Result |
|---|---|
| 1 Duplicate entities or concepts | 0 |
| 2 Conflicting rules: differences between source and scope are decided in PROJECT.md, stage 2 rows | 0 open |
| 3 Orphans: 26 scope entities mapped, every screen in a use case | 0 |
| 4 Broken relationships | 0 |
| 5 Low confidence: every rule carries a source reference in its KB file | 0 |
| 6 Process reconciliation: code only, no documents beside the scope | n/a |
| 7 Negative claims: dead settings and unreachable code are marked in the KB files with the file searched | 0 |
| 8 Prototype routes | checked at Stage 3 |
| 9 Business invariants (`bin/integrity-plan.sh --brd-only`) | 0 |

Issues: 0


## Stop condition

Clean: 0 issues.
