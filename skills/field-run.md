# A field run: does the toolkit's text carry somebody who reads it for the first time?

**Applies to:** this toolkit itself. The app that gets built is a by-product.
**Purpose:** fixtures test scripts. A field run tests the text: a fresh session gets only the documents and a real source, and every place where it had to guess is written down.

**When:** before a release that changed the flow; after a large restore or trim; or when the same question keeps coming from new users. For one script use a fixture; for one app use `build-judge.md`.

**Why.** One trial on another machine and another agent found six faults that none of the 26 fixtures of that time could find: answers that looked accepted before anybody had given them, a question form that exists in one agent only, a
rubric that did not see `.sql` files. All sat between what a document says and what a reader does with it.

Status: the method is from an earlier toolkit, which used it more than once. **No field run by this method was done on the Mendix CLI route yet.**

## Four parts, never two in one hand

| Part | Who | Knows |
|---|---|---|
| Driver | a new session | the toolkit as documents, the source, nothing else |
| Persona | a brief, written before the run by somebody else | the answers of a customer |
| Grader | a third session | the results, the log and the brief; not the run |
| Owner of the run | you | everything, and says nothing during the run |

A session that drives and grades is kind to itself. A driver that wrote the text cannot see it, only what it meant.

## The persona

Company, why they do this, budget and date and how firm each is, what they would drop, roles, look, numbers of records and users, each outside system real or not. Also:

- **Two things that the persona is wrong about.** Customers are, and a flow that only met right answers is not tested.
- **A list of what the persona does not know.**

Do not change the brief during the run. A gate question that it cannot answer is a finding: a customer cannot answer it either. The driver records it, follows `interview-protocol.md`, and goes on.

## Before the start

- The toolkit at one commit, in a folder of its own that nobody writes in; the source at one commit; both written down.
- Every path, command and option in the driver's instructions exists in **that** commit: grep for each. *Failure: two instructions named a script and an option that only another branch had.*
- A source that a business would recognise, complete rather than large, with a data model, and with a licence that allows it. For the first run take one that the extractor already knows, so that what breaks is the text.

## The friction log

`friction-log.md` in the project of the run. One row **at the moment it happens**. Afterwards nobody remembers the small ones, and those are what this is for.

| # | Stage | Class | What happened | What I did | Where it should stand (`file:line`) |
|---|---|---|---|---|---|

- Classes, no others: `undocumented`, `contradiction`, `not-found`, `tool-broke`, `extractor-gap`, `gate-mismatch`, `question-unanswerable`, `deviated`, `other`.
- **The last column is a line that the driver opened,** or for something that is missing the search that found nothing, word for word. Without it write `UNVERIFIED`. *Failure: of 58 rows that were checked, 13 had the symptom right and the cause wrong.*
- The driver repairs nothing in the toolkit during the run. After a repair the rest of the run tests another toolkit.

## What may be called passed or failed

Only four things: each stage that ran left its files, by its own guide; each stage that was skipped has a line with a reason in `PROJECT.md`; the gate's verdicts fit the way of working that was chosen; no `ASSUMED` without a question that was really asked.
The run itself has no pass. The end point of a run to Stage 4 is `bin/gate-check.sh <project> build-ready`; paste its output, whichever way it goes. A FAIL there is a good field run.

**An empty log means that the driver was not looking.** Check the driver, do not celebrate.

## Afterwards

The grader writes one page, `field-runs/<date>-<source>.md`, all runs in that one folder: both commits, the four checks, rows per class, the output of the end point, and for each finding `fixed`, `later` or `not`, with where. The findings go where they always go (`upstream-feedback.md`, `close-the-loop.md`); the page points there.

**Done when** N of N rows have a decision and N of N have a `file:line`, an empty search or `UNVERIFIED`.
