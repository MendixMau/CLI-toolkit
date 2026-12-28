# Interview protocol — worked examples and explanations behind interview-protocol.md

**Applies to:** every entry mode, every stage. On demand only.
**Purpose:** The worked examples and the longer explanations that `interview-protocol.md` cites in one line.
Moved here on 2026-12-16 (lean baseline trim) so the baseline file carries the rules, the question shapes and
the failure lines, and this file carries the examples. Each section is named by the `interview-protocol.md`
section it came from; the text is verbatim.

## IP-1 — What `auto` obliges you to do — why `consentBy: auto-mode`

`consentBy: auto-mode` is deliberately not a human name. It is honest — no person agreed to
this — and it is machine-readable, so the report can lead with *"assumed while you were away,
overturn any of these"* instead of burying them among questions that were genuinely answered.

## IP-2 — `user-only` — typical questions no source can answer

Typical `user-only` questions, none of which a source can answer:

- Is there a brand guideline, a style guide, an existing design system?
- What accessibility standard applies — WCAG 2.1 AA, something else, nothing stated?
- Expected concurrent users, data volumes, retention and residency requirements.
- Who is the SME for this area, and who signs the gate off?
- Licensing: is there a subscription for the marketplace module this needs?
- Cutover date, freeze windows, and what "done" means for this phase.

## IP-3 — Rule 2 — the worked two-option question

Never hand over a bare question. You have read the source; the user has not. The minimum
shape:

> **H1 — Mandatory fields (Mußfelder)**
> The legacy app validates required fields per workflow station, but the algorithm
> (`PflichtfelderPrüfen`) is missing from the corpus.
> - **(a) Hardcode** the required fields we observed per station. Buildable now; a rule change
>   later is a code change.
> - **(b) Configurable engine** — admin-editable rule table. Matches the legacy intent, adds
>   roughly a module of work, and we would be guessing at the rules anyway.
>
> **I recommend (a)** for the POC: (b) costs real time to model a ruleset we cannot verify.

## IP-4 — Asking on a non-Claude agent — why the end-the-turn half is dropped first

Both satisfy the protocol. **Neither is optional**, and the *end-the-turn* half is not
tool-specific at all — it is the half that actually enforces the gate, and the half a harness
without `AskUserQuestion` will drop first, because "I can't call that tool" reads as "skip this
step" rather than "render it differently".

## IP-5 — Rule 2 — the same question without and with its context

What the owner got, as one of six in a list (2026-12):

> **CI gate:** on for new projects, warnings for existing ones?

The answer: *"I don't understand any of your questions. If you have a question, give me the
correct context, because this is usually so much for me that I can't act on it."*

What it should have been, on its own:

> **Should a project refuse a change that fails our checks?**
> Every time someone uploads a change, GitHub can run our checks by itself: does the app still
> build, are the tests green. Today nothing runs, so a broken change can sit unnoticed until the
> next person opens the app.
> - **(a) Refuse in new projects, only warn in existing ones.** Running projects are not suddenly blocked.
> - **(b) Refuse everywhere.** Safer, but an old project with known faults stops until they are fixed.
>
> **I recommend (a).** If you don't answer, nothing changes: no checks run.

## IP-6 — Rule 3 — approving a batch is not approving a run

On 2026-08-19 a seven-item Stage 3 approval was followed by twelve
files, an invented concurrency figure and an installed mock server with no check-in at all, and
the user's *"why did you not ask for any inputs for these steps!!!!"* is the only reason it
surfaced.
