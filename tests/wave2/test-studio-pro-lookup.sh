#!/usr/bin/env bash
# Usage: bash tests/wave2/test-studio-pro-lookup.sh [path-to-project-bin/mendix-bin.sh]
#
# On macOS the gate, the MCP server and init-project.sh hand the CLI a Studio Pro (MENDIX_STUDIO_PRO_ROOT), which the CLI
# then uses for every app. They took "Studio Pro 11.16" whatever the app was, so an 11.18 app got the wrong one. Now:
# mendix_studio_pro_root, the one of the app's version. macOS is a fake `uname`, /Applications a folder of the test
# (MXTK_APPLICATIONS_DIR), the .mpr a SQLite file with the _MetaData row a real one has. No Mac was used.
set -uo pipefail
BINSH="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../project-bin/mendix-bin.sh}"
PB="$(cd "$(dirname "$BINSH")" && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/sp-lookup.XXXXXX")"; trap 'rm -rf "$W"' EXIT
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1: got ${2:-nothing}"; }
. "$PB/../bin/lib/portable.sh"; require_py
mkdir -p "$W/mac" "$W/apps" "$W/one/bin" "$W/two/bin" "$W/two/app"
printf '#!/bin/sh\necho Darwin\n' > "$W/mac/uname"; chmod +x "$W/mac/uname"
mpr() { "$PY" -c "import sqlite3,sys; c=sqlite3.connect(sys.argv[1]); c.execute('create table _MetaData (_ProductVersion text)'); c.execute('insert into _MetaData values (?)',(sys.argv[2],)); c.commit()" "$1" "$2"; }
mpr "$W/one/A.mpr" 11.18.0; mpr "$W/two/app/B.mpr" 11.18.0; mpr "$W/old.mpr" 11.16.1; mpr "$W/short.mpr" 11.1.0; : > "$W/junk.mpr"
root() { PATH="$W/mac:$PATH" MXTK_APPLICATIONS_DIR="$W/apps" sh -c '. "$1"; mendix_studio_pro_root "$2"' x "$PB/mendix-bin.sh" "$1"; }
is() { [ "$2" = "$3" ] && ok "$1" || bad "$1" "$2"; }

mkdir "$W/apps/Mendix Studio Pro 11.16.1.app"
is "only 11.16 installed, 11.18 app: none (the CLI looks itself)" "$(root "$W/one/A.mpr")" ""
is "11.16 app: its 11.16" "$(root "$W/old.mpr")" "$W/apps/Mendix Studio Pro 11.16.1.app"
is "11.1 app: 11.16 is not 11.1" "$(root "$W/short.mpr")" ""
mkdir "$W/apps/Studio Pro 11.18.app"
is "a folder without a patch number: found" "$(root "$W/one/A.mpr")" "$W/apps/Studio Pro 11.18.app"
mkdir "$W/apps/Studio Pro 11.18.0 Beta.app"
is "and any numbered patch wins over it" "$(root "$W/one/A.mpr")" "$W/apps/Studio Pro 11.18.0 Beta.app"
mkdir "$W/apps/Studio Pro 11.18.2.app" "$W/apps/Studio Pro 11.18.10.app"
is "11.18 app: the newest 11.18 patch" "$(root "$W/one/A.mpr")" "$W/apps/Studio Pro 11.18.10.app"
is "version unreadable: none" "$(root "$W/junk.mpr")" ""
is "not a Mac: none" "$(MXTK_APPLICATIONS_DIR="$W/apps" PATH="$W/lin:$PATH" sh -c 'uname() { echo Linux; }; . "$1"; mendix_studio_pro_root "$2"' x "$PB/mendix-bin.sh" "$W/one/A.mpr")" ""

# the gate itself, both layouts: what the CLI is started with (a stand-in that writes the variable down)
cat > "$W/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in "--help "*) printf '  script run   x\n  update   x\n' ;; "app check") echo "${MENDIX_STUDIO_PRO_ROOT:-unset}" > "$SEEN"; echo "0 errors" ;; esac
STUB
chmod +x "$W/mendix-linux"
for lay in one two; do
  cp "$PB"/mendix-bin.sh "$PB"/mendix-gate.sh "$PB"/mendix-java.sh "$W/$lay/bin/"
  gate() { env -u MENDIX_STUDIO_PRO_ROOT -u MENDIX_TOOLCHAIN -u MENDIX_PROJECT "$@" SEEN="$W/seen" PATH="$W/mac:$PATH" MXTK_APPLICATIONS_DIR="$W/apps" MENDIX_BIN="$W/mendix-linux" sh "$W/$lay/bin/mendix-gate.sh" check >/dev/null 2>&1; cat "$W/seen"; rm -f "$W/seen"; }
  is "[$lay] mendix-gate.sh check: the CLI gets Studio Pro 11.18" "$(gate A=1)" "$W/apps/Studio Pro 11.18.10.app"
  is "[$lay] MENDIX_TOOLCHAIN set: left alone" "$(gate MENDIX_TOOLCHAIN=/x)" "unset"
  is "[$lay] MENDIX_STUDIO_PRO_ROOT set: kept" "$(gate MENDIX_STUDIO_PRO_ROOT=/mine)" "/mine"
done
grep -l '"Studio Pro 11\.' "$PB/mendix-gate.sh" "$PB/mendix-serve.sh" "$PB/../bin/init-project.sh" >/dev/null 2>&1 && bad "a caller names a fixed version" "$(grep -l '"Studio Pro 11\.' "$PB"/mendix-*.sh)" || ok "gate, server and init name no fixed version"

echo "test-studio-pro-lookup: $P passed, $F failed"
[ "$F" -eq 0 ]
