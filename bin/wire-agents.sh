#!/usr/bin/env bash
# wire-agents.sh — give every coding tool the same way into a project (init-project.sh and sync-project.sh call it).
#
# WHY. Init wrote CLAUDE.local.md and .claude/ only, so a project opened in any other tool (Codex, Copilot, Cursor, ...)
# had no instructions and no Mendix MCP server.
#
# WHAT IT WRITES, all committed and path-relative (an absolute machine path belongs in CLAUDE.local.md only):
#   AGENTS.md                         THE entry file. Read as is by Codex, Cursor, Copilot (VS Code, CLI), Windsurf,
#                                     OpenCode, Kilo Code, Cline, Roo Code, Zoo Code, others.
#                                     Self-contained and a real file: Perplexity's agent reads nothing else, expands no
#                                     @import and skips a symlink (its docs repo on GitHub; not run here, no config written)
#   CLAUDE.md                         `@AGENTS.md`: Claude Code skips AGENTS.md when a CLAUDE.md or CLAUDE.local.md exists
#   .github/copilot-instructions.md   pointer
#   .cursor/rules/ham.mdc             pointer, alwaysApply
#   .windsurf/rules/ham.md            pointer, trigger: always_on (Devin Desktop still reads this folder, as a fallback)
#   .clinerules/ham.md                pointer (Cline). Where .clinerules is one plain file, the older form: a block in it
#   .aider.conf.yml                   read: [AGENTS.md]
#   .gemini/settings.json             context.fileName; mcpServers.mendix
#   .vscode/mcp.json, .cursor/mcp.json, .codex/config.toml    the mendix MCP server
#   .codex/hooks.json (Stop), .gemini/settings.json (AfterAgent)    bin/ask-check.sh, when the project has it: a question
#                                     asked in prose goes back once, to be asked with the picker or as numbered options.
#                                     Each tool asks its user to trust a new hook first. Copilot CLI takes the Claude Code
#                                     hook from .claude/settings.json. Not wired: Windsurf (its end-of-turn hook cannot
#                                     hold the turn), Aider (no hook), Cursor (its `stop` hook gets no message text; not
#                                     run here).
#                                     CONSENT, as for the Claude Code hooks: written only where the project installed the
#                                     permission profile (install-claude-permissions.sh --consent-check; init installs it).
#                                     Without it: a WARN with the --hooks command. .mxtk/no-hook-repair: neither
#   opencode.json                     mcp.mendix. OpenCode reads it, and so does Kilo Code, which is built on OpenCode
#   .roo/mcp.json                     the mendix MCP server, for Roo Code and its community successor Zoo Code
# Cline keeps MCP servers per person only (~/.cline/data/settings/cline_mcp_settings.json), so nothing is written for it:
# add the server there once, or use bin/mcp-call.py.
#
# ONE MCP DEFINITION: the `mendix` entry in the project's .mcp.json (init writes it; Claude Code and Copilot CLI read it).
# Every other config is translated from it. To change the server, change it there and re-run this script.
#
# NEVER OVERWRITES. Text files: only the lines between mxtk:wiring:start and mxtk:wiring:end are ours; a file without them
# gets the block appended. JSON files are merged. An entry somebody edited is kept and named in a NOTE.
#
# Usage: bin/wire-agents.sh <project-dir> [--check | --dry-run] [--hooks | --remove-hooks]
#   --check    write nothing; exit 1 when a file or a block is missing or stale (the block's content is compared)
#   --dry-run  print what would change, exit 0
#   exit 2     bad arguments, or no Python that runs: nothing was checked or written
#   --hooks    a person asked for the two hooks: write them without the profile, also over .mxtk/no-hook-repair
#   --remove-hooks  take out the hook lines this script wrote, nothing else (install-harness-permissions.sh --uninstall)
# A NOTE is something only a person can settle. It never changes the exit code; nor does the WARN about the hooks.
#
# Conventions checked 2026-12-23: Claude Code, VS Code, Copilot CLI, Gemini CLI and Aider in the vendors' own docs source;
# Codex in its source and with codex-cli 0.180.0; Cursor and Windsurf through search extracts of their docs only (the
# sites were not reachable). Windsurf's project-level MCP file (.devin/mcp_config.json) is therefore not written.
# OpenCode 1.19.6 and Kilo Code 7.11.2: docs source, and `debug config` of both CLIs on a scaffolded project. Cline: docs
# source. Roo Code (its extension was shut down on 2026-05-15) and Zoo Code 3.104.1: extension source only.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$SCRIPT_DIR/lib/portable.sh"

usage() { echo "Usage: bin/wire-agents.sh <project-dir> [--check | --dry-run] [--hooks | --remove-hooks]"; }
PROJECT_DIR=""; MODE=write; HOOKS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --check) MODE=check ;;
    --dry-run) MODE=dry ;;
    --hooks) HOOKS=write ;;
    --remove-hooks) HOOKS=remove ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "wire-agents.sh: unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) [ -z "$PROJECT_DIR" ] || { usage >&2; exit 2; }; PROJECT_DIR="$1" ;;
  esac; shift
done
[ -n "$PROJECT_DIR" ] || { usage >&2; exit 2; }
[ -d "$PROJECT_DIR" ] || { echo "wire-agents.sh: not a directory: $PROJECT_DIR" >&2; exit 2; }
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"

if [ "$HOOKS" = write ] && [ ! -f "$PROJECT_DIR/bin/ask-check.sh" ]; then
  echo "wire-agents.sh: $PROJECT_DIR has no bin/ask-check.sh yet; run $SCRIPT_DIR/sync-project.sh on it first." >&2; exit 2
fi
if [ -z "$HOOKS" ]; then
  if [ ! -f "$PROJECT_DIR/bin/ask-check.sh" ] || [ -f "$PROJECT_DIR/.mxtk/no-hook-repair" ]; then HOOKS=off
  elif "$SCRIPT_DIR/install-claude-permissions.sh" "$PROJECT_DIR" --consent-check >/dev/null 2>&1; then HOOKS=write
  else HOOKS=warn; fi
fi

require_py
# require_py ran a one-line probe; a Python that then does not run this program would end the script without a word (exit 1).
echo 'import json' | PYTHONUTF8=1 "$PY" - >/dev/null 2>&1 || { echo "wire-agents.sh: Python ($PY) did not start, so nothing was checked or written. Run it by hand to see why: $PY -c 'import json'" >&2; exit 2; }
PYTHONUTF8=1 "$PY" - "$(native_path "$PROJECT_DIR")" "$MODE" "$HOOKS" "$SCRIPT_DIR/wire-agents.sh" "$PROJECT_DIR" <<'PY'
import copy, json, os, re, sys

root, mode, hooks_mode, me, shown_root = sys.argv[1:]
AGENTS = """## Start here (any coding tool, every session)

This file is the one entry point; every other instruction file here points to it. `<toolkit>` below is the "Toolkit root"
path in `CLAUDE.local.md`: open that file too, whatever tool you are. No such file, or the path does not exist on this
machine? Run `bin/sync-project.sh <this project>` from a clone of the toolkit, or ask where the clone is.

1. **Read `docs/progress/RESUME.md` first**: where the project is and what comes next. `PROJECT.md` is the decision
   register, not an orientation document.
2. **Stages P to 4** (intake to build plan): `<toolkit>/skills/conversion-runbook.md` §1b plus your stage's section
   (`<toolkit>/bin/runbook-slice.sh <stage>` prints both).
3. **Stages 5 to 7** (build, test, release): `<toolkit>/skills/mendixcli-build-loop.md`; route every other skill with
   `<toolkit>/ROUTING-MENDIXCLI.md`.

## Rules that hold in every tool

- **Model writes** go only through the `mendix` MCP server's `read` / `apply` tools; `{PY3} bin/mcp-call.py read|apply
  '<forms>'` (after `bin/mendix-serve.sh start`) when your tool has no MCP or did not load the server; or
  `bin/row.sh apply <row>` when no server runs. Never edit a `.mpr` or `mprcontents/` file directly.
- **One server per app.** Never start a second one on the same `.mpr`; stop it (`bin/mendix-serve.sh stop`, after a save)
  before you open the app in Studio Pro.
- **No local MCP servers in your tool** (Perplexity takes remote ones only; Aider has none): the shell route above does the
  same work.
- **After every row**: `bin/mendix-gate.sh check <row>`. Not 0 errors: fix it before the next row.
- **Before you call a stage done**: `<toolkit>/bin/gate-check.sh . <stage>` and `<toolkit>/bin/open-questions.sh .`. A
  PENDING or FAIL means stop and say so; it is never "done except for".
- **Gate questions go to the user in the chat**: with your tool's question picker if it has one (`AskUserQuestion` in
  Claude Code), otherwise as numbered markdown options with "something else" last. End with
  `⏸ Waiting for you — <the question in one line>`, then end your turn and wait. At most three questions at a time, each with its
  context in plain words. Never answer your own question (`<toolkit>/skills/interview-protocol.md` rules 2 and 3).
- **No subagents in your tool?** Play the roles yourself, one at a time: read `<toolkit>/agents/<role>-agent.md` before
  you act in that role. Do the review in a fresh session, not in the one that built.
- **No new `.md` or `.html` in the project root**: use `docs/`, `architecture/`, `analysis/` or `design/`.
- **Name your files when you commit**: `git add -- <paths> && git commit -m "..." -- <paths>`. Never `git add -A`: another
  session may have work in this folder.
- **Never** force-push, commit with `--no-verify`, print the MCP token or a password, or edit the toolkit.
  Your tool's own deny list does not catch every spelling of these; the rule holds anyway.""".replace("{PY3}", "python3")  # portability-ok: text a person or agent types, not a call
POINTER = """Read `AGENTS.md` in the project root before you do anything else, and follow it. It is the only instruction file that is
kept up to date; this file is a pointer to it, not a copy."""
START, END = "mxtk:wiring:start", "mxtk:wiring:end"
WHO = "written by the toolkit's bin/wire-agents.sh; it replaces everything up to the end marker, so write outside it"
stale = 0


def path(rel): return os.path.join(root, *rel.split("/"))
def note(msg): print("NOTE: " + msg)


def read(rel):
    try:
        with open(path(rel), encoding="utf-8", newline="") as f: return f.read()
    except FileNotFoundError: return None


def put(rel, old, new, what):
    """Write new content, or only report it, depending on the mode."""
    global stale
    if new == old: return
    stale += 1
    state = "missing" if old is None else "stale"
    if mode == "check": print("%s: %s (%s)" % (state, rel, what)); return
    if mode == "dry": print("Would %s: %s (%s)" % ("create" if old is None else "update", rel, what)); return
    os.makedirs(os.path.dirname(path(rel)), exist_ok=True)
    with open(path(rel), "w", encoding="utf-8", newline="") as f: f.write(new)
    print("%s: %s (%s)" % ("Created" if old is None else "Updated", rel, what))


def text(rel, body, head="", md=True, only_marked=False):
    """One marker block in a text file. head: what a new file starts with, before the block."""
    if rel != "AGENTS.md" and os.path.exists(path(rel)) and os.path.exists(path("AGENTS.md")) and os.path.samefile(path(rel), path("AGENTS.md")):
        return  # a symlink to AGENTS.md (or the other way round) needs no pointer; one would overwrite the block
    o, c = ("<!-- ", " -->") if md else ("# ", "")
    block = "%s%s: %s%s\n%s\n%s%s%s" % (o, START, WHO, c, body, o, END, c)
    old = read(rel)
    if old is None:
        if not only_marked: put(rel, None, head + block + "\n", "wiring block")
        return
    nl = "\r\n" if "\r\n" in old else "\n"
    block = block.replace("\n", nl)
    lines = old.split(nl)
    s = [i for i, l in enumerate(lines) if START in l]
    e = [i for i, l in enumerate(lines) if END in l]
    if not s and not e:
        if only_marked: return
        gap = "" if not old else nl if old.endswith(("\n", "\r")) else nl + nl
        put(rel, old, old + gap + block + nl, "wiring block")
    elif len(s) == 1 and len(e) == 1 and s[0] < e[0]:
        first = s[0]
        # The upstream toolkit's stamp opened its comment on one line and closed it on the next; both sit inside s..e.
        put(rel, old, nl.join(lines[:first] + block.split(nl) + lines[e[0] + 1:]), "wiring block")
    else:
        note("%s has a broken wiring block (%d start, %d end markers); left as is. Delete the markers, then re-run." % (rel, len(s), len(e)))


def load(rel):
    """(raw text, parsed object); object None = not a JSON object, e.g. JSON with comments."""
    raw = read(rel)
    if raw is None or not raw.strip(): return raw, {}
    try: d = json.loads(raw)
    except ValueError: d = None
    return raw, d if isinstance(d, dict) else None


def dump(d): return json.dumps(d, indent=2, ensure_ascii=False) + "\n"


# --- the mendix MCP server, translated from .mcp.json -------------------------------------------------------------------
VAR = re.compile(r"\$\{([A-Za-z_][A-Za-z0-9_]*)(?::-([^}]*))?\}(/?)")
KNOWN = [  # the entries init writes or wrote: a config holding a translation of one of these is ours to update
    {"type": "http", "url": "${MENDIX_MCP_URL}", "headers": {"Authorization": "Bearer ${MENDIX_MCP_TOKEN}"}},
    {"type": "stdio", "command": "sh", "args": ["${CLAUDE_PROJECT_DIR:-.}/bin/mendix-serve.sh", "mcp"]},
]


def subst(v, base, var):
    """Project folder -> base; ${NAME} -> the tool's own spelling."""
    if isinstance(v, dict): return {k: subst(x, base, var) for k, x in v.items()}
    if isinstance(v, list): return [subst(x, base, var) for x in v]
    if not isinstance(v, str): return v
    return VAR.sub(lambda m: base + (m.group(3) or "").lstrip("/") if m.group(1) == "CLAUDE_PROJECT_DIR"
                   else var(m.group(1)) + (m.group(3) or ""), v)


def ide(d):  # VS Code and Cursor share ${workspaceFolder} and ${env:NAME}
    return subst(copy.deepcopy(d), "${workspaceFolder}/", lambda n: "${env:%s}" % n)


def gemini(d):  # no `type`; streamable HTTP is `httpUrl`; a relative path runs from the project folder
    d = subst(copy.deepcopy(d), "", lambda n: "${%s}" % n)
    d.pop("type", None)
    if "url" in d: d["httpUrl"] = d.pop("url")
    return d


def codex(d):
    if "command" not in d:
        return ("# The mendix MCP server in .mcp.json is an HTTP one whose URL is an environment variable, and Codex expands no\n"
                "# variable in `url`. Use `python3 bin/mcp-call.py read|apply`, or add the server for this machine only:\n"  # portability-ok: text
                "#   codex mcp add mendix --url <the URL> --bearer-token-env-var MENDIX_MCP_TOKEN")
    bad = [m.group(1) for m in VAR.finditer(json.dumps(d)) if m.group(1) != "CLAUDE_PROJECT_DIR"]
    if bad: return "# The mendix server in .mcp.json uses a variable Codex does not expand (%s): add it by hand." % ", ".join(bad)
    d = subst(copy.deepcopy(d), "", lambda n: n)
    out = ["# Read once Codex trusts this folder. Start Codex in the project root: the path is relative to it.",
           "[mcp_servers.mendix]", "command = " + json.dumps(d["command"]), "args = " + json.dumps(d.get("args", [])),
           "tool_timeout_sec = 600  # an app start or a large apply takes minutes"]
    if d.get("env"): out.append("env = { %s }" % ", ".join("%s = %s" % (json.dumps(k), json.dumps(v)) for k, v in d["env"].items()))
    return "\n".join(out)


def opencode(d):  # Kilo Code too. `timeout` (ms) also covers a tool call; the default 5 s is shorter than an app start
    d = subst(copy.deepcopy(d), "", lambda n: "{env:%s}" % n)
    if "url" in d: out = {"type": "remote", "url": d["url"], "headers": d.get("headers", {})}
    else:
        out = {"type": "local", "command": [d["command"], *d.get("args", [])]}
        if d.get("env"): out["environment"] = d["env"]
    return {**out, "enabled": True, "timeout": 600000}


def roo(d):  # Roo Code and Zoo Code: a relative path runs from the workspace folder; seconds, at most 3600
    d = subst(copy.deepcopy(d), "", lambda n: "${env:%s}" % n)
    d["type"] = "streamable-http" if "url" in d else "stdio"
    return {**d, "timeout": 600}


def opencode_mcp(d):
    if not d: d["$schema"] = "https://opencode.ai/config.json"
    server(d, "opencode.json", "mcp", opencode)


def server(d, rel, key, tr):
    cur = d.get(key, {})
    if not isinstance(cur, dict): note("%s: `%s` is not an object; add the mendix server by hand." % (rel, key)); return
    want = tr(SERVER)
    have = cur.get("mendix")
    if have == want: return
    if have is not None and have not in [tr(k) for k in KNOWN]:
        note("%s: its mendix server was edited by hand, kept. .mcp.json would make it %s" % (rel, json.dumps(want))); return
    d.setdefault(key, {})["mendix"] = want


def json_file(rel, change, what):
    raw, d = load(rel)
    if d is None: note("%s is not plain JSON (comments?); left as is. Add by hand: %s" % (rel, what)); return
    before = copy.deepcopy(d)
    change(d)
    if d != before: put(rel, raw, dump(d), what)


def gemini_settings(d):
    ctx = d.setdefault("context", {})
    names = ctx.get("fileName") if isinstance(ctx, dict) else 0
    if names is None: ctx["fileName"] = ["AGENTS.md", "GEMINI.md"]  # GEMINI.md is the default this setting replaces
    elif isinstance(names, str) and names != "AGENTS.md": ctx["fileName"] = ["AGENTS.md", names]
    elif isinstance(names, list) and "AGENTS.md" not in names: ctx["fileName"] = ["AGENTS.md", *names]
    elif names == 0: note(".gemini/settings.json: `context` is not an object; add context.fileName [\"AGENTS.md\"] by hand.")
    if SERVER: server(d, ".gemini/settings.json", "mcpServers", gemini)


# Codex runs a project hook from the folder it was started in, which may be below the project: look upwards for the script.
CODEX_ASK = ("sh -c 'd=$PWD; while [ -n \"$d\" ] && [ ! -f \"$d/bin/ask-check.sh\" ]; do p=${d%/*}; [ \"$p\" != \"$d\" ] || p=; d=$p; done; "
             "if [ -n \"$d\" ]; then exec bash \"$d/bin/ask-check.sh\" stop; else cat >/dev/null; fi'")


def ask_hook(event, command, **more):
    """bin/ask-check.sh at the end of a turn. A hook already naming the script is kept as it is."""
    def change(d):
        hooks = d.setdefault("hooks", {})
        groups = hooks.setdefault(event, []) if isinstance(hooks, dict) else None
        if not isinstance(groups, list): note("`hooks` in the %s file is not the expected shape; add bin/ask-check.sh by hand." % event); return
        if "bin/ask-check.sh" not in json.dumps(groups):
            groups.append({"hooks": [dict({"type": "command", "command": command}, **more)]})
    return change


def unhook(event, command):
    """Take out the line ask_hook wrote. One a person edited stays."""
    def change(d):
        hooks = d.get("hooks")
        if not isinstance(hooks, dict) or not isinstance(hooks.get(event), list): return
        for g in hooks[event]:
            if isinstance(g, dict) and isinstance(g.get("hooks"), list):
                g["hooks"] = [h for h in g["hooks"] if not (isinstance(h, dict) and h.get("command") == command)]
        hooks[event] = [g for g in hooks[event] if not (isinstance(g, dict) and g.get("hooks") == [])]
        if not hooks[event]: del hooks[event]
        if not hooks: del d["hooks"]
    return change


GEMINI_ASK = "bash bin/ask-check.sh stop"
HOOK_FILES = ((".gemini/settings.json", "AfterAgent", GEMINI_ASK, {"name": "ask-check"}),
              (".codex/hooks.json", "Stop", CODEX_ASK, {"commandWindows": GEMINI_ASK}))
if hooks_mode == "remove":
    for rel, event, command, _ in HOOK_FILES:
        if "bin/ask-check.sh" not in (read(rel) or ""): continue
        json_file(rel, unhook(event, command), "ask-check hook taken out")
        if mode == "write" and "bin/ask-check.sh" in read(rel): note("%s: its ask-check hook was edited by hand, kept." % rel)
        if mode == "write" and rel == ".codex/hooks.json" and load(rel)[1] == {}: os.remove(path(rel))
    sys.exit(0)

SERVER = ((load(".mcp.json")[1] or {}).get("mcpServers") or {}).get("mendix")
if not isinstance(SERVER, dict) or not ("url" in SERVER or "command" in SERVER):
    SERVER = None
    note("no usable `mendix` server in .mcp.json, so no other tool gets one. Run bin/init-project.sh on this project, then this script.")

# --- instructions -------------------------------------------------------------------------------------------------------
text("AGENTS.md", AGENTS, "# Agent instructions\n\n")
if os.path.islink(path("AGENTS.md")): note("AGENTS.md is a symlink, and some tools (Perplexity) skip those. Make it a real file.")
text("CLAUDE.md", "@AGENTS.md")
text(".github/copilot-instructions.md", POINTER)
text(".cursor/rules/ham.mdc", POINTER, "---\ndescription: Project entry point\nalwaysApply: true\n---\n")
text(".windsurf/rules/ham.md", POINTER, "---\ntrigger: always_on\n---\n")
text(".clinerules" if os.path.isfile(path(".clinerules")) else ".clinerules/ham.md", POINTER)
for old_rule in (".cursorrules", ".windsurfrules"):  # an upstream-wired project: its block still names mxcli
    text(old_rule, POINTER, only_marked=True)

raw = read(".aider.conf.yml") or ""
outside = re.sub(r"(?ms)^# %s.*?^# %s[^\n]*\n?" % (START, END), "", raw)
if re.search(r"(?m)^read\s*:", outside):
    if "AGENTS.md" not in outside: note(".aider.conf.yml already has a `read:` list; add AGENTS.md to it by hand.")
else:
    text(".aider.conf.yml", "read: [AGENTS.md]", md=False)

# --- MCP ----------------------------------------------------------------------------------------------------------------
json_file(".gemini/settings.json", gemini_settings, "context.fileName AGENTS.md, mendix MCP server")
if hooks_mode == "write":
    for rel, event, command, more in HOOK_FILES: json_file(rel, ask_hook(event, command, **more), "ask-check hook")
elif hooks_mode == "warn":
    lack = [rel for rel, *_ in HOOK_FILES if "bin/ask-check.sh" not in (read(rel) or "")]
    if lack:
        print("WARN: %s: no ask-check hook, and this project has not installed the permission profile, so it was not added. "
              "Without it a question asked in prose is not caught in Codex or Gemini CLI. To add just the hooks: %s \"%s\" --hooks   "
              "(to stop this warning: touch \"%s/.mxtk/no-hook-repair\")" % (" and ".join(lack), me, shown_root, shown_root))
if SERVER:
    json_file(".vscode/mcp.json", lambda d: server(d, ".vscode/mcp.json", "servers", ide), "mendix MCP server")
    json_file(".cursor/mcp.json", lambda d: server(d, ".cursor/mcp.json", "mcpServers", ide), "mendix MCP server")
    json_file(".roo/mcp.json", lambda d: server(d, ".roo/mcp.json", "mcpServers", roo), "mendix MCP server")
    if os.path.exists(path("opencode.jsonc")): note("opencode.jsonc is yours; left as is. Add by hand: \"mcp\": {\"mendix\": %s}" % json.dumps(opencode(SERVER)))
    else: json_file("opencode.json", opencode_mcp, "mendix MCP server")
    raw = read(".codex/config.toml") or ""
    outside = re.sub(r"(?ms)^# %s.*?^# %s[^\n]*\n?" % (START, END), "", raw)
    if re.search(r"(?m)^\s*\[\s*mcp_servers\s*\.\s*\"?mendix\"?\s*[.\]]", outside):
        note(".codex/config.toml has its own [mcp_servers.mendix]; kept.")
    else:
        text(".codex/config.toml", codex(SERVER), md=False)

if mode == "check":
    if stale: print("%d file(s) to wire: bin/wire-agents.sh <project-dir>" % stale); sys.exit(1)
    print("agent wiring: up to date")
PY
