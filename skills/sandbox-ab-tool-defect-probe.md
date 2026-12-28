# Sandbox A/B: is it the tool, the version or my model?

**Applies to:** any Mendix CLI project.
**Purpose:** decide with two copies, not with an argument, whether an error comes from the Mendix CLI, from its version or from
your model, without risking the model.

**When:** you are about to write "this is a CLI bug" or to change the CLI version, or a probe would write something the app may not
open with afterwards. Not for an error whose code the gotchas or traps already explain.

## The method

1. **Two copies outside the project, one per arm,** in a scratch directory. Copy the whole app folder, not only the `.mpr` and
   `mprcontents/`. You may leave out `.git`, `node_modules`, `deployment` and `.mendix-cache`.
2. **Check both copies before you probe** (`mendix app check <copy>/App.mpr`) and write the count down. It must equal the count of
   the original. If it does not, the copy is wrong, not the tool.
3. **Run the same script in both arms and change one thing**: the CLI version, or the Mendix version, or one element of the model.
   `mendix script run <copy>/App.mpr probe.scm` with `(save!)` last. A second CLI gets its own `MENDIX_HOME`.
4. **Gate each arm, then read the element back** (`(microflow-view …)`, `(page-view …)`, `(entity-view …)`). Saved is not the same as
   saved correctly.
5. **Run the arm that must fail.** "The new version works" alone cannot tell a fix from a mistake in the copy. Seeing the fault in
   arm B, with the same steps, is the evidence.
6. Delete the copies.

**Done when** you can write one line with all five facts: `<what>, CLI <version A> <result A>, CLI <version B> <result B>, Mendix
<version>, both copies started at <N> errors`. An arm you could not run is `NOT RUN: <reason>`, and then there is no verdict.

## Where it goes wrong

- **A partial copy invents errors.** The same app, checked on 2026-12-28 with CLI 0.9.0-beta: 33 errors as it was, 2,761 without
  `theme/` and `themesource/` (2,468 of them CE6083, "design property not supported by your theme"). Step 2 catches this; without it
  you report a broken app.
- **A relative path copies the wrong arm.** A `cd` into arm A, then a copy "from here" to arm B, gives an arm B that already holds the
  probe. Use absolute paths in every command, and look just before the probe that what it will make is not there yet, in both arms.
- **An error count hides the best-practice checks.** With one error in the app, `mendix app check -b` prints `0 recommendations` and a
  note that the checks were skipped. That is not a clean result: compare arms on the same kind of finding.
- **A check that passes is not a build that passes.** When the fault is one only MxBuild sees, each arm needs
  `bin/mendix-gate.sh build`; say which gate gave the answer.
- **"Resolved" belongs to a version.** Before you believe a note that says a defect is fixed, compare its version with
  `mendix --version`. If the rule is older than your CLI: `retesting-learned-rules.md`.

## Where the result goes

A fault of the CLI: one item in the project's `docs/progress/FINDINGS.md`, with the five facts and the smallest script that shows it.
Whether it is worth reporting to Mendix is a person's decision; nothing is sent by an agent. Your own mistake: say so in the same
place, so that nobody probes it again.
