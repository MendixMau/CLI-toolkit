#!/usr/bin/env bash
# test-progress-report-prices.sh: the cost figure on the progress page (project-bin/progress-report.py).
# Ported from upstream PR #987: case F19 of its test-progress-report-field-fixes.sh (the rest was cut from this fork).
# Dated list prices per model, 1-hour cache writes at their own rate (usage.cache_creation), the "as of" date on the page,
# and a 5-column rates file that still applies (1-hour writes then at 2x its input price).
# The usage counters are captured verbatim from real Claude Code session logs; ids and timestamps are invented.
#
# Usage: bash tests/wave2/test-progress-report-prices.sh
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GEN="$ROOT/project-bin/progress-report.py"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/pr-prices.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
. "$ROOT/bin/lib/portable.sh"
PY="$(resolve_py 2>/dev/null || true)"
[ -n "$PY" ] || { echo "SKIP: no Python 3 found"; exit 0; }
PASS=0; FAIL=0; EMPTY="$WORK/empty-config"; mkdir -p "$EMPTY/projects"
ok() { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
has() { grep -q -- "$2" "$1" && ok "$3" || bad "$3"; }
mkproj() { mkdir -p "$1/architecture" "$1/docs"; printf '# PROJECT.md\n\n## Current stage\n\n**Stage 5 - Build**, in progress - gates passed: P, 0, 1, 2, 3, 4\n\nEntry mode: requirements-driven\n' > "$1/PROJECT.md"; }

echo "dated list prices; 1-hour cache writes priced at their own rate; 5-column rates files still work (#878)"
P="$WORK/proj"; mkproj "$P"; mkdir -p "$WORK/logs" "$WORK/out"
"$PY" - "$WORK/logs/s.jsonl" <<'PYMK'
import json, sys
# usage objects captured from real claude-opus-5-5 (upstream) and claude-opus-5-6 (this fork) session logs (counters verbatim; the rest of each record dropped)
U = [{"input_tokens": 2, "cache_creation_input_tokens": 619, "cache_read_input_tokens": 475138, "output_tokens": 231, "service_tier": "standard",
      "cache_creation": {"ephemeral_1h_input_tokens": 619, "ephemeral_5m_input_tokens": 0}, "inference_geo": "global", "speed": "standard"},
     {"input_tokens": 1, "cache_creation_input_tokens": 687964, "cache_read_input_tokens": 62894, "output_tokens": 699, "service_tier": "standard",
      "cache_creation": {"ephemeral_1h_input_tokens": 687964, "ephemeral_5m_input_tokens": 0}, "inference_geo": "global", "speed": "standard"},
     {"input_tokens": 4, "cache_creation_input_tokens": 171555, "cache_read_input_tokens": 56459, "output_tokens": 165, "service_tier": "standard",
      "cache_creation": {"ephemeral_1h_input_tokens": 0, "ephemeral_5m_input_tokens": 171555}, "inference_geo": "global", "speed": "standard"}]
U56 = {"input_tokens": 2, "cache_creation_input_tokens": 51765, "cache_read_input_tokens": 276516, "output_tokens": 835, "service_tier": "standard",
       "cache_creation": {"ephemeral_1h_input_tokens": 51765, "ephemeral_5m_input_tokens": 0}, "inference_geo": "global", "speed": "standard"}
open(sys.argv[1], "w").write("".join(json.dumps({"type": "assistant", "uuid": "a%d" % i, "timestamp": "2026-10-10T11:%02d:00Z" % i,
    "message": {"id": "msg_%d" % i, "model": mod, "usage": u, "content": []}}) + "\n" for i, (mod, u) in enumerate([("claude-opus-5-5", u) for u in U] + [("claude-opus-5-6", U56)])))
PYMK
"$PY" - "$GEN" "$WORK/logs/s.jsonl" <<'PYCHK' && ok "captured opus-5-5 usage: read-heavy \$0.2472 -> \$0.1046, 1h write \$4.3487 -> \$5.5303, 5m write \$1.1046 -> \$0.8724" || bad "dated prices and 1-hour write rate"
import importlib.util, sys
sp = importlib.util.spec_from_file_location("pr", sys.argv[1]); pr = importlib.util.module_from_spec(sp); sp.loader.exec_module(pr)
ms = sorted(pr.scan_transcript(sys.argv[2])["msgs"], key=lambda m: m["id"]); m56 = ms.pop()
old = lambda m: (m["in"] * 5 + m["cw"] * 6.25 + m["cr"] * 0.50 + m["out"] * 25) / 1e6   # master's placeholder rates, one write rate
new = [pr.cost_of(m, m["model"], pr.DEFAULT_RATES) for m in ms]
assert [round(old(m), 4) for m in ms] == [0.2472, 4.3487, 1.1046], [old(m) for m in ms]
assert [round(c, 4) for c in new] == [0.1046, 5.5303, 0.8724], new          # 4 in / 5 5m / 8 1h / 0.20 read / 20 out
assert [m["cw1h"] for m in ms] == [619, 687964, 0], "1-hour writes not read from usage.cache_creation"
assert pr.rate_for("claude-opus-4-8", pr.DEFAULT_RATES)[:4] == (5.0, 6.25, 0.50, 25.0), "older Opus lost its own price"
assert m56["model"] == "claude-opus-5-6" and round(pr.cost_of(m56, m56["model"], pr.DEFAULT_RATES), 4) == 0.4861, "Opus 5.6 not at its own price"
assert pr.rate_for("claude-sonnet-5-6", pr.DEFAULT_RATES) == (2.0, 2.5, 0.10, 10.0, 4.0), "Sonnet 5.6 fell through to Sonnet 5"
assert pr.rate_for("claude-sonnet-5-5", pr.DEFAULT_RATES) == (2.0, 2.5, 0.10, 10.0, 4.0)
assert pr.rate_for("claude-mythos-preview", pr.DEFAULT_RATES) is None, "a model with no published price must stay unpriced"
m = dict(ms[1]); del m["cw1h"]                                              # a log without the split: all writes at the 5-minute rate
assert round(pr.cost_of(m, m["model"], pr.DEFAULT_RATES), 4) == 3.4664, pr.cost_of(m, m["model"], pr.DEFAULT_RATES)
PYCHK
CLAUDE_CONFIG_DIR="$EMPTY" "$PY" "$GEN" "$P" --out "$WORK/out/r.html" --session-log "$WORK/logs/s.jsonl" >/dev/null 2>&1
has "$WORK/out/r.html" "estimate at list prices as of 20[0-9-]*" "the cost figure carries the as-of date of the built-in prices"
mkdir -p "$P/.claude"; printf '*opus* 4 5 0.2 20   # a 5-column rates file\n' > "$P/.claude/progress-report-rates.txt"
CLAUDE_CONFIG_DIR="$EMPTY" "$PY" "$GEN" "$P" --out "$WORK/out/f.html" --session-log "$WORK/logs/s.jsonl" >/dev/null 2>&1
has "$WORK/out/f.html" "estimate at the rates in your rates file" "a 5-column rates file is still read and named as the source"
has "$WORK/out/f.html" "\*opus\* 4 in, 5 write (8 1h)" "the 5-column file's 1-hour write is 2x its input"

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
