# Skill: monkey-test — the crash net, and what a clean run is not allowed to mean

**Applies to:** on demand only (2026-12-25): before a public demo or a cutover, on the release package, about 50 random
actions per role, one case per role (`unhappy-path-testing.md` case 10). Not a Stage 5 or 6 requirement.
**Instrument:** a seeded `tests/lib.js` script that follows the rules below (the old `upstream/project-tests/e2e/monkey.js` engine was cut in lean-2); it fetches facts only — this file holds every judgement.
**Runs after** the module's journeys pass. Never before: a monkey run against a broken
module reports the breakage as a crash and buries the real finding.

---

## What this is for, honestly

Fuzzing is **not** where the yield is in a Mendix stack. Measured on a comparable project:
the monkey pass scored **0 fail / 27 pass / 5 info** while the scripted journeys found **all
nine** real defects. Keep it anyway, for exactly one class the journeys cannot reach: an
**unhandled exception on input nobody thought to type**.

State that ratio in the report. A clean monkey run reads as "the app works" to anyone who
does not know the base rate, and that misreading is worse than not running it.

> **A clean run means:** no unhandled crash on *these inputs, at this seed*.
> **It does not mean:** the module is correct, the validation is right, or the data is safe.

## When to run it

| Situation | Run? |
|---|---|
| Stage 6, nobody asked | No — not a requirement |
| Per module, at module close | No — not a requirement; run it on one module only to reproduce a crash |
| Module's journeys are red or faulted | No. Fix those first. |
| Before a public demo or a cutover, journeys green | Yes, once — crash class is exactly the demo-killer |
| As evidence a module is done | **No.** It is not that evidence and must not be cited as it. |
| On a page with no free-text input | Skip, and record it as `n/a — no input surface`, not as a pass |

## The three rules

**1. Every run is seeded, and the seed goes in the finding.**
An unreproducible fuzz finding is worse than none — it burns a debugging session on noise.
The instrument prints `MONKEY_SEED=…` and every finding carries it. A finding reported
without its seed is not triageable; send it back.

**2. Payloads are never shell-interpolated.**
The nasty strings are XSS- and SQL-shaped by design. Concatenating one into a Bash command
fires the injection *in the harness*, where it proves nothing and can do real damage. They
travel base64 and decode inside the page. If you are ever tempted to echo a payload into a
shell, stop — that is the bug the payload was testing for, and you just wrote it.

**3. Diagnostic only. It fixes nothing and files nothing.**
Same rule as `e2e-harness-base.md` and `module-review.md`: no unapproved fix from a test run.

## Reading the result — the verdict table

| Instrument says | Verdict | What it means |
|---|---|---|
| `crash` | **FAIL** | Unhandled exception, error page, or an ERROR span. Real, file it. |
| `slow` | **finding, not a failure** | A spinner still up after 8 s. Not a crash signal (below): check whether the action finished (runtime log, the page after a longer wait) before calling it a hang. |
| `info` | **finding, not a failure** | Odd but handled. Triage; most are noise. |
| `ok` | **PASS, narrowly** | No crash on this input at this seed. Nothing more. |
| **no spans captured in any round** | **FAULT, not a pass** | The OTel arm of the oracle never ran, so swallowed-error crashes *could not* have been detected. Half the instrument was blind. Do not report the run as clean. |
| instrument absent / did not start | **FAULT** | Absence is never a pass. |

That fourth row is the one that gets mis-called. A Mendix microflow can catch its own error,
leave the UI cheerful, and produce an ERROR span and nothing else. With no spans, the run only
tested "did the browser blow up" — the weaker half.

## The crash oracle must stay concrete

"Did it crash?" is otherwise a judgement call that drifts run to run. It is defined as, and
only as: an uncaught page exception, a Mendix error page or error dialog, a 5xx on an
in-flight request, or an ERROR-status span. An HTTP 551 whose body is `{"datavalidation":[…]}`
is not a 5xx crash: it is Mendix validation feedback (a refused save), reported as info (#803). Widening it to "looked wrong" turns the net into
an opinion generator. Narrowing it to "page exception only" makes it blind to caught errors.

## Reporting

Three lines, next to the journey result, never instead of it:

```
monkey · <role> · seed <N> · <R> actions
  <C> crash-class, <S> slow, <I> info, <O> ok      [or: FAULT — <why the oracle could not run>]
  Read as: no unhandled crash on these inputs. Not evidence the app works.
```

## Related

- `skills/skills-over-scripts.md` — why this file holds the rules and `upstream/project-tests/e2e/monkey.js` holds none
- `skills/journey-proof.md` — the instrument that actually finds the defects
- `skills/e2e-harness-base.md` — the no-unapproved-fix rule
