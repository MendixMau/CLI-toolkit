#!/usr/bin/env bash
# test-entry-mode.sh — which mode an `Entry mode:` value names. One table, held against both readers: entry_mode_token()
# (project-bin/_position.sh: gates, obligations, row.sh, status) and entry_token() (project-bin/progress-report.py).
# Failure it guards: "Requirements-driven — we do not change an existing app" read as existing-app-change, which drops
# four marks and skips the plan guard.
#
# Usage: bash tests/wave2/test-entry-mode.sh project-bin/_position.sh
set -uo pipefail
SUT="${1:?usage: test-entry-mode.sh /path/to/project-bin/_position.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
ROOT="$(cd "$(dirname "$SUT")/.." && pwd)"
# shellcheck disable=SC1090
. "$SUT"; . "$ROOT/bin/lib/portable.sh"; require_py
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
py() { "$PY" - "$ROOT/project-bin/progress-report.py" "$1" <<'PYEOF'
import re, sys
s = open(sys.argv[1], encoding="utf-8").read()
i = s.index("def entry_token"); ns = {"re": re}; exec(s[i:s.index("\ndef ", i + 5)], ns)
sys.stdout.write(ns["entry_token"](sys.argv[2]))
PYEOF
}
# want | value. "-" = not recognised by the shell reader (every row owed); the page's reader is then only held to "not this mode".
while IFS='|' read -r want val; do
  got="$(entry_mode_token "$val" 2>/dev/null)"
  [ "${got:--}" = "$want" ] && ok "$val → $want" || bad "$val: wanted $want, got '${got:--}'"
  g="$(py "$val")"
  case "$want" in existing-app-change) [ "$g" = "$want" ] ;; requirements-driven) [ "$g" = requirements ] ;; migration) [ "$g" = migration ] ;; *) [ "$g" != existing-app-change ] ;; esac \
    && ok "  progress page agrees ($g)" || bad "  progress page reads '$val' as '$g'"
done <<'T'
existing-app-change|Change an existing app
existing-app-change|change an existing app CONFIRMED
existing-app-change|**Change an existing app** — CONFIRMED (user)
existing-app-change|"Change an existing app"
existing-app-change|Change an existing Mendix app
existing-app-change|existing-app-change
existing-app-change|existing-app
existing-app-change|Existing-app change
existing-app-change|existing app change (round 2)
existing-app-change|Existing app
existing-app-change|Existing app — CONFIRMED
existing-app-change|Existing app.
existing-app-change|Change an existing app (not a migration)
existing-app-change|existing-app-change — epoch 2
requirements-driven|Requirements-driven — we do not change an existing app
requirements-driven|requirements-driven, not change an existing app
migration|Migration or change an existing app
migration|Migration from an existing Oracle Forms system
-|Existing Java system being migrated
-|Existing app in Java being migrated
-|existing
-|Existing app — migration to Mendix
-|Existing-app migration
-|Change an existing app or requirements-driven
-|Change an existing app / poc
-|We do not change an existing app
-|Change an existing appliance register
T
for v in "Answered (CONFIRMED): change an existing app" "**Answered:** Change an existing app" "Assumed (auto-mode): Change an existing app"; do
  [ "$(entry_mode_token "$v" 2>/dev/null)" = existing-app-change ] && ok "intake line: $v" || bad "intake line: $v"
done
[ "$(entry_mode_token "Answered (user): migration, we do not change an existing app" 2>/dev/null)" = migration ] && ok "intake line that names the phrase later" || bad "intake line that names the phrase later"
# The form kickoff writes, read back from a real scaffold.
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; mkdir "$T/p"; : > "$T/p/F.mpr"
"$ROOT/bin/init-project.sh" "$T/p" --no-toolchain >/dev/null 2>&1; "$ROOT/bin/kickoff.sh" "$T/p" --mode change --build-type full --interview assist >/dev/null 2>&1
mxtk_pos_read "$T/p"; [ "$POS_ENTRY" = existing-app-change ] && ok "kickoff's register line" || bad "kickoff's register line: '$POS_ENTRY'"
sed -i.bak '/^Entry mode:/d' "$T/p/PROJECT.md"; mxtk_pos_read "$T/p"; [ "$POS_ENTRY" = existing-app-change ] && ok "kickoff's intake answer alone" || bad "kickoff's intake answer: '$POS_ENTRY'"
echo "test-entry-mode: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
