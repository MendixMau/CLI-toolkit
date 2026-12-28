#!/usr/bin/env bash
# Usage: bash tests/wave2/test-gate-lint.sh [toolkit-root]
# project-bin/mendix-gate.sh lint, on both layouts, against a captured 0.9.0-beta output (fixtures/cli-0.9/check-lint.txt)
# and captured 0.0.7-beta output in both of its forms, its own report and mx's lines (fixtures/cli-0.0.7/CAPTURE.md).
# The stand-in drops the best-practice block when it is given --gnu, as the real CLI does. Offline, ~3 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/cli-0.9"; FX7="${FX%/*}/cli-0.0.7"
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
    case " $* " in *" --help "*) [ "${CL_OLD:-0}" = 1 ] || printf "  -b, --best-practice\n  --enable-security-recommendations\n"; exit 0 ;; esac
    [ -z "${CL_ARGS:-}" ] || echo "$*" > "$CL_ARGS"
    case "${CL_MODE:-ok}" in
      unknown) cat "$CL_FX/check-lint-unknown.txt"; exit 0 ;;
      nosum) echo "some other report"; exit 0 ;;
      locked) echo "error: The app could not be opened" >&2; exit 7 ;;
      error) sed 's/^warning CW7665/error CE7665/' "$CL_FX/check-lint.txt"; exit 1 ;;
    esac
    case " $* " in *" --gnu "*) grep -v MXP "$CL_FX/check-lint.txt" ;; *) cat "$CL_FX/check-lint.txt" ;; esac ;;
  *) exit 2 ;;
esac
STUB
mkdir "$WORK/7"; cat > "$WORK/7/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX7/help.txt" ;;
  "--version "*) cat "$CL_FX7/version.txt" ;;
  "check --help") cat "$CL_FX7/check-help.txt" ;;
  "check "*) cat "$CL_FX7/$CL_OUT" ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$WORK/mendix-linux" "$WORK/7/mendix-linux"
printf '#!/bin/sh\necho "$*" > "$MX_ARGS"; echo "${MX_ERR:-}" >&2; cat "$MX_OUT"; exit 1\n' > "$WORK/mxcli"; chmod +x "$WORK/mxcli"
export MXCLI=/none MX_ARGS="$WORK/mxargs"
G() { env -u MENDIX_ENGINE -u MENDIX_METAMODEL MENDIX_BIN="$WORK/mendix-linux" CL_FX="$FX" "${E[@]}" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }
G7() { o=$1; shift; env -u MENDIX_ENGINE -u MENDIX_METAMODEL MENDIX_BIN="$WORK/7/mendix-linux" CL_FX7="$FX7" CL_OUT="$o" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }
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
  for f in check-lint.txt check-lint-legacy.txt; do
    out="$(G7 $f lint Orders)"; rc=$?
    [ $rc = 0 ] && grep -q '2 warnings.*5 recommendations' <<<"$out" && grep -qE '^ *2 warning CW0094' <<<"$out" && grep -qE '^ *3 info MXS001' <<<"$out" \
      && ok "L9[$lay] 0.0.7 $f: exit 0, counted per code" || bad "L9[$lay] 0.0.7 $f (rc $rc)" "$out"
  done
  out="$(G7 check-lint-legacy-clean.txt lint Catalog)"; rc=$?; [ $rc = 0 ] && grep -q 'GATE lint Catalog: .*0 errors, 0 warnings' <<<"$out" && ok "L10[$lay] 0.0.7 mx lines, a clean module: exit 0" || bad "L10[$lay] (rc $rc)" "$out"
  E=(A=1); out="$(G lint Order)"; rc=$?; [ $rc = 2 ] && grep -q 'no module named Order ' <<<"$out" && ok "L11[$lay] Order when only Orders exists: exit 2" || bad "L11[$lay] (rc $rc)" "$out"
  printf 'Order\0' > "$WORK/p/$lay/mprcontents/b.mxunit"  # an entity or variable named Order
  E=(CL_MODE=unknown); out="$(G lint Order)"; rc=$?; [ $rc = 2 ] && grep -q 'no module of that name' <<<"$out" && ok "L12[$lay] a name that is no module: the CLI's warning is exit 2" || bad "L12[$lay] (rc $rc)" "$out"
  E=(CL_MODE=nosum); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q 'some other report' <<<"$out" && grep -q SKIP <<<"$out" && ok "L13[$lay] no known summary: the report and SKIP, exit 0" || bad "L13[$lay] (rc $rc)" "$out"
  E=(A=1); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q '^extra rules: SKIP (optional: mxcli' <<<"$out" && ok "L15[$lay] no mxcli: SKIP, exit 0" || bad "L15[$lay] (rc $rc)" "$out"
  E=(MXCLI="$WORK/mxcli" MX_OUT="$FX/mxcli-extra-rules.txt"); cp "$TK"/project-bin/lint-*.star "$WORK/p/bin/" 2>/dev/null; out="$(G lint Orders)"; rc=$?
  [ $rc = 0 ] && grep -q '^extra rules (mxcli): 7 issues: 1 errors' <<<"$out" && [ "$(grep -cE '^   [12] (CONV020|ERR001|MPR018|SEC008|SEC011)$' <<<"$out")" = 5 ] && grep -q 'SUB_Lost' "$WORK/p/docs/progress/lint-Orders.txt" \
    && ok "L16[$lay] five rules counted, in the report, lint's exit code unchanged" || bad "L16[$lay] (rc $rc)" "$out"
  grep -qE -- '-m Orders' "$WORK/mxargs" && ! grep -qF -- "$WORK/p/" "$WORK/mxargs" && ok "L17[$lay] mxcli gets a copy, never the project" || bad "L17[$lay]" "$(cat "$WORK/mxargs")"
  E=(MXCLI="$WORK/mxcli" MX_OUT=/dev/null MX_ERR="Error: unknown rule id(s): MPR018"); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q 'COULD NOT RUN, nothing was checked' <<<"$out" && grep -q 'unknown rule' <<<"$out" && ok "L18[$lay] an older mxcli: COULD NOT RUN, not clean" || bad "L18[$lay] (rc $rc)" "$out"
  rm -f "$WORK/p/bin/"lint-*.star
  E=(CL_ARGS="$WORK/args"); G lint Orders >/dev/null; grep -q -- '--enable-security-recommendations' "$WORK/args" && ok "L14[$lay] the MXS findings are switched on" || bad "L14[$lay]" "$(cat "$WORK/args")"
done
echo "test-gate-lint: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
