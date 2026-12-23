#!/usr/bin/env bash
# Usage: bash tests/wave2/test-ds-floor.sh [path-to-gate-check.sh]
#
# The Stage 3 design-system floor (bin/lib/ds-floor.sh): token groups, not lines, on captured ds.css
# files (fixtures/ds-floor/CAPTURE.md), owed by the register's Stage 3 sign-off date, never by the
# file's own date.
#   D1-D3  groups: x1-nobar fails status colours, x4-lean2 numeric alignment; kyb, sampleappd, pr pass
#   D4-D8  Stage 3 gate: owed when not signed off yet or signed off on/after the rule date; a project
#          signed off before it is not owed, even after a token edit in Stage 5; the waiver works
# Positive control: D4 FAILs Stage 3 on a design system that passes Stage 3 on main.
set -uo pipefail
GATE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh}"
TK="$(cd "$(dirname "$GATE")/.." && pwd)"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/ds-floor"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/ds-floor.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
export MXTK_NO_FETCH=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
unset MXTK_VISUAL_ROUND_SINCE

echo "== D1-D3: token groups on captured design systems =="
dsf() { local d="$WORK/ds-$1"; mkdir -p "$d"; cp "$FX/$1.ds.css" "$d/ds.css"; bash "$TK/bin/lib/ds-floor.sh" "$d"; }
case "$(dsf x1-nobar)" in FAIL*"status-colours(4 of 6"*) ok "D1 x1-nobar: status colours 4 of 6" ;; *) bad "D1" "$(dsf x1-nobar)" ;; esac
case "$(dsf x4-lean2)" in FAIL*"numeric-alignment"*) ok "D2 x4-lean2: no numeric alignment rule" ;; *) bad "D2" "$(dsf x4-lean2)" ;; esac
for b in kyb sampleappd purchase-requests; do case "$(dsf $b)" in PASS*) ok "D3 $b passes" ;; *) bad "D3 $b" "$(dsf $b)" ;; esac; done

echo "== D4-D8: the Stage 3 gate, owed by the sign-off =="
# mk <name> <ds.css> [register rows file]: a Stage 3 project with every artifact present.
mk() {
  local d="$WORK/$1"; mkdir -p "$d/architecture" "$d/design/wireframes"
  printf '# PROJECT.md\n\nEntry mode: requirements-driven\nInterview mode: auto\n\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n' > "$d/PROJECT.md"
  [ -n "${3:-}" ] && cat "$3" >> "$d/PROJECT.md"
  echo '# Fit-gap' > "$d/architecture/fit-gap.md"; echo '<html>bp</html>' > "$d/architecture/blueprint.html"
  echo '<html>ds</html>' > "$d/design/design-system.html"; echo '<html><main>w</main></html>' > "$d/design/wireframes/Home.html"
  cp "$FX/$2.ds.css" "$d/design/ds.css"; echo "$d"
}
s3() { bash "$GATE" --no-html "$1" 3 2>/dev/null | grep '^Stage 3' | head -1; }
P="$(mk d4 x4-lean2)"; G="$(s3 "$P")"
case "$G" in *FAIL*"design system below the floor"*numeric*) ok "D4 no Stage 3 sign-off yet: owed, FAIL names the group" ;; *) bad "D4" "$G" ;; esac
P="$(mk d5 x1-nobar "$FX/register-x1-nobar.rows.md")"; G="$(s3 "$P")"
case "$G" in *FAIL*"status-colours"*) ok "D5 x1's own Stage 3 row (2026-12-16): owed, FAIL" ;; *) bad "D5" "$G" ;; esac
P="$(mk d6 x1-nobar "$FX/register-purchase-requests.rows.md")"; G="$(s3 "$P")"
case "$G" in *"below the floor"*) bad "D6" "$G" ;; *) ok "D6 signed off 2026-12-09 (purchase-requests' row): not owed" ;; esac
git -C "$P" init -q && git -C "$P" add -A && git -C "$P" commit -qm stage3
sed -i.bak 's/--/--x-/' "$P/design/ds.css"; rm -f "$P/design/ds.css.bak"; git -C "$P" commit -qam "Stage 5: token edit"; G="$(s3 "$P")"
case "$G" in *"below the floor"*) bad "D7" "$G" ;; *) ok "D7 a Stage 5 token edit (committed today) does not make it owed" ;; esac
P="$(mk d8 x4-lean2)"; printf '\nWaived artifact ds-floor: design system supplied by the client, frozen\n' >> "$P/PROJECT.md"; G="$(s3 "$P")"
case "$G" in *"below the floor"*) bad "D8 waiver" "$G" ;; *) ok "D8 --waive artifact/ds-floor excuses it" ;; esac
P="$(mk d9 purchase-requests)"; G="$(s3 "$P")"
case "$G" in *"below the floor"*) bad "D9" "$G" ;; *) ok "D9 a design system that meets the floor passes it" ;; esac

echo
echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
