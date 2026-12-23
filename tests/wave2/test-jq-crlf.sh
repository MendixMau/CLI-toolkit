#!/usr/bin/env bash
# test-jq-crlf.sh — a Windows jq.exe writes CRLF; a blocking count read with a trailing \r makes
# `-gt 0` error, which reads as false, and an unraised question passes the gate.
#
# Usage: bash tests/wave2/test-jq-crlf.sh [path-to-gate-check.sh]
set -uo pipefail
GATE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../bin" && pwd)/gate-check.sh}"
export MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1 MXTK_NO_FETCH=1 MXTK_STRICT_PROTOCOL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/jqcr.XXXXXX")" || exit 2
trap 'rm -rf "$TMP"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

REAL_JQ="$(command -v jq)" || { echo "SKIP: jq not installed"; exit 0; }
mkdir -p "$TMP/crjq" "$TMP/p/analysis/knowledge-base/brd" "$TMP/p/analysis/knowledge-base/reports"
printf '#!/usr/bin/env bash\nset -o pipefail\n"%s" "$@" | awk '"'"'{ printf "%%s\\r\\n", $0 }'"'"'\n' "$REAL_JQ" > "$TMP/crjq/jq"
chmod +x "$TMP/crjq/jq"
[ "$(printf '{"b":1}' | "$TMP/crjq/jq" -r .b | od -An -c | tr -d ' \n')" = '1\r\n' ] \
  || { echo "FAIL: the CR jq stub does not emit CRLF"; exit 1; }
# Stage 2 passes on its own evidence, so only the open-questions check can refuse it.
printf '# validation\n\n## Stop condition\n\nClean\n' > "$TMP/p/analysis/knowledge-base/reports/validation-report.md"
printf '# Test project\nToolkit commit: deadbeef\n## Decisions\n| Stage | Decision | Status | Notes |\n|---|---|---|---|\n| 2 | test | CONFIRMED | - |\n' > "$TMP/p/PROJECT.md"
printf '{"id":"F001","title":"t","modules":["Core"],"useCases":[],"openQuestions":[{"id":"Q1","question":"Is the engine in scope?","status":"Open"}]}\n' \
  > "$TMP/p/analysis/knowledge-base/brd/F001.brd.json"

# OSTYPE=msys: bin/lib/jq-lf.sh drops the CR on Git Bash only, so the run has to look like one.
out="$(OSTYPE=msys PATH="$TMP/crjq:$PATH" "$GATE" --no-html "$TMP/p" 2 2>&1)"; rc=$?
[ "$rc" -ne 0 ] && ok "CRLF jq: the stage 2 gate refuses" || bad "CRLF jq: stage 2 gate passed with an unraised question"
case "$out" in *"Gate BLOCKED: 1 question(s) at stage 2"*) ok "CRLF jq: the refusal names the count" ;;
  *) bad "CRLF jq: no refusal for the unraised question" ;; esac
case "$out" in *"Open questions (raised?): FAIL — 1 question(s) never put to the user"*) ok "CRLF jq: the row is FAIL with the count" ;;
  *) bad "CRLF jq: row is: $(printf '%s' "$out" | grep -a 'Open questions (raised?)' | tr '\r' '~')" ;; esac

# Every other jq read: a run with the CRLF jq must print what a run with the plain jq prints, byte for byte. Spaced
# project root, .mpr at the root and under app/; the BRD has actors and a user task (interaction-model check), and the
# per-BRD ledger is named after the BRD's id (coverage-preflight.sh reads it with jq).
TK="$(cd "$(dirname "$GATE")/.." && pwd)"
for lay in "" app/; do
  Q="$TMP/My Project${lay:+ 2}"; mkdir -p "$Q/$lay" "$Q/analysis/knowledge-base/brd" "$Q/architecture/modules/Core/coverage-ledger"
  : > "$Q/${lay}Kit.mpr"; cp "$TMP/p/PROJECT.md" "$Q/PROJECT.md"
  printf '{"id":"F001","title":"t","modules":["Core"],"actors":["Clerk","Manager"],"useCases":[{"id":"UC1","title":"Approve","actor":"Manager"}],"openQuestions":[{"id":"Q1","question":"In scope?","status":"Open"}]}\n' \
    > "$Q/analysis/knowledge-base/brd/orders.brd.json"
  printf '%s\n' '| pointer | type | title | slice | writeMode | acceptance | status |' '|---|---|---|---|---|---|---|' '| /id | leaf | r | 1 | exec | r | not built |' \
    > "$Q/architecture/modules/Core/coverage-ledger/F001.md"
  for j in lf cr; do
    p="$PATH"; [ "$j" = cr ] && p="$TMP/crjq:$PATH"
    { for st in 1 2 3; do OSTYPE=msys PATH="$p" "$GATE" --no-html "$Q" "$st"; echo "rc=$?"; done
      cd "$Q" && OSTYPE=msys PATH="$p" PROJECT_ROOT="$Q" MXTK_ROOT="$TK" bash "$TK/project-bin/coverage-preflight.sh" --module Core --summary; echo "rc=$?"
      OSTYPE=msys PATH="$p" bash "$TK/bin/question-kinds.sh" "$Q"; echo "rc=$?"; } > "$TMP/$j.out" 2>&1
  done
  grep -q "1 of 1 BRD(s) measured" "$TMP/lf.out" && ok "${lay:-root }Kit.mpr: the plain-jq run measured the id-named ledger" || bad "${lay:-root }setup: $(grep -a -i 'ledger' "$TMP/lf.out" | tail -2)"
  if cmp -s "$TMP/lf.out" "$TMP/cr.out"; then ok "${lay:-root }Kit.mpr: gates 1-3, coverage and question kinds read the same through a CRLF jq"
  else bad "${lay:-root }output differs: $(diff "$TMP/lf.out" "$TMP/cr.out" | head -6 | tr '\r' '~')"; fi
done

echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
