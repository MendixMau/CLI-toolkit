---
name: Bug
about: A reproducible defect in a script, skill, or pipeline
title: "[bug] "
labels: kind/bug, lane/direct, needs/triage
---

<!-- docs/RELEASE-PROCESS.md §1. No client data: no client/vendor/person names,
     codenames, internal hosts, or real local paths anywhere below — see CLAUDE.md's leak-guard
     rule. Redact the real project name to a role ("the migration project") if you need it. -->

**What broke:**

**Command / script run (exact invocation):**

**Expected vs. actual:**

**Field evidence** (optional: leave it out if you are new or only trying the toolkit) — which kind of
project this was hit on, and what it produced there (CLAUDE.md → "Shipping an instrument", rule 4):

**Golden input, if this is a parser/instrument bug** (optional) — a verbatim capture of the real output that
tripped it (`tests/wave2/fixtures/`-shaped, never hand-written) — attach or link:
