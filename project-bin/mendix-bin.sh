#!/bin/sh
# project-bin/mendix-bin.sh (POSIX sh) — sourced (". bin/mendix-bin.sh") by mendix-gate/-serve/row and init-project;
# run directly (`bin/mendix-bin.sh`) it prints the resolved binary and its version (doctor line), exit 0 found / 2 not found.
# resolve_mendix_bin sets MENDIX. Order: 1. MENDIX_BIN (explicit, wins even when wrong, so a typo is reported not skipped),
# 2. ${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix, 3. `mendix` on PATH, 4. ~/.local/bin/mendix, where the
# install script (ham/INSTALL-CLI.md) links it, for a shell whose PATH lacks ~/.local/bin, 5. the folder that script unpacks to,
# which is also where the Studio Pro 11.18 installer puts it (install.sh/install.ps1 --installer: ${MENDIX_HOME:-~/.local/share/
# mendix-cli}/cli/mendix, on Windows %LOCALAPPDATA%\mendix-cli\cli\mendix.exe, added to the user's PATH; install.json beside
# it names the installer). Found none: MENDIX stays the step-2 path, so each caller's own "no mendix at <path>" line still
# names where the CLI is expected.
# Sourcing this file also sets DENO_NO_UPDATE_CHECK=1 for every command it runs: MxBuild 11.18's bundled Deno otherwise asks
# dl.deno.land for updates on every build (blocked behind a proxy). MXTK_CLI_PIN / MXTK_ENGINE_PIN: the CLI and engine the
# kit is checked on (0.9.0-beta, 11.18); doctor.sh compares against them.
# Producer: the scripts above source it; init-project.sh copies it to <project>/bin/ (and doctor.sh calls it).
MXTK_CLI_PIN=${MXTK_CLI_PIN:-0.9.0-beta}; MXTK_ENGINE_PIN=${MXTK_ENGINE_PIN:-11.18}
DENO_NO_UPDATE_CHECK=${DENO_NO_UPDATE_CHECK:-1}; export DENO_NO_UPDATE_CHECK
resolve_mendix_bin() {
  MENDIX_SRC=
  if [ -n "${MENDIX_BIN:-}" ]; then MENDIX=$MENDIX_BIN; MENDIX_SRC=MENDIX_BIN; return 0; fi
  MENDIX=${MENDIX_ENGINE_DIR:-$HOME/Mendix/engine}/mendix-cli/mendix
  if [ -x "$MENDIX" ]; then MENDIX_SRC=engine-dir; return 0; fi
  if command -v mendix >/dev/null 2>&1; then MENDIX=$(command -v mendix); MENDIX_SRC=PATH; return 0; fi
  if [ -x "$HOME/.local/bin/mendix" ]; then MENDIX=$HOME/.local/bin/mendix; MENDIX_SRC=installer; return 0; fi
  for _rmb in "${MENDIX_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/mendix-cli}/cli/mendix" "${LOCALAPPDATA:-/nonexistent}/mendix-cli/cli/mendix.exe"; do
    if [ -x "$_rmb" ]; then MENDIX=$_rmb; MENDIX_SRC=installer; return 0; fi
  done
  MENDIX=${MENDIX_ENGINE_DIR:-$HOME/Mendix/engine}/mendix-cli/mendix
  MENDIX_SRC=none; return 1
}
# find_project_mpr <root> echoes the project's model: MENDIX_PROJECT when set, else <root>/*.mpr, else <root>/app/*.mpr,
# else the ONE <root>/apps/<App>/*.mpr of a multi-app folder. Two or more under apps/: nothing on stdout, one line on
# stderr naming MENDIX_PROJECT, rc 1, so the caller's own "no .mpr" error follows. Used by mendix-gate/-serve/row.
# Why: these scripts probed only <root> and <root>/app, so a project laid out as apps/<App>/<App>.mpr failed the gate
# with "no .mpr" until MENDIX_PROJECT was set by hand (V 11.16.1 field run).
find_project_mpr() {
  if [ -n "${MENDIX_PROJECT:-}" ]; then echo "$MENDIX_PROJECT"; return 0; fi
  _fpm=$(ls "$1"/*.mpr "$1"/app/*.mpr 2>/dev/null | head -1)
  if [ -n "$_fpm" ]; then echo "$_fpm"; return 0; fi
  _fpn=0; for _fpf in "$1"/apps/*/*.mpr; do [ -f "$_fpf" ] && { _fpn=$((_fpn+1)); _fpm=$_fpf; }; done
  if [ "$_fpn" -eq 1 ]; then echo "$_fpm"; return 0; fi
  [ "$_fpn" -gt 1 ] && echo "$_fpn models under $1/apps/: set MENDIX_PROJECT to the .mpr to use" >&2
  return 1
}
# mendix_studio_pro_root <mpr> prints the newest Studio Pro in /Applications of the app's own version (11.18 for an 11.18
# app); nothing on another OS, when none is installed or when the version is unreadable: then the CLI does its own lookup.
# Never another version: the CLI builds with what MENDIX_STUDIO_PRO_ROOT names, for every app. Until 2026-12-29 the callers
# (mendix-gate/-serve, init-project) took "Studio Pro 11.16" whatever the app was. MXTK_APPLICATIONS_DIR: tests.
mendix_studio_pro_root() {
  [ "$(uname -s)" = Darwin ] && [ -f "${1:-}" ] || return 0  # portability-ok: macOS Studio Pro lookup, Darwin only
  _spv=
  for _spp in "${PYTHON:-}" python3 python; do  # portability-ok: interpreter probe
    [ -n "$_spp" ] || continue
    _spv=$("$_spp" -c "import sqlite3,sys,os,urllib.request as u
print(sqlite3.connect('file:'+u.pathname2url(os.path.abspath(sys.argv[1]))+'?mode=ro',uri=True).execute('select _ProductVersion from _MetaData').fetchone()[0])" "$1" 2>/dev/null | head -1 | tr -d '\r' | grep -oE '^[0-9]+\.[0-9]+') && break
  done
  [ -n "$_spv" ] || return 0
  _spr=
  # no patch number first (the lowest), the two-digit patches last: the glob sorts 11.18.10 before 11.18.9
  for _spd in "${MXTK_APPLICATIONS_DIR:-/Applications}"/*"Studio Pro $_spv.app" "${MXTK_APPLICATIONS_DIR:-/Applications}"/*"Studio Pro $_spv "*.app "${MXTK_APPLICATIONS_DIR:-/Applications}"/*"Studio Pro $_spv".[0-9]*.app "${MXTK_APPLICATIONS_DIR:-/Applications}"/*"Studio Pro $_spv".[0-9][0-9]*.app; do
    [ -d "$_spd" ] && _spr=$_spd
  done
  [ -z "$_spr" ] || printf '%s\n' "$_spr"
}
# mendix_lang prints the script language of $MENDIX: scheme (0.0.4-beta on), else lisp (the 11.16 builds). For the
# command words use mendix_cmds below: "run-$L" names no command on 0.0.11-beta. The flags (-e, --dry-run, --value,
# --output-limit, --time, --mpr-file) are the same on every version. Call it after resolve_mendix_bin.
mendix_lang() {
  if "$MENDIX" run-scheme --help >/dev/null 2>&1 || "$MENDIX" script run --help >/dev/null 2>&1; then echo scheme; else echo lisp; fi
}
# mendix_cmds sets the command words of $MENDIX, used unquoted ("$MENDIX" $MX_CHECK "$mpr"); call it after
# resolve_mendix_bin. 0.0.11-beta moved every command into a group, with no aliases ("unknown command check"):
#   MX_CHECK  app check   | check                    MX_RUN   script run   | run-scheme (run-lisp on 11.16)
#   MX_CREATE app create  | create-project           MX_LINT  script check | check-scheme (check-lisp)
#   MX_BUILD  app build   | create-portable-package  MX_MCP   mcp serve    | run-mcp-server
#   MX_RUNAPP app run     | run-app                  MX_LEGACY "legacy" before an mx command (show-java-version, merge,
#                                                    module-import, ...) | empty
# The engine variable was renamed too (MENDIX_METAMODEL, which 0.0.11 ignores without a word, is MENDIX_ENGINE): the
# one a project set is exported under the name this CLI reads, so a project pinned to 0.0.7 keeps working either way.
# 0.9.0-beta (its --help lists `update`) dropped --engine, `engines` and MENDIX_ENGINE (ignored without a word): the engine
# follows the app, and only app create / app convert pick one, with --target-version (0.0.11's convert: --to).
#   MX_ENGINE_SEL  env (0.0.7/0.0.11: MENDIX_ENGINE/MENDIX_METAMODEL work) | app (0.9: nothing selects it)
#   MX_TARGET      the create/convert flag: --target-version (0.9) | --to (0.0.11 convert only) | empty
#   MX_ENGINE_IGNORED  0.9 only: the MENDIX_ENGINE/MENDIX_METAMODEL value the shell set, which 0.9 does not read
# A caller whose project kept an older, edited copy of this file has no mendix_cmds: it writes ${MX_CHECK:-check}.
mendix_cmds() {  # one probe: the command list --help prints
  _mh=$("$MENDIX" --help 2>/dev/null)
  MX_ENGINE_IGNORED=
  if printf '%s\n' "$_mh" | grep -q '^  script run '; then
    MX_FORM=groups MX_CHECK="app check" MX_CREATE="app create" MX_BUILD="app build" MX_RUNAPP="app run"
    MX_RUN="script run" MX_LINT="script check" MX_MCP="mcp serve" MX_LEGACY=legacy MX_TEST="app test"
    if printf '%s\n' "$_mh" | grep -q '^  update '; then
      MX_ENGINE_SEL=app MX_TARGET=--target-version MX_ENGINE_IGNORED=${MENDIX_ENGINE:-${MENDIX_METAMODEL:-}}
    else
      MX_ENGINE_SEL=env MX_TARGET=--to
      [ -z "${MENDIX_METAMODEL:-}" ] || [ -n "${MENDIX_ENGINE:-}" ] || { MENDIX_ENGINE=$MENDIX_METAMODEL; export MENDIX_ENGINE; }
    fi
  else
    case "$_mh" in *run-scheme*) _ml=scheme ;; *run-lisp*) _ml=lisp ;; *) _ml=$(mendix_lang) ;; esac  # no list: ask
    MX_FORM=flat MX_CHECK=check MX_CREATE=create-project MX_BUILD=create-portable-package MX_RUNAPP=run-app
    MX_RUN=run-$_ml MX_LINT=check-$_ml MX_MCP=run-mcp-server MX_LEGACY= MX_TEST= MX_ENGINE_SEL=env MX_TARGET=
    [ -z "${MENDIX_ENGINE:-}" ] || [ -n "${MENDIX_METAMODEL:-}" ] || { MENDIX_METAMODEL=$MENDIX_ENGINE; export MENDIX_METAMODEL; }
  fi
}
# mendix_engine_note: one stderr line when the shell sets an engine variable this CLI ignores (0.9), so a project that
# relied on MENDIX_ENGINE=11.17 learns it now runs the app's own engine. After mendix_cmds.
mendix_engine_note() {
  [ -n "${MX_ENGINE_IGNORED:-}" ] || return 0
  echo "note: MENDIX_ENGINE/MENDIX_METAMODEL=$MX_ENGINE_IGNORED is ignored by this Mendix CLI: it runs the engine of the app it opens; app create and app convert take --target-version. Remove it from toolkit.env and CI." >&2
}
# mendix_version: the release of $MENDIX from its --version line, in both shapes: "Mendix CLI 0.9.0-beta (2026-12-16, …)"
# and "mendix 0.0.11-beta (2026-12-15), reading and writing …"; 11.16 builds print their own number. Empty when unreadable.
mendix_version() {
  "$MENDIX" --version 2>/dev/null | grep -v '^Picked up' | head -1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?' | head -1
}
# mendix_lock_check <mpr> [<our server pid>]: one writer at a time. The CLI writes <App>.mpr.lock (JSON: SessionId,
# ProcessId, MachineName, ...) while an app is open for writing (mcp serve's open-app!, Studio Pro) and refuses a second
# writer with exit 7. Return 0: no lock, or it is held by the pid given (the MCP server this kit started: write through
# it), or its process is gone on this machine (stale: one warning line, and the CLI decides). Return 1: another writer
# holds it; one stderr line names the pid and machine. Read-only commands (app check, script run --dry-run, app build)
# are never refused: the CLI lets them run beside the lock. Git Bash sees MSYS pids, not the lock's Windows pid, so there a
# live lock can read as stale; the CLI's own exit 7 then refuses the write.
mendix_lock_check() {
  _lf="$1.lock"; [ -f "$_lf" ] || return 0
  _lp=$(sed -n 's/.*"ProcessId"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$_lf" | head -1)
  _lm=$(sed -n 's/.*"MachineName"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$_lf" | head -1)
  [ -n "${2:-}" ] && [ "$_lp" = "$2" ] && return 0
  # machine names compared lower-cased: Studio Pro on Windows writes VM-01, Git Bash's uname -n can say vm-01
  _lml=$(printf '%s' "${_lm%%.*}" | tr '[:upper:]' '[:lower:]'); _lmh=$(uname -n 2>/dev/null | cut -d. -f1 | tr '[:upper:]' '[:lower:]')
  if [ -n "$_lp" ] && { [ -z "$_lm" ] || [ "$_lml" = "$_lmh" ]; } && ! kill -0 "$_lp" 2>/dev/null; then
    echo "warning: $_lf names process $_lp, which is not running: a stale lock. Delete it if no Studio Pro has the app open." >&2
    return 0
  fi
  echo "another writer holds the app: $_lf (process ${_lp:-?} on ${_lm:-?}; Studio Pro or an MCP server this kit did not start). Close the app there (close-app!, or quit Studio Pro), then retry; if that process or machine no longer has the app open (a crashed container, another host), the lock is stale: delete $_lf. Read-only gates still run." >&2
  return 1
}
# mendix_scm: a filter (stdin to stdout) that puts a kit script, written for 0.0.11-beta, in the form $MENDIX reads.
# 0.0.11 renamed (diagnostics-of M 'error) to (diagnostics M 'error), with no alias and no way for a script to test
# which one is bound (no guard, MML0010). After mendix_cmds; without it (MX_FORM unset) the 0.0.7 form is written.
mendix_scm() {
  if [ "${MX_FORM:-flat}" = groups ]; then cat; else sed 's/(diagnostics /(diagnostics-of /g'; fi
}
resolve_mendix_bin_report() {  # one line: where from, which file, which version; rc 2 when it is missing or cannot run
  resolve_mendix_bin || true
  if [ -x "$MENDIX" ]; then
    if command -v timeout >/dev/null 2>&1; then out=$(timeout 10 "$MENDIX" --version 2>&1); else out=$("$MENDIX" --version 2>&1); fi
    rc=$?
    v=$(printf '%s\n' "$out" | grep -v '^Picked up' | head -1)
    if [ "$rc" -ne 0 ]; then echo "mendix CLI: $MENDIX ($MENDIX_SRC) — cannot run (exit $rc): ${v:-no output}"; return 2; fi
    echo "mendix CLI: $MENDIX ($MENDIX_SRC) — ${v:-version unreadable}"; return 0
  fi
  echo "mendix CLI: NOT FOUND (MENDIX_BIN=${MENDIX_BIN:-unset}; looked at $MENDIX, PATH and ~/.local/bin; install it with ham/INSTALL-CLI.md (curl -fsSL https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh | sh), or set MENDIX_BIN)"; return 2
}
case "${0##*/}" in mendix-bin.sh) resolve_mendix_bin_report; exit $? ;; esac  # POSIX: sourced by sh scripts too
