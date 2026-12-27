# Microflow Pre-flight: Loops, Size and Layout Before the First Form
**Applies to:** Mendix CLI 11.16 (MCP `read` / `apply`). Server skill for the forms: `mendix-microflows`.

**Purpose:** Decide a microflow's shape — what runs inside each loop, how many activities it
really has, whether it carries layout annotations, before drafting it. The checks after the
write (`(loop-pitfalls 'M.MF)`, `(complex-microflows 'M 25 10)`, `bin/mendix-gate.sh check`) see
only part of it, and nothing sees a REST call inside a loop. The tier and checklist are the record
for the rest.

---

## Tier first — Simple, Guided or Split-first

Decide the tier from the plan, before any form is written. Post the tier with the checklist.

| Tier | Holds when | What you do |
|---|---|---|
| **Simple** | Linear flow, ≤ 10 activities, no loop, no REST/Java/web-service call, one entity | Post `microflow-preflight: no trigger` and write it |
| **Guided** | Any trigger in the list below, and ≤ 20 activities counting loop bodies, one loop at most | Post the checklist, write it as one flow |
| **Split-first** | More than 20 activities counting loop bodies, or two or more loops, or a nested loop, or a list built from a list, or a REST/Java call inside a loop | Post the checklist **and the split plan** below; the user confirms the plan before the first form |

**The split plan** is a thin orchestrator plus one `SUB_` per responsibility, each with its
signature, posted in chat:

```
split-first: <Module.ACT_Orchestrator>
- ACT_Orchestrator ($Order: Sales.Order) → calls the SUB_s below, shows the page, nothing else
- SUB_RetrieveLines ($Order) returns List of Sales.OrderLine — one retrieve, no loop
- SUB_PriceLines ($Lines) returns List of Sales.OrderLine — the loop; collects into OrderLine_CommitList
- SUB_CommitLines ($Lines) — one commit, on error rollback
Each SUB_ ≤ 15 top-level activities, ≤ 1 loop.
```

Why split-first exists: a session refused a long microflow as "too difficult"; the piece was too
big, not the task. Each `SUB_` is a Simple or Guided flow that any model writes.

## Trigger — Guided or Split-first if ANY of these hold

1. It has **any loop** (`loop … in`, or `while`).
2. A **retrieve, commit, delete, REST call, Java action or sub-microflow call** is planned inside a loop.
3. It has **more than one loop**, or a **nested loop**.
4. Planned total is **more than 20 activities, counting loop bodies**. Why 20: The old lint rules CONV009 (15)
   and QUAL003 (25) read top-level activity counts only. A microflow with 20
   activities inside one loop plus 2 outside counts as **3** and fires neither. This
   preflight counts what a top-level count cannot, and stops at 20 because drafts grow before they shrink.
5. It **builds a list from a list** (create list + `add` in a loop).
6. It **retrieves and commits the same entity** in one flow.

None applies → post `microflow-preflight: no trigger` in chat and proceed.

## The checklist: post it in chat before the first form

```
microflow-preflight: <Module.Microflow> — tier: Simple | Guided | Split-first
- Loops: N. Per loop: retrieve y/n · commit/delete y/n · call y/n · batch strategy · expected list size
- Retrieves inside loops: 0 (else: moved before the loop, find/filter inside)
- Commits/deletes inside loops: 0 — collected into <Entity>_CommitList, one commit after the loop
- REST/Java/web-service calls inside loops: 0, or the batch endpoint / task queue named
- Nested loops: N — each replaced by find/filter, or justified in one line
- Lists built from lists: N — each a list operation, not loop + add
- Activities: top-level T + all loop bodies B = T+B (≤ 20, else the SUB_ split named)
- Top-level activities: T (≤ 15, else SUB_ flows named)
- Decisions + loops: D (≤ 9, else guard chain moved to a VAL_)
- Layout: positions left to the builder   (or: every element placed by hand, and why)
```

## Best practice → what catches it → how to write it first time

On Mendix CLI the after-the-write checks are `(loop-pitfalls 'M.MF)` (loop bodies) and `(complex-microflows 'M 25 10)` (size and complexity), then `bin/mendix-gate.sh check`. Exact form shapes: server skill `mendix-microflows`.

| Practice (Mendix docs) | Caught after the fact by | Write it so |
|---|---|---|
| No commit inside a loop | `(loop-pitfalls 'M.MF)`; delete in a loop: preflight is the only check | Create a list `$Order_CommitList` before the loop, add each item to it inside, commit the list once after. If every item changed, commit `$Orders` after the loop |
| Commit late, events on purpose | No Mendix CLI equivalent of the old "bare commit fires events" note: decide the events flag on the commit step when you write it | One commit at the end; switch events off only when you mean it |
| No database retrieve inside a loop | `(loop-pitfalls 'M.MF)` where it covers it; otherwise preflight is the only check | Retrieve once before the loop; inside, a list find on the retrieved list (list operation step) |
| No REST / Java / web-service call per iteration | preflight is the only check | Batch endpoint, or a task queue where the loop only enqueues. No error-handling branch inside a loop body (CE0644) |
| Bounded lists | preflight is the only check | Retrieve with sort and a limit, one batch per iteration or per `SUB_..._Batch` call |
| Nested loop used as a lookup | `(loop-pitfalls 'M.MF)` | Replace the inner loop with find/filter; a genuine N×M aggregation stays, with an annotation |
| List built from a list | preflight is the only check | filter, sort, range, union, subtract list operations |
| At most 25 elements per microflow | `(complex-microflows 'M 25 10)` | Split by responsibility: `ACT_` = UI + calls, `VAL_` returns Boolean, `SUB_` persists |
| Keep decision logic simple | `(complex-microflows 'M 25 10)` (McCabe > 10: 1 + decisions + loops) | Move a guard chain into a `VAL_` |

Counting in an expression uses `length($List)`, never `count()`.

### Expression return types (lab observations from the earlier engine)

A dry run passes all of these except `formatDecimal` (CE0117, a build error). The two Decimal rows fail at runtime on the first long value; `secondsBetween` is a wrong sign. Not confirmed against the reference guide or re-run on 11.16.

| Expression | Observed | Write it so |
|---|---|---|
| `minutesBetween`, `hoursBetween` | **Decimal**: `toString(...)` was 43 characters and overflowed a `String(40)` | `toString(floor(...))`; size the String for the longest value |
| `$x div 60` | **Decimal** (`1.05h` into a `String(10)`) | `floor($x div 60)` or round before `toString` |
| `secondsBetween($start, $end)` | **Absolute** value: a past due date looks like time left | Compare the dates first; negate when end is before start |
| `formatDecimal(...)` in a **page** text parameter | Decimal only; a pattern argument is CE0117 | Money or ratio text on a page is a **String attribute** filled by a microflow |

### Four more, judged by reading (no check reports them)

| Practice | Failure it prevents | Write it so |
|---|---|---|
| A caught error is logged, raised or handed over | a REST error that disappeared without a trace | `learned-microflow-patterns.md` §5 |
| `ACT_` does screen work only: call, branch, message, open or close a page | rules on a button that the REST start skips | checks in a `VAL_`, changes in a `SUB_` |
| A decision's caption is a question ("Order already approved?") | a reviewer decodes ten expressions | `(caption "…?")` on every decision; a note on a flow of ten or more steps |
| Rules live in the flow that every start uses, not on one page | a page that saves by itself skips the check | the save button calls the `ACT_` with its `VAL_` |

What runs without a user, keeps good rows, or stores who acted: `learned-microflow-patterns.md`, before the first form.

## Layout: leave positions to the builder

The earlier engine's rule, and the safe default here: do not hand-place elements. Hand-placed
elements are not measured against what the builder puts around them. Findings from the earlier
engine (overlap warnings MPR008, a child escaping its loop box MPR011) came from partial
annotation: only the loop placed, activities 100 px apart, negative body coordinates. Either
place every element or none.

No Mendix CLI equivalent of the old layout geometry table, `layout` command or `RESET LAYOUT`:
look at the result with `(microflow-view 'M.MF)` and, for a visual check, the Studio Pro canvas
if it is open. Not re-verified on 11.16.

Two shapes overlapped in the earlier engine: a loop followed by an activity inside an `if`
branch (merge on top of the commit), and an error handler that does not end in its own return.
Remedy was not hand placement: move the loop into its own `SUB_` microflow (which the size table
asks for anyway), or move the following activity after the merge, and end every handler with its
own return. Name the chosen remedy on the checklist's Layout line. Whether 11.16 repeats the
overlap: unverified.

## Verify: after the apply

After `apply` + `(save!)`:

1. `(loop-pitfalls 'M.MF)` and `(complex-microflows 'M 25 10)` through MCP `read`.
2. `bin/mendix-gate.sh check` (0 errors).

If either reports a loop pitfall or size/complexity finding after a posted checklist, **the
preflight failed. Say so in chat**, fix the script and re-run. Neither check sees a retrieve or
REST call inside a loop, so a clean result proves only what they cover. The checklist is the
record for the rest.

## Not verified

- Whether the builder on 11.16 still overlaps the if-branch merge, or lets a child escape its loop box.
- A REST or Java call and the old CONV014 / CONV013 rules: no Mendix CLI equivalent, judge by the checklist.
- The `while` + limit/offset batch recipe run end to end on 11.16 (a variable first assigned inside it must be declared before it).
- Nanoflow-vs-microflow guidance. No current Mendix docs page was found.
