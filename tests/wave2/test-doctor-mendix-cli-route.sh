#!/usr/bin/env bash
# test-doctor-mendix-cli-route.sh — doctor.sh on a Mendix CLI project: the JDK is part of the verdict and of --install,
# and the mxcli route's sections stay quiet.
#
#   usage: bash tests/wave2/test-doctor-mendix-cli-route.sh bin/doctor.sh
#
# Tester run 2026-12-22 (docs/tester-runs/2026-12-22.md on branch tester-run-2026-12-22): F-02, `doctor.sh --install`
# planned MxBuild and agent setup but not the missing JDK 25, which was one WARN under a "Ready" verdict and led to
# init stopping halfway (F-01); F-03, on the finished, building project doctor warned "mxbuild not found", "exec.sh
# mxbuild gate WILL BE SKIPPED", "no mxcli in the project root" and exited 1 under "Ready".
# The CLI is a stand-in: --version prints the 0.9.0-beta line, `toolchain list` the 11.18 row of a real 0.9.0-beta
# `mendix toolchain list` (captured 2026-12-22; its path shortened), `agents setup --dry-run` exits 0. The JDK is a fake
# under MXTK_JVM_DIR; a fake Java 21 is first on PATH. --install fetches a local tarball (MXTK_JDK_URL=file://...).
set -u
DOCTOR="${1:?usage: $0 bin/doctor.sh}"
DOCTOR="$(cd "$(dirname "$DOCTOR")" && pwd)/$(basename "$DOCTOR")"
T="$(mktemp -d "${TMPDIR:-/tmp}/mxtk-doctor-mc.XXXXXX")"; trap 'rm -rf "$T"' EXIT
export MXTK_LEAKGUARD_DENYFILE="$T/deny" MXTK_NO_GUIDE=1 MXTK_DOCTOR_SKIP_DOCKER=1
PASS=0; FAIL=0
ok()   { PASS=$((PASS + 1)); echo "  ok    $*"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL  $*"; }
has()  { grep -qF -- "$2" "$1"; }

mkdir -p "$T/cli" "$T/j21/bin" "$T/jvm/jdk-25/bin" "$T/nojvm" "$T/p/app" "$T/p/bin" "$T/pkg/jdk-25.0.1/bin"
cat > "$T/cli/mendix" <<'EOS'
#!/bin/sh
case "$1 ${2:-}" in
  "--version "*) echo "Mendix CLI 0.9.0-beta (2026-12-16, 6d45dc98dcaf)" ;;
  "toolchain list") echo "ok      11.18  Mendix 11.18.0   at ~/.local/share/mendix-cli/toolchain/11.18.0, from ~/.local/share/mendix-cli/toolchains.txt" ;;
  "agents setup") exit 0 ;;
  *) exit 2 ;;
esac
EOS
printf '#!/bin/sh\necho "openjdk version \\"21.0.9\\" 2025-10-21" >&2\n' > "$T/j21/bin/java"
printf '#!/bin/sh\necho "openjdk version \\"25.0.1\\" 2025-10-21" >&2\n' > "$T/jvm/jdk-25/bin/java"
cp "$T/jvm/jdk-25/bin/java" "$T/pkg/jdk-25.0.1/bin/java"
chmod +x "$T/cli/mendix" "$T/j21/bin/java" "$T/jvm/jdk-25/bin/java" "$T/pkg/jdk-25.0.1/bin/java"
tar -czf "$T/jdk.tgz" -C "$T/pkg" jdk-25.0.1
{ sha256sum "$T/jdk.tgz" 2>/dev/null || shasum -a 256 "$T/jdk.tgz"; } | cut -d' ' -f1 > "$T/jdk.tgz.sha256"
: > "$T/p/app/Kit.mpr"; : > "$T/p/bin/mendix-gate.sh"; : > "$T/p/CLAUDE.local.md"

run() {  # run <home> <jvm dir> [doctor args...] -> output file (exit code in <file>.rc)
  h="$1"; j="$2"; shift 2; o="$T/out.$RANDOM"; mkdir -p "$h"
  env -u JAVA_HOME -u MENDIX_JAVA_HOME -u JAVA_HOME_25_X64 -u JAVA_HOME_21_X64 HOME="$h" MXTK_JVM_DIR="$j" \
    MXTK_JAVA_HOME_BIN=/nonexistent MXTK_PLATFORM=linux MENDIX_BIN="$T/cli/mendix" MXTK_JDK_URL="file://$T/jdk.tgz" \
    PATH="$T/j21/bin:$PATH" bash "$DOCTOR" "$@" "$T/p" < /dev/null > "$o" 2>&1
  echo $? > "$o.rc"; echo "$o"
}

echo "doctor on a Mendix CLI project — $DOCTOR"

# 1. no JDK 25: a FAIL, not "Ready", exit 2, with the fix
O="$(run "$T/h1" "$T/nojvm")"
has "$O" "FAIL  no JDK 25" && ok "no JDK: FAIL line" || fail "no JDK: no FAIL line"
has "$O" "Ready." && fail "no JDK: verdict still Ready" || ok "no JDK: verdict is not Ready"
[ "$(cat "$O.rc")" = 2 ] && ok "no JDK: exit 2" || fail "no JDK: exit $(cat "$O.rc")"
has "$O" "bin/doctor.sh --install" && ok "no JDK: names doctor --install" || fail "no JDK: fix not named"

# 2. --install without a terminal or --yes: the plan lists the JDK, nothing is downloaded, still not Ready
O="$(run "$T/h2" "$T/nojvm" --install)"
has "$O" "1. JDK 25 (~210 MB download" && ok "--install: the plan's first step is the JDK" || fail "--install: no JDK step in the plan"
[ ! -e "$T/h2/.local/share/jdk25" ] && ok "--install, no --yes: nothing unpacked" || fail "--install, no --yes: a JDK was unpacked"
has "$O" "Ready." && fail "--install, declined: verdict Ready" || ok "--install, declined: verdict not Ready"

# 3. --install --yes: the JDK (sha256-checked) into ~/.local/share/jdk25, then Ready
O="$(run "$T/h3" "$T/nojvm" --install --yes)"
[ -x "$T/h3/.local/share/jdk25/bin/java" ] && has "$O" "JDK 25 installed:" && ok "--install --yes: JDK unpacked into ~/.local/share/jdk25" || fail "--install --yes: JDK not installed"
has "$O" "  Ready." && [ "$(cat "$O.rc")" = 0 ] && ok "--install --yes: Ready, exit 0" || fail "--install --yes: verdict/exit ($(cat "$O.rc"))"

# 4. a wrong sha256: nothing unpacked, a FAIL
echo 0000000000000000000000000000000000000000000000000000000000000000 > "$T/jdk.tgz.sha256"
O="$(run "$T/h4" "$T/nojvm" --install --yes)"
[ ! -e "$T/h4/.local/share/jdk25/bin/java" ] && has "$O" "does not match" && ok "bad sha256: refused, nothing unpacked" || fail "bad sha256: not refused"

# 5. a working project (JDK 25, MxBuild listed): none of the mxcli route's warnings, Ready, exit 0
O="$(run "$T/h5" "$T/jvm")"
for w in "mxbuild not found" "WILL BE SKIPPED" "no mxcli in the project root" "no Studio Pro install" "sqlite3 is missing" "safe-wrapper entries"; do
  has "$O" "$w" && fail "working project: still says '$w'" || ok "working project: no '$w'"
done
has "$O" "JDK 25 found" && ok "working project: JDK 25 found" || fail "working project: JDK line missing"
has "$O" "  Ready." && [ "$(cat "$O.rc")" = 0 ] && ok "working project: Ready, exit 0" || fail "working project: verdict/exit ($(cat "$O.rc"))"

echo "--- $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
