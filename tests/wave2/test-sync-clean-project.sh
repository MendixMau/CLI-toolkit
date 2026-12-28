#!/usr/bin/env bash
# test-sync-clean-project.sh: sync-project.sh on a project that owes nothing says so, and one without PROJECT.md is
# told so instead of ending without a word.
#   C1 a project init has just made: no warning, --strict exits 0. Before: "Toolkit has no lint-rules/ ... NOT fully in
#      sync. Resolve them above" on every run of every project, with nothing to resolve, and --strict always exit 3
#   C2 no PROJECT.md: the run reaches its last line and does the rest of its work. Before: exit 2, no output, nothing synced
# (cases T0 and T9 of the older kit's test-bug12-sync.sh; its other cases need exec.sh and restore-mpr.sh, cut here)
#
# Usage: bash tests/wave2/test-sync-clean-project.sh [path-to-sync-project.sh]
set -uo pipefail
SYNC="${1:-$(cd "$(dirname "$0")/../.." && pwd)/bin/sync-project.sh}"
TK="$(cd "$(dirname "$SYNC")/.." && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/clean-sync.XXXXXX")" || exit 2; trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_SYNC_SKIP_CLONE_CHECK=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n%s\n' "$1" "${2:-}"; }
for l in . app; do
  P="$WORK/$l-p"; [ "$l" = . ] && P="$WORK/single"; mkdir -p "$P/$l"; : > "$P/$l/App.mpr"
  bash "$TK/bin/init-project.sh" "$P" --no-toolchain >/dev/null 2>&1 </dev/null
  [ -f "$P/PROJECT.md" ] || { echo "FIXTURE ERROR: init made no PROJECT.md"; exit 2; }
  bash "$SYNC" "$P" >/dev/null 2>&1 </dev/null
  OUT="$(bash "$SYNC" "$P" --strict 2>&1 </dev/null)"; RC=$?
  [ "$RC" = 0 ] && ok "C1 [$l] --strict exits 0" || bad "C1 [$l] --strict exits $RC" "$(grep -A2 '⚠️' <<<"$OUT")"
  grep -q 'NOT fully in sync' <<<"$OUT" && bad "C1 [$l] told to resolve a warning" "$OUT" || ok "C1 [$l] no warning to resolve"
  mv "$P/PROJECT.md" "$WORK/reg"; rm -f "$P/bin/wait-for.sh"
  OUT="$(bash "$SYNC" "$P" 2>&1 </dev/null)"; RC=$?
  [ "$RC" = 0 ] && [ -n "$OUT" ] && ok "C2 [$l] no PROJECT.md: exit 0 with a report" || bad "C2 [$l] exit $RC, $(wc -l <<<"$OUT") line(s)" "$OUT"
  [ -f "$P/bin/wait-for.sh" ] && ok "C2 [$l] and the missing script is installed" || bad "C2 [$l] nothing was synced"
done
echo "passed $PASS, failed $FAIL"; [ "$FAIL" = 0 ]
