#!/bin/sh
# project-bin/mendix-bin.sh (POSIX sh) — sourced (". bin/mendix-bin.sh") by mendix-gate/-serve/app-run/row/mendixcli-pack and init-project;
# run directly (`bin/mendix-bin.sh`) it prints the resolved binary and its version (doctor line), exit 0 found / 2 not found.
# resolve_mendix_bin sets MENDIX. Order: 1. MENDIX_BIN (explicit, wins even when wrong, so a typo is reported not skipped),
# 2. ${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix, 3. `mendix` on PATH, 4. ~/.local/bin/mendix, where the
# channel installer (ham/INSTALL-CLI.md) links it, for a shell whose PATH lacks ~/.local/bin. Found none: MENDIX stays the step-2 path,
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
# stderr naming MENDIX_PROJECT, rc 1, so the caller's own "no .mpr" error follows. Used by mendix-gate/-serve/app-run/row.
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
# mendix_lang prints the script language of $MENDIX, for "run-$L" / "check-$L": scheme (0.0.4-beta on), else lisp (the
# 11.16 builds). 0.0.4-beta has no run-lisp or check-lisp ("unknown command run-lisp"); the flags (-e, --dry-run, --value,
# --output-limit, --time, --mpr-file) are the same on both. Call it after resolve_mendix_bin.
mendix_lang() {
  if "$MENDIX" run-scheme --help >/dev/null 2>&1; then echo scheme; else echo lisp; fi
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
  echo "mendix CLI: NOT FOUND (MENDIX_BIN=${MENDIX_BIN:-unset}; looked at $MENDIX, PATH and ~/.local/bin; install it: curl -fsSL https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh | sh -s -- --version 0.0.4-beta (ham/INSTALL-CLI.md), or set MENDIX_BIN)"; return 2
}
case "${0##*/}" in mendix-bin.sh) resolve_mendix_bin_report; exit $? ;; esac  # POSIX: sourced by sh scripts too
