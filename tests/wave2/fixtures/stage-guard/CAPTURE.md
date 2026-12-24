# Captures for test-stage-guard.sh

- `commands.jsonl`: 11 of the 38 Bash calls with `git add` or `git commit` in them, found among 382 Bash calls in the
  transcripts of ten builder and reviewer sessions of 2026-12-23 (toolkit work and project builds). Verbatim apart from: the project
  folder is `@PROJECT@`, the scratch folder `/tmp/scratch`, session links, mail addresses and project names replaced, and in two
  calls the text of the commit message. Three calls lost lines that hold no git command of interest.
  `clean` / `other`: what the guard refuses with an empty index, and with a file of another session staged. "" = nothing.
  The other 27 are not in this repository: they hold project text. So the counts over all 38 cannot be checked from here; the
  replayed proof is these 11.
  "Empty index" does not mean "costs nothing": it leaves out files the agent itself staged in an earlier call. Captures 8 and 9
  were such commits, and in their real state the guard would have refused them until the paths were named.
- `pretooluse.json`: the hook input of Claude Code 2.1.357, `claude -p`, ids and paths replaced.
- `../gemini-policy/engine-verdicts-stage.tsv`: Gemini CLI's own engine on the rule we ship. The same 18 commands went
  through `codex execpolicy check` (0.180.0) and `opencode debug agent build --tool bash` (1.19.6). OpenCode: 18 of 18 as
  wanted. Codex: 17; it refuses `git add -A app scripts docs tests` too, because it reads the start of a command only.
