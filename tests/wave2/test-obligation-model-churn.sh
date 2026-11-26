#!/usr/bin/env bash
# Usage: bash test-obligation-model-churn.sh [path-to-bin/lib/obligation-check.sh]
#
# F-18 (field run build1, Mendix CLI 11.16.1, Linux x64, 2026-11-26): a stamped LOOK went STALE after a commit that
# changed no model. An app start / demo-mode toggle rewrote app/<App>.mpr (the index of the mprcontents layout) and
# the project-settings unit with a fresh object id, 16 bytes, and nothing else. _ob_stale now counts a commit only
# when the model's content changed. The units here are CAPTURED from that run (fixtures/field-build1/mprcontents/):
#   settings-before/after  the project-settings unit before and after the toggle (same content, new $ID)
#   domain-before/after    the domain model before and after row 10c (a real change: a new index)
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/lib/obligation-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
command -v git >/dev/null 2>&1 || { echo "SKIP: git not installed"; echo "SCORE: 0/0 nothing to test"; exit 0; }
. "$(cd "$(dirname "$SUT")" && pwd)/portable.sh"
resolve_py >/dev/null 2>&1 || { echo "SKIP: no Python 3 (the content rule needs it; without it every commit counts, as before)"; echo "SCORE: 0/0 nothing to test"; exit 0; }
. "$SUT"
CAP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build1/mprcontents"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/ob-churn.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
G() { git -C "$R" -c user.name=fixture -c user.email=fixture -c commit.gpgsign=false "$@" >/dev/null 2>&1; }
commit() { G add -A .; G commit -q -m "$1"; }
SET=app/mprcontents/4e/70/4e70063d-53e1-477a-ab92-6b763330c293.mxunit
DOM=app/mprcontents/84/77/84776610-13b2-48cb-a265-d5e984d63129.mxunit

R="$WORK/v2"; mkdir -p "$R/app/mprcontents/4e/70" "$R/app/mprcontents/84/77" "$R/design/ui-reviews" "$R/app/theme-cache/web"
G init -q
printf 'index-1' > "$R/app/App.mpr"; cp "$CAP/settings-before.mxunit" "$R/$SET"; cp "$CAP/domain-before.mxunit" "$R/$DOM"
echo 'a { }' > "$R/app/theme-cache/web/theme.compiled.css"
commit base
BASE="$(git -C "$R" rev-parse --short HEAD)"
REP="$R/design/ui-reviews/ui-review-2026-11-26.html"; printf '<p>1 of 1 pages. VALID AT: %s</p>\n' "$BASE" > "$REP"; commit look

echo "== mprcontents layout =="
printf 'index-2' > "$R/app/App.mpr"; cp "$CAP/settings-after.mxunit" "$R/$SET"; echo 'a { b: c }' > "$R/app/theme-cache/web/theme.compiled.css"
commit "start + demo toggle"
if _ob_stale "$R" "$REP" >/dev/null; then bad "an index rewrite + a settings unit with a new \$ID only made the LOOK stale" "$(_ob_stale "$R" "$REP")"
else ok "index + new-id-only unit + theme-cache commit is not a model change (the field case)"; fi
cp "$CAP/domain-after.mxunit" "$R/$DOM"; commit "row 10c"
s="$(_ob_stale "$R" "$REP")" && [ "${s##*+}" = 1 ] && ok "a real unit change counts: STALE, 1 model commit ($s)" || bad "a real change must count" "$s"
printf 'x' > "$R/app/mprcontents/84/77/new-unit.mxunit"; commit "added unit"
s="$(_ob_stale "$R" "$REP")" && [ "${s##*+}" = 2 ] && ok "an added unit counts (2 model commits)" || bad "an added unit must count" "$s"
mkdir -p "$R/scripts"; echo '(import (scheme base) (mendix))' > "$R/scripts/11-x.scm"; commit "row script"
s="$(_ob_stale "$R" "$REP")" && [ "${s##*+}" = 3 ] && ok "a row script counts (3 model commits)" || bad "a row script must count" "$s"

echo "== single-file layout (no mprcontents/: the .mpr is the model) =="
R="$WORK/v1"; mkdir -p "$R/design/ui-reviews"; G init -q
printf 'model-1' > "$R/App.mpr"; commit base
BASE="$(git -C "$R" rev-parse --short HEAD)"
REP="$R/design/ui-reviews/ui-review-2026-11-26.html"; printf '<p>1 of 1 pages. VALID AT: %s</p>\n' "$BASE" > "$REP"; commit look
printf 'model-2' > "$R/App.mpr"; commit change
s="$(_ob_stale "$R" "$REP")" && [ "${s##*+}" = 1 ] && ok "a .mpr change still counts where there is no mprcontents/" || bad "v1 .mpr change must count" "$s"

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
