# Tool Output Is Not Ground Truth — Verifying Before You Conclude

**Applies to:** any agent-driven work against a model, database, or codebase read through tooling; Mendix CLI 11.16.
Written after a single session on a live Mendix project (2026-07-29) produced **three separate false findings**
of the same shape, one of which nearly caused a destructive "fix" to a working page. The tool names in the
incidents below were the old engine's; the method is the same for the Mendix CLI views (`page-view`, `access-view`).

---

## The failure mode, in one sentence

**A thing missing from a tool's output looks exactly like a thing missing from the model.**

There is no visual difference between "the property is not set" and "the tool doesn't emit that
property." Both render as silence. An agent scanning for defects will read silence as a defect
every time, because that is the interpretation that produces a finding — and producing findings
feels like doing the job.

## Why LLMs specifically keep hitting this

1. **Absence is unfalsifiable without a control.** Presence is self-evidencing; absence is not.
2. **Finding a bug is rewarded, saying "my method may be wrong" is not.** The incentive gradient
   points at the false positive.
3. **Tool output looks authoritative.** Structured, machine-generated text reads as fact, not as
   one lossy projection of the underlying state.
4. **Grep destroys structure.** Flattening a hierarchy to search it discards exactly the nesting
   that would have explained the "missing" thing.
5. **Confidence compounds.** Once written down as a finding, it gets cited by the next step as an
   established premise. In the incident below, a false finding became the stated justification in
   a subagent brief, and the subagent dutifully built on it.

---

## THE RULE: run a control before reporting an absence

Before concluding "X is missing / broken / unset", check your method against something you **know**
is correct. If the known-good case also looks broken, your method is broken — not the model.

```bash
# WRONG — a bare finding
grep -rl "MyMicroflow" mprcontents/          # → 0 hits → "the work is gone!"

# RIGHT — control first
grep -rl "DefinitelyExistingThing" mprcontents/   # → 0 hits → the METHOD is broken
grep -ral "DefinitelyExistingThing" mprcontents/  # → hits → needed -a for binary
grep -ral "MyMicroflow" mprcontents/              # → now trustworthy
```

Cost: one extra command. In the session below it caught a false alarm instantly, the one time it
was used.

---

## Three real instances from one session

Full narratives: `upstream/process/baseline-incident-history.md` § TO1.

### 1. "All your work is gone": read during a write

An agent read the model file while another process was mid-rewrite and declared the session's work lost. It was not.

**Antidote:** confirm against an independent source before declaring loss: the git hash of the last commit, or a
second `read` after the writer has finished (`(save!)` returned).

### 2. "The tool converts the format on read": correlation asserted as cause

Format flips coincided with read-only calls; mtime before and after showed the reader was not the writer.

**Antidote:** to claim tool T causes effect E, run T in isolation and observe E. Timing correlation
in a tree with multiple concurrent writers is not evidence. Instrument (record state before/after
your own calls) rather than infer.

### 3. "These filters are unbound": a lossy view

A page dump showed a filter widget with no attribute list; the filters worked, and the drafted
fix would have rebuilt a working page. The checker had already warned that a sibling property was not recognized
and silently dropped: a tool that does not understand a sibling property cannot be trusted to round-trip a child one.
On Mendix CLI, `(page-view 'M.P)` is a projection too: compare with `(element ref 'all)` on the widget before
calling a binding missing.

---

## Checklist before reporting any absence-based finding

- [ ] Did I run a **control** against a known-good element with the same method?
- [ ] Is the tool **known to be lossy** here? Check for warnings like `not recognized`,
      `will be silently dropped`, `experimental`, or a bug log entry for the same widget/feature.
- [ ] Did I **grep away the structure**? Re-read the raw output with context (`-A/-B`) or in full.
- [ ] Is there a **second, independent source**? Git, a sibling element, the running app, the user.
- [ ] Could this be a **race**? Is another process writing right now?
- [ ] **Does a human already know?** "It's tested and works" from the person who built it outranks
      any inference from tool output. Ask before drafting a fix.

## When you cannot get certainty

Say so, in those words, and label the confidence. These are different claims and must not be
written as if they were the same:

- "`(access-view 'M)` reports no roles for X": an observation
- "X has no grants in the model" — an inference from a possibly-lossy tool
- "X will fail at runtime" — a prediction requiring both of the above to hold

Report the observation, state the inference as an inference, and name what would actually settle it
(open it in the IDE, run the app, click the thing).

## The asymmetry that should govern the response

A false negative costs a missed bug. A false positive can cost a **destructive fix to working
code** — and generated "fixes" are executed with far less scrutiny than they deserve, because they
arrive pre-validated by a checker that cannot see the real problem.

When the proposed remedy is destructive (rebuild a page, drop a document, restore a snapshot,
delete files), **raise the evidence bar before acting, not after.** Validation passing is not
evidence of correctness: in this session the checker passed on the original "broken" version, on
the unnecessary fix, and on a script that had silently omitted every security grant it claimed to
add.

---

# Part 2 — The inverse: success output is not a write

*Added 2026-07-29, later the same session, after three constructs were found that report success
and write nothing.*

Part 1 is about **false negatives**: silence in tool output misread as a missing property.
This is the mirror image, and it is more dangerous because nothing looks wrong at all.

## The failure mode

```
apply  (create-document! ... REST client ...)   -> ok, 1 operation   <- printed
read   dry run                                  -> no errors        <- passed
bin/mendix-gate.sh check                        -> 0 errors         <- clean
```

…and the operation in the model has none of the properties the script declared.

Three instances found in one session, all in the old engine, all silent (the pattern is engine-independent):

| Construct | Declared | Actually stored |
|---|---|---|
| `create rest client` op with `Query:` / `Response:` | full operation | `Method`, `Path`, `Timeout` only |
| `create import mapping` with quoted identifiers | `Mod.Entity` | literal `Mod."Entity"` — resolves to nothing |
| `datagrid (datasource: microflow ...)` | microflow datasource | **no datasource at all** |

## Why every layer of validation misses it

- **A dry run validates names *before* serialization.** These defects happen *during* it.
  A green `read` dry run means the forms are well-formed, and nothing more. It is not a write receipt.
- **The success line is printed by the caller, not the writer.** "Created X (1 operations)" is
  emitted after the call returns, not after reading back what landed.
- **The model checker only sees the stored model.** It cannot flag a missing property until
  something *else* references it. One of these surfaced days-equivalent later as
  `CE1571 "No argument has been selected for parameter 'Filter'"` — which reads like a missing
  argument on a datasource call, not like a datasource that was never written.

So the gate passes, the commit happens, and the defect surfaces attributed to whatever change
happened to expose it.

## THE RULE: read the element back

Symmetrical to Part 1's control rule. Before believing a write, read the element back after `apply`
(and after `(save!)`) through its view:

- a REST client or microflow: `(microflow-view 'M.MF)` and check the operation or activity you wrote is listed;
- a widget datasource: `(page-view 'M.P)` and find the datasource of that widget;
- an import mapping: look for quote characters in the stored name in the view output.

No Mendix CLI equivalent for a raw-bytes check of the stored unit: use the view, and a known-good twin (below).

⚠️ **Combine with Part 1.** A view is itself a lossy projection — a property absent from its
output may exist in the model. So a read-back that *shows* the property proves the write landed;
a read-back that *doesn't* proves nothing on its own. Confirm against a known-good element of the
same kind before concluding the write failed.

That asymmetry is the whole discipline in one line:

> **Presence in tool output is evidence. Absence is not — in either direction.**

## Workaround pattern that did work

Where the document-level construct silently dropped its properties, the *inline* equivalent
persisted intact (a REST client operation lost its query and response; the inline REST call inside a
microflow kept everything, headers included).

**When a construct silently no-ops, look for a different construct that expresses the same
intent** before escalating to GUI work. Probe it on a throwaway branch with a throwaway element,
read it back, then discard the branch.

---

## The measurement instrument lies too — `$?` after a pipeline

**Added 2026-08-04** (toolkit hardening session), where this fired **three times in one sitting**
and twice nearly produced a false bug report against a script that was working correctly.

```bash
./checker.sh --summary "$FILE" | tail -20 ; echo "exit=$?"     # WRONG
```

`$?` is the exit status of the **last command in the pipeline** — `tail` — which is essentially
always 0. Every guard in this toolkit signals its verdict through the exit code, so piping the
output into `head`/`tail`/`grep` to keep the terminal readable **discards the only thing you were
measuring**, and replaces it with a constant 0. A failing gate reads as passing.

It is worse than a plain wrong answer, because the failure mode is *biased toward green*. You will
never see a spurious failure from this; you will only ever see spurious success.

Three real instances from that session: `upstream/process/baseline-incident-history.md` § TO2.

**THE RULE: measure the exit code on an unpiped run.**

```bash
./checker.sh --summary "$FILE" >/dev/null 2>&1 ; echo "exit=$?"   # RIGHT
./checker.sh ... > /tmp/out.log 2>&1 ; echo "exit=$?" ; tail -5 /tmp/out.log
```

Redirect to a file and read it separately, or use `${PIPESTATUS[0]}` **immediately** — note that
even `PIPESTATUS` is clobbered by any intervening command, including the `echo` you were about to
use to print it.

Two corollaries, both of which cost real time here:

- **A checker that only ever exits non-zero is as useless as one that only ever exits 0.** Both
  real ledgers in the repo were dirty, so "exit 1" proved nothing about the pass path. Build a
  minimal *positive control* — a fixture that must exit 0 — before believing the checker works.
- **Exercise the failure branch of your own fix.** Two defects this session lived only there: a
  gate-check message that spliced an em-dash into a variable name (`$remaining—`, fatal under
  `set -u` on byte-oriented bash 3.2), and a gate wrapper verdict claiming "the gate is clean" on a
  run where the gate had been *skipped*. Both pass paths were green. The failure path is where
  error-reporting code lives, and it is the path nobody runs.

**A count of zero and an exit code are two facts, not one.** (field project, 2026-09-26.)
The gate counted `Error` entries in the build's `problems[]` and read 0 as clean. mxbuild
11.14.0, handed an 11.12.2 model, exited **3**, put its reason in `errors[]` and left
`problems[]` empty, so the gate logged `pass` on 29 of 29 applies. One of those
carried a CE0066 that the matching 11.12.2 mxbuild found at once. `bin/mendix-gate.sh check` must be read
the same way: 0 errors plus a non-zero exit is not clean.

```
| … | `51-….scm` | pass | applied | mxbuild clean |            # WRONG: exit 3, never checked
| … | `51-….scm` | unverified | applied, UNVERIFIED | gate unverified (mxbuild exit 3:
    … Project version '11.12.2' does not exactly match MxBuild version '11.14.0' …) |   # RIGHT
```

When a tool can fail without producing the thing you count, "0 found" plus a non-zero exit
means **not measured**. Report it as unverified, carry the tool's own reason, and never
report it as clean.

## A rule that sees nothing reports a clean pass

*(Four projects, 2026-08, one lint engine; it holds for every check that counts findings: `bin/mendix-gate.sh lint`, a
script of your own, a grep.)* Treat "0 findings" as a claim that needs evidence.

- **Print what it looked at and what matched, not only what it found.** `38 entities, 38 checked, 0 findings` is a result;
  `0 findings` is not. Something to look at and nothing matched = the check is blind, and it fails.
  Failure: a rule compared an entity's type with `"PERSISTENT"` where the model says `"Persistent"`. It skipped every
  entity and was green for months; after the one-word fix it gave 38. All 38 were in a platform module it should have
  skipped, which nobody could see while it was dead. A page rule keyed on the name prefix `ACT_` found nothing on a
  project with other names, and read clean too.
- **A misspelled name is a clean pass.** `mendix app check --module-names <typo>` answers "no errors", exit 0, and
  `--gnu` drops every best-practice finding (`mendixcli-gotchas.md`). Test with a name that must give a finding.
- **Do not go over a frozen count; do not pick a threshold.** An app with hundreds of old findings fails every threshold,
  and the check is switched off within a day. Keep the count per code; a code that rises is the finding.
- **A sudden wide drop is a malfunction until proven otherwise.** A check that only watches for rises printed "PASS, 28 rules
  improved" on a run where the rules had not loaded. The same model gave 721 findings in its folder and 51 in a copy: the
  copy had 8 of the 29 rules. Compare which codes ran before you compare counts.
- **A crash of the check is not a finding and not a baseline.** Accepted once as "known", a crashed rule passes for ever.
- **An accepted rise needs a reason, written where the count is kept, and a person's yes.** Failure: three apps accepted
  61 rises in four days, each by the agent whose change caused it; security warnings went in with naming remarks, and one
  count grew from 8 to 757.

---

# Part 3 — A passing gate is not a working model

*Added 2026-08-05, after a day lost to a defect that every gate in the stack reported as clean.*

Parts 1 and 2 are about a tool's output misreporting **its own** work. This is a third case: a gate
that runs correctly, reports honestly, and is simply **not sensitive to the defect you have**.

## The instance

A scripted workflow with five call-microflow activities passed the reference check,
the apply, `mx check` (**0 errors**) and the model load; every activity was a red pin and the
runtime would have refused to boot (`Workflows$CallMicroflowTask`, renamed at Mendix 11.9). A
six-arm probe graded by `mx check` passed all six arms, all broken the same way.

> A control that cannot distinguish your arms will confirm whichever hypothesis you brought.

Full story: `upstream/process/baseline-incident-history.md` § TO3.

## The rule

**Before trusting a gate to grade an experiment, establish that it can fail for the reason you
care about.** A gate that has never gone red on this defect class has told you nothing.

Cheapest form — a **negative control**: produce one deliberately-broken artifact and confirm the
gate rejects it. If it passes, the gate is blind and the experiment is unscored.

## Gate sensitivity, where it is known

| Gate | Sees | Blind to |
|---|---|---|
| `read` dry run | the Lisp form is well-formed and names resolve | anything about what gets written |
| `apply` returns ok | the form ran | stored structure, storage names |
| `bin/mendix-gate.sh check` (`mendix app check`) | model loads + CE-rule validation | wrong `$Type` storage names; DataGrid2 col configs |
| `(page-view)` / `(microflow-view)` read-back | the element is stored as you meant | runtime behaviour |
| Clicking it in the running app (`start-app!`) | it actually works | nothing |

These are a **ladder**, not alternatives. Each rung is blind to things the next one catches, and it
is always tempting to stop at the cheap rung that just went green. For workflows specifically, the
first rung that catches a storage-name defect is the view read-back, then the running app.

## The tell that should trigger this check

You have a defect that is **visible to a human in one glance** but invisible to every automated
gate. That gap is not luck — it means the gates are structurally blind to the layer the defect
lives in. Find the cheapest human-observable check and put it in the loop, rather than adding
another arm to a probe scored by an instrument that cannot see.

## When a known-good twin exists, diff it

If a hand-built equivalent of the broken artifact exists in the same model, **stop theorising and
diff the stored bytes.** Everything the two share is exonerated; the difference is the bug.

On Mendix CLI: `(element good-ref 'all)` and `(element bad-ref 'all)` in one `read`, then compare the two
results. No Mendix CLI equivalent for diffing the raw stored unit bytes; skip it, the element dump is the diff.

One line of output, one minute, after a day of syntax hypotheses. A known-good twin beats any
amount of reasoning about what *should* be equivalent.

Once you have a candidate, vary one cause at a time. A verified Mendix CLI defect goes into
`skills/mendixcli-gotchas.md` with its verified status.
