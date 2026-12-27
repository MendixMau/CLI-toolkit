#!/usr/bin/env bash
# Usage: bash tests/wave2/test-model-checks.sh [toolkit-root]
# project-bin/mendix-gate.sh model-checks on both layouts, against captured CLI output (fixtures/model-checks/CAPTURE.md), and
# what bin/gate-check.sh Stage 6 makes of its file. A stand-in CLI prints the captures. Offline, ~10 s.
# The stand-in refuses a run without --dry-run (exit 7), so every case also proves the run needs no write lock.
#   M1-M12 the gate: counts, file, BLIND in each way it can be blind, no GATE-LOG row, lint keeps its exit code
#   G1-G11 gate-check 6: computed replaces the handwritten app-rule 9 line; BLIND, stale, cut or edited never does
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
. "$TK/bin/lib/portable.sh"; PY="$(resolve_py)" || { echo "SKIP: no Python 3"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/model checks.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT  # a space in the path on purpose
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/         /'; }
cat > "$WORK/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX/cli-0.9/help.txt" ;;
  "--version "*) cat "$CL_FX/cli-0.9/version.txt" ;;
  "app check") case " $* " in *" --help "*) echo "  -b, --best-practice" ;; *) cat "$CL_FX/cli-0.9/check-lint.txt" ;; esac ;;
  "script run")
    [ -f "$4" ] || exit 3
    case " $* " in *" --dry-run "*) ;; *) cat "$CL_FX/model-checks/run-locked.err" >&2; exit 7 ;; esac  # as beside a live server
    case "${CL_MODE:-ok}" in
      ok) cat "$CL_FX/model-checks/run.txt" ;;
      crlf) sed "s/\$/$(printf '\r')/" "$CL_FX/model-checks/run.txt" ;;
      notread) cat "$CL_FX/model-checks/run-not-read.txt" ;;
      none) cat "$CL_FX/model-checks/run-no-own-module.txt" ;;
      fuel) cat "$CL_FX/model-checks/run-fuel.err" >&2; exit 64 ;;
      cut) head -5 "$CL_FX/model-checks/run.txt" ;;
    esac ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$WORK/mendix-linux"
G() { m=$1; r=$2; shift 2; env -u MENDIX_ENGINE -u MENDIX_METAMODEL -u MENDIX_PROJECT MENDIX_BIN="$WORK/mendix-linux" CL_FX="$FX" CL_MODE="$m" sh "$r/bin/mendix-gate.sh" "$@" 2>&1; }
put_bin() { mkdir -p "$1/bin"; for f in mendix-gate.sh mendix-bin.sh mendix-java.sh model-checks.scm; do cp "$TK/project-bin/$f" "$1/bin/"; done; }
R=docs/progress/model-checks.txt
for lay in . app apps/Hub; do
  P="$WORK/p"; rm -rf "$P"; put_bin "$P"; mkdir -p "$P/$lay/mprcontents/a b"; echo m > "$P/$lay/App.mpr"
  printf 'Orders\0' > "$P/$lay/mprcontents/a b/a.mxunit"
  f="$P/$R"; [ "$lay" = apps/Hub ] && f="$P/docs/progress/model-checks-Hub.txt"
  out="$(G ok "$P" model-checks)"; rc=$?
  [ $rc = 0 ] && grep -q '^app-rule 9: COMPUTED 2 of 4 ' <<<"$out" && grep -q '^  NO INDEX MyFirstModule.Ticket.Code: filter in ' <<<"$out" && grep -q '^loops: COMPUTED 2 of 3 .*1 commit, 0 delete, 1 retrieve, 2 call' <<<"$out" \
    && ok "M1[$lay] both counts and the names, findings are exit 0" || bad "M1[$lay] (rc $rc)" "$out"
  head -1 "$f" 2>/dev/null | grep -qE "^model-checks [0-9-]+ [0-9:]+ model [0-9]+-[0-9]+ body [0-9]+-[0-9]+ .*App\.mpr$" && grep -q '^app-rule 9: COMPUTED 2 of 4 ' "$f" && ! grep -qF "$P" "$f" \
    && ok "M2[$lay] ${f##*/}: model checksum, relative path, the lines without quotes" || bad "M2[$lay]" "$(cat "$f" 2>&1)"
  cp "$f" "$WORK/good"; out="$(G fuel "$P" model-checks)"; rc=$?
  [ $rc = 2 ] && grep -q '^app-rule 9: BLIND ' <<<"$out" && cmp -s "$f" "$WORK/good" && ok "M10[$lay] BLIND: said, exit 2, the good result of the same model stays" || bad "M10[$lay] (rc $rc)" "$out"
  printf 'changed' >> "$P/$lay/mprcontents/a b/a.mxunit"; out="$(G fuel "$P" model-checks)"; rc=$?
  [ $rc = 2 ] && grep -q '^app-rule 9: BLIND .*exit 64.*used all its fuel' "$f" && grep -q '^loops: BLIND ' "$f" && ! grep -q COMPUTED "$f" \
    && ok "M3[$lay] a failing run: exit 2, BLIND written over the result of an older model" || bad "M3[$lay] (rc $rc)" "$out"
  [ "$(grep -c . "$P/docs/progress/GATE-LOG.tsv")" = 1 ] && ok "M4[$lay] no GATE-LOG row" || bad "M4[$lay]" "$(cat "$P/docs/progress/GATE-LOG.tsv")"
done
for c in "none:no module of its own" "cut:no complete result"; do
  out="$(G "${c%%:*}" "$P" model-checks)"; rc=$?
  [ $rc = 2 ] && grep -q "^app-rule 9: BLIND .*${c#*:}" <<<"$out" && ok "M5 ${c%%:*}: BLIND" || bad "M5 ${c%%:*} (rc $rc)" "$out"
done
out="$(G crlf "$P" model-checks)"; [ $? = 0 ] && ! grep -q "$(printf '\r')" "$f" && ok "M6 CR LF from mendix.exe is read" || bad "M6" "$out"
out="$(G ok "$P" lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q '^model-checks: app-rule 9: COMPUTED 2 of 4' <<<"$out" && ! grep -q 'not read: none' <<<"$out" && ok "M7 lint runs it too" || bad "M7 (rc $rc)" "$out"
out="$(G notread "$P" lint Orders)"; grep -q '^model-checks: not read: PartsLib ' <<<"$out" && grep -q '^not read: PartsLib ' "$f" && ok "M11 a module marked imported, not from the Marketplace, is named (brief output and file)" || bad "M11" "$out"
out="$(G none "$P" model-checks)"; grep -q '^app-rule 9: BLIND .*not read: MyFirstModule ' <<<"$out" && ok "M12 no own module: BLIND names what was skipped" || bad "M12" "$out"
rm "$P/bin/model-checks.scm"; out="$(G ok "$P" lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q '^model-checks: app-rule 9: BLIND no bin/model-checks.scm' <<<"$out" && ok "M8 lint without the script: BLIND said, exit code its own" || bad "M8 (rc $rc)" "$out"
grep -q ' model-checks.scm ' "$TK/bin/lib/install-manifest.sh" && ok "M9 in the install manifest (init and sync copy it)" || bad "M9"

# --- gate-check 6: the clean project of test-stage6-proof.sh, its model under app/
D="$WORK/s6"; mkdir -p "$D/docs/progress" "$D/tests" "$D/ui-reviews" "$D/analysis" "$D/app/mprcontents"; put_bin "$D"
echo x > "$D/test-report.html"; echo x > "$D/ui-reviews/ui-review-2026-11-09.html"
printf '# Project\n\nRubric vs spec: 6 of 6 aspects compared, 0 conflicts\n' > "$D/PROJECT.md"
printf '# SME questions\n\n| ID | Question | Status |\n|---|---|---|\n' > "$D/analysis/sme-questions.md"
printf 'time\trow\tgate\tresult\tseconds\n2026-11-09 10:00:00\tfinal\tbuild\tPASS\t90\n' > "$D/docs/progress/GATE-LOG.tsv"
printf '{"t":"%s","run":"r1","id":"T-01","status":"PASS"}\n' "$("$PY" -c 'from datetime import datetime;print(datetime(2026,11,9,11,0,0).astimezone().isoformat())')" > "$D/tests/results.jsonl"
printf '| Id | Module | Kind | Run |\n|---|---|---|---|\n| T-01 | Orders | journey |  |\n' > "$D/docs/progress/TEST-PLAN.md"
echo m > "$D/app/App.mpr"; echo one > "$D/app/mprcontents/a.mxunit"
g() { git -C "$D" -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c core.autocrlf=false "$@"; }
g init -q; g add -A; g commit -qm release
close() { printf 'journey-proof: 1/1 journeys PASS of 1 planned (T-01) evidence docs/progress\nsecurity-is-not-a-later-script: S-check 0 open of 31 entities\napp-rule 1: PASS two-session race, 3 runs (T-01)\napp-rule 8: PASS demo mode off, no keys (grep, 0 hits)\n%spre-judge: works 9 of 9, ui 20 of 20, testing 3 of 3, 0 P1, commit %s\n' "$1" "$(g rev-parse --short HEAD)" > "$D/docs/progress/STAGE6-CLOSE.md"; }
S6() { out="$(bash "$TK/bin/gate-check.sh" "$D" 6 2>&1)"; rc=$?; }
want() { if [ "$rc" = "$2" ] && grep -qF -- "$3" <<<"$out"; then ok "$1"; else bad "$1 (rc $rc)" "$(grep -E 'Stage 6|^- ' <<<"$out")"; fi; }
HAND='app-rule 9: PASS 6 indexes for 6 XPath filter attributes
'
close "";      S6; want "G1 no computed file, no line: still owed, and the message names the command" 3 "bin/mendix-gate.sh model-checks (no docs/progress/model-checks.txt)"
close "$HAND"; S6; want "G2 an older project's handwritten line still passes, marked as by hand" 0 "app-rule 9 by hand, not read from the model"
G ok "$D" model-checks >/dev/null
close "";      S6; want "G3 computed, no handwritten line: passes with the counts (2 without an index hold nothing)" 0 "read from the model: COMPUTED 2 of 4 attributes"
close "$HAND"; S6; want "G4 computed beats a handwritten PASS" 0 "(the handwritten app-rule 9 line is not used)"
close 'app-rule 9: FAIL Total has no index
'; S6; want "G7 a handwritten FAIL still counts beside a computed result" 1 "app-rule line(s) 9 in STAGE6-CLOSE.md are not"
G notread "$D" model-checks >/dev/null
close "";      S6; want "G8 Stage 6 names the modules not read" 0 "not read: PartsLib"
G ok "$D" model-checks >/dev/null; cp "$D/$R" "$WORK/good"
sed 's/COMPUTED 2 of 4/COMPUTED 0 of 4/' "$WORK/good" > "$D/$R"; S6; want "G9 an edited count is not used" 3 "was changed after the tool wrote it"
for l in loops modules "not read"; do grep -v "^$l: " "$WORK/good" > "$D/$R"; S6; want "G10 no '$l:' line: not used" 3 "is not complete"; done
sed "s/\$/$(printf '\r')/" "$WORK/good" > "$D/$R"; S6; want "G11 a checkout with CR LF is still read" 0 "read from the model: COMPUTED 2 of 4"
rm "$D/$R"; G fuel "$D" model-checks >/dev/null
close "";      S6; want "G5 BLIND is not a pass" 3 "BLIND the script run ended with exit 64"
G ok "$D" model-checks >/dev/null; echo two > "$D/app/mprcontents/a.mxunit"; g commit -qam change
close "";      S6; want "G6 the model changed after the run: not used" 3 "is of an older model"
echo "SCORE: $PASS/$((PASS+FAIL))"; [ "$FAIL" = 0 ]
