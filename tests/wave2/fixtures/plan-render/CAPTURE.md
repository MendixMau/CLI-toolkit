# plan-render fixtures: captured, not hand-written

Captured 2026-12-16, verbatim, from three Mendix CLI (HAM) field builds. Nothing was edited. Each BRD sits in
`<case>/brd/` because the repo ignores `analysis/`; the test copies it to `analysis/idea/knowledge-base/brd/`.

| Case | Source build | Files | What it exercises |
|---|---|---|---|
| `single-brd` | PurchaseRequests lean A/B build (requirements-driven, 1 BRD, 20 use cases) | `architecture/build-plan.md`, `architecture/coverage-ledger.md`, `docs/progress/TEST-PLAN.md`, BRD F001 | `Row NN` + plain `claims:` blocks under a separate heading; single-file ledger; 50 wildcard claims, 0 exact |
| `per-brd-dirs` | purchase-requests build (5 BRDs) | plan, TEST-PLAN, `architecture/modules/*/coverage-ledger/F00n-*.md`, BRDs F001-F005 | claims between one-row tables (row = the table line), BRD-prefixed pointers, per-BRD ledger files, a few exact pointers |
| `no-claims` | nine-BRD migration build (packing logs) | plan, TEST-PLAN, the F009 ledger and BRD only | a plan with no `claims:` at all whose hand ledger was written by a project-local generator that mapped BRD elements to rows by module and kind |

Expected, measured on the full builds (the fixture asserts the same on these files):

- `single-brd` --adopt: 50 of 50 hand (pointer, row) pairs reproduced; engine UNCLAIMED 0; 579 leaves claimed, 0 by an exact pointer; use case with no test: UC-08 only.
- `per-brd-dirs` --adopt: 72 of 72 pairs over 5 files; engine UNCLAIMED 0 in each; untested: UC102, UC202, UC304.
- `no-claims` --adopt: refused, "not comparable: hand Table 1 maps rows, the plan has no claims:"; the 9-row hand ledger
  is left untouched (the plan claims nothing, so that table was never a join of the plan). Its tests cite BRDs and rules
  (`F002 confirm (rules 4, 26)`), never a use-case id: use cases are not comparable, no stubs are written, and the BRD no
  test names is reported (F009 here; F007 and F009 of 9 on the full build).
