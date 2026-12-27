#!/usr/bin/env bash
# test-sync-edited-common.sh: sync tells a project that edited its bin/_common.sh just that. The notes on old copies of
# the mxcli route are for a project that has bin/exec.sh, and never order an upgrade of exec.sh, which is not here.
#
# Usage: bash tests/wave2/test-sync-edited-common.sh [path-to-sync-project.sh]
set -uo pipefail
SYNC="$(cd "$(dirname "${1:-$(dirname "$0")/../../bin/sync-project.sh}")" && pwd)/sync-project.sh"
ROOT="$(cd "$(dirname "$SYNC")/.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; export HOME="$T/home"; mkdir -p "$HOME"
P="$T/p"; mkdir "$P"; bash "$ROOT/bin/init-project.sh" "$P" > "$T/init" 2>&1 || bad "init failed"
says() { bash "$SYNC" "$P" > "$T/out" 2>&1; grep -q "bin/_common.sh is LOCALLY MODIFIED" "$T/out" || bad "$1: the edit is not reported"; }
echo '# our own line' >> "$P/bin/_common.sh"; says "current"
grep -qE 'predates|exec\.sh' "$T/out" && bad "a current project gets an old-copy note: $(grep -m1 -oE 'predates.{0,60}|.{0,40}exec\.sh' "$T/out")" || ok "current project, one added line: no old-copy note"
echo 'echo old' > "$P/bin/exec.sh"; says "with exec.sh"
grep -q 'predates' "$T/out" && bad "a _common.sh with every marker is called old" || ok "bin/exec.sh present, newest markers: no note"
grep -v mxtk_mx_check_to_mxbuild "$ROOT/project-bin/_common.sh" > "$P/bin/_common.sh"; says "old copy"
grep -q '_common.sh predates the SPEED fixes' "$T/out" && ok "an old copy beside exec.sh is still named" || bad "the old-copy note is gone"
grep -q -- '--upgrade-bin exec.sh' "$T/out" && bad "the note orders an upgrade of exec.sh" || ok "the note does not order exec.sh"
echo "pass=$PASS fail=$FAIL"; [ "$FAIL" -eq 0 ]
