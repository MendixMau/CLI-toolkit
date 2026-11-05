#!/bin/sh
# bin/mendix-constants.sh body — the forms that regenerate the runtime's MicroflowConstants custom setting.
#
# Why: the 11.16 runtime reads constants ONLY from the Default configuration's custom setting MicroflowConstants
# (HAM-BUGS B-2); a constant added, changed, or brought in by a Marketplace module makes the next app start exit
# 104 "Missing microflow constant definitions" until this runs. Send the output as the script of
# mcp__mendix__apply, then (save!) in its own apply, then start the app. Returns the constant NAMES, never values.
#
# Source of the forms, first found:
#   tools/mfconst-sync.scm      the harness copy (roostercommissie arms): constants only. The harness blank-fix
#                               already set security, DB settings, ports and ApplicationRootUrl; do not redo them.
#   bin/run-settings.scm        this kit's version (projects made by init-project.sh --blank): constants plus
#                               DatabaseType/DatabaseName/DTAPMode when they are missing.
root=$(cd "$(dirname "$0")/.." && pwd)
case "${1:-body}" in
  body)
    if [ -f "$root/tools/mfconst-sync.scm" ]; then
      echo "(define c (locate (ref (settings-part 'ConfigurationSettings)) (selector ConfigurationSettings (part configurations) (where (= name 'Default)))))"
      grep -v '^;;' "$root/tools/mfconst-sync.scm"
      echo "(list 'constants mfc-names)"
    elif [ -f "$root/bin/run-settings.scm" ]; then
      grep -v '^(import' "$root/bin/run-settings.scm"
    else echo "mendix-constants: neither tools/mfconst-sync.scm nor bin/run-settings.scm" >&2; exit 2; fi ;;
  *) echo "usage: $0 body" >&2; exit 2 ;;
esac
