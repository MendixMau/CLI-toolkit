# Change review — an agent reads one change, a person looks only where it matters

**Applies to:** a CR, round or branch that changes an app with a base people rely on (`existing-app-change.md`, `change-intake.md`, every
round after the first accepted build). Not the first build: `module-review.md`. Not the finished app: `build-judge.md` runs the app and
grades it; this reads one change against its base.
**Purpose:** turn "done" into a verdict a person can trust in minutes, without slowing the build.

## Cost rules

- **No new test runs.** The evidence is what the build made. A review never asks for the full suite "to be safe".
- **Off the critical path.** It reads a commit, so work goes on meanwhile. Only a **blocker** (security, data loss, broken flow) pulls the
  work back; the rest goes on the list for the next round.
- **By size** (`change-intake.md`). S: none, unless it touches access, integrations or data. M: one agent pass. L, or anything that touches access, integrations
  or data: an agent pass, and it is flagged for the human pass.
- **Not a gate.** No status waits on a review file or a person.

## Who

A **fresh, read-only** agent that did not build the change (`agents/review-agent.md`). Its brief holds the CR text, the two commits, the pack and
`review-checklists.md`; never the builder's verdict. If the same session has to do it, the file says `Reviewer: the builder, not independent`.

## The pack: both sides, in about ten seconds

**`bin/review-branch.sh --base <base> --out docs/review/<CR>-<head>`** makes the first three parts and says in words what changed in
the model (`model-changes.md`): whose access and to what, data that will be lost, settings, flows, pages, renames, edits in a
Marketplace module, and the files beside the model. It compares the last commit both sides share with the branch, committed work only. Exit 3: the end
of the report names what was **not** compared, so read those documents yourself; exit 2: no report, which is not "no changes".
It stands on `mendix legacy diff`, whose own list has no name for an added or removed document, does not say whose access rule changed,
and prints passwords in clear, so do not commit the raw JSON. The report hides values by name
(password, key, token, header, constant, custom setting) and keys and sign-ins inside an address; **a secret typed in an ordinary expression
or text that nothing names so is shown**, and `other.diff` hides nothing: read both before you commit or paste them. *Field run (2026-12-28): two apps of 16 and 14 modules, up to 22 changed
documents on a branch: each one that differed on disk was in the report.*

It does not make the last two parts, who uses a changed document and the full access view. Those, and everything when the script
cannot run, by hand. `<base>` is the commit before the change, `App.mpr` the app; the CLI must not hold either copy open.
`D` is the folder that holds it: `app`, or `.` when the `.mpr` is at the repo root.

```bash
D=app; R=docs/review/<CR>-<head>; mkdir -p "$R"; B=$(mktemp -d)
git log --stat <base>..HEAD > "$R/commits.txt"
git diff <base>..HEAD -- . ':!*.mpr' ":!$D/mprcontents" > "$R/other.diff"          # Java, styling, scripts, tests
git archive <base> "$D" | tar -x -C "$B"                                           # the app folder as it was
mendix legacy diff "$B/$D/App.mpr" "$D/App.mpr" "$R/model-diff.json"               # what changed, per document
python3 bin/model-impact.py git . <base> > "$R/impact.txt"                         # changed documents and who uses them
i=0; for s in "$B/$D" "$D"; do i=$((i+1)); mendix script run "$s/App.mpr" --dry-run --value -e "(access-view 'M)" > "$R/access-$i.txt"; done
```

`model-diff.json` starts with a BOM (Python: `encoding="utf-8-sig"`); a change with `onlyVisualChanges` true is canvas position only and needs no reading. Look at both access outputs before you
compare them: a wrong module name gives the same error twice, which reads as "access unchanged" (dry run). Copy
the app with its `mprcontents/`, never the `.mpr` alone. The row scripts (`scripts/<row>.scm`) say what was meant; the diff says what happened. **A document in the diff that no script and no CR names is a
finding.**

## The review file: `docs/review/<CR>-<head>/REVIEW.md`

```markdown
VERDICT: approve | comments | changes
## Summary            at most 5 lines
## Findings           1. **blocker|major|minor|nit** title, `Module.Document`, what, why, fix (C1, S1, …)
## Evidence           what the build proved, with denominators; what is not there
## Standard applied   the checklist sections walked
## Not checked        what could not be verified, and why
```

`approve`: nits at most. `comments`: a minor or more, no blocker or major. `changes`: a blocker or major. Missing evidence is **reported**; alone it is never a reason for
`changes`, nor a request to run more tests.

## The human pass (optional, once per push to a test environment)

A person reads the verdicts since the last push, then only: access and roles, integrations, data changes, and a click through the changed pages as a
business user. To see the model: Studio Pro, check out the branch, `git reset --soft <base>`: the Changes pane shows it all; `git reset --soft <head>` puts it back. A changed microflow,
nanoflow or workflow opens with both versions side by side from the Comparison pane (Studio Pro 11.18 and later, double-click). Findings
become new CRs; only security or data loss stops the push.

## Done when

- `REVIEW.md` has the verdict line and all five sections; every finding cites a checklist section; the CR's Closed-by cell names the file.
- N of N changed documents in the diff read or named under *Not checked*. 0 open blockers.
- *Evidence* states denominators ("journeys of the touched modules 3 of 3"). "Not run" is legal, silence is not.
