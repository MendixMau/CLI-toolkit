#!/usr/bin/env bash
# tests/xplat/fixture-subset.sh — the wave2 fixtures that are platform-relevant, for the cross-platform smoke
# (.github/workflows/cross-platform-smoke.yml, ham/CI-CROSS-PLATFORM.md). Usage: bash tests/xplat/fixture-subset.sh
#
# Not the whole wave2 suite on three OSes: checks.yml already runs every fixture on Linux. These are the ones whose
# failure on macOS (bash 3.2, BSD sed/stat/date) or Git Bash (MSYS paths, .exe probing, no /proc) is a plausible
# regression, because they drive init, sync, the gates, the node judge tools, kickoff's PROJECT.md edits and doctor.
# Each runs with the subject its own usage line names, like tests/wave2/run-all.sh. Prints one PASS/FAIL line per
# fixture; exit 0 only when all pass.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1
export MXTK_LEAKGUARD_DENYFILE="${TMPDIR:-/tmp}/mxtk-xplat-denylist.$$"
trap 'rm -f "$MXTK_LEAKGUARD_DENYFILE"' EXIT

# fixture | subject | why it is in the subset
SUBSET='test-fresh-clone-files.sh|bin/sync-project.sh|init-project + sync-project on a fresh clone: copies, paths, .gitignore
test-gate-merge-marker.sh|project-bin/mendix-gate.sh|the Stage 5-7 gate script under this sh/bash, merge marker beside the .mpr
test-package-start.sh|project-bin/mendix-gate.sh|build release after the build: unzip, start, stop, clean up, with a stand-in package (bin/start, bin/start.bat)
test-stage6-proof.sh|bin/gate-check.sh|gate-check.sh main path: register parsing, stat/date fallbacks, dashboard write
test-judge-tools.sh|.|node judge-report.js / judge-video.js: Node on this OS, path handling in JS
test-kickoff.sh|bin/kickoff.sh|in-place PROJECT.md edits (the sed -i / awk rewrite class)
test-doctor-portable.sh|bin/doctor.sh|doctor process-start timing and the wrong-OS binary probe (#711, #728)
test-case-in-subst.sh|bin/check-portability.sh|bash 3.2 parse rule (macOS /bin/bash) enforced by the portability guard
test-status-bare-var.sh|bin/status.sh|$VAR followed by an em-dash under set -u (macOS bash 3.2 locale bug #467)
test-ask-check.sh|project-bin/ask-check.sh|the end-of-turn hook: finding Python, a transcript path in JSON, UTF-8 in and out'

pass=0; fail=0; total=$(printf '%s\n' "$SUBSET" | grep -c .)
while IFS='|' read -r t subj why; do
  [ -n "$t" ] || continue
  f="$ROOT/tests/wave2/$t"
  if [ ! -f "$f" ]; then echo "FAIL  $t (missing)"; fail=$((fail+1)); continue; fi
  if [ "$subj" = . ]; then s="$ROOT"; else s="$ROOT/$subj"; fi
  t0=$(date +%s); out=$(bash "$f" "$s" 2>&1 </dev/null); rc=$?; dt=$(( $(date +%s) - t0 ))
  last=$(printf '%s\n' "$out" | grep -E 'PASS=|ok,|passed|FAIL' | tail -1)
  if [ "$rc" -eq 0 ]; then echo "PASS  $t (${dt}s) ${last}"; pass=$((pass+1))
  else
    echo "FAIL  $t rc=$rc (${dt}s): $why"; { grep -A1 -E '^ *(FAIL|bad)' <<<"$out" | head -40; echo '--- last 60 lines:'; tail -60 <<<"$out"; } | sed 's/^/      /'; fail=$((fail+1))
  fi
done <<EOF
$SUBSET
EOF
echo "fixture subset: $pass of $total passed, $fail failed"
# Denominator equality: every listed fixture must have run and passed, not merely "no FAIL seen".
[ "$fail" -eq 0 ] && [ "$pass" -eq "$total" ] && [ "$total" -eq 10 ]
