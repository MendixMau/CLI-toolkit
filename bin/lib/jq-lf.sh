# jq-lf.sh — source it in any toolkit script that reads `jq -r` output line by line or compares it as text.
#
# jq.exe writes CR LF. A pointer then reads "/a\r" and "true" reads "true\r": no leaf matches its ledger row, and a
# "nothing examined" flag compares unequal (first Windows run, 2026-12-22, ham/CI-CROSS-PLATFORM.md: tests/run-tests.sh
# got "/a\r /b\r /c\r"). On Git Bash this puts a jq in front that drops the CR and keeps jq's exit code; elsewhere, and
# without a jq, it does nothing, so `command -v jq` still tells whether jq is installed. bash only (PIPESTATUS).
case "${OSTYPE:-}" in msys*|cygwin*)
  if type -P jq >/dev/null 2>&1; then jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi ;;
esac
