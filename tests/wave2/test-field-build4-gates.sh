#!/usr/bin/env bash
# Usage: bash test-field-build4-gates.sh [path-to-gate-check.sh]
#
# Skeleton finding of field run build4 (greenfield "Room booking", Mendix CLI 11.16.1, 2026-11-28), replayed on the
# files that run captured (fixtures/field-build4/: skeleton-proof.md verbatim; PROJECT.md, the run's register with the
# two local-path lines replaced by <toolkit-path>/<engine-path>). On the 11.16.1 kit the captured "6 of 7 skeleton steps
# proven" PASSed; on this kit _ob_negative_verdict already reads it as INCOMPLETE, and "0 of 0" was the gap left.
#   B4-1  6 of 7 is not discharged (INCOMPLETE); 7 of 7 and 9 of 9 pass; 0 of 0 FAILs; 6/7 (slash form) not discharged
set -uo pipefail
SUT="${1:-}"
[ -z "$SUT" ] && SUT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
CAP="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/field-build4"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && echo "         got: $2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/field-build4.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

d="$WORK/sk"
mkdir -p "$d/docs" "$d/architecture/modules/Rooms" "$d/architecture/modules/Bookings"
cp "$CAP/PROJECT.md" "$d/PROJECT.md"
cp "$CAP/skeleton-proof.md" "$d/docs/skeleton-proof.md"
ob() { bash "$SUT" --no-html "$d" 5 2>&1 | grep "^Obligation skeleton "; }
first() { printf '%s\n' "$1" | head -1; }

echo "== B4-1: skeleton proof must prove every step =="
l="$(ob)"
case "$(first "$l")" in *PASS*) bad "the captured '6 of 7 skeleton steps proven' must not PASS" "$l" ;;
  *) case "$l" in *"INCOMPLETE: project(6 of 7 rows)"*) ok "the captured '6 of 7 skeleton steps proven' is INCOMPLETE (PASSed on the 11.16.1 kit)" ;;
       *) bad "6 of 7: no INCOMPLETE line" "$l" ;; esac ;; esac
sed -i.bak '1s/^6 of 7/7 of 7/' "$d/docs/skeleton-proof.md"
l="$(ob)"; case "$(first "$l")" in *PASS*) ok "'7 of 7 skeleton steps proven' passes" ;; *) bad "7 of 7" "$l" ;; esac
sed -i.bak '1s/^7 of 7/9 of 9/' "$d/docs/skeleton-proof.md"
l="$(ob)"; case "$(first "$l")" in *PASS*) ok "'N of N' with N = 9 passes" ;; *) bad "9 of 9" "$l" ;; esac
sed -i.bak '1s/^9 of 9/0 of 0/' "$d/docs/skeleton-proof.md"
l="$(ob)"; case "$(first "$l")" in *FAIL*'counts 0 skeleton steps'*) ok "'0 of 0' FAILs (passed as N = M before)" ;; *) bad "0 of 0" "$l" ;; esac
sed -i.bak '1s/^0 of 0 skeleton steps proven/6\/7 skeleton steps proven/' "$d/docs/skeleton-proof.md"
l="$(ob)"; case "$(first "$l")" in *PASS*) bad "'6/7' must not PASS" "$l" ;; *) ok "'6/7' (slash form) is not discharged" ;; esac

echo ""
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
