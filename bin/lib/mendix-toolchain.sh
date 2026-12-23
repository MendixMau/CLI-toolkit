# mendix-toolchain.sh — which MxBuild an app needs, and whether this machine has it. Source, do not execute.
# Used by bin/doctor.sh (reports, --install) and bin/init-project.sh (downloads on Linux, #34), so the two never disagree.
# Reads `mendix toolchain list` of the CLI 0.9.0-beta: one line per engine, "none" where there is no MxBuild:
#   warning 11.18  none             Studio Pro doesn't run on this system; run mendix toolchain find, mendix toolchain download 11.18.0 or ...
#
#   mxtk_mpr_version <py> <mpr>          the app's Mendix version from its .mpr (_MetaData), else empty
#   mxtk_toolchain_line <minor> [cmd...] the `toolchain list` line of that engine, else empty; [cmd...] wraps the call
#                                        (doctor's time cap)
#   mxtk_toolchain_missing <line>        0 when the line says none
#   mxtk_toolchain_version <line>        the build that line names for `toolchain download` (11.17 -> 11.17.1), else empty
mxtk_mpr_version() {
  "$1" -c "import sqlite3,sys,os,urllib.request as u
print(sqlite3.connect('file:'+u.pathname2url(os.path.abspath(sys.argv[1]))+'?mode=ro',uri=True).execute('select _ProductVersion from _MetaData').fetchone()[0])" "$2" 2>/dev/null | head -1 | tr -d '\r'
}
mxtk_toolchain_line() {
  local minor="$1"; shift
  { ${1+"$@"} "$MENDIX" toolchain list 2>&1 || true; } | grep -E "^[a-z]* *${minor}[[:space:]]" | head -1 || true
}
mxtk_toolchain_missing() { case "$1" in *" none "*) return 0 ;; *) return 1 ;; esac; }
mxtk_toolchain_version() { printf '%s' "$1" | grep -oE 'toolchain download [0-9.]+' | head -1 | cut -d' ' -f3 || true; }
