#!/usr/bin/env bash
# test-coverage-engine-cost.sh — coverage-check.sh resolves a ledger in a fixed number of processes,
# and its verdicts are the ones the per-claim version printed.
#
# Usage: bash tests/wave2/test-coverage-engine-cost.sh [path-to-coverage-check.sh]
#
# WHY: every claim cost ~10 forks (sed, grep, wc), and coverage-preflight.sh runs the engine for every
# BRD twice, per module, inside gate-check.sh: 7 to 35 s per module on field builds.
#   T1 — process count, not seconds: 20 claims and 400 claims start the same number of processes.
#   T2 — the claim grammar (counts, comma lists, own and other BRD prefix, double, section-wide,
#        malformed, rejected) prints byte for byte what the per-claim version printed (captured from it).
#   T3 — one missing wildcard written two ways (/x/* and F001/x/*) is reported twice, not once.
#   T4 — a key holding + ( ) ? is text, not a pattern: its wildcard finds its leaves.
set -uo pipefail
ENGINE="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../../bin" && pwd)/coverage-check.sh}"
case "$ENGINE" in /*) ;; *) ENGINE="$PWD/$ENGINE" ;; esac
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cov cost.XXXXXX")" || exit 2
trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }
echo "== subject: $ENGINE"
cd "$WORK" || exit 2
B7='| pointer | type | title | slice | writeMode | acceptance | status |
|---|---|---|---|---|---|---|'

echo "== T1: the number of processes does not grow with the number of claims =="
mkdir -p stub
for t in sed grep awk sort wc cat; do
  real="$(command -v "$t")"
  printf '#!/bin/sh\necho x >> "$COUNT_FILE"\nexec "%s" "$@"\n' "$real" > "stub/$t"; chmod +x "stub/$t"
done
jq -n '{id:"F001", microflows:[range(400)|{name:"MF_\(.)", steps:["a","b"]}]}' > F001.brd.json
for n in 20 400; do
  { printf '%s\n' "$B7"; i=0
    while [ "$i" -lt "$n" ]; do echo "| /microflows/$i/* (3) | leaf | t | 1 | exec | a | not built |"; i=$((i+1)); done; } > "l$n.md"
  : > "count$n"
  COUNT_FILE="$WORK/count$n" PATH="$WORK/stub:$PATH" "$ENGINE" --summary F001.brd.json "l$n.md" > "out$n" 2>&1
done
c20="$(grep -c x count20)"; c400="$(grep -c x count400)"
grep -q '^  CLAIMED:       1200$' out400 && ok "400 claims resolve to 1200 leaves" || bad "400 claims" "$(cat out400)"
[ "$c20" -gt 0 ] && [ "$c20" = "$c400" ] && ok "20 claims: $c20 processes, 400 claims: $c400" \
  || bad "20 claims start $c20 processes, 400 claims $c400"

echo "== T2: the claim grammar, against the per-claim version's own output =="
mkdir g; printf '{}\n' > g/F002-other.brd.json
printf '%s\n' '{"id":"BRD-9","domainEntities":[{"name":"A","persistent":false},{"name":"B","persistent":null}],' \
  '"microflows":[{"name":"M0","steps":["x","y"]},{"name":"M1","steps":[]}],"security":{"a.b":1,"axb":2},"actors":["u","v"]}' > g/F001-main.brd.json
{ printf '%s\n' "$B7"
  for p in '`/domainEntities/*` (4)' '/domainEntities/0/name' '/microflows/0/* (2)' '/microflows/1/name, /security/a.b/x, /security/a.b (2)' \
           'F001/actors/* (2)' 'F001-main/nope/* (1)' 'BRD-9/id' 'F002/pages/* (9)' 'F002/x/*, /actors/0 (7)' 'F009/pages/*' '/a*b' \
           '/actors/* (2), /nope/2 (3)'; do echo "| $p | leaf | t | 1 | exec | a | not built |"; done
  printf '\n%s\n%s\n' '| pointer | category | reason |' '|---|---|---|'
  echo '| /security/axb | deferred | later |'; echo '| /security/* | deferred | |'; } > g/l.md
got="$(cd g && "$ENGINE" F001-main.brd.json l.md 2>&1; echo "rc=$?")"
IFS= read -r -d '' want <<'WANT'
coverage-check: F001-main.brd.json
  ledger:        l.md
  leaves:        13
  CLAIMED:       12
  LEDGERED:      1
  UNCLAIMED:     0
  PHANTOM:       5
  DOUBLE-CLAIMED:3
  COUNT-MISMATCH:2
  SECTION-WIDE:  1
  REJECTED (ledger entry missing category/reason): 1
  OTHER-BRD:     2 (claims naming another BRD; measured there, not here)
  -- PHANTOM pointers --
    /a*b
    /nope/2
    /security/a.b/x
    F001-main/nope/*
    F009/pages/*
  -- DOUBLE-CLAIMED pointers --
    /actors/0
    /actors/1
    /domainEntities/0/name
  -- COUNT-MISMATCH wildcards --
    /microflows/0/* (2) (declared 2, actual 3)
    /actors/* (2), /nope/2 (3) (declared 3, actual 2)
  -- SECTION-WIDE buildable wildcards (claim one element per row: /section/N/* (count)) --
    /domainEntities/* (2 elements in one claim)
  -- REJECTED ledger entries (missing category/reason) --
    /security/*
rc=1
WANT
want="${want%$'\n'}"
[ "$got" = "$want" ] && ok "every verdict line and the exit code are the same" || bad "output differs" "$(diff <(printf '%s\n' "$want") <(printf '%s\n' "$got"))"

echo "== T3: one missing wildcard, two spellings =="
{ printf '%s\n' "$B7"; for p in '/gone/* (1)' 'F001/gone/* (1)' '/gone/* (2)'; do echo "| $p | leaf | t | 1 | exec | a | - |"; done; } > g/l3.md
got="$(cd g && "$ENGINE" F001-main.brd.json l3.md 2>&1 | sed -n '/-- PHANTOM/,$p' | sed 1d | LC_ALL=C sort | tr -d ' ' | tr '\n' ' ')"
[ "$got" = "/gone/* F001/gone/* " ] && ok "both spellings are PHANTOM" || bad "phantoms reported: $got"

echo "== T4: a key is text, not a pattern =="
printf '%s\n' '{"id":"F003","security":{"Admin (all)":{"r":1,"w":2},"a+b":{"r":1},"c?":{"r":1}}}' > F003.brd.json
{ printf '%s\n' "$B7"; for p in '/id' '/security/Admin (all)/* (2)' '/security/a+b/* (1)' '/security/c?/* (1)'; do echo "| $p | leaf | t | 1 | exec | a | - |"; done; } > l4.md
got="$("$ENGINE" --summary F003.brd.json l4.md 2>&1)"; rc=$?
[ "$rc" = 0 ] && ok "three wildcards over such keys are CLAIMED, exit 0" || bad "exit $rc" "$got"

echo
echo "SCORE: $PASS/$((PASS+FAIL))"
[ "$FAIL" -eq 0 ]
