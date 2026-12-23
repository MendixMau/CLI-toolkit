#!/usr/bin/env bash
# Usage: bash tests/wave2/test-release-strip.sh [path-to-project-bin/mendix-gate.sh]
#
# The release strip of mendix-gate.sh (`release-strip <app.zip|dir>`, run by every `build release`) on captured package
# configuration (fixtures/release-strip/CAPTURE.md):
#   pr-1117-raw         purchase-requests (11.17, app/), straight from create-portable-package: dev MicroflowConstants
#                       setting, one dev constant override, DTAPMode D in both files, model admin + debugger password
#   pr-1117-stripped    the same build's package after `mendix-gate.sh build release --keep` stripped it (the start
#                       check then PASSed in production mode): the golden result, and the positive control
#   sampleappb-1112-raw    sampleappb (11.12) release package: overrides "Integration.ApiKey" = dev-key and
#                       "Core.DemoAccounts" = "true", DTAPMode D (R8b derives a copy whose model default is dev-key)
#   eb-1118-devsession-raw  EssentialsBank (11.18, CLI 0.9) after run-settings.scm wrote the dev SessionTimeout 60000 and
#                       ClusterManagerActionInterval 10000 custom settings (R19-R21)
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
# R2 compares with a snapshot of this branch's own output (CAPTURE.md); R2b checks the fields without it.
blk=$(sed -n '/^runtime.params.MicroflowConstants {/,/^}/p' "$WORK/pr/$D")
[ "$(grep -c '^ *DTAPMode = P$' "$WORK/pr/$D" "$WORK/pr/$SP" | grep -c ':1$')" = 2 ] && ! grep -qE 'DTAPMode *= *"?D' "$WORK/pr/$D" "$WORK/pr/$SP" \
  && ! grep -qE '(adminUser|debugger)\.password *=' "$WORK/pr/$SP" && ! grep -q 'MicroflowConstants = "' "$WORK/pr/$D" \
  && ! printf '%s\n' "$blk" | grep -q 'ClientIdentifier' && grep -q '^ *DatabaseType = HSQLDB$' "$WORK/pr/$D" \
  && grep -q '^ *HashAlgorithm = "BCRYPT:12"$' "$WORK/pr/$SP" && grep -q 'ClientCertificatePasswords = ""' "$WORK/pr/$SP" \
  && ok "R2b independent: DTAPMode P in both, no password/override/setting left; HSQLDB, HashAlgorithm, empty cert passwords kept" \
  || bad "R2b fields" "$(grep -n 'DTAP\|password\|Constants\|Database' "$WORK/pr/$D" "$WORK/pr/$SP")"
has "$out" "dev MicroflowConstants setting removed" && has "$out" "1 dev constant override(s) removed (FeedbackModule.ClientIdentifier)" \
  && has "$out" "$SP: DTAPMode D -> P; admin password removed; debugger password removed" && ok "R3 each removal reported, by name" || bad "R3 report" "$out"
if has "$out" fixture-dev-admin-pw || has "$out" dev-override-value; then bad "R4 a value was printed" "$out"; else ok "R4 no value printed"; fi
cmp -s "$WORK/pr/etc/constants/defaults.conf" "$FX/pr-1117-raw/etc/constants/defaults.conf" && ok "R5 defaults.conf untouched" || bad "R5 defaults.conf changed"

echo "R6-R8: raw 11.12 package (sampleappb): demo and API-key overrides"
cp -R "$FX/sampleappb-1112-raw" "$WORK/ro"; out=$(S "$WORK/ro"); rc=$?
blk=$(sed -n '/^runtime.params.MicroflowConstants {/,/^}/p' "$WORK/ro/$D")
[ $rc = 0 ] && has "$out" "2 dev constant override(s) removed (Integration.ApiKey, Core.DemoAccounts)" \
  && [ "$(printf '%s\n' "$blk" | grep -vc '^ *#\|{$\|^}$')" = 0 ] && ok "R6 both overrides gone, block holds only a comment" || bad "R6" "$out $blk"
! grep -qE 'DTAPMode *= *"?D' "$WORK/ro/$D" "$WORK/ro/$SP" && grep -q '^ *DTAPMode = P$' "$WORK/ro/$SP" \
  && ! grep -qE '(adminUser|debugger)\.password *=' "$WORK/ro/$SP" && ! grep -q 'MicroflowConstants = "' "$WORK/ro/$D" \
  && ok "R7 DTAPMode P, no password lines, no MicroflowConstants setting" || bad "R7" "$(grep -n 'DTAP\|password\|MicroflowConstants' "$WORK/ro/$D" "$WORK/ro/$SP")"
has "$out" "WARN" && bad "R8 a WARN where no removed value remains (the model default of ApiKey is empty)" "$out" || ok "R8 no WARN: no removed value remains in etc/ (the 3-char admin password is below the 6-char floor)"
# Derived from the capture (the one edit): the model default of Integration.ApiKey set to the dev override's value.
cp -R "$FX/sampleappb-1112-raw" "$WORK/ro2"; sed -i.bak 's/^\(  "Integration.ApiKey" = \)""/\1dev-key/' "$WORK/ro2/etc/constants/defaults.conf"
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

echo "R14-R17: forms the hand-made or other-version configs use (derived from pr-1117-raw by sed, one edit each)"
cp -R "$FX/pr-1117-raw" "$WORK/h1"; sed -i.bak 's/^\(  DTAPMode = D\)$/\1 # dev only/' "$WORK/h1/$D"
out=$(S "$WORK/h1"); rc=$?
[ $rc = 0 ] && grep -q '^  DTAPMode = P # dev only$' "$WORK/h1/$D" && ok "R14 'DTAPMode = D # comment' -> P, comment kept" || bad "R14 exit $rc" "$out $(grep -n DTAP "$WORK/h1/$D")"
cp -R "$FX/pr-1117-raw" "$WORK/h2"; sed -i.bak -e 's/^runtime.params.MicroflowConstants {$/  runtime.params.MicroflowConstants {/' -e 's/^\(  "FeedbackModule.ClientIdentifier" = dev-override-value\)$/  \1/' "$WORK/h2/$D"
out=$(S "$WORK/h2"); rc=$?
[ $rc = 0 ] && ! grep -q dev-override-value "$WORK/h2/$D" && has "$out" "1 dev constant override(s) removed" && ok "R15 an indented override block is emptied" || bad "R15 exit $rc" "$out"
cp -R "$FX/pr-1117-raw" "$WORK/h3"; sed -i.bak 's/^\(    ClientCertificatePasswords = \)""$/\1"fixture-cert-pw-1"/' "$WORK/h3/$SP"
out=$(S "$WORK/h3"); rc=$?
[ $rc = 0 ] && ! grep -q ClientCertificatePasswords "$WORK/h3/$SP" && has "$out" "client certificate passwords removed" && ! has "$out" fixture-cert-pw-1 \
  && ok "R16 a set ClientCertificatePasswords is removed, value not printed" || bad "R16 exit $rc" "$out"
cp -R "$FX/pr-1117-raw" "$WORK/h4"; printf 'runtime.params { DTAPMode = D }\n' >> "$WORK/h4/$D"
out=$(sh "$SUT" release-strip "$WORK/h4" "$WORK/h4.pw" 2>&1); rc=$?
[ $rc = 1 ] && has "$out" "release strip FAIL" && has "$out" "DTAPMode D" && [ ! -e "$WORK/h4.pw" ] \
  && ok "R17 an inline DTAPMode D the strip cannot rewrite FAILs, and no dev-admin-pw file is written" || bad "R17 exit $rc" "$out $(ls "$WORK"/h4.pw 2>&1)"

echo "R18: build release with a strip FAIL leaves no .dev-admin-pw (gate path, CLI stand-in)"
mkdir -p "$WORK/p/bin" "$WORK/p/app/mprcontents" "$WORK/stub" "$WORK/tmp"; : > "$WORK/p/app/App.mpr"
cp "$SUT" "$WORK/p/bin/mendix-gate.sh"; for f in mendix-bin.sh mendix-java.sh; do [ -f "$(dirname "$SUT")/$f" ] && cp "$(dirname "$SUT")/$f" "$WORK/p/bin/"; done
# R17 stripped h4 in place: package a fresh copy of the same input.
cp -R "$FX/pr-1117-raw" "$WORK/h5"; printf 'runtime.params { DTAPMode = D }\n' >> "$WORK/h5/$D"; rm -rf "$WORK/h4"; mv "$WORK/h5" "$WORK/h4"
"$PY" - "$WORK/h4" "$WORK/h4.zip" <<'PY'
import os, sys, zipfile
src, z = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(z, 'w') as zf:
    for dp, _, fs in os.walk(src):
        for f in fs:
            p = os.path.join(dp, f); zf.write(p, os.path.relpath(p, src).replace(os.sep, '/'))
PY
cat > "$WORK/stub/mendix-linux" <<STUB
#!/bin/sh
# create-portable-package <mpr> -o <zip>: copy the prepared package
[ "\$1" = create-portable-package ] && { cp "$WORK/h4.zip" "\$4"; exit 0; }; exit 2
STUB
chmod +x "$WORK/stub/mendix-linux"
out=$(cd "$WORK/p" && TMPDIR="$WORK/tmp" MENDIX_BIN="$WORK/stub/mendix-linux" sh bin/mendix-gate.sh build release 2>&1); rc=$?
left=$(find "$WORK/tmp" -name .dev-admin-pw 2>/dev/null)
[ $rc = 1 ] && has "$out" "release strip FAIL" && ! has "$out" "package start" && [ -z "$left" ] \
  && tail -1 "$WORK/p/docs/progress/GATE-LOG.tsv" | grep -q "release	release-strip	FAIL" \
  && ok "R18 gate FAIL, no start, GATE-LOG release-strip FAIL, no .dev-admin-pw left" || bad "R18 exit $rc" "$out | left: $left"

echo "R19-R21: the dev session settings of run-settings.scm (captured 11.18 package)"
cp -R "$FX/eb-1118-devsession-raw" "$WORK/eb"; out=$(S "$WORK/eb"); rc=$?
[ $rc = 0 ] && has "$out" "dev session setting(s) removed (SessionTimeout 60000, ClusterManagerActionInterval 10000)" \
  && ! grep -qE 'SessionTimeout|ClusterManagerActionInterval' "$WORK/eb/$D" && grep -q '^  DatabaseType = HSQLDB$' "$WORK/eb/$D" \
  && grep -q '^  DTAPMode = P$' "$WORK/eb/$D" && ok "R19 SessionTimeout 60000 and ClusterManagerActionInterval 10000 removed, the rest of the block kept" || bad "R19 exit $rc" "$out"
cp -R "$FX/eb-1118-devsession-raw" "$WORK/eb2"; sed -i.bak 's/SessionTimeout = "60000"/SessionTimeout = "1800000"/' "$WORK/eb2/$D"; rm -f "$WORK/eb2/$D.bak"
out=$(S "$WORK/eb2"); rc=$?
[ $rc = 0 ] && grep -q '^  SessionTimeout = "1800000"$' "$WORK/eb2/$D" && has "$out" "dev session setting(s) removed (ClusterManagerActionInterval 10000)" \
  && ok "R20 a project's own SessionTimeout (1800000) stays; only the dev value goes" || bad "R20 exit $rc" "$out"
cp -R "$FX/eb-1118-devsession-raw" "$WORK/eb3"; printf 'runtime.params.SessionTimeout = 60000\n' >> "$WORK/eb3/$D"
out=$(S "$WORK/eb3"); rc=$?
[ $rc = 0 ] && ! grep -q 'SessionTimeout' "$WORK/eb3/$D" && ok "R21 the dotted unquoted form is removed too" || bad "R21 exit $rc" "$out"

echo "R22-R24: the zip path copies every entry it does not rewrite as its compressed bytes (no re-deflating of the runtime)"
"$PY" - "$FX/pr-1117-raw" "$WORK/raw.zip" <<'PY'
import os, sys, zipfile
class Pipe:  # not seekable: zipfile then writes a data descriptor after each entry, as streaming packagers do
    def __init__(self, f): self.f = f
    def write(self, b): return self.f.write(b)
    def flush(self): self.f.flush()
src = sys.argv[1]; body = b''.join(b'line %d of the runtime\n' % (i * i) for i in range(20000))
with open(sys.argv[2], 'wb') as fh, zipfile.ZipFile(Pipe(fh), 'w', zipfile.ZIP_DEFLATED, compresslevel=1) as zf:
    zf.writestr('lib/runtime/first.jar', body)
    for dp, _, fs in os.walk(src):
        for f in sorted(fs):
            p = os.path.join(dp, f); zf.write(p, os.path.relpath(p, src).replace(os.sep, '/'))
    d = zipfile.ZipInfo('lib/empty/'); d.external_attr = 0o40755 << 16; zf.writestr(d, b'')
    s = zipfile.ZipInfo('bin/start'); s.external_attr = 0o100755 << 16; zf.writestr(s, b'#!/bin/sh\n')  # stored, executable
    zf.writestr('web/caf\u00e9.txt', body[:5000]); zf.writestr('model/last.mdp', body[::-1])
with zipfile.ZipFile(sys.argv[2]) as z: at = [i.header_offset + 7 for i in z.infolist()]; cd = z.start_dir
with open(sys.argv[2], 'r+b') as fh:  # MxBuild sets the UTF-8 name flag (bit 11) on every entry, in both headers
    raw = bytearray(fh.read())
    for _ in range(len(at)):
        assert raw[cd:cd + 4] == b'PK\x01\x02'; at.append(cd + 9)
        cd += 46 + sum(int.from_bytes(raw[cd + k:cd + k + 2], 'little') for k in (28, 30, 32))
    for k in at: raw[k] |= 8
    fh.seek(0); fh.write(raw)
PY
cp "$WORK/raw.zip" "$WORK/raw0.zip"; out=$(S "$WORK/raw.zip"); rc=$?
cat > "$WORK/compare.py" <<'PY'
import struct, sys, zipfile
def packed(path, z, i):
    with open(path, 'rb') as f:
        f.seek(i.header_offset + 26); n, e = struct.unpack('<HH', f.read(4)); f.seek(n + e, 1); return f.read(i.compress_size)
a, b = zipfile.ZipFile(sys.argv[1]), zipfile.ZipFile(sys.argv[2])
assert b.testzip() is None, 'testzip'
assert sorted(a.namelist()) == sorted(b.namelist()), 'names'
for j in b.infolist():
    with open(sys.argv[2], 'rb') as f: f.seek(j.header_offset + 6); assert struct.unpack('<H', f.read(2))[0] == j.flag_bits, 'flags differ ' + j.filename
for i in a.infolist():
    j = b.getinfo(i.filename)
    assert (i.external_attr, i.date_time) == (j.external_attr, j.date_time), 'attributes ' + i.filename
    if not i.filename.startswith('etc/'):
        assert a.read(i) == b.read(j) and packed(sys.argv[1], a, i) == packed(sys.argv[2], b, j), 'recompressed ' + i.filename
for n in ('etc/configurations/Default.conf', 'etc/StudioPro.conf'):
    assert b.read(n) == open(sys.argv[3] + '/' + n, 'rb').read(), n
assert b'fixture-dev-admin-pw' not in open(sys.argv[2], 'rb').read(), 'password bytes left'
PY
err=$("$PY" "$WORK/compare.py" "$WORK/raw0.zip" "$WORK/raw.zip" "$FX/pr-1117-stripped" 2>&1)
[ $rc = 0 ] && [ -z "$err" ] && ok "R22 untouched entries keep their compressed bytes, mode and date; confs stripped; every CRC good" || bad "R22 exit $rc" "$out $err"
if command -v unzip >/dev/null 2>&1; then
  err=$(unzip -tq "$WORK/raw.zip" 2>&1) && ok "R23 unzip reads the result without a warning (UTF-8 flag on every name as MxBuild sets it, data descriptors, UTF-8 name, stored entry)" || bad "R23" "$err"
else echo "  skip - R23 no unzip"; fi
"$PY" - "$WORK/raw0.zip" "$WORK/broken.zip" <<'PY'
import sys, zipfile
raw = bytearray(open(sys.argv[1], 'rb').read())
with zipfile.ZipFile(sys.argv[1]) as z: i = z.getinfo('bin/start')
raw[i.header_offset + 30 + len(i.filename) + 3] ^= 1  # one bit of a stored file: only its CRC can tell
open(sys.argv[2], 'wb').write(raw)
PY
cp "$WORK/broken.zip" "$WORK/broken0.zip"; out=$(S "$WORK/broken.zip"); rc=$?
[ $rc = 1 ] && has "$out" "release strip FAIL: the package is damaged" && ! has "$out" "production-clean (" && cmp -s "$WORK/broken.zip" "$WORK/broken0.zip" && [ ! -e "$WORK/broken.zip.tmp" ] \
  && ok "R24 one flipped bit in a file the strip only copies: FAIL, the package left as it was" || bad "R24 exit $rc" "$out"

echo "SCORE: $P/$((P+F))"
[ $F = 0 ]
