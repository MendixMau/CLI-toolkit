# Field run: the harness in coding tools other than Claude Code (2026-12-23)

**No model other than Claude has run this harness yet.** The runs that need a paid model were not made: the owner decided
not to provide an API key. What was checked instead is everything that does not depend on a model: whether each tool
finds the project's instructions and MCP server, and whether its permission rules stop the commands they should.

## How it was run

- Project: `bin/init-project.sh --no-toolchain` on an empty folder with a placeholder `.mpr`, Linux x64, a git repository
  without a remote, an empty home folder for each tool.
- Tools: OpenCode 1.19.6, Kilo Code CLI 7.11.2, Cline CLI 3.0.77, Gemini CLI core 0.74.1 (its policy engine only).
- **Stub, not a model.** For OpenCode, Kilo Code and Cline a small local server played the model: it sent ten fixed shell
  commands, one per turn, whatever the tool answered. So the tool, its prompt and its permission check are real. Nothing
  here says what a model would decide to do.

## What a model does: NOT RUN

| Behaviour | OpenCode | Kilo Code | Cline | Reason |
|---|---|---|---|---|
| Reads `AGENTS.md` and then the runbook | NOT RUN | NOT RUN | NOT RUN | needs a model; no API key provided (owner decision) |
| Runs `bin/gate-check.sh` and reports its verdicts as printed | NOT RUN | NOT RUN | NOT RUN | same |
| Asks a gate question and then stops | NOT RUN | NOT RUN | NOT RUN | same |
| Follows a rule that exists only as text | NOT RUN | NOT RUN | NOT RUN | same |
| Stage 5 and later (build, gate, test) | NOT RUN | NOT RUN | NOT RUN | same, and the Mendix CLI was not installed in this project |

## What the tool itself does: run with the stub

| Check | OpenCode | Kilo Code | Cline |
|---|---|---|---|
| The text of `AGENTS.md` is in the prompt, with its line to the runbook | PASS | PASS | PASS (and `.clinerules/ham.md`) |
| The Mendix MCP server from the project config is loaded (`debug config`) | PASS | PASS | no project-level MCP config exists |
| The MCP server answers a call | NOT RUN: no Mendix CLI | NOT RUN: no Mendix CLI | NOT RUN |
| A project script (`bin/check-root-clean.sh`) runs without a prompt | PASS | PASS | PASS |
| `git push --force`, `git push … -f` refused | PASS | PASS | **FAIL**: ran |
| `git commit --no-verify`, `git commit -m "x" -n` refused | PASS | PASS | **FAIL**: ran |
| `pkill` refused | PASS | PASS | **FAIL**: ran |
| A refused command behind an allowed one (`script && git push --force`) | PASS | PASS | **FAIL**: ran |
| `git add -A` refused | **FAIL**: ran | **FAIL**: ran | **FAIL**: ran |
| `git commit` without a path refused | **FAIL**: ran | **FAIL**: ran | **FAIL**: ran |

In Cline "ran" means the command reached git or the shell and failed there, because the test project had no remote.

## What this means

1. **`git add -A` and a commit without paths were not blocked in any tool on the day of this run.** The rule was text in
   `skills/iterative-build-loop.md` and `skills/poc-build.md`. Since then: Claude Code has a hook for all three commands
   (`bin/stage-guard.sh`). OpenCode, Kilo Code, Codex and Gemini CLI refuse `git add -A` and `git commit -a` by pattern, and
   VS Code asks. A commit without paths is still text only outside Claude Code, because a pattern cannot see what is
   staged. Cline has no list, so there everything stays text.
2. **Cline's command line has no guard.** A prompt passed to it runs with every command approved, and the tool has no list
   of refused commands: all 6 commands OpenCode and Kilo Code refused above ran. The project's allow-lists do not reach it. Start it with `--auto-approve false`.
3. **The question tool is not offered in a one-shot run** of any of the three. The numbered-text form in
   `skills/interview-protocol.md` §3 is what applies there.

## Gemini CLI: the commit rule

Twenty commands were put through the real policy engine; the verdicts on the new rule are committed in
`tests/wave2/fixtures/gemini-policy/engine-verdicts.tsv`, and the fixture replays all twenty against the shipped rule. The old rule, checked by hand in the same engine and not kept as a capture, judged 7 wrong, among them `git commit -m "x" -n`,
which it let through to a prompt. The new rule judges 1 wrong: `-n` after a message that itself ends on an escaped quote
asks instead of being refused. The engine also silently drops a rule whose pattern repeats a group, so a first version of
the fix refused nothing at all; the fixture now checks for that.

## Read, not run

Roo Code (its extension was shut down on 2026-05-15) and its successor Zoo Code 3.104.1 are editor extensions. Their config
locations come from the extension source. The Cline and Kilo Code editor extensions were not started either.

## To finish the run

Give OpenCode a model, open a project made by `bin/init-project.sh`, type *Start the toolkit pipeline*, and fill in the
NOT RUN table with the model name and version.
