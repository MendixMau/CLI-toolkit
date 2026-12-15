#!/usr/bin/env bash
# Usage: bash tests/wave2/test-release-strip.sh [path-to-project-bin/mendix-gate.sh]
#
# The release strip of mendix-gate.sh (`release-strip <app.zip|dir>`, run by every `build release`) on captured package
# configuration (fixtures/release-strip/CAPTURE.md):
#   pr-1117-raw         purchase-requests (11.17, app/), straight from create-portable-package: dev MicroflowConstants
#                       setting, one dev constant override, DTAPMode D in both files, model admin + debugger password
#   pr-1117-stripped    the same build's package after `mendix-gate.sh build release --keep` stripped it (the start
#                       check then PASSed in production mode): the golden result, and the positive control
#   rooster-1112-raw    roostercommissie (11.12) release package: overrides "Integration.ApiKey" = dev-key and
#                       "Core.DemoAccounts" = "true", DTAPMode D (R8b derives a copy whose model default is dev-key)
# No CLI, no Java: the strip is Python 3 over the files.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUT="${1:-$HERE/../../project-bin/mendix-gate.sh}"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
PY=""; for c in python3 python; do "$c" -c 'import sys; sys.exit(sys.version_info[0] != 3)' 2>/dev/null && { PY=$c; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "SKIP: no Python 3"; echo "SCORE: 0/0 nothing to test"; exit 0; }
FX="$HERE/fixtures/release-strip"
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/release-strip.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
S() { sh "$SUT" release-strip "$@" 2>&1; }
D=etc/configurations/Default.conf; SP=etc/StudioPro.conf

echo "R1-R4: raw 11.17 package dir -> exactly what the real release build produced"
cp -R "$FX/pr-1117-raw" "$WORK/pr"; out=$(S "$WORK/pr"); rc=$?
[ $rc = 0 ] && has "$out" "release strip: production-clean" && ok "R1 exit 0, production-clean" || bad "R1 exit $rc" "$out"
cmp -s "$WORK/pr/$D" "$FX/pr-1117-stripped/$D" && cmp -s "$WORK/pr/$SP" "$FX/pr-1117-stripped/$SP" \
  && ok "R2 Default.conf and StudioPro.conf byte-identical to the stripped capture" || bad "R2 differs from the capture" "$(diff "$WORK/pr/$D" "$FX/pr-1117-stripped/$D"; diff "$WORK/pr/$SP" "$FX/pr-1117-stripped/$SP")"
has "$out" "dev MicroflowConstants setting removed" && has "$out" "1 dev constant override(s) removed (FeedbackModule.ClientIdentifier)" \
  && has "$out" "$SP: DTAPMode D -> P; admin password removed; debugger password removed" && ok "R3 each removal reported, by name" || bad "R3 report" "$out"
if has "$out" fixture-dev-admin-pw || has "$out" dev-override-value; then bad "R4 a value was printed" "$out"; else ok "R4 no value printed"; fi
cmp -s "$WORK/pr/etc/constants/defaults.conf" "$FX/pr-1117-raw/etc/constants/defaults.conf" && ok "R5 defaults.conf untouched" || bad "R5 defaults.conf changed"

echo "R6-R8: raw 11.12 package (roostercommissie): demo and API-key overrides"
cp -R "$FX/rooster-1112-raw" "$WORK/ro"; out=$(S "$WORK/ro"); rc=$?
blk=$(sed -n '/^runtime.params.MicroflowConstants {/,/^}/p' "$WORK/ro/$D")
[ $rc = 0 ] && has "$out" "2 dev constant override(s) removed (Integration.ApiKey, Core.DemoAccounts)" \
  && [ "$(printf '%s\n' "$blk" | grep -vc '^ *#\|{$\|^}$')" = 0 ] && ok "R6 both overrides gone, block holds only a comment" || bad "R6" "$out $blk"
! grep -qE 'DTAPMode *= *"?D' "$WORK/ro/$D" "$WORK/ro/$SP" && grep -q '^ *DTAPMode = P$' "$WORK/ro/$SP" \
  && ! grep -qE '(adminUser|debugger)\.password *=' "$WORK/ro/$SP" && ! grep -q 'MicroflowConstants = "' "$WORK/ro/$D" \
  && ok "R7 DTAPMode P, no password lines, no MicroflowConstants setting" || bad "R7" "$(grep -n 'DTAP\|password\|MicroflowConstants' "$WORK/ro/$D" "$WORK/ro/$SP")"
has "$out" "WARN" && bad "R8 a WARN where no removed value remains (the model default of ApiKey is empty)" "$out" || ok "R8 no WARN: no removed value remains in etc/ (the 3-char admin password is below the 6-char floor)"
# Derived from the capture (the one edit): the model default of Integration.ApiKey set to the dev override's value.
cp -R "$FX/rooster-1112-raw" "$WORK/ro2"; sed -i.bak 's/^\(  "Integration.ApiKey" = \)""/\1dev-key/' "$WORK/ro2/etc/constants/defaults.conf"
out=$(S "$WORK/ro2"); rc=$?
[ $rc = 0 ] && has "$out" "release strip WARN: 1 removed dev value(s) still in the package etc/" && ! has "$out" "dev-key" \
  && ok "R8b WARN (not FAIL) when a model default still holds a removed dev value, value not printed" || bad "R8b exit $rc" "$out"

echo "R9-R10: positive control - a production-clean package stays unchanged"
cp -R "$FX/pr-1117-stripped" "$WORK/clean"; out=$(S "$WORK/clean"); rc=$?
[ $rc = 0 ] && cmp -s "$WORK/clean/$D" "$FX/pr-1117-stripped/$D" && cmp -s "$WORK/clean/$SP" "$FX/pr-1117-stripped/$SP" \
  && ok "R9 exit 0, both files byte-identical" || bad "R9 changed a clean package (exit $rc)" "$out"
[ "$(printf '%s\n' "$out" | grep -c 'unchanged (already production-clean)')" = 2 ] && ok "R10 both files reported unchanged" || bad "R10" "$out"

echo "R11: the zip the gate strips (other entries kept as they were)"
"$PY" - "$FX/pr-1117-raw" "$WORK/app.zip" <<'PY'
import os, sys, zipfile
src, z = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(z, 'w', zipfile.ZIP_DEFLATED) as zf:
    for dp, _, fs in os.walk(src):
        for f in fs:
            p = os.path.join(dp, f); zf.write(p, os.path.relpath(p, src).replace(os.sep, '/'))
    zf.writestr('model/model.mdp', b'\x00binary\xff')
PY
out=$(S "$WORK/app.zip"); rc=$?
"$PY" - "$WORK/app.zip" "$FX/pr-1117-stripped" <<'PY' && [ $rc = 0 ] && ok "R11 zip: confs equal the stripped capture, model entry intact" || bad "R11 zip" "$out"
import sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
for n in ('etc/configurations/Default.conf', 'etc/StudioPro.conf'):
    assert z.read(n) == open(sys.argv[2] + '/' + n, 'rb').read(), n
assert z.read('model/model.mdp') == b'\x00binary\xff'
PY

echo "R12-R13: refusals"
mkdir -p "$WORK/empty/etc"; out=$(S "$WORK/empty"); rc=$?
[ $rc = 1 ] && has "$out" "release strip FAIL" && ok "R12 a package without config files FAILs" || bad "R12 exit $rc" "$out"
printf 'not a zip' > "$WORK/x.zip"; out=$(S "$WORK/x.zip"); rc=$?
[ $rc = 1 ] && has "$out" "neither a package zip" && ok "R13 a non-package FAILs" || bad "R13 exit $rc" "$out"

echo "SCORE: $P/$((P+F))"
[ $F = 0 ]
