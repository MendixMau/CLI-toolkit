#!/bin/sh
# project-bin/mendix-bin.sh (POSIX sh) — sourced (". bin/mendix-bin.sh") by mendix-gate/-serve/row and init-project;
# run directly (`bin/mendix-bin.sh`) it prints the resolved binary and its version (doctor line), exit 0 found / 2 not found.
# resolve_mendix_bin sets MENDIX. Order: 1. MENDIX_BIN (explicit, wins even when wrong, so a typo is reported not skipped),
# 2. ${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix, 3. `mendix` on PATH, 4. ~/.local/bin/mendix, where the
# install script (ham/INSTALL-CLI.md) links it, for a shell whose PATH lacks ~/.local/bin. Found none: MENDIX stays the step-2 path,
# so each caller's own "no mendix at <path>" line still names where the CLI is expected.
# Producer: the scripts above source it; init-project.sh copies it to <project>/bin/ (and doctor.sh calls it).
resolve_mendix_bin() {
  MENDIX_SRC=
  if [ -n "${MENDIX_BIN:-}" ]; then MENDIX=$MENDIX_BIN; MENDIX_SRC=MENDIX_BIN; return 0; fi
  MENDIX=${MENDIX_ENGINE_DIR:-$HOME/Mendix/engine}/mendix-cli/mendix
  if [ -x "$MENDIX" ]; then MENDIX_SRC=engine-dir; return 0; fi
  if command -v mendix >/dev/null 2>&1; then MENDIX=$(command -v mendix); MENDIX_SRC=PATH; return 0; fi
  if [ -x "$HOME/.local/bin/mendix" ]; then MENDIX=$HOME/.local/bin/mendix; MENDIX_SRC=installer; return 0; fi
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
# A caller whose project kept an older, edited copy of this file has no mendix_cmds: it writes ${MX_CHECK:-check}.
mendix_cmds() {  # one probe: the command list --help prints
  _mh=$("$MENDIX" --help 2>/dev/null)
  if printf '%s\n' "$_mh" | grep -q '^  script run '; then
    MX_FORM=groups MX_CHECK="app check" MX_CREATE="app create" MX_BUILD="app build" MX_RUNAPP="app run"
    MX_RUN="script run" MX_LINT="script check" MX_MCP="mcp serve" MX_LEGACY=legacy
    [ -z "${MENDIX_METAMODEL:-}" ] || [ -n "${MENDIX_ENGINE:-}" ] || { MENDIX_ENGINE=$MENDIX_METAMODEL; export MENDIX_ENGINE; }
  else
    case "$_mh" in *run-scheme*) _ml=scheme ;; *run-lisp*) _ml=lisp ;; *) _ml=$(mendix_lang) ;; esac  # no list: ask
    MX_FORM=flat MX_CHECK=check MX_CREATE=create-project MX_BUILD=create-portable-package MX_RUNAPP=run-app
    MX_RUN=run-$_ml MX_LINT=check-$_ml MX_MCP=run-mcp-server MX_LEGACY=
    [ -z "${MENDIX_ENGINE:-}" ] || [ -n "${MENDIX_METAMODEL:-}" ] || { MENDIX_METAMODEL=$MENDIX_ENGINE; export MENDIX_METAMODEL; }
  fi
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
