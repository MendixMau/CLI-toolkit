# App dossier: writing and refreshing the file about an existing app

**Applies to:** change an existing app | an audit | an app you took over
**Purpose:** One file, `architecture/app-dossier.md`, that says what is true about the app today, what nobody looked at, and what
was decided about each finding. The next session starts from it instead of from zero.
**Input:** `bin/app-map.sh <project>` and the forms below. They count; every judgement is yours.
**Not for:** scoping one change (`existing-app-change.md`), a new app, or an app of one small module: there the map alone will do.

> **A part nobody read is a `fault`, with the reason. Never leave it out, never write 0.** *Failure this prevents: "Dependencies: no
> tangles", from a map whose own data said the largest module could not be read. Its 0 meant "at least 0".*

## 1. Collect

| Part | From |
|---|---|
| Inventory, dependencies, scheduled events, unused | `bin/app-map.sh <project>`; read `sections` in `analysis/app-facts/manifest.json` first. `partial` or a name under `not_read` makes that part a `fault` |
| Loops | `bin/mendix-gate.sh model-checks`, result in `docs/progress/model-checks.txt`; its last line names the flows it could not read |
| Security | `(security-view)`, `(posture-view)`, `(access-view 'M)` per own module, through MCP `read`; `bin/mendix-gate.sh risk-checks` for outsiders who may write |
| Check | the baseline of `existing-app-change.md`, Stage 0a; the `N errors` go in the dossier, the baseline file hides them |

## 2. The layout, always these nine

```
# App dossier: <app>
<date> · Mendix <version> · facts: analysis/app-facts/
## 1. Verdicts       part · verdict · one line why (parts 2 to 7, so six rows)
## 2. Inventory      a row per own module: entities, microflows, pages; Marketplace modules with version; scheduled events, on or off
## 3. Dependencies   judged with module-dependencies.md
## 4. Loops          judged with microflow-loop-antipatterns.md
## 5. Security
## 6. Check
## 7. Unused         candidates, not dead: Java, published services and names built at run time are not seen
## 8. Decisions      written by people; a refresh only adds to it
## 9. Method         commands, thresholds, what was opened by hand, what was NOT checked
```

| Verdict | When |
|---|---|
| `pass` | read, and nothing found, or every finding has a decision |
| `fail` | read, and a finding has no decision |
| `fault` | not read, read in part, or 0 findings over 0 things looked at |
| `manual` | read, a person must judge (unused documents) |
| `skipped` | left out on purpose; the reason in the row |

The verdict is about the review, not about the app: a first dossier is mostly `fail`, because nobody decided yet. Say how risky the
app is in a sentence of its own at the top.

**A zero needs what it was counted over.** *Bad: "No service calls in loops." Good: "0 service calls inside a loop, 12 flows with a
loop, 145 flows read."*

**Order of the findings.** First: a service call or an ended transaction inside a loop that an enabled scheduled event runs. Then
either of these two alone, or a query or save in a loop that an enabled event runs, and a tangle over a quarter of the modules. The
rest after that. A scheduled event that is off does not lift a finding; say that it is off.

## 3. Findings and decisions

A finding has an id (`DEP-01`, `LOOP-COMMIT-02`, `SEC-01`), the place, and the form or file that shows it. Each has one line in part 8:

```
- `LOOP-COMMIT-02` (Orders.SUB_Nightly) · fix · A. Owner · CR-04
- `DEP-01` (Core, Billing) · later · B. Owner · when Billing gets its own release, 2027-03-01
- `CHECK-01` (Orders.Order_Edit) · undecided
```

- The word is `fix`, `accept` (with a reason) or `later` (with a date or a named change), and **a person says it**. Ask, at most three at a
  time (`interview-protocol.md`). "Later" without a date is `undecided`.
- A line only grows. A decision, a change of mind or an end is added behind it: `· closed 2027-01-12: loop removed`.
- An id is never used twice and never deleted, also when the finding is gone or was wrong.
- A `fault` gets a line too, so that the next refresh tries it again.

## 4. Refresh

At a milestone, before a review, before the next change. `bin/app-map.sh --freshness <project>` says whether the model moved.

1. Commit the dossier as it is. Then collect again (part 1 above).
2. Rewrite parts 1 to 7 and 9 from the new facts. **Do not rewrite part 8.**
3. Match each finding to its old id by place and pattern, not by position. Known: same id. New: the next free number and an `undecided`
   line. Gone: `· closed <date>: <why>`, after you looked at the place. **A finding missing from a part that is now a `fault` is
   not gone.** An accepted finding that grew (3 references, now 60) is asked again.
4. Check that no decision was lost, before you commit:

```bash
f=architecture/app-dossier.md; n=0; lost=0
while IFS= read -r l; do n=$((n+1)); grep -qF -- "$l" "$f" || { lost=$((lost+1)); echo "LOST: $l"; }
done < <(git show "HEAD:./$f" | grep '^- `'); echo "$n decision lines before, $lost lost"
```

`0 decision lines before` on a refresh means that nothing was compared: the old dossier is not in `HEAD`.

## Done when

- Six of six parts have a verdict, and each `fault` says what was not read and why.
- N of N findings have a line in part 8; the number that is `undecided` is in the first lines of the dossier.
- After a refresh: `0 lost`, and the number before is not 0.
- Two numbers were checked by hand in the model, named in part 9.

`bin/app-report.sh` makes no page from this: it needs facts that nothing here collects. Show people the pages of `bin/app-map.sh`.
