#!/usr/bin/env bash
# Usage: bash tests/wave2/test-obligation-denominator-equality.sh [path-to-gate-check.sh | path-to-obligation-check.sh]
#
# Denominator equality (upstream #898): a mark whose first "N of M" has N < M does not discharge its
# obligation unless it lists exactly M − N `NOT DONE: <reason>` lines. Before, any "N of M" passed:
# SampleAppB's sweeps ("10 of 30 interactive elements swept") and SampleAppE's design-reaches-app
# ("7 of 14 brand tokens seen") discharged their rows. Captured input: fixtures/denominator-equality/
# (CAPTURE.md). Positive control: on 88b8de28 (before this rule) D1, D3, D4 and D5b fail. D9-D11 (upstream
# #898 rules: N > M, the knobs measurement) fail on a0fb1119; D10 and D12 guard rules it already had.
set -uo pipefail
ARG="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/bin/gate-check.sh}"
case "$(basename "$ARG")" in
  obligation-check.sh) OBCHECK="$ARG" ;;
  *) OBCHECK="$(cd "$(dirname "$ARG")" && pwd)/lib/obligation-check.sh" ;;
esac
[ -r "$OBCHECK" ] || { echo "no obligation-check.sh at $OBCHECK"; exit 2; }
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures/denominator-equality"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/denom-eq.XXXXXX")"
trap '[ -n "${KEEP:-}" ] || rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
row() { printf '%s\n' "$1" | grep -E "^Obligation $2 " | head -1; }

# mkp <name> <sweep-file>: one module (Core) whose sweep mark is the given captured file.
mkp() {
  local d="$WORK/$1"; mkdir -p "$d/architecture/modules/Core" "$d/.claude/loop/sweep/Core" "$d/docs/progress/must-haves" "$d/docs"
  printf '# PROJECT.md\n\nToolkit commit: none\nEntry mode: requirements-driven\nRequired obligation sweep: fixture\n' > "$d/PROJECT.md"
  cp "$2" "$d/.claude/loop/sweep/Core/sweep.md"; echo "$d"
}
ob() { bash "$OBCHECK" "$1" 2>/dev/null; }

P="$(mkp d1 "$FX/rc-sweep-Core.md")"; O="$(ob "$P")"
case "$(row "$O" sweep)" in *FAULT*"DENOMINATOR SHORT: Core(10 of 30 — 20 short)"*) ok "D1 SampleAppB '10 of 30 swept': FAULT, names the shortfall" ;; *) bad "D1" "$(row "$O" sweep)" ;; esac
P="$(mkp d2 "$FX/pt-sweep-Core.md")"; O="$(ob "$P")"
case "$(row "$O" sweep)" in *PASS*"1 of 1"*) ok "D2 SampleAppA '35 of 35 swept': PASS (no false flip)" ;; *) bad "D2" "$(row "$O" sweep)" ;; esac
# D3: the denominator behind a <style> block, in a file long enough that grep -m1 closes the pipe
# early (the pipefail bug found on the full 580 KB Committee report).
P="$(mkp d3 "$FX/rc-ui-review-Committee-head.html")"
for i in $(seq 1 3000); do echo "<p>padding line $i of the captured report body</p>"; done >> "$P/.claude/loop/sweep/Core/sweep.md"
O="$(ob "$P")"
case "$(row "$O" sweep)" in *"Core(6 of 7 — 1 short)"*) ok "D3 Committee review head: 6 of 7 read past <style>, long file" ;; *) bad "D3" "$(row "$O" sweep)" ;; esac
P="$(mkp d4 "$FX/pt-sweep-Core.md")"; cp "$FX/do-design-reaches-app.md" "$P/docs/design-reaches-app.md"; O="$(ob "$P")"
case "$(row "$O" design-reaches-app)" in *FAULT*"project(7 of 14 — 7 short)"*) ok "D4 SampleAppE '7 of 14 brand tokens': FAULT" ;; *) bad "D4" "$(row "$O" design-reaches-app)" ;; esac
P="$(mkp d5 "$FX/rc-sweep-Dossier.md")"
printf '\nNOT DONE: checkbox group — monkey-test scope (wiring-sweep.md)\n' >> "$P/.claude/loop/sweep/Core/sweep.md"; O="$(ob "$P")"
case "$(row "$O" sweep)" in *PASS*) ok "D5a '1 of 2' plus exactly one NOT DONE: <reason> line: PASS" ;; *) bad "D5a" "$(row "$O" sweep)" ;; esac
printf 'NOT DONE: a second, unrelated reason\n' >> "$P/.claude/loop/sweep/Core/sweep.md"; O="$(ob "$P")"
case "$(row "$O" sweep)" in *FAULT*"1 of 2 — 1 short"*) ok "D5b two NOT DONE lines for one missing item: not accounted for" ;; *) bad "D5b" "$(row "$O" sweep)" ;; esac
P="$(mkp d6 "$FX/pt-sweep-Core.md")"; cp "$FX/pt-must-haves-Core.md" "$P/docs/progress/must-haves/Core.md"; O="$(ob "$P")"
case "$(row "$O" must-haves)" in *PASS*) ok "D6 SampleAppA must-haves '13 of 13 … NOT DONE with a reason': PASS" ;; *) bad "D6" "$(row "$O" must-haves)" ;; esac
P="$(mkp d7 "$FX/pt-sweep-Core.md")"; printf 'Skeleton proven 4 of 5 — row 5 NOT RUN\n' > "$P/docs/skeleton-proof.md"; O="$(ob "$P")"
case "$(row "$O" skeleton)" in *PENDING*) ok "D7 skeleton keeps its own INCOMPLETE reading of 4 of 5" ;; *) bad "D7" "$(row "$O" skeleton)" ;; esac

# D8: slash numbers are not coverage counts (re-review of 9d456c04): each line, put first in an
# otherwise M-of-M mark, must not read as a shortfall.
for probe in "Widths 390/1280" "Reviewed on 10/12" "Row 3/41"; do
  P="$(mkp "d8-${probe%% *}" "$FX/pt-sweep-Core.md")"
  { echo "$probe"; cat "$FX/pt-sweep-Core.md"; } > "$P/.claude/loop/sweep/Core/sweep.md"; O="$(ob "$P")"
  case "$(row "$O" sweep)" in *PASS*) ok "D8 '$probe' before '35 of 35' is not a shortfall" ;; *) bad "D8 '$probe'" "$(row "$O" sweep)" ;; esac
done

# D9-D12: the upstream #898 rules merged into this implementation (catch-up 2026-12-15).
P="$(mkp d9 "$FX/pt-sweep-Core.md")"; { echo "9 of 5 elements swept"; } > "$P/.claude/loop/sweep/Core/sweep.md"; O="$(ob "$P")"
case "$(row "$O" sweep)" in *FAULT*"Core(9 of 5 — the count exceeds its total)"*) ok "D9 N above M is not covered either" ;; *) bad "D9" "$(row "$O" sweep)" ;; esac
P="$(mkp d10 "$FX/pt-sweep-Core.md")"
sed '1s/13 of 13/11 of 13/' "$FX/pt-must-haves-Core.md" > "$P/docs/progress/must-haves/Core.md"; O="$(ob "$P")"
case "$(row "$O" must-haves)" in *FAULT*"Core(11 of 13 — 2 short)"*) ok "D10 must-haves: N already counts NOT DONE rows, so its NOT DONE lines never excuse 11 of 13" ;; *) bad "D10" "$(row "$O" must-haves)" ;; esac
P="$(mkp d11 "$FX/pt-sweep-Core.md")"; printf '%s\n' '31 of 46 framework knobs bound · tokens 12 of 12 · classes 19 of 34' > "$P/docs/design-reaches-app.md"; O="$(ob "$P")"
case "$(row "$O" design-reaches-app)" in *PASS*) ok "D11 design-reaches-app: the knobs figure is a measurement (upstream capture), tokens 12 of 12 is the count" ;; *) bad "D11" "$(row "$O" design-reaches-app)" ;; esac
P="$(mkp d12 "$FX/rc-sweep-Dossier.md")"
printf '\nNOT DONE: a\nNOT DONE: b\nNOT DONE: c\n' >> "$P/.claude/loop/sweep/Core/sweep.md"; O="$(ob "$P")"
case "$(row "$O" sweep)" in *FAULT*"1 of 2 — 1 short"*) ok "D12 three NOT DONE lines for one missing item: not accounted for" ;; *) bad "D12" "$(row "$O" sweep)" ;; esac

echo ""; echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" -eq 0 ]
