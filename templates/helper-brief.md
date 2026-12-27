# Helper brief — the whole start context of a dispatched helper

<!-- One brief per helper task. For a plan row, `bin/plan-render.sh` writes the row, its claims, the BRD
     fragments and the SKILLS to `docs/briefs/<row>.md`: name that file under READ and copy its SKILLS here.
     DONE-CHECK and REPORT are always yours. Keep the six keys and their order.
     Rules: skills/dispatching.md § "The helper brief". -->

ROW: <row id and title, or "LOOK <Module>", "journeys <Module>", "fix round <review file>">
You are a dispatched helper: skip the session-start ritual. This brief is your starting position.

CLAIMS: <what you may write — branch h-<row>, scripts/<row>.scm, tests/, design/ui-reviews/ —
and what you must not touch: the app process, main, PROJECT.md, other lanes' files>

READ (these, nothing else at start; by section or line range, never "the docs"):
- <project file> <§ heading or lines a–b>
- <view or command output the lead pasted below, or the exact read to run>

SKILLS (at most 3, each with its section):
- skills/<file>.md § <heading>
- skills/<file>.md § <heading>
Wait for a run, in one call (tool timeout 600000), never `sleep N`:
`nohup <cmd> > <new log> 2>&1 & bin/wait-for.sh <log> --pid $! --done-text '<its last line>' --stall 300`
A failure you cannot explain may send you to `skills/mendixcli-gotchas.md`; open only the
matching section.

DONE-CHECK: <the exact command and the line that must come back, or the denominator line the
output file must start with — e.g. `bin/mendix-gate.sh check <row>` → `0 errors`;
"<Module> — 15 of 15 pages reviewed at 1280 and 390". A build row's done-check is the check gate, never a full test
run (skills/mendixcli-build-loop.md § "Test cadence")>

REPORT: <the output file it writes and that file's shape (path, first line, sections), then the
shape of the final reply — the done-check line verbatim, counts, findings with
file:line, every choice this brief did not dictate, open questions as `question` blocks>
