# Module dependencies: reading how an app's modules lean on each other

**Applies to:** change an existing app | an audit | any app at Stage 5 or later that has more than two modules of its own
**Purpose:** Turn the app map into named dependencies somebody can act on: which ones break the app's order, which are worth a
slice, and what a change to one module can really break.
**Input:** `bin/app-map.sh <project>`. It counts and orders; every judgement is here.
**Not for:** choosing modules for an app that does not exist yet (`modularize-domain.md`), writing down the target
(`architecture-blueprint.md`), making a part an app of its own (`decompose-app.md`), or two apps in one system (`multi-app-system.md`).

> **A tangle is not a finding you can act on. A named dependency is.** "Eight modules can all reach each other" has no next step.
> "Core opens a page of Billing, one reference" has one. Never leave the first without the second.

## 1. Make the map and check that it may be believed

1. `bin/app-map.sh <project>` writes `analysis/app-map.html` (counts, table of who uses whom), `analysis/app-layer-map.html` (the
   order) and `analysis/app-facts/*.json`. Look at both pages.
2. **Exit 3 or a red box: parts are missing.** Name them wherever you use the map. *Failure this prevents: "Billing depends on
   nothing", written from a map that says Billing's dependencies could not be read.*
3. A module on the wrong side? One copied in without its Marketplace mark counts as ours: run again with `--not-ours Name`. One of
   ours that still has the mark counts as theirs: `--ours Name`. Do not edit the data by hand.
4. "A check failed" on the page: no verdict from this map. Report it (`bin/file-bugs.sh`).

## 2. What the numbers say, and what they do not

| Number | It is | It is not |
|---|---|---|
| A → B, 210 | 210 references stored in A's documents. One call with five parameters is six | how often it runs, or how hard it is to cut |
| "used by" 7 | seven different modules of ours: **the reach of a change** | the sum of references. *Seen: "depended on by 1707 others" in an app of 73 modules. It was 1707 references from 33 modules* |
| inside 70% | 70% of the module's references stay in it | a quality mark |
| ~8 | A names B only in expressions or XPath. The CLI's `(module-edges)` does not list it | harmless: a rename there breaks at run time too |
| unused 3 | nothing in the model uses these three | dead. See section 6 |

The kinds, and what each usually means:

| Kinds of A → B | Reading | First thing to check |
|---|---|---|
| only `call`, to a `SUB_` or utility flow | a shared helper lives in the wrong module | move it to a module below both. The cheapest cut there is |
| `associate`, `inherit` | the domain model crosses the boundary | who owns the data? Not a slice until a person says so |
| much `data` | A reads or writes B's entities directly | when A should be below B: let B do it in a flow of its own and let A not know B |
| only `page` | a page, layout or snippet of B is opened from A | normal from a menu, home page or shell. Not a finding by itself |
| `enumeration` | a shared list of values | belongs in the shared module when three or more use it |
| `access` | module roles or access rules | security review, not this one (`(access-view 'M)`) |

Shapes:

| Shape | Reading |
|---|---|
| Pair both ways, `associate` in both | one domain cut in two: merge, or decide the owner |
| Pair both ways, `call` in both | is one side only helpers? Move those and the pair is gone |
| Pair both ways, one side only `page` | the usual case: a shell or dashboard opens pages of a module that uses its helpers. Split the shell from the helpers |
| Inside under 30%, much out, little in | a facade, a shell, demo data or an API module: fine once it is called that |
| Inside under 30%, much in | a shared core when many use its entities; a dumping ground when many use its unrelated flows |
| One direction only, however heavy | layering that works. **Not a finding** |
| Hub: one entity or flow used from most modules | every change ends up there. Normal for a log helper; for an entity, name it in the scope and look at its event handlers and access rules, where hidden regressions live |
| One module that uses most of the others | an orchestrator or a shell; otherwise it knows too much, and every change anywhere can break it |

## 3. Three questions, in this order

**Does the order match one that somebody declared?** (`architecture/blueprint.md`, a name such as `*_API`, a team's drawing.) The
order on the page is arithmetic: the one that puts the fewest references the wrong way.
- Declared and the same: pass, in one sentence that names the declaration.
- Declared and different: one finding per module that sits wrong, with the dependencies that put it there.
- Never declared: `manual`. **Do not write the computed order down as the architecture**; that invents a decision nobody made. Offer
  it; it counts when a person confirms it in `PROJECT.md`.

**Which dependencies that point back up are worth a slice?** Read the cut ladder, then the list.
- Five references or fewer: one slice, and a list of these is the first round.
- One module with more than three that point up: the module sits at the wrong level. Move the module's role, not the edges one by one.
- An arc across twenty rows or more: a finding even when it is light. Distance is what makes a change surprising.

**Does my change cross one?** "It is in the tangle, so test everything" is an answer nobody carries out. Instead:
1. Everything that uses the module directly: its column in the table.
2. Among these, the ones *below* it in the order: a look at "what is built on this" misses them.
3. One step is not the end: `(impact 'M.Thing 2)` names what lies two steps away. Go on while behaviour or data changes, stop where
   a module passes nothing on. *Failure this prevents: a new
   status value breaks a report two modules further, in a module that never uses yours.*
4. What only expressions, published services or another app reach (section 6).
5. Write the modules and their number in the scope of the change. This narrows what the baseline must cover; it never replaces the
   baseline (`existing-app-change.md`).

## 4. From two modules to the exact place

Through MCP `read`; it changes nothing.

| Question | Form |
|---|---|
| What exactly goes from A to B? | `(module-references 'A 'B)`: rows of element, property, target. Its number of rows is the number on the map |
| The ~ ones, from expressions too | `(filter (lambda (e) (let ((m (module-of e))) (and m (equal? (property m 'name) "A")))) (usages 'B 'beneath))` |
| Which entities of other modules does M touch? | `(cross-module-entity-access 'M)` |
| Who uses this one thing? | `(usages 'M.Thing)`; before a change also `(impact 'M.Thing)` |
| The rings, by the CLI's own count | `(module-cycles)` |

Give each finding its number, both module names, the kinds, and one document as the example. *Bad: "Core and Orders are tightly
coupled." Good: "Core → Orders, 54 references (50 data, 4 page), all from the home dashboard."*

## 5. Order, size, verdict

- **A tangle over a quarter of our modules goes first, in words, with its share.** It is a decision about how the app is built, not a
  row in a list. None of those modules can be tested, reused or handed over alone. *Seen: 52 of 73 modules in one tangle, reported as
  row 41 of 229.*
- Do not write a plan to untangle five or more modules in a review. Record it, and propose the first three cuts.
- One defect, one finding: a pair inside a tangle is part of that tangle's finding until it is proposed as a slice.
- Severity: tangle over pair over low cohesion; one step up when ten or more modules use it.
- Cutting is a change like any other: its own row, its own proof, `0 errors` before and after. Then run the map again: the
  dependency must be **gone**, not lighter.

| Verdict | When |
|---|---|
| `pass` | no tangle, no pair, order as declared; or each of these has a decision: fix, accept with a reason, later with a date or a row |
| `fail` | one of them has no decision. "Later, undecided" is none |
| `fault` | the map is not complete for a module you judge, two counts disagree, or no dependency at all with more than three modules of ours |
| `manual` | no order was ever declared |
| `skipped` | the change stays inside one module that nobody else uses; say so in one line |

**Not findings:** a dependency on System or a Marketplace module (count it for the upgrade), a tangle of Marketplace modules only, a
module that moved a few rows since the last map (there are ties; a new arc is the signal), the computed order itself.

## 6. What the map cannot see

Write this in every report, because a picture is believed more than a table: Java and JavaScript code, names built at run time, OQL
text, a page opened by its URL, another app that calls a service. Before you delete something "unused" or call a cut free:
`grep -rn "Module\|Thing" javasource javascriptsource` in the app folder, the published services, the scheduled events, and a person
who knows the callers.

## Done when

Every tangle, every pair outside a tangle and every module on a wrong level has one line with a decision ("N of N decided"); the parts
the map could not read are named, or it says there are none; and the scope of the change names the number of modules it reaches.
