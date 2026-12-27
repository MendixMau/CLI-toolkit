#!/usr/bin/env bash
# bin/init-project.sh <project-root> [--blank <AppName>] [--ignore-sources|--track-sources] [--no-toolchain] [--repoint]
#
# Wires a project to THIS toolkit (the Mendix CLI fork, branch `ham`). Replaces the mxcli init: no `mxcli init`,
# no .mxcli/. Writes:
#   intake.md, triage.md, PROJECT.md, docs/progress/RESUME.md   Stage P-0 scaffolds (same templates as upstream)
#   CLAUDE.local.md            Wiring block + routing: runbook for P-4, Mendix CLI build loop for 5-7, baseline table
#   .claude/skills/<guide>/    pointer skills for the on-demand guides named by #@stub in bin/lib/skill-routing.tsv
#   .claude/agents/*.md        ba, architect (Stages P-4), build, gate, test (Sonnet), review (Opus), check (Haiku); placeholders filled
#   .claude/settings.json      denies (force-push, pkill, secrets reads, toolkit edits, --no-verify) + BG wait ceiling 0
#   .mcp.json                  server `mendix`: stdio, `bin/mendix-serve.sh mcp`, which starts the project's server on the first
#                              tool call, so a cloud session gets the tools too (#30). An entry exactly as an earlier init
#                              wrote it (http, ${MENDIX_MCP_URL}) is replaced; any other `mendix` entry is left as is
#   .mendix-port               a free local port for bin/mendix-serve.sh (only when no server/URL is given)
#   bin/                       every project-bin file in MXTK_PROJECT_BIN (bin/lib/install-manifest.sh, the list
#                              sync-project.sh installs from): mendix-serve.sh, mendix-gate.sh, row.sh, mcp-call.py, the
#                              judge and demo-coverage instruments, the container mode (mendix-linux, mendix-container.sh) …
#   tests/lib.js, scripts/, .gitignore lines
#   AGENTS.md + one pointer and one MCP config per coding tool (bin/wire-agents.sh), and each tool's allow-list for the
#                              project's bin/ scripts (bin/install-harness-permissions.sh, profile from PROJECT.md)
# --repoint: this project was set up from another clone of the kit; rewrite that path to this one (bin/lib/repoint.sh).
#   Without it, init only says that the project points elsewhere.
# MxBuild (#34): on Linux, when the project has an app and the CLI has no MxBuild for its engine, `mendix toolchain
#   download <version>` (~820 MB, 1.6 GB on disk, once per machine), said before it starts. Skipped with --no-toolchain,
#   when MENDIX_TOOLCHAIN or MENDIX_STUDIO_PRO_ROOT is set, in container mode, and on macOS and Windows (Studio Pro builds
#   there; the CDN has no macOS MxBuild). A failed download is a warning: Stages P-4 need no MxBuild.
# --blank <AppName>: when the project has no .mpr, `mendix app create` into app/, then make it runnable
#   (security CheckEverything + run-settings.scm, HAM-BUGS B-1..B-3) with `mendix script run` (mendix_cmds) BEFORE any server
#   Engine: new apps are Mendix $MXTK_ENGINE_PIN (11.18, the version the kit's blank-app smoke and the 0.9 field run used),
#   pinned so a later CLI default does not change new apps unseen. 0.9.0-beta+ (--help lists `update`): `app create
#   --target-version` the pin, or the MENDIX_ENGINE/MENDIX_METAMODEL value set in the shell, which 0.9 itself ignores (one
#   line says so). 0.0.11 (command groups) with neither variable set: init exports MENDIX_ENGINE=<pin> and says so; a set
#   value (11.17, 11.16, 11.12) is kept. An existing app is never re-created or upgraded: the CLI opens it in its own engine.
#   holds it, and install the UI starter kit (bin/ui-kit.sh: app shell layout, user bar, theme rules, phone nav).
#   Without --blank an existing app is left exactly as it is (a harness arm already ran its blank-fix).
#   Before the create it checks what the setup needs (the CLI, Python 3, the JDK of the engine) and stops with the fix,
#   creating nothing. .init-blank.pending marks an app whose setup is not finished: a re-run with --blank finishes it.
#   An app with no marker whose blank fix was never applied (security not CheckEverything AND both template users) under
#   --blank: init stops and names its app/ folder to delete. Any other existing app is skipped (a note when it has no UI kit).
#
# Idempotent: never overwrites a file that exists (bin/ scripts are refreshed only when they still equal a
# toolkit copy, i.e. were not edited in the project). Existing .mcp.json / settings.json are merged, not replaced.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLKIT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
. "$TOOLKIT_ROOT/bin/lib/portable.sh"   # resolve_py/require_py, native_path
. "$TOOLKIT_ROOT/project-bin/mendix-bin.sh"; resolve_mendix_bin || true
. "$TOOLKIT_ROOT/project-bin/mendix-java.sh"

. "$SCRIPT_DIR/lib/skill-routing.sh"
. "$SCRIPT_DIR/lib/guide-stubs.sh"
. "$SCRIPT_DIR/lib/intake-template.sh"
. "$SCRIPT_DIR/lib/triage-template.sh"
. "$SCRIPT_DIR/lib/resume-template.sh"
. "$SCRIPT_DIR/lib/ritual-template.sh"
. "$SCRIPT_DIR/lib/change-log.sh"

usage() { sed -n '2,3p' "$0" | sed 's/^# //'; }
PROJECT_DIR=""; BLANK=""; SOURCES_MODE="ignore"; TOOLCHAIN=1; REPOINT=0
while [ $# -gt 0 ]; do
  case "$1" in
    --blank) BLANK="${2:?--blank needs an app name}"; shift ;;
    --ignore-sources) SOURCES_MODE="ignore" ;;
    --track-sources) SOURCES_MODE="track" ;;
    --no-toolchain) TOOLCHAIN=0 ;;
    --repoint) REPOINT=1 ;;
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
find_mpr() { MENDIX_PROJECT= find_project_mpr "$PROJECT_DIR" 2>/dev/null || true; }  # <root>, app/, then the one apps/<App>/ (project-bin/mendix-bin.sh); MENDIX_PROJECT is ignored here

# ---------- 1. the model: optional blank app, made runnable before any server holds it ----------
# The blank setup has three steps: create, fix (security, demo users, run settings), UI kit. $BLANK_STATE exists from
# the create until the UI kit is in, so a re-run after a failure finishes that app instead of skipping it (tester run
# 2026-12-22 F-01: no JDK stopped init after the create, and the re-run printed "skip --blank" over an app with no
# AppShell and no UI kit). The prerequisites are checked BEFORE the create, so a missing JDK leaves no app behind.
BLANK_STATE="$PROJECT_DIR/.init-blank.pending"
blank_preflight() {  # everything the three steps need; each missing one is named with its fix, then exit 2
  _pf=0
  if [ ! -x "$MENDIX" ]; then
    echo "init: no Mendix CLI (looked at MENDIX_BIN, ${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli, PATH, ~/.local/bin). Fix: curl -fsSL https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh | sh -s -- --version $MXTK_CLI_PIN, then export PATH=\"\$HOME/.local/bin:\$PATH\"" >&2; _pf=1
  fi
  resolve_py >/dev/null 2>&1 || { echo "init: no Python 3 interpreter found. Fix: install Python 3 (bin/doctor.sh names the command for this OS), then re-run" >&2; _pf=1; }
  case "$MENDIX" in *mendix-linux) ;; *)  # container mode never uses the host JDK
    if [ -n "${1:-}" ]; then _jm=25; case "$1" in 9.*|10.*|11.[0-9]|11.[0-9].*|11.1[0-5]*) _jm=21 ;; esac  # 11.16+ builds on Java 25
    else _jm="$(MENDIX_PROJECT="$MPR" _mxj_major)"; fi  # a re-run: the app's own major
    ( resolve_java "$_jm" ) >/dev/null 2>&1 || {
      echo "init: no JDK $_jm (this app${1:+, Mendix $1,} needs Java $_jm). Fix: bin/doctor.sh --install (plans the JDK, then asks), or by hand:" >&2
      { ( resolve_java "$_jm" ) 2>&1 >/dev/null || true; } | sed "s/^mendix: /  /" >&2; _pf=1; } ;;
  esac
  [ "$_pf" = 0 ] || { echo "init: stopped; nothing was created or changed. Re-run the same command after the fix" >&2; exit 2; }
}
blank_finish() {  # fix + UI kit on $MPR; idempotent (a re-run after a failure repeats only what is not done)
  if ! grep -qx fixed "$BLANK_STATE" 2>/dev/null; then
    if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
      [ -n "${MENDIX_TOOLCHAIN:-}" ] || [ "$(uname -s)" != Darwin ] || for d in /Applications/*"Studio Pro 11.16"*.app; do [ -d "$d" ] && MENDIX_STUDIO_PRO_ROOT=$d; done  # portability-ok: macOS Studio Pro lookup, Darwin only; elsewhere set MENDIX_TOOLCHAIN or MENDIX_STUDIO_PRO_ROOT
    fi
    [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || export MENDIX_STUDIO_PRO_ROOT
    # the template's demo users (demo_administrator/demo_user) carry literal passwords that a commit would publish, and
    # the build loop's leak scan only greps \$DEMO_PW (pr-lean2 TOOLKIT-FINDINGS 17:10); the build adds its own per session
    forms="(transform! (car (documents 'ProjectSecurity)) (lambda (root) (with root 'securityLevel 'CheckEverything)))
(for-each remove-element! (select (unit 'ProjectSecurity) (selector ProjectSecurity (part demoUsers))))
$(grep -v '^(import' "$TOOLKIT_ROOT/project-bin/run-settings.scm")
(save!)"
    case "$MENDIX" in *mendix-linux) ;; *) resolve_java25 || exit 2 ;; esac
    "$MENDIX" $MX_RUN "$MPR" -e "$forms" > "$PROJECT_DIR/.init-blank.log" 2>&1 \
      || { echo "init: blank-app fix failed; see .init-blank.log. After the fix, re-run this command: it finishes ${MPR#"$PROJECT_DIR"/}" >&2; exit 2; }
    rm -f "$PROJECT_DIR/.init-blank.log"; echo fixed >> "$BLANK_STATE"
    say "blank app made runnable (security CheckEverything, template demo users removed, MicroflowConstants + DB custom settings; HAM-BUGS B-1..B-3)"
  fi
  # the UI starter kit (bin/ui-kit.sh): app shell, theme rules and phone nav before the first page is built
  if MENDIX_BIN="$MENDIX" "$TOOLKIT_ROOT/bin/ui-kit.sh" "$PROJECT_DIR" | sed 's/^ui-kit:/init: ui-kit:/'; then
    rm -f "$BLANK_STATE"
  else
    echo "init: ui-kit failed (above): the app runs, but has no AppShell / UI kit yet. Fix the cause, then re-run this command: it finishes ${MPR#"$PROJECT_DIR"/}" >&2
  fi
}
MPR="$(find_mpr)"
if [ -z "$MPR" ] && [ -n "$BLANK" ]; then
  [ -x "$MENDIX" ] && mendix_cmds  # MX_CREATE, MX_RUN: 0.0.11-beta's groups or 0.0.7's flat names (project-bin/mendix-bin.sh)
  set --  # app create's engine: --target-version on 0.9 (MENDIX_ENGINE is not read there), the shell's variable before it
  if [ "${MX_ENGINE_SEL:-env}" = app ]; then
    set -- --target-version "${MX_ENGINE_IGNORED:-$MXTK_ENGINE_PIN}"
  fi
  _eng="${MX_ENGINE_IGNORED:-${MENDIX_ENGINE:-${MENDIX_METAMODEL:-$MXTK_ENGINE_PIN}}}"
  blank_preflight "$_eng"
  if [ "${MX_ENGINE_SEL:-env}" = app ]; then
    [ -z "${MX_ENGINE_IGNORED:-}" ] || say "app create --target-version $MX_ENGINE_IGNORED (from MENDIX_ENGINE/MENDIX_METAMODEL, which this CLI does not read)"
  elif [ "$MX_FORM" = groups ] && [ -z "${MENDIX_ENGINE:-}" ] && [ -z "${MENDIX_METAMODEL:-}" ]; then
    MENDIX_ENGINE=$MXTK_ENGINE_PIN; export MENDIX_ENGINE
    say "MENDIX_ENGINE=$MXTK_ENGINE_PIN for the blank app: the version the kit is checked on (MxBuild: mendix toolchain download $MXTK_ENGINE_PIN.0; set MENDIX_ENGINE to choose)"
  fi
  "$MENDIX" $MX_CREATE --app-name "$BLANK" --output-dir "$PROJECT_DIR/app" ${1+"$@"} >/dev/null
  MPR="$(find_mpr)"; [ -n "$MPR" ] || { echo "init: $MX_CREATE made no .mpr" >&2; exit 2; }
  echo created > "$BLANK_STATE"
  say "created blank app ${MPR#"$PROJECT_DIR"/}"
  blank_finish
elif [ -n "$MPR" ] && [ -n "$BLANK" ] && [ -f "$BLANK_STATE" ]; then
  say "finishing ${MPR#"$PROJECT_DIR"/}: an earlier init created it and stopped before its setup was done"
  blank_preflight; mendix_cmds
  blank_finish
elif [ -n "$MPR" ] && [ -n "$BLANK" ]; then
  # No marker. The UI kit may be absent for good reasons (an app made before the kit, #72 2026-12-16, or one that
  # removed it), so init refuses only when the blank fix is detectably NOT applied: the template's demo users are still
  # there, or security is not CheckEverything. That is what an older init leaves when it stopped on the JDK (F-01).
  _bf=""
  if [ -x "$MENDIX" ] && { case "$MENDIX" in *mendix-linux) true ;; *) resolve_java25 >/dev/null 2>&1 ;; esac; }; then  # the query runs Java
    mendix_cmds
    _bf="$(printf '%s\n' "(import (scheme base) (mendix))" \
      "(list (property (car (documents 'ProjectSecurity)) 'securityLevel) (map (lambda (u) (property u 'userName)) (select (unit 'ProjectSecurity) (selector ProjectSecurity (part demoUsers)))))" \
      | "$MENDIX" $MX_RUN "$MPR" - --value 2>/dev/null | grep -v '^Picked up' | tail -1 || true)"
  fi
  _app_dir="$(dirname "$MPR")"
  # Half-made only when BOTH hold: security is not CheckEverything AND both template users are still there (an
  # untouched 0.9 template reads (CheckNothing ("demo_administrator" "demo_user"))). A finished app may have demo users
  # of its own (add-demo-user!), so a demo user alone proves nothing.
  case "$_bf" in
    "(CheckEverything "*) _bf=done ;;
    "("*'"demo_administrator"'*'"demo_user"'*|"("*'"demo_user"'*'"demo_administrator"'*) _bf=undone ;;
    "("*) _bf=done ;;
    *) _bf=unknown ;;
  esac
  if [ "$_bf" = undone ] && [ "$_app_dir" != "$PROJECT_DIR" ]; then
    echo "init: ${MPR#"$PROJECT_DIR"/} exists, but its blank-app setup was never applied (security below CheckEverything and the template users demo_administrator and demo_user still there), and init has no record of creating it." >&2
    echo "  An init from before 2026-12-22 that stopped on the JDK leaves exactly this. Fix: delete $_app_dir and re-run this command." >&2
    echo "  To keep the app as it is: run init without --blank." >&2
    exit 2
  elif [ "$_bf" = undone ]; then
    say "skip --blank: ${MPR#"$PROJECT_DIR"/} exists and its blank-app setup is not applied (left untouched): init --blank sets up only an app it creates in app/"
  elif [ ! -e "$_app_dir/theme/web/_ham-ui-kit.scss" ]; then
    say "skip --blank: ${MPR#"$PROJECT_DIR"/} exists (left untouched). It has no UI starter kit; to add it: $TOOLKIT_ROOT/bin/ui-kit.sh $PROJECT_DIR"
    [ "$_bf" = unknown ] && say "  (the blank-app setup could not be checked: no Mendix CLI or JDK here)"
  else
    say "skip --blank: ${MPR#"$PROJECT_DIR"/} exists and is set up (UI kit present; left untouched)"
  fi
fi
MPR_REL="${MPR#"$PROJECT_DIR"/}"; [ -n "$MPR_REL" ] || MPR_REL="<app>/<App>.mpr (none yet: run with --blank <AppName> or let the harness create it)"
APP_NAME="$(basename "${MPR:-App.mpr}" .mpr)"

# ---------- 2. Stage P-0 scaffolds (upstream templates) ----------
mxtk_intake_template | write_new "$PROJECT_DIR/intake.md" intake.md
mxtk_triage_template | write_new "$PROJECT_DIR/triage.md" triage.md
mxtk_resume_template "$TOOLKIT_ROOT" | write_new "$PROJECT_DIR/docs/progress/RESUME.md" docs/progress/RESUME.md
TOOLKIT_SHA="$(git -C "$TOOLKIT_ROOT" rev-parse --short HEAD 2>/dev/null || echo "(not a git clone)")"
TOOLKIT_BRANCH="$(git -C "$TOOLKIT_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
# The engine the register names is the one that runs, not a version written into this script.
MENDIX_VERSION_LINE="$({ "${MENDIX:-mendix}" --version 2>/dev/null || true; } | grep -v '^Picked up' | head -1 || true)"; [ -n "$MENDIX_VERSION_LINE" ] || MENDIX_VERSION_LINE="Mendix CLI (version unreadable)"
{ cat <<EOF
# PROJECT.md — ${PROJECT_NAME} Decision Register

Every gate decision lands here as \`CONFIRMED\` or \`ASSUMED\`, never silently decided. See
\`conversion-runbook.md\` §1 for the interview protocol this file supports.

## Current stage

**Stage P — Kickoff**, in progress.

Toolkit commit: ${TOOLKIT_SHA}
Toolkit: ${TOOLKIT_ROOT} (Mendix CLI fork, branch ${TOOLKIT_BRANCH})
Model engine: ${MENDIX_VERSION_LINE} (${MENDIX})
Interview mode: steering
Permission profile: project
Unit tests default: no
Gate mode: check
Pipeline mode: balanced
Must-haves: bound
Acceptance claims: bound
Postcondition claims: bound

<!-- Acceptance claims / Postcondition claims: bound = every BRD acceptance criterion / postcondition owes its own exact
     claim and a test that names it (skills/coverage-ledger.md, obligation row acceptance). sync-project.sh writes the same lines. -->
<!-- Must-haves: bound = every module with pages owes docs/progress/must-haves/<Module>.md at module close
     (skills/must-haves.md, obligation row must-haves). Same line sync-project.sh writes on a first sync. -->

<!-- Pipeline mode (intake Q15; no line = balanced): high-speed = per row the gate only;
     balanced = plus one LOOK at 1280 of a changed page and one run of the journeys that reach it;
     high-quality = journeys + LOOK at 390 and 1280 on every page row. All three run the full journeys and one
     LOOK at module close (skills/iterative-build-loop.md, Pipeline mode). -->

<!-- Gate mode: check = bin/mendix-gate.sh check (mendix app check, 0 errors) after every row and
     bin/mendix-gate.sh build (MxBuild, output outside the project) at module close, before a test start and at
     Stage 6/7 close (skills/mendixcli-build-loop.md). Interview mode: steering (questions in chat, turn ends), assist
     (questions batched at gates) or auto (nobody answers; skills/interview-protocol.md says how ASSUMED is written). -->

## Decisions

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
| MCP server | \`.mcp.json\` server \`mendix\` → tools \`mcp__mendix__read\` (dry run), \`mcp__mendix__apply\` (one transaction) | The first tool call starts the server, in a cloud session too; by hand \`bin/mendix-serve.sh start|stop|status\`; defers to a server already on the port. **No \`mcp__mendix__*\` tools in this session** (it started before the project was set up): \`bin/mendix-serve.sh start\`, then \`bin/mcp-call.py read|apply '<forms>'\` — the same server and forms, \`(start-app!)\` included |
| Row scripts | \`scripts/<row>.scm\` | line 1 \`(import (scheme base) (mendix))\`, no \`(save!)\` |
| Gates | \`bin/mendix-gate.sh check|build|all <row>\` | log \`docs/progress/GATE-LOG.tsv\` |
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
   \`$TOOLKIT_ROOT/ROUTING-MENDIXCLI.md\`. A skill that still names mxcli, MDL or a Studio Pro reopen: keep its method,
   use the translation there. A path written \`upstream/<path>\` is not in this kit: read it on GitHub if you need it, never run it here.
3. **Server skills**: \`(skill 'mendix)\` first through \`mcp__mendix__read\`, then the domain skill the row needs
   (\`mendix-domain-model\`, \`mendix-microflows\`, \`mendix-pages\`, \`mendix-security\`, ...). Never copy them into files.
4. **Roles**: the lead (Opus, this session) keeps the critical path, merges, saves (\`(save!)\` alone or last),
   gates, starts the app (\`(start-app!)\`; 11.16.x: \`(start-app! 'keep-data)\`; MCP only) and commits. Sonnet helpers
   (\`.claude/agents/build-agent\`, \`test-agent\`, \`gate-agent\`) take side work; \`review-agent\` (Opus) does the LOOK.
5. **After a page row**: run \`ui-loop.md\` at one viewport (1280px; 390px too on a module's first page row), run the
   journeys that reach the page once, write what you saw to \`design/ui-reviews/\`. Both 1280px and 390px on every
   page, and the full journey set, run once at module review. That is \`Pipeline mode: balanced\`
   (PROJECT.md; \`high-speed\` skips the per-page look and journeys, \`high-quality\` adds 390px and all reached
   journeys per page row).
6. **Never**: force-push (\`git push --force\` / \`-f\`) or push to the default branch unless the project's own brief says
   that is where work is reported (otherwise push your own working branch, e.g. the session's outcome branch); kill a process this session did not start; print the MCP token or a \`start-app!\`
   result (it holds sign-in passwords); \`mendix app build\` (create-portable-package) into the project or its parent; edit the toolkit.
   A Mendix CLI trap found here goes into \`docs/progress/FINDINGS.md\`; the project's \`CHANGELOG-HAM.md\` (create it if absent) gets one
   line when the night run self-heals the kit; never edit the toolkit's.

EOF
  routing_claude_local_block "$TOOLKIT_ROOT"
} | write_new "$PROJECT_DIR/CLAUDE.local.md" CLAUDE.local.md

# Another clone's path in this project: before the agents and settings steps, so those add nothing twice.
. "$SCRIPT_DIR/lib/repoint.sh"
if _rp_old="$(mxtk_repoint_check "$PROJECT_DIR" "$TOOLKIT_ROOT")"; then
  if [ "$REPOINT" = 1 ]; then require_py; mxtk_repoint_apply "$PROJECT_DIR" "$_rp_old" "$TOOLKIT_ROOT" | sed 's/^/init: /'
  else say "NOTE: this project points at another toolkit clone ($_rp_old), not at $TOOLKIT_ROOT: its skills and hooks come from there. Re-run with --repoint to switch it to this one."; fi
elif [ "$REPOINT" = 1 ]; then say "--repoint: nothing to do, CLAUDE.local.md names no other toolkit clone"; fi

# ---------- 4. agents ----------
fill() {
  sed -e "s#{{PROJECT}}#$PROJECT_NAME#g" -e "s#{{MPR}}#$MPR_REL#g" -e "s#{{MXCLI}}#$MENDIX#g" \
      -e "s#{{MODEL_CHECK_COMMAND}}#bin/mendix-gate.sh check <row>#g" \
      -e "s#{{COMPILE_GATE_COMMAND}}#bin/mendix-gate.sh build <row>#g" \
      -e "s#{{LINT_COMMAND}}#(no lint on Mendix CLI: server skill mendix-review views)#g" \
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
for a in ba-agent architect-agent build-agent gate-agent test-agent review-agent check-agent judge-agent; do
  fill < "$TOOLKIT_ROOT/agents/$a.md" | write_new "$PROJECT_DIR/.claude/agents/$a.md" ".claude/agents/$a.md"
done
left=$(grep -ho '{{[A-Z_]*}}' "$PROJECT_DIR"/.claude/agents/*.md 2>/dev/null | grep -v DOUBLE_BRACE | sort -u | tr '\n' ' ' || true)
[ -z "$left" ] || say "WARNING: unfilled agent placeholders: $left"
# Skill stubs for the guides a build step runs into (bin/lib/guide-stubs.sh); an existing project gets them from sync.
{ guide_stubs_sync "$PROJECT_DIR" || [ "$?" = 10 ] || echo "WARNING: could not write .claude/skills/"; } | sed 's/^/init: /'

# ---------- 5. settings.json and .mcp.json (merge, never clobber) ----------
require_py   # "$PY", never a bare interpreter name — a name on PATH is not an interpreter on Windows
"$PY" - "$(native_path "$PROJECT_DIR")" "$(native_path "$TOOLKIT_ROOT")" <<'PY'
import json, os, sys
root, tk = sys.argv[1], sys.argv[2]
def load(p):
    try: return json.load(open(p))
    except Exception: return None
p = os.path.join(root, ".claude", "settings.json"); s = load(p) if os.path.exists(p) else {}
if s is None: print("init: skip .claude/settings.json (not valid JSON, left as is)")
else:
    was = json.dumps(s)
    s.setdefault("env", {}).setdefault("CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS", "0")
    deny = s.setdefault("permissions", {}).setdefault("deny", [])
    # A plain-push deny blocked every cloud session from delivering its outcome branch (#28): deny force-push only,
    # and drop the plain-push deny an earlier init wrote.
    if "Bash(git push:*)" in deny: deny.remove("Bash(git push:*)")
    for d in ["Bash(git push*--force*)", "Bash(git push* -f*)", "Bash(pkill:*)", "Bash(killall:*)", "Bash(git commit --no-verify:*)",
              "Read(~/.mxtk-secrets/**)", "Read(~/.*-secrets/**)", "Read(~/.mendix-mcp/**)",
              *[f"Edit(/{tk}/{d}/**)" for d in ("skills", "agents", "bin", "project-bin", "ham")],  # //abs = absolute path in Claude Code permission rules; Edit() covers every file-editing tool; Write() rules are warned about and never matched (Claude Code 2.1.327)
              "Edit(~/Mendix/mxcli-project-toolkit/**)"]:
        if d not in deny: deny.append(d)
    deny[:] = dict.fromkeys(deny)   # --repoint can turn an old clone's rule into one that is already there
    if json.dumps(s) != was: json.dump(s, open(p, "w"), indent=2); print("init: .claude/settings.json (env + denies merged)")
# The entry init wrote before #30: nothing sets its variables before a cloud session starts, so it never connected there.
OLD = {"type": "http", "url": "${MENDIX_MCP_URL}", "headers": {"Authorization": "Bearer ${MENDIX_MCP_TOKEN}"}}
p = os.path.join(root, ".mcp.json"); m = load(p) if os.path.exists(p) else {}
if m is None: print("init: skip .mcp.json (not valid JSON, left as is)")
elif m.get("mcpServers", {}).get("mendix", OLD) != OLD: print("init: skip .mcp.json (server mendix already defined)")
else:
    m.setdefault("mcpServers", {})["mendix"] = {"type": "stdio", "command": "sh",
        "args": ["${CLAUDE_PROJECT_DIR:-.}/bin/mendix-serve.sh", "mcp"]}
    json.dump(m, open(p, "w"), indent=2); print("init: .mcp.json (server mendix)")
PY
# .mendix-port, the .gitignore list and tests/package.json: one writer each, shared with sync-project.sh.
. "$TOOLKIT_ROOT/bin/lib/mendix-project-files.sh"
if _port="$(mxtk_mendix_port_ensure "$PROJECT_DIR" "$PY")"; then say "created .mendix-port ($_port)"; fi

# ---------- 6. project scripts, tests lib, scripts/, .gitignore ----------
mkdir -p "$PROJECT_DIR/bin" "$PROJECT_DIR/scripts" "$PROJECT_DIR/tests"
# The list is bin/lib/install-manifest.sh's MXTK_PROJECT_BIN, the one sync-project.sh installs from: a hand list here
# missed demo-coverage.js, which a new project then got only at its first sync.
. "$TOOLKIT_ROOT/bin/lib/install-manifest.sh"
for f in $MXTK_PROJECT_BIN; do
  src="$TOOLKIT_ROOT/project-bin/$f"; dst="$PROJECT_DIR/bin/$f"; tmp="$(mktemp)"
  cp "$src" "$tmp"   # verbatim: no machine path baked in
  if [ ! -e "$dst" ]; then cp "$tmp" "$dst"; chmod +x "$dst"; say "created bin/$f"
  elif cmp -s "$tmp" "$dst"; then :
  elif git -C "$PROJECT_DIR" diff --quiet -- "bin/$f" 2>/dev/null && git -C "$PROJECT_DIR" ls-files --error-unmatch "bin/$f" >/dev/null 2>&1; then
    cp "$tmp" "$dst"; chmod +x "$dst"; say "refreshed bin/$f"
  else say "skip bin/$f (differs from the toolkit and is not a clean tracked copy)"; fi
  rm -f "$tmp"
done
write_new "$PROJECT_DIR/tests/lib.js" tests/lib.js < "$TOOLKIT_ROOT/project-bin/journeys-lib.js"
_pe=0; mxtk_tests_package_ensure "$PROJECT_DIR" || _pe=$?
case "$_pe" in
  0) say "created tests/package.json (playwright $MXTK_PLAYWRIGHT_VERSION; no Playwright resolves here)"; NEXT_PW="(cd tests && npm install && npx playwright install chromium) once per checkout for the journeys; " ;;
  2) say "tests/: using the preinstalled playwright ${MXTK_PLAYWRIGHT_FOUND%% *} (${MXTK_PLAYWRIGHT_FOUND#* }), no package.json"; NEXT_PW="" ;;
  *) NEXT_PW="(cd tests && npm install) once per checkout if node cannot resolve playwright; " ;;
esac
# CRLF-safe appends (bin/lib/gitignore-ensure.sh): a Windows-made .gitignore keeps its line ending and is
# not re-appended an entry it already has.
. "$TOOLKIT_ROOT/bin/lib/gitignore-ensure.sh"
gi="$PROJECT_DIR/.gitignore"; touch "$gi"
_bl="$(mxtk_gitignore_blanket "$PROJECT_DIR" | tr '\n' ' ')"; _bl="${_bl% }"
[ -n "$_bl" ] && mxtk_gitignore_blanket_note "$PROJECT_DIR" "$_bl" | sed 's/^/init: WARNING: /' >&2
for l in $MXTK_MENDIX_GITIGNORE; do
  mxtk_gitignore_ensure "$gi" "$l" "$l" || true
done
[ "$SOURCES_MODE" = ignore ] && { mxtk_gitignore_ensure "$gi" "sources/" "sources/" || true; }
# .env (any local secret a person keeps there) never reaches git (upstream #893; same line sync-project.sh adds).
# The demo password itself is DEMO_PW in the session environment only (mendixcli-build-loop.md, "Demo passwords").
mxtk_gitignore_ensure "$gi" ".env" "# Local secrets — never committed" ".env" || true
# The progress report's session cache holds absolute session-log paths (same line sync-project.sh adds).
mxtk_gitignore_ensure "$gi" "/.claude/progress-report-sessions.txt" "# Machine-local progress report session cache (absolute session-log paths)" "/.claude/progress-report-sessions.txt" || true
mxtk_gitignore_ensure "$gi" "/.claude/progress-report-by-hand*.html" "# Copies of a progress report made by hand (cost, hours, sub-agent descriptions)" "/.claude/progress-report-by-hand*.html" || true
# Per-machine allow-list: it holds this machine's toolkit path.
for l in .claude/settings.local.json .claude/.mxtk-permissions-added-local.json "*.bak-permissions-install" "*.bak-autoapprove-install" .mxtk/; do
  mxtk_gitignore_ensure "$gi" "$l" "$l" || true
done
_h="$(mxtk_hooks_ensure "$PROJECT_DIR" || true)"; [ -z "$_h" ] || printf '%s\n' "$_h" | sed 's/^/init: /'

# ---------- 6b. every coding tool, not only Claude Code ----------
# After .mcp.json (the MCP configs are translated from it) and bin/ (the allow-lists name the scripts in it).
# Allow-lists first: they are the consent wire-agents.sh looks for before it writes the Codex and Gemini CLI hooks.
if _po="$("$SCRIPT_DIR/install-harness-permissions.sh" "$PROJECT_DIR" 2>&1)"; then
  say "allow-lists for bin/ scripts: Claude Code, Codex, VS Code, Gemini CLI, OpenCode, Kilo Code ($(printf '%s\n' "$_po" | sed -n 's/^permission profile: /Claude Code profile /p'); undo: bin/install-harness-permissions.sh <project> --uninstall)"
else
  echo "init: WARNING: the allow-lists did not fully install. Re-run: $SCRIPT_DIR/install-harness-permissions.sh $PROJECT_DIR" >&2
  printf '%s\n' "$_po" | tail -5 >&2
fi
"$SCRIPT_DIR/wire-agents.sh" "$PROJECT_DIR" | sed 's/^/init: /' \
  || echo "init: WARNING: the wiring for other coding tools did not finish. Re-run: $SCRIPT_DIR/wire-agents.sh $PROJECT_DIR" >&2

# ---------- 7. MxBuild for the app's engine (Linux) ----------
# Last, so a slow or refused download leaves a complete project. The gate's first build failed without it (#34).
toolchain_ensure() {
  [ -n "$MPR" ] && [ -x "$MENDIX" ] && [ "$(uname -s)" = Linux ] || return 0
  case "$MENDIX" in *mendix-linux) return 0 ;; esac  # container mode: MxBuild lives in the container
  [ -z "${MENDIX_TOOLCHAIN:-}${MENDIX_STUDIO_PRO_ROOT:-}" ] || return 0
  . "$TOOLKIT_ROOT/bin/lib/mendix-toolchain.sh"
  local v line
  v="$(mxtk_mpr_version "$PY" "$MPR" || true)"; [ -n "$v" ] || return 0
  line="$(mxtk_toolchain_line "$(printf '%s' "$v" | cut -d. -f1-2)")"
  mxtk_toolchain_missing "$line" || return 0
  v="$(mxtk_toolchain_version "$line")"; [ -n "$v" ] || return 0
  if [ "$TOOLCHAIN" = 0 ]; then
    say "no MxBuild for Mendix $v (--no-toolchain): before the first build gate, run $MENDIX toolchain download $v (~820 MB)"; return 0
  fi
  say "downloading MxBuild $v, once per machine: ~820 MB, 1.6 GB on disk in ${MENDIX_HOME:-~/.local/share/mendix-cli}/toolchain (skip it with --no-toolchain)"
  local rc=0; "$MENDIX" toolchain download "$v" || rc=$?
  if [ "$rc" = 0 ]; then say "MxBuild $v is ready"
  else echo "init: WARNING: the MxBuild download failed (exit $rc; 13 = proxy or network, 17 = no build for this platform). The project is complete, but bin/mendix-gate.sh build fails until this works: $MENDIX toolchain download $v" >&2; fi
}
toolchain_ensure
say "good to know: the agent stops at a few decision points and waits for your answer; nothing is broken when it waits (look for \"⏸ Waiting for you\")"
say "done. Next: ${NEXT_PW}open $PROJECT_DIR in your coding tool (AGENTS.md is the entry point for all of them) and approve the project's mendix MCP server if it asks (it starts by itself on the first tool call; a session that is already running does not see it: use bin/mendix-serve.sh start, then bin/mcp-call.py read/apply)"
