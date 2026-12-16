#!/usr/bin/env bash
# test-meter.sh — bin/meter.sh reproduces the lean-research numbers from captured input.
#
# usage: bash tests/wave2/test-meter.sh [path-to-meter.sh]
#
# Golden input, all captured, none hand-written (fixtures/meter/):
#   commits.captured   `git log --reverse --format='%ct%x09%s'` of the pr-lean2 field build (26 commits);
#                      the fixture rebuilds a repo with those times and subjects.
#   lead-slice.jsonl   records 924-1010 of the pr-lean2 lead transcript (agent a1148d8b…, 19:35-19:58 UTC,
#                      across the Module close commit), lead-slice-2.jsonl records 1164-1176 (21:11). Trimmed:
#                      tool_result bodies and thinking text emptied, home paths rewritten, unused keys dropped.
# Expected values: wall clock from A-time.md (pr-lean2: 27 / 154 / 109 / 218 min); transcript counts
# cross-checked with the research's own c-scripts/analyze.py and extra.py on the same slice
# (33 calls, 10 file-write calls, 21,803 output tokens, 20,325,847 cache-read tokens).
#
#   M1  phase minutes from the captured history; --until cuts the experiment commit; --break drops long gaps
#   M2  every boundary names the commit it chose; --mark moves one
#   M3  one transcript: calls, writes, output tokens (once per message.id), cache read, wait, skill reads
#   M4  a directory of transcripts; per-phase buckets follow the git boundaries
#   M5  absent sources print NOT AVAILABLE and exit 0; usage errors exit 1; --json parses
set -uo pipefail
TK="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
METER="${1:-$TK/bin/meter.sh}"
case "$METER" in /*) ;; *) METER="$PWD/$METER" ;; esac
FX="$TK/tests/wave2/fixtures/meter"
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/meter.XXXXXX")" && pwd -P)" || exit 2
trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok   - $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL - $1${2:+: $2}"; }
echo "== subject: $METER"
[ -f "$METER" ] || { bad "bin/meter.sh exists"; echo "PASS=$PASS FAIL=$FAIL"; exit 1; }
. "$TK/bin/lib/portable.sh"; require_py

# Rebuild the captured history: one empty commit per line, at its captured time.
R="$WORK/build"; mkdir -p "$R"
git -C "$R" init -q
while IFS="$(printf '\t')" read -r t s; do
  GIT_AUTHOR_DATE="@$t +0000" GIT_COMMITTER_DATE="@$t +0000" \
    git -C "$R" -c user.name=fixture -c user.email=fixture -c commit.gpgsign=false commit -q --allow-empty -m "$s"
done < "$FX/commits.captured"
[ "$(git -C "$R" rev-list --count HEAD)" = 26 ] || { echo "fixture repo has $(git -C "$R" rev-list --count HEAD) commits, want 26"; exit 2; }
JUDGE4="$(git -C "$R" log --format='%h %s' | grep ' Judge 4 report' | cut -d' ' -f1)"

j() { "$PY" -c "import json,sys; d=json.load(sys.stdin); print($1)"; }
run() { out="$(bash "$METER" "$@" 2>&1)"; rc=$?; }

echo "-- M1: phase minutes"
run "$R" --no-baseline --json --until "$JUDGE4"
got="$(printf '%s' "$out" | j "' '.join('%.1f' % p['minutes'] for p in d['wall_clock']['phases'])")"
[ "$got" = "26.5 154.6 108.9 217.7" ] && ok "M1 P-4/S5/S6/after = 26.5 154.6 108.9 217.7 min (research 27 154 109 218)" || bad "M1 phase minutes" "$got"
run "$R" --no-baseline --json
got="$(printf '%s' "$out" | j "'%.0f %d' % (d['wall_clock']['phases'][3]['minutes'], d['wall_clock']['commits'])")"
[ "$got" = "285 26" ] && ok "M1 without --until the X2 experiment commit lands in after-release (285 min, 26 commits)" || bad "M1 no --until" "$got"

run "$R" --no-baseline --json --break 60
got="$(printf '%s' "$out" | j "' '.join('%.1f/%d' % (p['minutes'], p['breaks']) for p in d['wall_clock']['phases'])")"
[ "$got" = "26.5/0 154.6/0 47.5/1 217.7/1" ] && ok "M1 --break 60: the 61- and 68-min gaps are breaks, not work (47.5 and 217.7 min)" || bad "M1 --break" "$got"

echo "-- M2: boundaries"
run "$R" --no-baseline --until "$JUDGE4"
case "$out" in *"ends 12-15 19:47"*"Module close: LOOK round 3"*) ok "M2 Stage 5 ends at the Module close commit, named" ;; *) bad "M2 S5 boundary named" "$out" ;; esac
case "$out" in *"ends 12-15 21:36"*"Stage 6: final LOOK"*) ok "M2 first release ends before CR-01, named" ;; *) bad "M2 release boundary" "$out" ;; esac
RC="$(git -C "$R" log --format='%h %s' | grep ' Release config' | cut -d' ' -f1)"
run "$R" --no-baseline --json --until "$JUDGE4" --mark s5="$RC"
got="$(printf '%s' "$out" | j "'%.0f %s' % (d['wall_clock']['phases'][1]['minutes'], d['wall_clock']['how']['s5'])")"
[ "$got" = "157 --mark" ] && ok "M2 --mark s5=<Release config> moves Stage 5's end (157 min) and says --mark" || bad "M2 --mark" "$got"

echo "-- M3: one transcript"
run "$R" --no-baseline --json --transcripts "$FX/lead-slice.jsonl"
got="$(printf '%s' "$out" | j "' '.join(str(d['transcripts']['total'][k]) for k in ('tool_calls','file_write_calls','output_tokens','cache_read_tokens','assistant_messages','wait_minutes','skill_reads'))")"
[ "$got" = "33 10 21803 20325847 33 9.8 1" ] && ok "M3 33 calls, 10 writes, 21,803 output, 20,325,847 cache read, 9.8 wait min, 1 skill read" || bad "M3 totals" "$got"
records="$(grep -c '"type": "assistant"' "$FX/lead-slice.jsonl")"
[ "$records" -gt 33 ] && ok "M3 $records assistant records collapse to 33 messages (usage counted once per message.id)" || bad "M3 records > messages" "$records"
run "$R" --no-baseline --json --transcripts "$FX/lead-slice-2.jsonl"
got="$(printf '%s' "$out" | j "'%d %s' % (d['transcripts']['total']['skill_reads'], sorted(d['transcripts']['total']['top_skills'].items()))")"
[ "$got" = "3 [('change-intake-detail.md', 2), ('change-intake.md', 1)]" ] && ok "M3 skill reads: cat/grep/sed -n count, the echo that names a skill does not" || bad "M3 skill reads" "$got"

echo "-- M4: directory, phase buckets"
mkdir -p "$WORK/tr/sub"; cp "$FX/lead-slice.jsonl" "$WORK/tr/"; cp "$FX/lead-slice-2.jsonl" "$WORK/tr/sub/x.jsonl"
run "$R" --no-baseline --json --until "$JUDGE4" --transcripts "$WORK/tr"
got="$(printf '%s' "$out" | j "'%d %d ' % (d['transcripts']['files'], d['transcripts']['total']['tool_calls']) + ' '.join('%s=%d' % (k, v['tool_calls']) for k, v in d['transcripts']['per_phase'].items())")"
[ "$got" = "2 37 S5=13 S6 first release=24" ] && ok "M4 2 files, 37 calls; split at the Module close commit (19:47:37): S5 13, S6 24" || bad "M4 directory + phases" "$got"

echo "-- M6: review of #79"
"$PY" - "$FX/lead-slice.jsonl" "$WORK/odd.jsonl" <<'PYEOF'
import json, sys
done = set()
with open(sys.argv[2], 'w') as fo:
    for line in open(sys.argv[1]):
        d = json.loads(line); m = d.get('message') or {}
        if d['type'] == 'assistant' and 'usage' not in done:
            m['usage'] = ['not', 'a', 'dict']; done.add('usage')
        for b in m.get('content') or []:
            if isinstance(b, dict) and b.get('type') == 'tool_use' and 'input' not in done:
                b['input'] = 'not a dict'; done.add('input')
        fo.write(json.dumps(d) + '\n')
PYEOF
run "$R" --no-baseline --json --transcripts "$WORK/odd.jsonl"
got="$(printf '%s' "$out" | j "d['transcripts']['total']['tool_calls']")"
[ "$rc" = 0 ] && [ "$got" = 33 ] && ok "M6 a non-dict tool_use input and usage are read as empty: exit 0, 33 calls" || bad "M6 non-dict input/usage" "rc=$rc $got"
LATER="$(git -C "$R" log --format='%h %s' | grep ' X2: ' | cut -d' ' -f1)"
run "$R" --no-baseline --until "$JUDGE4" --mark release="$LATER"
[ "$rc" = 1 ] && case "$out" in *"--mark release=$LATER is not in the counted history"*) true ;; *) false ;; esac \
  && ok "M6 --mark after --until: exit 1, named" || bad "M6 --mark outside --until" "rc=$rc $out"
mkdir -p "$WORK/dup"; cp "$FX/lead-slice.jsonl" "$WORK/dup/a.jsonl"; cp "$FX/lead-slice.jsonl" "$WORK/dup/b.jsonl"
run "$R" --no-baseline --json --transcripts "$WORK/dup"
got="$(printf '%s' "$out" | j "'%d %d %d %d' % (d['transcripts']['files'], d['transcripts']['total']['tool_calls'], d['transcripts']['total']['output_tokens'], d['transcripts']['total']['assistant_messages'])")"
[ "$got" = "2 33 21803 33" ] && ok "M6 the same transcript copied twice counts once (33 calls, 21,803 output)" || bad "M6 cross-file dedupe" "$got"
got="$("$PY" -c "import sys; sys.path.insert(0, '$(dirname "$METER")/lib'); import meter as M
print(M.bash_class('find . -name x | while read f; do wc -l \"\$f\"; done'), M.bash_class('until [ -f done ]; do sleep 5; done'),
      sorted(M.skill_reads('Bash', {'command': 'cat \"\$TK/skills/x.md\"; echo \"see skills/y.md\" >> log'})))")"
[ "$got" = "inspect wait/poll ['x.md']" ] && ok "M6 while read is not wait/poll; a quoted cat path is a read, an echo is not" || bad "M6 while read / quoted read" "$got"

echo "-- M5: absent sources, usage"
mkdir -p "$WORK/nogit"
run "$WORK/nogit" --no-baseline
[ "$rc" = 0 ] && case "$out" in *"NOT AVAILABLE: not a git repository"*"NOT AVAILABLE: no --transcripts given"*) true ;; *) false ;; esac \
  && ok "M5 no git, no transcripts: NOT AVAILABLE twice, exit 0" || bad "M5 absent" "rc=$rc $out"
run "$R" --no-baseline --transcripts "$WORK/missing"; [ "$rc" = 1 ] && ok "M5 missing transcript path: exit 1" || bad "M5 missing path" "rc=$rc"
run "$R" --mark bogus=HEAD; [ "$rc" = 1 ] && ok "M5 unknown --mark: exit 1" || bad "M5 --mark" "rc=$rc"
run; [ "$rc" = 1 ] && ok "M5 no project: usage, exit 1" || bad "M5 usage" "rc=$rc"

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" = 0 ]
