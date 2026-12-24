#!/usr/bin/env bash
# Usage: bash tests/wave2/test-gate-lint.sh [toolkit-root]
# project-bin/mendix-gate.sh lint, on both layouts, against a captured 0.9.0-beta output (fixtures/cli-0.9/check-lint.txt).
# The stand-in drops the best-practice block when it is given --gnu, as the real CLI does. Offline, ~2 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/cli-0.9"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/lint.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/         /'; }
cat > "$WORK/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX/help.txt" ;;
  "--version "*) cat "$CL_FX/version.txt" ;;
  "app check")
    case " $* " in *" --help "*) [ "${CL_OLD:-0}" = 1 ] || echo "  -b, --best-practice"; exit 0 ;; esac
    case "${CL_MODE:-ok}" in
      locked) echo "error: The app could not be opened" >&2; exit 7 ;;
      error) sed 's/^warning CW7665/error CE7665/' "$CL_FX/check-lint.txt"; exit 1 ;;
    esac
    case " $* " in *" --gnu "*) grep -v MXP "$CL_FX/check-lint.txt" ;; *) cat "$CL_FX/check-lint.txt" ;; esac ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$WORK/mendix-linux"
G() { env -u MENDIX_ENGINE -u MENDIX_METAMODEL MENDIX_BIN="$WORK/mendix-linux" CL_FX="$FX" "${E[@]}" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }
for lay in . app; do
  rm -rf "$WORK/p"; mkdir -p "$WORK/p/bin" "$WORK/p/$lay/mprcontents"
  for f in mendix-gate.sh mendix-bin.sh mendix-java.sh; do cp "$TK/project-bin/$f" "$WORK/p/bin/"; done
  : > "$WORK/p/$lay/App.mpr"; printf 'Orders\0Catalog\0' > "$WORK/p/$lay/mprcontents/a.mxunit"
  E=(A=1); out="$(G lint Orders Catalog)"; rc=$?
  [ $rc = 0 ] && grep -qE '^ *3 info MXP006' <<<"$out" && grep -qE '^ *8 warning CW0094' <<<"$out" \
    && ok "L1[$lay] findings: exit 0, counted per code, best practices included" || bad "L1[$lay] (rc $rc)" "$out"
  [ "$(grep -c MXP006 "$WORK/p/docs/progress/lint-Orders+Catalog.txt")" -ge 3 ] && ok "L2[$lay] every finding is in the report file" || bad "L2[$lay]"
  [ "$(grep -c . "$WORK/p/docs/progress/GATE-LOG.tsv")" = 1 ] && ok "L3[$lay] no GATE-LOG row (header only)" || bad "L3[$lay]" "$(cat "$WORK/p/docs/progress/GATE-LOG.tsv")"
  out="$(G lint Nope)"; rc=$?; [ $rc = 2 ] && grep -q 'no module named Nope' <<<"$out" && ok "L4[$lay] unknown module: exit 2, not clean" || bad "L4[$lay] (rc $rc)" "$out"
  out="$(G lint)"; rc=$?; [ $rc = 2 ] && ok "L5[$lay] no module: usage" || bad "L5[$lay] (rc $rc)" "$out"
  E=(CL_MODE=error); out="$(G lint Orders)"; rc=$?; [ $rc = 1 ] && grep -q 'error CE7665' <<<"$out" && ok "L6[$lay] an error: exit 1" || bad "L6[$lay] (rc $rc)" "$out"
  E=(CL_MODE=locked); out="$(G lint Orders)"; rc=$?; [ $rc = 2 ] && grep -q 'COULD NOT RUN' <<<"$out" && ok "L7[$lay] the CLI fails: COULD NOT RUN" || bad "L7[$lay] (rc $rc)" "$out"
  E=(CL_OLD=1); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q 'SKIP' <<<"$out" && ok "L8[$lay] a CLI without --best-practice: SKIP" || bad "L8[$lay] (rc $rc)" "$out"
done
echo "test-gate-lint: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
