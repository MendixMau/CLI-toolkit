#!/usr/bin/env bash
# test-status-coherence.sh — on a fresh project, status names nothing that can never be satisfied,
# and the coherence obligation can be discharged: the skill's own write step produces the file
# obligations.tsv wants, and status reads that file.
#
# Usage: bash tests/wave2/test-status-coherence.sh [path-to-status.sh]
set -uo pipefail
STATUS="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../bin" && pwd)/status.sh}"
case "$STATUS" in /*) ;; *) STATUS="$PWD/$STATUS" ;; esac
TK="$(cd "$(dirname "$STATUS")/.." && pwd)"
export MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1 MXTK_NO_FETCH=1
WORK="$(mktemp -d "${TMPDIR:-/tmp}/coh.XXXXXX")" || exit 2
export MXTK_LEAKGUARD_DENYFILE="$WORK/denylist"
trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
coh() { bash "$TK/bin/lib/obligation-check.sh" "$P" 2>&1 | grep -m1 '^Obligation coherence'; }
overdue() { bash "$STATUS" "$P" 2>/dev/null | grep -m1 '^OVERDUE'; }

P="$WORK/p"; mkdir -p "$P" "$WORK/home/.claude"
HOME="$WORK/home" bash "$TK/bin/init-project.sh" "$P" </dev/null >"$WORK/init.out" 2>&1 \
  || { echo "FAIL: init-project.sh: $(tail -3 "$WORK/init.out")"; exit 1; }

line="$(overdue)"
case "$line" in "") bad "status printed no OVERDUE line" ;; *"lint gate"*) bad "lint line that nothing can satisfy: $line" ;; *) ok "no lint line" ;; esac
case "$line" in *coherence*) bad "coherence shown as overdue on a fresh project: $line" ;; *) ok "no coherence part under OVERDUE on a fresh project" ;; esac
case "$(coh)" in *"ON DEMAND — not required"*) ok "not required on a fresh project" ;; *) bad "fresh: $(coh)" ;; esac
printf '\nRequired obligation coherence: fixture\n' >> "$P/PROJECT.md"
case "$(coh)" in *"0 of 1 discharged"*) ok "required by the register: owed before the pass" ;; *) bad "before: $(coh)" ;; esac

# Run the skill's write step as written.
snip="$(awk '/^ *```/{if (on && buf ~ /last-cluster-pass/) printf "%s", buf; on=!on; buf=""; next} on{buf = buf $0 "\n"}' "$TK/skills/process-coherence-pass.md")"
if [ -z "$snip" ]; then bad "process-coherence-pass.md has no step that writes last-cluster-pass.tsv"
else
  ( cd "$P" && bash -c "$snip" ) >/dev/null 2>&1 || bad "the skill's write step failed"
  case "$(coh)" in *"1 of 1 discharged"*) ok "obligation discharged by the skill's write step" ;; *) bad "after: $(coh)" ;; esac
  line="$(overdue)"
  case "$line" in *"coherence: last pass $(date +%F)"*) ok "status reads that file" ;; *) bad "status after: $line" ;; esac
fi

echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
