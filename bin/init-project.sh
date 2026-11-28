#!/usr/bin/env bash
# bin/init-project.sh <project-root> [--blank <AppName>] [--ignore-sources|--track-sources]
#   --blank <AppName> names the APP (app/<AppName>.mpr), not a module: the first module is still MyFirstModule.
#
# Wires a project to THIS toolkit (the Mendix CLI fork, branch `ham`). Replaces the mxcli init: no `mxcli init`,
# no wire-agents.sh, no .mxcli/. Writes:
#   intake.md, triage.md, PROJECT.md, docs/progress/RESUME.md   Stage P-0 scaffolds (same templates as upstream)
#   CLAUDE.local.md            Wiring block + routing: runbook for P-4, Mendix CLI build loop for 5-7, baseline table
#   .claude/agents/*.md        ba, architect (Stages P-4), build, gate, test (Sonnet), review (Opus); placeholders filled
#   .claude/settings.json      denies (push, pkill, secrets reads, toolkit edits, --no-verify) + BG wait ceiling 0
#   .mcp.json                  server `mendix`: stdio, `sh bin/mendix-mcp.sh` (starts or reuses the HTTP server and relays to it;
#                              no MENDIX_MCP_URL / MENDIX_MCP_TOKEN needed before Claude Code starts, issue #30)
#   .mendix-port               a free local port for bin/mendix-serve.sh (only when no server/URL is given)
#   bin/                       mendix-serve.sh mendix-gate.sh row.sh app-run.sh mendix-constants.sh mendixcli-pack.sh
#                              mendix-linux mendix-container.sh (container mode, image from project-bin/ham-linux.Dockerfile)
#                              mcp-call.py branch-diff.py empty-compare.py run-settings.scm
#   tests/lib.js, scripts/, .gitignore lines
# --blank <AppName>: when the project has no .mpr, `mendix create-project` into app/, then make it runnable
#   (security CheckEverything + run-settings.scm, HAM-BUGS B-1..B-3) with `mendix run-lisp` BEFORE any server
#   holds it; replace the template's administrator password "1" with a generated one (stored in the model, so the
#   committed repository holds it; a copy in ~/.mendix-mcp/<project dir>.admin-password, mode 600; never printed); seed docs/progress/LINT-ACCEPTED.tsv with
#   exactly the 8 findings init and the blank template make, so the first `bin/mendix-gate.sh all` is not red. Without --blank an existing app is left exactly as it is (a harness arm already ran its blank-fix).
#
# Idempotent: never overwrites a file that exists (bin/ scripts are refreshed only when they still equal a
# toolkit copy, i.e. were not edited in the project). Existing .mcp.json / settings.json are merged, not replaced.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLKIT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
. "$TOOLKIT_ROOT/project-bin/mendix-bin.sh"; resolve_mendix_bin || true
. "$TOOLKIT_ROOT/project-bin/mendix-java.sh"

. "$SCRIPT_DIR/lib/skill-routing.sh"
. "$SCRIPT_DIR/lib/intake-template.sh"
. "$SCRIPT_DIR/lib/triage-template.sh"
. "$SCRIPT_DIR/lib/resume-template.sh"
. "$SCRIPT_DIR/lib/ritual-template.sh"
. "$SCRIPT_DIR/lib/change-log.sh"

usage() { sed -n '2,3p' "$0" | sed 's/^# //'; }  # lines 2-3: the synopsis and what --blank names (F-1)
PROJECT_DIR=""; BLANK=""; SOURCES_MODE="ignore"
while [ $# -gt 0 ]; do
  case "$1" in
    --blank) BLANK="${2:?--blank needs an app name}"; shift ;;
    --ignore-sources) SOURCES_MODE="ignore" ;;
    --track-sources) SOURCES_MODE="track" ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
    *) [ -z "$PROJECT_DIR" ] || { echo "Unexpected extra argument: $1" >&2; exit 1; }; PROJECT_DIR="$1" ;;
  esac; shift
done
[ -n "$PROJECT_DIR" ] || { usage >&2; exit 1; }
mkdir -p "$PROJECT_DIR"; PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"
PROJECT_NAME="$(basename "$PROJECT_DIR")"
say() { echo "init: $*"; }
write_new() { # write_new <file> <label>  (content on stdin; skipped when the file exists)
  if [ -e "$1" ]; then say "skip $2 (exists)"; cat >/dev/null; else mkdir -p "$(dirname "$1")"; cat > "$1"; say "created $2"; fi
}
find_mpr() { ls "$PROJECT_DIR"/*.mpr "$PROJECT_DIR"/app/*.mpr 2>/dev/null | head -1 || true; }

# ---------- 1. the model: optional blank app, made runnable before any server holds it ----------
MPR="$(find_mpr)"
if [ -z "$MPR" ] && [ -n "$BLANK" ]; then
  [ -x "$MENDIX" ] || { echo "init: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
  "$MENDIX" create-project --app-name "$BLANK" --output-dir "$PROJECT_DIR/app" >/dev/null
  MPR="$(find_mpr)"; [ -n "$MPR" ] || { echo "init: create-project made no .mpr" >&2; exit 2; }
  say "created blank app ${MPR#"$PROJECT_DIR"/}"
  if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
    [ -n "${MENDIX_TOOLCHAIN:-}" ] || for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done
  fi
  [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || export MENDIX_STUDIO_PRO_ROOT
  # The template's administrator password is "1" (app rule 8). Init generates one and writes it INTO THE MODEL: every
  # Mendix app keeps its admin password in the model (ProjectSecurity, a plain-text mprcontents/*.mxunit file), so the
  # committed repository holds it; that is the platform, not a toolkit choice. A copy for the person is kept in
  # ~/.mendix-mcp/<project dir name>.admin-password (mode 600, outside the repo) and init never prints it. Change it
  # before any shared deployment (deployment environments set their own admin password). The value reaches run-lisp
  # in a mode-600 script file, not on the command line (ps shows arguments). run-lisp quotes the failing source line
  # in its error output (11.16.1, scratch r6: an error on the adminPassword line printed the value), so a failure
  # log is redacted before it is left behind.
  pwf="$HOME/.mendix-mcp/$PROJECT_NAME.admin-password"
  if [ ! -s "$pwf" ]; then
    (umask 077; mkdir -p "$HOME/.mendix-mcp"; printf 'Mx-%s\n' "$(od -An -N18 -tx1 /dev/urandom | tr -d ' \n')" > "$pwf")
  fi
  chmod 600 "$pwf"
  fscript="$(umask 077; mktemp "${TMPDIR:-/tmp}/init-blank.XXXXXX")" || exit 2
  trap 'rm -f "$fscript"' EXIT
  { echo "(import (scheme base) (mendix))"
    echo "(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'securityLevel 'CheckEverything)))"
    printf "(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'adminPassword \"%s\")))\n" "$(head -1 "$pwf")"
    grep -v '^(import' "$TOOLKIT_ROOT/project-bin/run-settings.scm"
    echo "(save!)"; } > "$fscript"
  case "$MENDIX" in *mendix-linux) ;; *) resolve_java25 || exit 2 ;; esac  # container mode never uses the host JDK
  blog="$PROJECT_DIR/.init-blank.log"
  # Ignored BEFORE the run (review 2026-11-27): the failure path exits here, before the .gitignore block at the end.
  touch "$PROJECT_DIR/.gitignore"; grep -qxF .init-blank.log "$PROJECT_DIR/.gitignore" || echo .init-blank.log >> "$PROJECT_DIR/.gitignore"
  if ! (umask 077; "$MENDIX" run-lisp "$MPR" "$fscript" > "$blog" 2>&1); then
    pw="$(head -1 "$pwf")"; logtext="$(cat "$blog")"; red="<admin password: see $pwf>"
    printf '%s\n' "${logtext//"$pw"/"$red"}" > "$blog"
    echo "init: blank-app fix failed; see .init-blank.log" >&2; exit 2
  fi
  rm -f "$blog" "$fscript"
  say "blank app made runnable (security CheckEverything, MicroflowConstants + DB custom settings; HAM-BUGS B-1..B-3)"
  say "administrator password: generated (not 1) and stored in the model, which you commit: the repository holds it. Your copy: ~/.mendix-mcp/$PROJECT_NAME.admin-password (mode 600; not printed). Change it before any shared deployment"
  say "app is named $BLANK; its first module is still MyFirstModule: rename it (server skill mendix-new-app) before the first row"
  # The lint baseline starts with exactly the 8 findings init and the blank template make (F2-2: a new project must not
  # start red because of the toolkit), each naming its cause. Anything else, or one more of these, still fails lint.
  # Keys and count: `mendix check --gnu -w -d -b --info` on a fresh init --blank app, CLI 11.16.1 (scratch r4s).
  # LINT-SEED-BEGIN (tests/wave2/test-lint-gate.sh replays these lines against a captured blank-app check)
  { printf 'code\tlocation\tcount\treason\n'
    printf '%s\t%s\t%s\t%s\n' \
      CW8305 "ProjectSettings/Custom setting 'MicroflowConstants'" 1 'toolkit run settings: init --blank writes it as a custom setting (bin/run-settings.scm; skills/mendixcli-gotchas.md HAM-BUGS B-2/B-3)' \
      CW8305 "ProjectSettings/Custom setting 'DatabaseType'" 1 'toolkit run settings: init --blank writes it as a custom setting (bin/run-settings.scm; skills/mendixcli-gotchas.md HAM-BUGS B-2/B-3)' \
      CW8305 "ProjectSettings/Custom setting 'DatabaseName'" 1 'toolkit run settings: init --blank writes it as a custom setting (bin/run-settings.scm; skills/mendixcli-gotchas.md HAM-BUGS B-2/B-3)' \
      CW8305 "ProjectSettings/Custom setting 'DTAPMode'" 1 'toolkit run settings: init --blank writes it as a custom setting (bin/run-settings.scm; skills/mendixcli-gotchas.md HAM-BUGS B-2/B-3)' \
      CW8536 'ProjectSecurity/Security$ProjectSecurity.enableDemoUsers' 1 'blank template demo users on, warned once init sets Production security; app rule 8 turns them off (skills/mendixcli-app-rules.md), then delete this line' \
      CW7654 Project 1 'blank template: create-project writes 11.16.1 metadata, the CLI reads up to 11.16.0; nothing to fix in the model' \
      CW7665 'ProjectSettings//Settings$WorkflowsProjectSettingsPart' 1 'blank template: create-project stores WorkflowsProjectSettingsPart without GroupDefinition; only a Studio Pro merge minds it' \
      CW8446 MyFirstModule.Home_Web 1 'blank template placeholder home page: replace or remove it at the skeleton row; a rename of MyFirstModule makes it fail again on purpose'
  } | write_new "$PROJECT_DIR/docs/progress/LINT-ACCEPTED.tsv" "docs/progress/LINT-ACCEPTED.tsv (8 init/template findings, each with its cause)"
  # LINT-SEED-END
elif [ -n "$MPR" ] && [ -n "$BLANK" ]; then
  say "skip --blank: ${MPR#"$PROJECT_DIR"/} exists (left untouched)"
fi
MPR_REL="${MPR#"$PROJECT_DIR"/}"; [ -n "$MPR_REL" ] || MPR_REL="<app>/<App>.mpr (none yet: run with --blank <AppName> or let the harness create it)"
APP_NAME="$(basename "${MPR:-App.mpr}" .mpr)"

# ---------- 2. Stage P-0 scaffolds (upstream templates) ----------
mxtk_intake_template | write_new "$PROJECT_DIR/intake.md" intake.md
mxtk_triage_template | write_new "$PROJECT_DIR/triage.md" triage.md
mxtk_resume_template "$TOOLKIT_ROOT" | write_new "$PROJECT_DIR/docs/progress/RESUME.md" docs/progress/RESUME.md
TOOLKIT_SHA="$(git -C "$TOOLKIT_ROOT" rev-parse --short HEAD 2>/dev/null || echo "(not a git clone)")"
{ cat <<EOF
# PROJECT.md — ${PROJECT_NAME} Decision Register

Every gate decision lands here as \`CONFIRMED\` or \`ASSUMED\`, never silently decided. See
\`conversion-runbook.md\` §1 for the interview protocol this file supports.

## Current stage

**Stage P — Kickoff**, in progress.

Toolkit commit: ${TOOLKIT_SHA}
Toolkit: ${TOOLKIT_ROOT} (Mendix CLI fork, branch ham)
Model engine: Mendix CLI 11.16.1 (${MENDIX})
Interview mode: ask
Permission profile: project
Unit tests default: no
Gate mode: check
Pipeline mode: balanced

<!-- Pipeline mode (intake Q14; no line = balanced): high-speed = per row the gate only;
     balanced = plus one LOOK at 1280 of a changed page and one run of the journeys that reach it;
     high-quality = journeys + LOOK at 390 and 1280 on every page row. All three run the full journeys and the
     polish loop at module close (skills/iterative-build-loop.md, Pipeline mode). -->

<!-- Gate mode: check = bin/mendix-gate.sh check (mendix check, 0 errors) after every row and
     bin/mendix-gate.sh build (MxBuild, output outside the project) at module close, before a test start and at
     Stage 6/7 close (skills/mendixcli-build-loop.md). Interview mode: ask (questions in chat, turn ends) or
     unattended (nobody answers: least risky default, written as ASSUMED below and in docs/progress/ASSUMPTIONS.md). -->

## Decisions

<!-- One row per gate decision. Under Interview mode: auto (unattended) a stage gate that needs a decision passes
     only on a row for that stage that is ASSUMED and carries both consentBy: auto-mode and a consentAt starting
     with a digit (bin/gate-check.sh has_auto_assumed_decision; interview-protocol.md, "What auto obliges you to
     do"); Stage 6 then FAILs until a person confirms or overturns it by putting their name in consentBy.
     Example (copy it without the indent and the backticks):
     \`| 4 | Build plan architecture/build-plan.md (13 rows, 1 module) approved | ASSUMED | unattended run; consentBy: auto-mode; consentAt: 2026-11-26 |\` -->

| Stage | Decision | Status | Notes |
|---|---|---|---|

EOF
  mxtk_change_log_section
  cat <<'EOF'

## Open questions

| # | Question | Raised at | Status |
|---|---|---|---|

## Assumptions (ASSUMED, unresolved)

None yet.
EOF
} | write_new "$PROJECT_DIR/PROJECT.md" PROJECT.md

# ---------- 3. CLAUDE.local.md ----------
{ cat <<EOF
# CLAUDE.local.md — toolkit wiring (generated by the Mendix CLI fork's init-project.sh)

## Wiring — single source of truth for all paths (agents read THIS block)

| Key | Path | Notes |
|---|---|---|
| Toolkit root | \`$TOOLKIT_ROOT\` | Mendix CLI fork (branch \`ham\`); the process authority |
| Toolkit commit | see \`PROJECT.md\` \`Toolkit commit:\` | |
| Project MPR | \`$MPR_REL\` | MCP \`project\` argument = \`$APP_NAME\` |
| Mendix CLI | \`$MENDIX\` | full path, always; \`mendix help <cmd>\` |
| MCP server | \`.mcp.json\` server \`mendix\` → tools \`mcp__mendix__read\` (dry run), \`mcp__mendix__apply\` (one transaction) | \`bin/mendix-serve.sh start|stop|status|env\`; defers to a server already on the port |
| Row scripts | \`scripts/<row>.scm\` | line 1 \`(import (scheme base) (mendix))\`, no \`(save!)\` |
| Gates | \`bin/mendix-gate.sh check|lint|build|all <row>\` | log \`docs/progress/GATE-LOG.tsv\`; lint baseline \`docs/progress/LINT-ACCEPTED.tsv\` (\`lint --accept <code> <location-or-*> --reason "..."\`) |
| Context packs | \`bin/mendixcli-pack.sh <Module> <row> --out docs/packs/<Module>-<row>.md\` | |
| Tests | \`tests/\` with \`tests/lib.js\` (Playwright) | foreground |
| Module briefs | \`architecture/modules/<Module>/\` | one \`module-brief.md\` per module |
| Wireframes | \`design/wireframes/\` | |
| Design system | \`design/ds.css\` + \`design/design-system.html\` | |
| Architecture | \`architecture/blueprint.md\` | |
| Build plan | \`architecture/build-plan.md\` | module close row = \`bin/mendix-gate.sh build <Module>\` |
| UI review reports | \`design/ui-reviews/\` | |

$(mxtk_ritual_new "$TOOLKIT_ROOT")

## The toolkit is the process authority

1. **Stages P to 4**: read \`$TOOLKIT_ROOT/skills/conversion-runbook.md\` §1b plus your stage's section first
   (\`$TOOLKIT_ROOT/bin/runbook-slice.sh <stage>\`), open the stage's owning skill, gate with
   \`$TOOLKIT_ROOT/bin/gate-check.sh <project-root> <stage>\`.
2. **Stages 5 to 7 run on Mendix CLI, not mxcli.** Read, in this order, before the first row:
   \`$TOOLKIT_ROOT/skills/mendixcli-build-loop.md\` (the loop, roles, gates),
   \`$TOOLKIT_ROOT/skills/mendixcli-gotchas.md\` (traps, HAM-BUGS B-numbers),
   \`$TOOLKIT_ROOT/skills/mendixcli-app-rules.md\` (build rules + Stage 6 proofs),
   \`$TOOLKIT_ROOT/skills/mendixcli-idioms.md\` (forms agents guess wrong), and route every other skill with
   \`$TOOLKIT_ROOT/ROUTING-MENDIXCLI.md\`. A skill that still names mxcli/MDL/exec.sh/Studio Pro: keep its method,
   use the translation there.
3. **Server skills**: \`(skill 'mendix)\` first through \`mcp__mendix__read\`, then the domain skill the row needs
   (\`mendix-domain-model\`, \`mendix-microflows\`, \`mendix-pages\`, \`mendix-security\`, ...). Never copy them into files.
4. **Roles**: the lead (Opus, this session) keeps the critical path, merges, saves (\`(save!)\` alone or last),
   gates, starts the app (\`(start-app! 'keep-data)\`, MCP only) and commits. Sonnet helpers
   (\`.claude/agents/build-agent\`, \`test-agent\`, \`gate-agent\`) take side work; \`review-agent\` (Opus) does the LOOK.
5. **After a page row**: run \`ui-loop.md\` at one viewport (1280px; 390px too on a module's first page row), run the
   journeys that reach the page once. Both 1280px and 390px on every page, the full journey set and the polish loop
   run once at module review. **The LOOK**: \`node bin/look-shots.js <Module>\` (app running, \`eval "\$(bin/mendix-serve.sh env)"\`,
   DEMO_PW set; who signs in as each role goes in \`docs/progress/look-routes.json\` \`"users"\`) shoots every page of the module as
   each role at 1280 and 390 and writes \`design/ui-reviews/ui-review-<Module>-<date>.html\` with VALID AT and PROOF-OF-LOOK
   lines. Open every PNG, write what you saw in each page's dashed cell, then \`node bin/look-shots.js <Module> --close\`:
   it and the \`look\` obligation refuse while a cell is empty. A Markdown note counts for nothing. **The sweep**:
   \`node bin/wiring-sweep.js <Module>\` writes \`.claude/loop/sweep/<Module>/sweep.md\` (the \`sweep\` obligation's evidence);
   every NOTHING HAPPENED or error row goes to the punch-list. That is \`Pipeline mode: balanced\`
   (PROJECT.md; \`high-speed\` skips the per-page look and journeys, \`high-quality\` adds 390px and all reached
   journeys per page row).
6. **Never**: \`git push\`; kill a process this session did not start; print the MCP token or a \`start-app!\`
   result (it holds sign-in passwords); \`mendix create-portable-package\` into the project or its parent; edit the toolkit.
   A Mendix CLI trap found here goes into \`docs/progress/FINDINGS.md\`; the project's \`CHANGELOG-HAM.md\` (create it if absent) gets one
   line when the night run self-heals the kit; never edit the toolkit's.

EOF
  routing_claude_local_block "$TOOLKIT_ROOT"
} | write_new "$PROJECT_DIR/CLAUDE.local.md" CLAUDE.local.md

# ---------- 4. agents ----------
fill() {
  sed -e "s#{{PROJECT}}#$PROJECT_NAME#g" -e "s#{{MPR}}#$MPR_REL#g" -e "s#{{MXCLI}}#$MENDIX#g" \
      -e "s#{{MODEL_CHECK_COMMAND}}#bin/mendix-gate.sh check <row>#g" \
      -e "s#{{COMPILE_GATE_COMMAND}}#bin/mendix-gate.sh build <row>#g" \
      -e "s#{{LINT_COMMAND}}#bin/mendix-gate.sh lint <row>#g" \
      -e "s#{{PROJECT_MD_PATH}}#PROJECT.md#g" -e "s#{{ARCHITECTURE_DIR}}#architecture/#g" \
      -e "s#{{WIREFRAME_DIR}}#design/wireframes/#g" -e "s#{{DESIGN_SYSTEM}}#design/ds.css#g" \
      -e "s#{{STYLEGALLERY}}#StyleGallery module (or not built yet)#g" \
      -e "s#{{APP_URL}}#the URL in the (start-app!) result (Default configuration port)#g" \
      -e "s#{{TEST_SETUP_SKILL_REFS}}#$TOOLKIT_ROOT/skills/mendixcli-build-loop.md (Stage 6)#g" \
      -E -e 's#\{\{(APP_PURPOSE|BRD_PATH|BUSINESS_RULES_SOURCE|CUSTOMER_INDUSTRY|DEMO_USER|GLOSSARY|KB_PATH|SOURCE_PATH|STAGE_HTML_PATH)\}\}#(see PROJECT.md and the CLAUDE.local.md Wiring block)#g' \
      -e "s#mxcli-project-toolkit/agents/#$TOOLKIT_ROOT/agents/#g" \
  | sed -e 's#{{DOUBLE_BRACE}}#@@DB@@#g' | sed -E 's#\{\{[A-Z_]+[^}]*\}\}#(not set at init: see PROJECT.md)#g' | sed 's#@@DB@@#{{DOUBLE_BRACE}}#g'
}
mkdir -p "$PROJECT_DIR/.claude/agents"
for a in ba-agent architect-agent build-agent gate-agent test-agent review-agent; do
  fill < "$TOOLKIT_ROOT/agents/$a.md" | write_new "$PROJECT_DIR/.claude/agents/$a.md" ".claude/agents/$a.md"
done
left=$(grep -ho '{{[A-Z_]*}}' "$PROJECT_DIR"/.claude/agents/*.md 2>/dev/null | grep -v DOUBLE_BRACE | sort -u | tr '\n' ' ' || true)
[ -z "$left" ] || say "WARNING: unfilled agent placeholders: $left"

# ---------- 5. settings.json and .mcp.json (merge, never clobber) ----------
python3 - "$PROJECT_DIR" "$TOOLKIT_ROOT" <<'PY'
import json, os, sys
root, tk = sys.argv[1], sys.argv[2]
def load(p):
    try: return json.load(open(p))
    except Exception: return None
p = os.path.join(root, ".claude", "settings.json"); s = load(p) if os.path.exists(p) else {}
if s is None: print("init: skip .claude/settings.json (not valid JSON, left as is)")
else:
    s.setdefault("env", {}).setdefault("CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS", "0")
    deny = s.setdefault("permissions", {}).setdefault("deny", [])
    for d in ["Bash(git push:*)", "Bash(pkill:*)", "Bash(killall:*)", "Bash(git commit --no-verify:*)",
              "Read(~/.mxtk-secrets/**)", "Read(~/.*-secrets/**)", "Read(~/.mendix-mcp/**)",
              *[f"Edit(/{tk}/{d}/**)" for d in ("skills", "agents", "bin", "project-bin", "ham")],  # //abs = absolute path in Claude Code permission rules; Edit() covers every file-editing tool; Write() rules are warned about and never matched (Claude Code 2.1.327)
              "Edit(~/Mendix/mxcli-project-toolkit/**)"]:
        if d not in deny: deny.append(d)
    # Accepting a lint finding is a person's decision: editing the baseline file prompts, like `lint --accept`.
    ask = s["permissions"].setdefault("ask", [])
    for a in ("Edit(/docs/progress/LINT-ACCEPTED.tsv)", "Edit(/docs/progress/SWEEP-ACCEPTED.tsv)"):
        if a not in ask: ask.append(a)
    json.dump(s, open(p, "w"), indent=2); print("init: .claude/settings.json (env + denies + ask merged)")
p = os.path.join(root, ".mcp.json"); m = load(p) if os.path.exists(p) else {}
if m is None: print("init: skip .mcp.json (not valid JSON, left as is)")
else:
    # Issue #30: the env-var http entry never connected when nothing set the variables before Claude Code started.
    # Only an entry that still equals what an earlier init wrote is replaced; an edited one is left alone.
    OLD = {"type": "http", "url": "${MENDIX_MCP_URL}", "headers": {"Authorization": "Bearer ${MENDIX_MCP_TOKEN}"}}
    NEW = {"type": "stdio", "command": "sh", "args": ["bin/mendix-mcp.sh"]}
    cur = m.get("mcpServers", {}).get("mendix")
    if cur is None or cur == OLD:
        m.setdefault("mcpServers", {})["mendix"] = NEW
        json.dump(m, open(p, "w"), indent=2)
        print("init: .mcp.json (server mendix: stdio launcher bin/mendix-mcp.sh%s)" % (", replaced the env-var http entry" if cur == OLD else ""))
    else: print("init: skip .mcp.json (server mendix already defined)")
PY
if [ ! -e "$PROJECT_DIR/.mendix-port" ] && [ -z "${MENDIX_MCP_URL:-}" ] && [ -z "${MENDIX_MCP_PORT:-}" ]; then
  python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])' > "$PROJECT_DIR/.mendix-port"
  say "created .mendix-port ($(cat "$PROJECT_DIR/.mendix-port"))"
fi

# ---------- 6. project scripts, tests lib, scripts/, .gitignore ----------
mkdir -p "$PROJECT_DIR/bin" "$PROJECT_DIR/scripts" "$PROJECT_DIR/tests"
for f in mendix-serve.sh mendix-gate.sh row.sh app-run.sh mendix-constants.sh mendixcli-pack.sh mcp-call.py branch-diff.py empty-compare.py mendix-mcp.sh mendix-mcp-bridge.py run-settings.scm mendix-linux mendix-container.sh mendix-java.sh mendix-bin.sh mendix-postgres-run.sh _common.sh look-ledger.sh look-shots.js wiring-sweep.js; do
  src="$TOOLKIT_ROOT/project-bin/$f"; dst="$PROJECT_DIR/bin/$f"; tmp="$(mktemp)"
  if [ "$f" = mendixcli-pack.sh ]; then sed "s#\${MXTK_ROOT:-\$(dirname \"\$0\")/..}#\${MXTK_ROOT:-$TOOLKIT_ROOT}#" "$src" > "$tmp"; else cp "$src" "$tmp"; fi
  if [ ! -e "$dst" ]; then cp "$tmp" "$dst"; chmod +x "$dst"; say "created bin/$f"
  elif cmp -s "$tmp" "$dst"; then :
  elif git -C "$PROJECT_DIR" diff --quiet -- "bin/$f" 2>/dev/null && git -C "$PROJECT_DIR" ls-files --error-unmatch "bin/$f" >/dev/null 2>&1; then
    cp "$tmp" "$dst"; chmod +x "$dst"; say "refreshed bin/$f"
  else say "skip bin/$f (differs from the toolkit and is not a clean tracked copy)"; fi
  rm -f "$tmp"
done
# tests/lib.js: created, or refreshed when it equals an earlier shipped journeys-lib.js; an edited one is left (F4-1).
. "$SCRIPT_DIR/lib/tests-lib.sh"; mxtk_refresh_tests_lib "$TOOLKIT_ROOT" "$PROJECT_DIR" 0 "init: " || true
# e2e engine (journey rungs, design audits) into tests/e2e/: same delivery sync-project.sh uses; non-fatal here.
bash "$TOOLKIT_ROOT/bin/install-tests.sh" "$PROJECT_DIR" >/dev/null 2>&1 && say "installed tests/e2e/" || say "skip tests/e2e/ (bin/install-tests.sh failed; run it by hand)"
# git repo (field run build4, 2026-11-28): look-shots.js stamps VALID AT with the project's HEAD and wrote "unknown"
# without a repo, so the final LOOK (which needs VALID AT) could not pass until someone ran git init by hand. Only when
# the project is not already inside a work tree (a project nested in a monorepo keeps that repo); never commits.
if ! command -v git >/dev/null 2>&1; then
  say "WARN: git not found — no repo created; look-shots.js will write VALID AT: unknown until the project is a git repo"
elif git -C "$PROJECT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  :
elif git init -q "$PROJECT_DIR" >/dev/null 2>&1; then
  say "git init (no commit made: commit the scaffold yourself; LOOK reports stamp VALID AT with HEAD)"
else
  say "WARN: git init failed in $PROJECT_DIR — run it by hand; look-shots.js needs a HEAD for VALID AT"
fi
gi="$PROJECT_DIR/.gitignore"; touch "$gi"
# theme-cache/ and *.mpr.lock: every app start rewrites theme-cache/web/theme.compiled.css(.map) and a server leaves
# <App>.mpr.lock behind (field run build1 F-18: both landed in model commits and made the LOOK stale). A build does
# not need either: create-portable-package PASSES with theme-cache/ deleted (scratch r2s, 11.16.1). Not ignored on
# purpose: javasource/ and javascriptsource/ (the build rewrites them, and they hold the app's Java and JS actions).
for l in .mendix-serve/ .mendix-cache/ deployment/ app/.mendix-cache/ app/deployment/ theme-cache/ '*.mpr.lock' .mendix-port docs/packs/ node_modules/ test-results/ .init-blank.log; do
  grep -qxF "$l" "$gi" || echo "$l" >> "$gi"
done
[ "$SOURCES_MODE" = ignore ] && { grep -qxF "sources/" "$gi" || echo "sources/" >> "$gi"; }
say "done. Next: start Claude Code in $PROJECT_DIR (.mcp.json starts the Mendix MCP server through bin/mendix-mcp.sh; no eval step). Shell-only probes: eval \"\$(bin/mendix-serve.sh env)\" for bin/mcp-call.py"
