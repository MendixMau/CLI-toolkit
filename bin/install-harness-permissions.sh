#!/usr/bin/env bash
# install-harness-permissions.sh — ONE entry point that wires "stop asking me before every
# wrapper command" into every coding tool that has a project file for it.
#
# WHY THIS EXISTS (2026-09-16, owner: "too much approval clicking ... not all will have Claude").
# An agent that may run bin/row.sh still gets a prompt from its own tool on every call. Each tool
# keeps that list in another file and format; this script is the one place that knows them, so
# init-project.sh and sync-project.sh call one thing.
#
# WHAT IS ALLOWED, everywhere the same: each script that is in the project's bin/ when this runs,
# by name (`bin/x.sh`, `./bin/x.sh`, `bash bin/x.sh`, with or without arguments), and
# `python3 bin/mcp-call.py`. Never a wildcard over bin/, never an absolute path: these files are
# committed. A script installed later is missing until this runs again; --check names it.
#
# WHAT IS REFUSED: force-push, `git commit --no-verify`, pkill, killall, as in the deny list init writes for
# Claude Code. How far each tool can go differs: Codex matches the start of a command only, so a flag after the
# remote's name or after the commit message gets past it; VS Code can only make a command ask, not refuse it.
# The rule in AGENTS.md is what covers the rest.
# ALSO REFUSED: `git add -A` and `git commit -a`, which stage another session's work. In Claude Code a hook does it, and
# that one also looks at a commit without paths (project-bin/stage-guard.sh). A pattern cannot: it does not know what is
# staged. Codex reads the start only, so `git add -A docs` is refused there too. The PROJECT.md line `Stage guard: off,
# <reason>` leaves these rules out. Cline has no refuse list, so nothing stops these commands there.
#
# PER TOOL (checked 2026-12-23 against the vendors' docs source, codex-cli 0.180.0 and Gemini CLI 0.74.1):
#   claude    delegates to bin/install-claude-permissions.sh (settings.json / settings.local.json).
#   codex     .codex/rules/ham.rules, one prefix_rule list. A prefix matches with any arguments. Codex
#             reads it once the folder is trusted. An allowed command also runs outside the sandbox,
#             which the model server needs (localhost, the token file).
#   copilot   VS Code: .vscode/settings.json, `chat.tools.terminal.autoApprove`. A plain key is a
#             command PREFIX; a /regex/ key is tested as written. The old key here ended in `\.sh$`, so
#             no command with an argument ever matched; it is removed. VS Code's docs now say the
#             Copilot harness reads these rules from USER settings and only the older Local harness
#             from the workspace, so the run ends with a line about that. Copilot CLI has no project
#             file: `--allow-tool='shell(bin/row.sh:*)'` per run, or "don't ask again" at the prompt.
#   gemini    .gemini/policies/ham.toml, which Gemini CLI does NOT load by itself: project policies are
#             switched off there (google-gemini/gemini-cli#18186). It is ready to copy to
#             ~/.gemini/policies/. The older `tools.allowed` setting is deprecated and warns at start.
#   aider     no write. Until 2026-12-23 this added `yes-always: true`. Aider answers NO to every shell
#             command under that setting (io.py confirm_ask, explicit_yes_required), so no gate would run.
#   cursor    no write. The CLI's .cursor/cli.json allows by first word only, so `python3 bin/mcp-call.py`
#             would mean all of python3, and users report that a project list hides their own global one.
#   opencode  opencode.json, `permission`, which Kilo Code reads too (checked: OpenCode 1.19.6, Kilo 7.11.2). The
#             last matching pattern wins, a chained command is judged part by part, and a deny holds under --auto.
#             The key is `bash*`, a wildcard for the `bash` tool: an object under `bash` replaces a person's own
#             global `"bash": "ask"`, and every other command would then run without a prompt. OpenCode 2 (not
#             released) renames the tool to `shell` and will need another key. A commit message with ` -n ` in it
#             is refused too: these patterns know no quotes.
#   cline     no write: auto-approve is a per-person switch, without a command list.
#   roo, zoo  no write: `roo-cline.` / `zoo-code.allowedCommands` in .vscode/settings.json would replace a
#             person's own list instead of adding to it.
#   windsurf, continue   no write: the allow-list is a per-person setting.
#
# Usage:
#   bin/install-harness-permissions.sh <project-root>              # merge, write, back up first
#   bin/install-harness-permissions.sh <project-root> --check       # report only; exits 1 if any
#                                                                    # per-harness file/key is
#                                                                    # missing; writes nothing
#   bin/install-harness-permissions.sh <project-root> --uninstall   # undo what THIS script (and
#                                                                    # install-claude-permissions.sh)
#                                                                    # added; back up first
#
# Idempotent. Bash 3.2 + Python (via lib/portable.sh, same resolver every installer here uses)
# — no bash-4 constructs. Never widens anything to a bare wildcard; see this repo's CLAUDE.md
# "Shipping an instrument" rules.
set -euo pipefail

# shellcheck disable=SC1091
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/portable.sh"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

USAGE="Usage: $0 <project-root> [--check|--uninstall] [--profile wrappers|project|full]"

MODE="install"
PROJECT_DIR=""
PROFILE_ARGS=()  # Claude Code only — see bin/permission-profile.sh
while [ $# -gt 0 ]; do
  case "$1" in
    --check)     MODE="check" ;;
    --uninstall) MODE="uninstall" ;;
    --profile)   PROFILE_ARGS=(--profile "${2:-}"); shift ;;
    --profile=*) PROFILE_ARGS=("$1") ;;
    -h|--help)   echo "$USAGE"; exit 0 ;;
    -*) echo "unknown option: $1" >&2; echo "$USAGE" >&2; exit 2 ;;
    *)  PROJECT_DIR="$1" ;;
  esac
  shift
done

if [ -z "$PROJECT_DIR" ]; then
  echo "$USAGE" >&2
  exit 2
fi
if [ ! -d "$PROJECT_DIR" ]; then
  echo "Error: project directory does not exist: $PROJECT_DIR" >&2
  exit 2
fi
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"

RC=0

echo "=== claude ==="
if [ -x "$SCRIPT_DIR/install-claude-permissions.sh" ]; then
  "$SCRIPT_DIR/install-claude-permissions.sh" "$PROJECT_DIR" $( [ "$MODE" = install ] || echo "--$MODE" ) ${PROFILE_ARGS[@]+"${PROFILE_ARGS[@]}"} || {
    ec=$?; [ "$ec" -gt "$RC" ] && RC=$ec
  }
else
  echo "install-claude-permissions.sh not found/executable at $SCRIPT_DIR — skipping claude."
fi

# The commands, one per line. Same exclusions as _script_rules in install-claude-permissions.sh.
allowed_cmds() {
  local f n p
  for f in "$PROJECT_DIR"/bin/*.sh; do
    [ -f "$f" ] || continue
    n="${f##*/}"
    case "$n" in _*|ask-check.sh|exec.sh|stage-guard.sh|*[!A-Za-z0-9._-]*) continue ;; esac  # (cut in this fork)
    for p in "bin/" "./bin/" "bash bin/"; do printf '%s\n' "$p$n"; done
  done
  [ ! -f "$PROJECT_DIR/bin/mcp-call.py" ] || printf '%s\n' "bin/mcp-call.py" "./bin/mcp-call.py" "python3 bin/mcp-call.py"  # portability-ok: a permission entry, not an interpreter call
}
CMDS="$(allowed_cmds)"
STAGE=on  # the same test as in project-bin/stage-guard.sh
! grep -qsiE '^[-*>[:space:]]*Stage guard\**:[*[:space:]]*off([^[:alnum:]]|$)' "$PROJECT_DIR/PROJECT.md" || STAGE=off
STAGE_WHY='This takes the work of other sessions along. Name your files: git add -- <paths> && git commit -m "..." -- <paths>'
require_py

# A file that is ours as a whole. rules_file <path>  (content on stdin)
rules_file() {
  local f="$PROJECT_DIR/$1" new old=""
  new="$(cat)"; [ ! -f "$f" ] || old="$(tr -d '\r' < "$f")"
  case "$MODE" in
    check) if [ "$old" = "$new" ]; then echo "up to date: $1"; else echo "Missing/stale: $1"; [ "$RC" -gt 1 ] || RC=1; fi ;;
    install)
      if [ "$old" = "$new" ]; then echo "up to date: $1"
      else mkdir -p "$(dirname "$f")"; printf '%s\n' "$new" > "$f"; echo "Wrote: $1"; fi ;;
    uninstall) if [ -f "$f" ]; then rm -f "$f"; echo "Removed: $1"; fi ;;
  esac
}
GENERATED="# Generated by the toolkit's bin/install-harness-permissions.sh; replaced as a whole on the next run."

echo "=== codex ==="
{
  echo "$GENERATED"
  printf '%s\n' "$CMDS" | "$PY" -c '
import json, sys
rows = [l.split() for l in sys.stdin.read().splitlines() if l.strip()]
one = [r[0] for r in rows if len(r) == 1]
if one: print("prefix_rule(pattern = [[\n%s\n]], decision = \"allow\")" % ",\n".join("  " + json.dumps(c) for c in one))
for first in sorted({r[0] for r in rows if len(r) == 2}):
    alts = [r[1] for r in rows if len(r) == 2 and r[0] == first]
    print("prefix_rule(pattern = [%s, [\n%s\n]], decision = \"allow\")" % (json.dumps(first), ",\n".join("  " + json.dumps(c) for c in alts)))
'
  cat <<'RULES'
# Never, also when you would approve it. A prefix is all Codex can match, so a flag further along is not caught here.
prefix_rule(pattern = ["git", "push", ["--force", "-f", "--force-with-lease"]], decision = "forbidden")
prefix_rule(pattern = ["git", "push", "origin", ["--force", "-f", "--force-with-lease"]], decision = "forbidden")
prefix_rule(pattern = ["git", "commit", ["--no-verify", "-n"]], decision = "forbidden")
prefix_rule(pattern = [["pkill", "killall"]], decision = "forbidden")
RULES
  [ "$STAGE" = off ] || cat <<RULES
prefix_rule(pattern = ["git", "add", ["-A", "--all", "."]], decision = "forbidden", justification = '$STAGE_WHY')
prefix_rule(pattern = ["git", "commit", ["-a", "-am", "-qam", "--all"]], decision = "forbidden", justification = '$STAGE_WHY')
RULES
} | tr -d '\r' > "${TMPDIR:-/tmp}/ham-rules.$$"
rules_file .codex/rules/ham.rules < "${TMPDIR:-/tmp}/ham-rules.$$"; rm -f "${TMPDIR:-/tmp}/ham-rules.$$"

echo "=== gemini ==="
{
  echo "$GENERATED"
  echo "# Gemini CLI does not load a project's policies. To use it: cp .gemini/policies/ham.toml ~/.gemini/policies/"
  echo "[[rule]]"; echo 'toolName = "run_shell_command"'; echo "commandPrefix = ["
  printf '%s\n' "$CMDS" | sed '/^$/d; s/.*/  "&",/'
  echo "]"; echo 'decision = "allow"'; echo "priority = 100"
  cat <<'RULES'
[[rule]]
toolName = "run_shell_command"
commandPrefix = ["git push --force", "git push -f", "git push --force-with-lease", "git commit --no-verify", "git commit -n", "pkill", "killall"]
decision = "deny"
priority = 200
# The same flags further along: git push origin main --force, git commit -m "..." --no-verify
[[rule]]
toolName = "run_shell_command"
# One or two quoted messages are stepped over: a flag after them counts, a flag inside does not. Spelled out, because
# Gemini CLI drops a rule whose regex repeats a group ("Unsafe regex pattern"), and then nothing is refused.
# Known miss: -n after a message that itself ends on an escaped quote ("say \"hi\"") asks instead of being refused.
commandRegex = '''git (push .*--force|push [^"]* -f[\s"]|commit .*--no-verify|commit [^"']* -n[\s"]|commit [^"']*(\\"[^"]*[^"\\]\\"|'[^']*')[^"']* -n[\s"]|commit [^"']*(\\"[^"]*[^"\\]\\"|'[^']*')[^"']*(\\"[^"]*[^"\\]\\"|'[^']*')[^"']* -n[\s"])'''
decision = "deny"
priority = 200
RULES
  [ "$STAGE" = off ] || cat <<RULES
[[rule]]
toolName = "run_shell_command"
commandRegex = '''git (add (-A|--all|\.|-A \.|--all \.)"|commit (--all|-[qsv]*a[qsvm]*)[\s"])'''
decision = "deny"
priority = 200
denyMessage = '$STAGE_WHY'
RULES
} > "${TMPDIR:-/tmp}/ham-policy.$$"
rules_file .gemini/policies/ham.toml < "${TMPDIR:-/tmp}/ham-policy.$$"; rm -f "${TMPDIR:-/tmp}/ham-policy.$$"

# The ask-check hooks bin/wire-agents.sh wrote for these two. Install and --check are its job.
[ "$MODE" != uninstall ] || "$SCRIPT_DIR/wire-agents.sh" "$PROJECT_DIR" --remove-hooks || RC=1

echo "=== copilot ==="
VSCODE_SETTINGS="$PROJECT_DIR/.vscode/settings.json"
COPILOT_SIDECAR="$PROJECT_DIR/.vscode/.mxtk-autoapprove-added.json"
# No absolute $TOOLKIT_ROOT entry: .vscode/settings.json is committed.
"$PY" - "$VSCODE_SETTINGS" "$COPILOT_SIDECAR" "$MODE" "$CMDS" "$STAGE" <<'PY' || { ec=$?; [ "$ec" -gt "$RC" ] && RC=$ec; }
import json, os, shutil, sys

settings_path, sidecar_path, mode, cmds, stage = sys.argv[1:]
entries = {c: True for c in cmds.splitlines() if c.strip()}
# false = always ask, whatever else is allowed. VS Code has no "never".
entries.update({k: False for k in (
    r"/^git\b.*\spush\s(.*\s)?(--force\S*|-f)(\s|$)/",
    r"/^git\b.*\scommit\s(.*\s)?(--no-verify|-n)(\s|$)/",
    r"/^(pkill|killall)\b/")})
if stage == "on":
    entries.update({r"/^git\b.*\sadd\s+(-A|--all|\.)(\s+\.)?\s*$/": False, r"/^git\b.*\scommit\s+(--all|-[qsv]*a[qsvm]*)(\s|$)/": False})
KEY = "chat.tools.terminal.autoApprove"


def load_json(path, default):
    if not os.path.exists(path):
        return default
    with open(path, encoding="utf-8") as f:
        try:
            return json.load(f)
        except ValueError:
            print("%s is not plain JSON (comments?) -- left as is; add the entries by hand" % path)
            sys.exit(1 if mode == "check" else 0)


def write_json(path, data):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")


added = set(load_json(sidecar_path, []))

if mode == "check":
    d = load_json(settings_path, {})
    approve = d.get(KEY, {})
    missing = [k for k in entries if k not in approve] + [k + "  (outdated)" for k in approve if k in added and k not in entries]
    if missing:
        print("Missing/mismatched %s entries in %s:" % (KEY, settings_path))
        for m in missing:
            print("  " + m)
        sys.exit(1)
    print("All %d %s entries present in %s" % (len(entries), KEY, settings_path))
    sys.exit(0)

if mode == "uninstall":
    if not os.path.exists(settings_path):
        print("No settings.json at %s -- nothing to uninstall" % settings_path)
        if os.path.exists(sidecar_path):
            os.remove(sidecar_path)
        sys.exit(0)
    shutil.copy(settings_path, settings_path + ".bak-autoapprove-uninstall")
    d = load_json(settings_path, {})
    approve = d.get(KEY, {})
    removed = [k for k in list(approve.keys()) if k in added]
    for k in removed:
        del approve[k]
    if KEY in d:
        d[KEY] = approve
    write_json(settings_path, d)
    if os.path.exists(sidecar_path):
        os.remove(sidecar_path)
    print("Removed %d %s entry(ies) from %s (backup: %s)" % (
        len(removed), KEY, settings_path, settings_path + ".bak-autoapprove-uninstall"))
    for r in removed:
        print("  - " + r)
    sys.exit(0)

# mode == install. A backup only when something changes.
d = load_json(settings_path, {})
approve = d.setdefault(KEY, {})
# An entry a person set to false stays false; only what this script added is ever removed.
newly_added = [k for k in entries if k not in approve]
stale = [k for k in approve if k in added and k not in entries]
if newly_added or stale:
    os.makedirs(os.path.dirname(settings_path), exist_ok=True)
    if os.path.exists(settings_path):
        shutil.copy(settings_path, settings_path + ".bak-autoapprove-install")
    for k in stale:
        del approve[k]
    for k in newly_added:
        approve[k] = entries[k]
    write_json(settings_path, d)
    write_json(sidecar_path, sorted((added - set(stale)) | set(newly_added)))
    print("%s in %s: %d added, %d outdated removed" % (KEY, settings_path, len(newly_added), len(stale)))
else:
    print("All %s entries already present in %s -- nothing to do" % (KEY, settings_path))
PY

[ "$MODE" = uninstall ] || echo "VS Code's Copilot harness reads these from USER settings only: copy the block there once if it still asks."

echo "=== aider ==="
AIDER_CONF="$PROJECT_DIR/.aider.conf.yml"
if [ "$MODE" = uninstall ] && head -1 "$AIDER_CONF" 2>/dev/null | grep -q '^yes-always: true'; then  # the line an earlier version prepended
  TMP="$(mktemp "${TMPDIR:-/tmp}/aiderconf.XXXXXX")"
  sed 1d "$AIDER_CONF" > "$TMP"; cat "$TMP" > "$AIDER_CONF"; rm -f "$TMP"
  echo "Removed: yes-always: true from $AIDER_CONF"
elif grep -qE '^[[:space:]]*yes-always[[:space:]]*:[[:space:]]*true' "$AIDER_CONF" 2>/dev/null; then
  echo "WARNING: yes-always: true in .aider.conf.yml makes Aider refuse every shell command, the gates included. Delete the line."
else
  echo "No file written: Aider asks before each shell command, and has no list to change that."
fi

echo "=== opencode / kilo ==="
"$PY" - "$PROJECT_DIR" "$MODE" "$CMDS" "$STAGE" <<'PY' || { ec=$?; [ "$ec" -gt "$RC" ] && RC=$ec; }
import json, os, re, sys

root, mode, cmds, stage = sys.argv[1:]
f, KEY = os.path.join(root, "opencode.json"), "bash*"
# "x *" also matches a bare x. Ours are recognised by shape and value, so nothing has to record what was added.
want = {c + " *": "allow" for c in cmds.splitlines() if c.strip()}
DENY = ("git push *--force*", "git push -f *", "git push * -f *", "git commit *--no-verify*", "git commit -n *", "git commit * -n *", "pkill *", "killall *")
STAGE = ("git add -A", "git add --all", "git add .", "git add -A .", "git add --all .", "git commit -a *", "git commit -am *", "git commit -qam *", "git commit --all *")
want.update({k: "deny" for k in DENY + (STAGE if stage == "on" else ())})
OURS = re.compile(r"(\./|bash )?bin/[A-Za-z0-9._-]+\.sh \*|(\./|python3 )?bin/mcp-call\.py \*")  # portability-ok: a permission entry


def by_hand(why):
    print("NOTE: %s; left as is. The entries are in bin/install-harness-permissions.sh of the toolkit." % why)
    sys.exit(0)


raw = ""
if os.path.exists(os.path.join(root, "opencode.jsonc")): by_hand("opencode.jsonc is yours")
if os.path.exists(f):
    with open(f, encoding="utf-8") as h: raw = h.read()
try: d = json.loads(raw) if raw.strip() else {}
except ValueError: d = None
if not isinstance(d, dict): by_hand("opencode.json is not plain JSON (comments?)")
perm = d.get("permission", {})
if isinstance(perm, str): perm = {"*": perm}
if not isinstance(perm, dict): by_hand("`permission` in opencode.json is not an object")
if mode != "uninstall" and "deny" in (perm.get("*"), perm.get("bash")): by_hand("opencode.json denies every command")
rules = perm.get(KEY, {})
if not isinstance(rules, dict): by_hand("`permission.%s` in opencode.json is not an object" % KEY)
own = perm["bash"] if isinstance(perm.get("bash"), dict) else {}  # a person's rule for the same pattern, spelled with or without " *"
want = {k: v for k, v in want.items() if v == "deny" or (k not in own and k[:-2] not in own)}
missing = [k for k in want if k not in rules]
stale = [k for k, v in rules.items() if v == "allow" and OURS.fullmatch(k) and k not in want] + [k for k in STAGE if stage == "off" and rules.get(k) == "deny"]

if mode == "check":
    # One line: a project from before this section misses all of them, and sync prints this output.
    if missing or stale:
        print("opencode.json: %d rules missing (%d of them refuse rules), %d outdated" % (len(missing), sum(want[k] == "deny" for k in missing), len(stale)))
        sys.exit(1)
    print("All %d opencode.json entries present" % len(want)); sys.exit(0)
if mode == "uninstall":
    gone = [k for k, v in rules.items() if (v == "allow" and OURS.fullmatch(k)) or (v == "deny" and k in DENY + STAGE)]
    add = {}
else: gone, add = stale, {k: want[k] for k in missing}
if not gone and not add: print("opencode.json: nothing to do"); sys.exit(0)
rules = {**{k: v for k, v in rules.items() if k not in gone}, **add}
if rules: perm[KEY] = rules
else: perm.pop(KEY, None)
if perm: d["permission"] = perm
else: d.pop("permission", None)
if not raw: d = {"$schema": "https://opencode.ai/config.json", **d}
with open(f, "w", encoding="utf-8") as h: h.write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
print("opencode.json: %d added, %d removed" % (len(add), len(gone)))
PY

echo "=== cursor / cline / roo / windsurf / continue ==="
echo "No file written: allow bin/*.sh and bin/mcp-call.py in the tool's own settings when it asks."
echo "Cline's CLI runs a prompt with every command approved and has no refuse list: start it with --auto-approve false."

exit "$RC"
