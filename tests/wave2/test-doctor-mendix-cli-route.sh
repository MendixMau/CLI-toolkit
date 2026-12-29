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
set -u; KEEP=${KEEP:-}
DOCTOR="${1:?usage: $0 bin/doctor.sh}"
DOCTOR="$(cd "$(dirname "$DOCTOR")" && pwd)/$(basename "$DOCTOR")"
T="$(mktemp -d "${TMPDIR:-/tmp}/mxtk-doctor-mc.XXXXXX")"; [ -n "$KEEP" ] || trap 'rm -rf "$T"' EXIT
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
  "toolchain list") if [ "${STUB_TC:-}" = none ]; then echo "warning 11.18  none             Studio Pro doesn't run on this system; run mendix toolchain find, mendix toolchain download 11.18.0 or mendix toolchain set <path>."
                    else echo "ok      11.18  Mendix 11.18.0   at ~/.local/share/mendix-cli/toolchain/11.18.0, from ~/.local/share/mendix-cli/toolchains.txt"; fi ;;
  "toolchain download") echo "${3:-}" >> "$0.downloads"; exit 0 ;;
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
    MXTK_JAVA_HOME_BIN=/nonexistent MXTK_PLATFORM="${PLAT:-linux}" MENDIX_BIN="${MB-$T/cli/mendix}" MXTK_JDK_URL="file://$T/jdk.tgz" \
    PATH="${PATH_PRE:+$PATH_PRE:}${J21:-$T/j21/bin}:$PATH" bash "$DOCTOR" "$@" "${PROJ:-$T/p}" < /dev/null > "$o" 2>&1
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
has "$O" "export JAVA_HOME=\"$T/h3/.local/share/jdk25\"" && ok "--install --yes: prints the JAVA_HOME line a hand-typed mendix app run needs" || fail "--install --yes: no export JAVA_HOME line"
# 3b. MxBuild missing, then downloaded in the same run: its WARN no longer counts in the verdict
O="$(STUB_TC=none run "$T/h3b" "$T/jvm" --install --yes)"
[ "$(cat "$T/cli/mendix.downloads" 2>/dev/null)" = 11.18.0 ] && has "$O" "MxBuild 11.18.0 downloaded" && ok "MxBuild: --install downloads it" || fail "MxBuild: not downloaded"
grep -qx '  Ready\.' "$O" && ok "MxBuild just installed: Ready, no leftover warning count" || fail "MxBuild just installed: $(grep 'Ready' "$O")"
O="$(STUB_TC=none run "$T/h3c" "$T/jvm")"
has "$O" "Ready. 1 warning(s)" && ok "MxBuild missing and not installed: still 1 warning" || fail "MxBuild missing: $(grep 'Ready' "$O")"

# 3c. an older CLI in ~/Mendix/engine/mendix-cli (or MENDIX_BIN) wins over the one --install puts in ~/.local/bin: the
# warning about it stays. Control: the install replaces the CLI the scripts use, and nothing is left to warn about.
oldcli() { mkdir -p "$(dirname "$1")"; printf '#!/bin/sh\n[ "$1" = --version ] && { echo "Mendix CLI 0.0.7-beta (2026-11-02, 0123456789ab)"; exit 0; }\nexit 2\n' > "$1"; chmod +x "$1"; }
printf 'mkdir -p "$HOME/.local/bin"; cp "%s/cli/mendix" "$HOME/.local/bin/mendix"\n' "$T" > "$T/inst.sh"
printf 'cp "%s/cli/mendix" "$HOME/Mendix/engine/mendix-cli/mendix"\n' "$T" > "$T/inst2.sh"
export MENDIX_CLI_INSTALL_URL="file://$T/inst.sh"
oldcli "$T/h3d/Mendix/engine/mendix-cli/mendix"; O="$(MB= run "$T/h3d" "$T/jvm" --install --yes)"
has "$O" "Mendix/engine/mendix-cli/mendix (engine-dir) still wins" && has "$O" "Ready. 1 warning(s)" && ok "older CLI in the engine folder: warning kept, says it still wins" || fail "older CLI, engine folder: $(grep 'Ready\|wins\|installed' "$O")"
oldcli "$T/oldbin/mendix"; O="$(MB="$T/oldbin/mendix" run "$T/h3e" "$T/jvm" --install --yes)"
has "$O" "(MENDIX_BIN) still wins" && has "$O" "Ready. 1 warning(s)" && ok "older CLI in MENDIX_BIN: warning kept, says it still wins" || fail "older CLI, MENDIX_BIN: $(grep 'Ready\|wins\|installed' "$O")"
export MENDIX_CLI_INSTALL_URL="file://$T/inst2.sh"
oldcli "$T/h3f/Mendix/engine/mendix-cli/mendix"; O="$(MB= run "$T/h3f" "$T/jvm" --install --yes)"
has "$O" "Mendix CLI installed:" && grep -qx '  Ready\.' "$O" && ok "control: the CLI in use is now the pinned one: Ready" || fail "control: $(grep 'Ready\|wins\|installed' "$O")"
unset MENDIX_CLI_INSTALL_URL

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

# 6. an 11.12 app (Java 21): no download offered (Oracle's "latest" has no 21), the by-hand line instead
mkdir -p "$T/p21/app" "$T/p21/bin"; : > "$T/p21/bin/mendix-gate.sh"; : > "$T/p21/CLAUDE.local.md"
. "$(dirname "$DOCTOR")/lib/portable.sh"; require_py
"$PY" -c "import sqlite3,sys; c=sqlite3.connect(sys.argv[1]); c.execute('create table _MetaData (_ProductVersion text)'); c.execute(\"insert into _MetaData values ('11.12.9')\"); c.commit()" "$T/p21/app/Old.mpr"
mkdir -p "$T/j17/bin"; printf '#!/bin/sh\necho "openjdk version \\"17.0.9\\" 2023-10-17" >&2\n' > "$T/j17/bin/java"; chmod +x "$T/j17/bin/java"  # shadows a host java 21
O="$(J21="$T/j17/bin" PROJ="$T/p21" run "$T/h6" "$T/nojvm" --install)"
has "$O" "FAIL  no JDK 21" && has "$O" "apt-get install openjdk-21-jdk-headless" && ok "JDK 21 app: FAIL with the by-hand apt line" || fail "JDK 21 app: no FAIL/apt line"
has "$O" "JDK 21 (~210 MB" && fail "JDK 21 app: still offers the download" || ok "JDK 21 app: no download in the plan"
has "$O" "NFTC" && fail "JDK 21 app: NFTC note shown" || ok "JDK 21 app: no NFTC note"

# 7. a tarball that does not unpack (sha256 matches): FAIL, no jdk25 and no partial folder; a retry with a good one works
echo "not a tarball" > "$T/bad.tgz"; { sha256sum "$T/bad.tgz" 2>/dev/null || shasum -a 256 "$T/bad.tgz"; } | cut -d' ' -f1 > "$T/bad.tgz.sha256"
cp "$T/jdk.tgz" "$T/jdk.tgz.good"
cp "$T/bad.tgz" "$T/jdk.tgz"; cp "$T/bad.tgz.sha256" "$T/jdk.tgz.sha256"
O="$(run "$T/h8" "$T/nojvm" --install --yes)"
[ ! -e "$T/h8/.local/share/jdk25" ] && [ ! -e "$T/h8/.local/share/jdk25.partial" ] && has "$O" "unpacking the JDK" && ok "broken tarball: FAIL, no jdk25 and no partial folder left" || fail "broken tarball: a folder was left"
cp "$T/jdk.tgz.good" "$T/jdk.tgz"; { sha256sum "$T/jdk.tgz" 2>/dev/null || shasum -a 256 "$T/jdk.tgz"; } | cut -d' ' -f1 > "$T/jdk.tgz.sha256"
O="$(run "$T/h8" "$T/nojvm" --install --yes)"
[ -x "$T/h8/.local/share/jdk25/bin/java" ] && ok "broken tarball: the next --install retries and installs" || fail "broken tarball: retry did not install"

# 8. macOS, no Studio Pro (toolchain none): one WARN that says a Mac needs Studio Pro 11.18. Not the container mode, whose image
# and engine are 11.16.1: only an 11.16 app is sent there
mkdir -p "$T/mac"; printf '#!/bin/sh\ncase "$1" in -m) echo arm64 ;; *) echo Darwin ;; esac\n' > "$T/mac/uname"; printf '#!/bin/sh\nexit 1\n' > "$T/mac/docker"; chmod +x "$T/mac/uname" "$T/mac/docker"
O="$(MXTK_DOCTOR_SKIP_DOCKER=0 PLAT=macos STUB_TC=none PATH_PRE="$T/mac" run "$T/h9" "$T/jvm")"
has "$O" "a Mac needs Studio Pro 11.18 to build" && ok "macOS, no Studio Pro: WARN says Studio Pro 11.18" || fail "macOS: no Studio Pro 11.18 line"
has "$O" "mendix-container.sh" && fail "macOS, 11.18: still sent to the 11.16.1 container mode" || ok "macOS, 11.18: not sent to the 11.16.1 container mode"

# 9. Windows: the CLI downloads MxBuild there too (ham/CI-CROSS-PLATFORM.md), so the check and the plan say the same
mkdir -p "$T/win"; printf '#!/bin/sh\ncase "$1" in -m) echo x86_64 ;; *) echo MINGW64_NT-10.0-26200 ;; esac\n' > "$T/win/uname"; chmod +x "$T/win/uname"
O="$(PLAT=windows STUB_TC=none PATH_PRE="$T/win" run "$T/h10" "$T/jvm" --install)"
grep 'WARN  no MxBuild' "$O" | grep -q 'toolchain download 11.18.0.*or install Studio Pro 11.18' && grep 'MxBuild 11.18.0 (~820 MB' "$O" | grep -q 'Studio Pro 11.18' \
  && ok "Windows: check and plan both name the download and Studio Pro" || fail "Windows: $(grep 'MxBuild' "$O")"

# 10. jq, which the gate needs from Stage 2 on: a PATH with everything but jq
mkdir "$T/nojq"; IFS=:; for d in $PATH; do ln -s "$d"/* "$T/nojq/" 2>/dev/null; done; unset IFS; rm -f "$T/nojq/jq" "$T/nojq/jq.exe"
for pl in "linux|apt-get install jq" "macos|brew install jq" "windows|winget install jqlang.jq"; do
  O="$(PATH="$T/nojq"; PLAT="${pl%%|*}" PATH_PRE="$([ "${pl%%|*}" = linux ] || echo "$T/$([ "${pl%%|*}" = macos ] && echo mac || echo win)")" run "$T/h11" "$T/jvm" --quick)"
  has "$O" "WARN  jq is missing" && has "$O" "${pl#*|}" && ok "no jq (${pl%%|*}): warned, with the install command" || fail "no jq (${pl%%|*}): $(grep -i jq "$O")"
done

# 11. --help is help, not a project folder
for a in --help -h; do
  o="$(bash "$DOCTOR" $a 2>&1)"; rc=$?
  [ $rc = 0 ] && case "$o" in "usage: bin/doctor.sh"*--install*) true ;; *) false ;; esac && ok "$a: usage, exit 0" || fail "$a: rc $rc, $(printf '%s' "$o" | head -2)"
done

echo "--- $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
