#!/bin/sh
# bin/mendix-constants.sh list | body
#
# list: every constant with a verdict, the demo users, the start-up flow and the scheduled events, as Markdown for the hand-over page
#   (docs/handover.md, skills/handoff-to-studio-pro.md) and before a deploy (skills/deploy-to-sandbox.md). Reads the model with a dry run, also
#   beside a live server. NEVER prints a value or a password. Verdicts: handover-facts.scm (its sibling) and Step 5 of
#   skills/learned-constants-and-secrets.md. A line `Waived constant <Module.Name>: <reason>` in docs/constants-register.md
#   shows as WAIVED with its reason. Each row that needs a decision ends in `?`: replace it by who sets the value where.
#   Exit 0 printed (findings included: a list, not a gate; no GATE-LOG row) · 2 BLIND, the model was not read.
#   More than one app under apps/: MENDIX_PROJECT=<path to the .mpr>.
#
# body: the forms that regenerate the runtime's MicroflowConstants custom setting.
# Why: the 11.16 runtime reads constants ONLY from the Default configuration's custom setting MicroflowConstants
# (HAM-BUGS B-2); a constant added, changed, or brought in by a Marketplace module makes the next app start exit
# 104 "Missing microflow constant definitions" until this runs. Send the output as the script of
# mcp__mendix__apply, then (save!) in its own apply, then start the app. Returns the constant NAMES, never values.
#
# Source of the forms, first found:
#   tools/mfconst-sync.scm      the harness copy (harness arms): constants only. The harness blank-fix
#                               already set security, DB settings, ports and ApplicationRootUrl; do not redo them.
#   bin/run-settings.scm        this kit's version (projects made by init-project.sh --blank): constants plus
#                               DatabaseType/DatabaseName/DTAPMode when they are missing.
root=$(cd "$(dirname "$0")/.." && pwd)
blind() { echo "mendix-constants list: BLIND $*. This is not a clean list." >&2; exit 2; }
list() {
  here=$(cd "$(dirname "$0")" && pwd); scm="$here/handover-facts.scm"
  [ -f "$here/mendix-bin.sh" ] && [ -f "$scm" ] || blind "bin/mendix-bin.sh or bin/handover-facts.scm is missing (run the toolkit's sync-project.sh)"
  . "$here/mendix-bin.sh"; resolve_mendix_bin || blind "no mendix CLI at $MENDIX (bin/mendix-bin.sh)"
  mpr=$(find_project_mpr "$root") && [ -f "$mpr" ] || blind "no .mpr in the project, app/ or one app under apps/ (or set MENDIX_PROJECT)"
  mendix_cmds
  case "$MENDIX" in *mendix-linux) ;; *) . "$here/mendix-java.sh"; resolve_java25 >&2 || blind "no Java for the CLI (bin/mendix-java.sh)" ;; esac
  # shellcheck disable=SC2086
  raw=$("$MENDIX" $MX_RUN "$mpr" "$scm" --dry-run --lines-only --fuel 4000000000 --time-limit 300 --output-limit 1000000 2>&1); rc=$?
  res=$(printf '%s\n' "$raw" | tr -d '\r' | sed -e 's/^"//' -e 's/"$//')
  [ $rc -eq 0 ] || blind "the script run ended with exit $rc: $(printf '%s\n' "$res" | grep -v '^Picked up' | grep . | head -1 | cut -c1-200)"
  n=$(printf '%s\n' "$res" | sed -n 's/^constants: \([0-9][0-9]*\)$/\1/p'); u=$(printf '%s\n' "$res" | sed -n 's/^demo-users: \([0-9][0-9]*\) .*/\1/p')
  [ "$n" = "$(printf '%s\n' "$res" | grep -c '^constant ')" ] && [ "$u" = "$(printf '%s\n' "$res" | grep -c '^demo-user ')" ] \
    && printf '%s\n' "$res" | grep -qx end || blind "the script run printed no complete result"
  reg="$root/docs/constants-register.md"; [ -f "$reg" ] || reg=/dev/null
  printf '%s\n' "$res" | LC_ALL=C sort | awk -v reg="$reg" -v app="$(basename "$mpr")" '
    BEGIN {
      while ((getline line < reg) > 0) { sub(/\r$/, "", line)
        if (match(line, /Waived constant [A-Za-z0-9_.]+:[ \t]*/)) { h = substr(line, RSTART, RLENGTH); r = substr(line, RSTART + RLENGTH)
          sub(/^Waived constant /, "", h); sub(/:.*/, "", h); gsub(/\|/, "/", r); sub(/[ \t]+$/, "", r); if (r != "") why[h] = r } }
      k = split("CLIENT-SECRET EMPTY LOCAL-URL MODEL-SECRET SENTINEL SET", ord, " ") }
    $1 == "constant" { v = $3; w = "?"; if (v == "SET" && $6 == "-") w = "the model default"; if ($2 in why) { w = why[$2]; v = "WAIVED (" v ")"; wv++ } else cnt[v]++
      row[$3] = row[$3] sprintf("| %s | %s | %s | %s | %s | %s |\n", $2, v, $4, ($5 == "exposed" ? "yes" : "no"), ($6 == "shared" ? "yes, in git" : $6 == "private" ? "yes, this machine only" : "no"), w); total++ }
    $1 == "demo-users:" { du = $2; onoff = $3 }
    $1 == "demo-user" { role = $2; name = $0; sub(/^demo-user [^ ]* /, "", name); gsub(/,/, ", ", role); users = users "| " name " | " role " |\n" }
    $1 == "security:" { sec = $2 }
    $1 == "admin:" { adm = $2 }
    $1 == "version:" { ver = $2 }
    $1 == "startup:" { st = $2 }
    $1 == "events:" { ev = $0; sub(/^events: /, "", ev); sub(/ /, ": ", ev); sub(/: $/, "", ev) }
    END {
      s = ""; for (i = 1; i <= k; i++) if (cnt[ord[i]]) s = s ", " cnt[ord[i]] " " ord[i]; if (wv) s = s ", " wv " WAIVED"
      print "constants: " total + 0 " in " app " (Mendix " ver ")" s
      if (total) { print "\n| Constant | Verdict | Type | In the browser | Local configuration sets it | Set by, per environment |\n|---|---|---|---|---|---|"
        for (i = 1; i <= k; i++) printf "%s", row[ord[i]] }
      print "\ndemo users in the model: " du " (the feature is " onoff "); security level " sec "; administrator " adm
      if (du) printf "\n| Demo user | User roles |\n|---|---|\n%s", users
      print "\nstart-up flow: " st "; scheduled events: " ev
      print "\nAccounts that a flow or a seed creates are not in this list. Read the start-up flow and the seed flows." }'
}
case "${1:-body}" in
  list) list ;;
  body)
    if [ -f "$root/tools/mfconst-sync.scm" ]; then
      echo "(define c (locate (ref (settings-part 'ConfigurationSettings)) (selector ConfigurationSettings (part configurations) (where (= name 'Default)))))"
      grep -v '^;;' "$root/tools/mfconst-sync.scm"
      echo "(list 'constants mfc-names)"
    elif [ -f "$root/bin/run-settings.scm" ]; then
      grep -v '^(import' "$root/bin/run-settings.scm"
    else echo "mendix-constants: neither tools/mfconst-sync.scm nor bin/run-settings.scm" >&2; exit 2; fi ;;
  *) echo "usage: $0 list | body" >&2; exit 2 ;;
esac
