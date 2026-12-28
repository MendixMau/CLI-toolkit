#!/usr/bin/env bash
# test-file-bugs-draft.sh: bin/file-bugs.sh drafts and never sends.
#   D1 every way the older script posted is refused, also with a yes on stdin, and a stub gh/curl is never called
#   D2 the engine holds no GitHub client, no network module and no `issue create`
#   D3 a draft goes to the Mendix CLI or toolkit tracker with the project's names, paths and secrets out of it
#   D4 without a deny list nothing is written; the preview still works
#   D5 counts: an unreadable line, a held-back row and an old mxcli row are named, never folded into "ready"
#   D6 an edited draft is kept; --sent records only an issue of the two trackers
#   D7 the progress page offers links, no posting command
#   D8 a deny list that is not git-ignored is named: it is itself a list of private names
# Names and secrets below are invented. The .scm line has the form of a real row script (scripts/<row>.scm).
#
# Usage: bash tests/wave2/test-file-bugs-draft.sh [path-to-bin/file-bugs.sh]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SUT="${1:-$ROOT/bin/file-bugs.sh}"; ENG="$(dirname "$SUT")/lib/file-bugs.py"
[ -f "$SUT" ] && [ -f "$ENG" ] || { echo "FAIL: no $SUT with lib/file-bugs.py beside it"; exit 1; }
W="$(mktemp -d "${TMPDIR:-/tmp}/fb-draft.XXXXXX")"; trap 'rm -rf "$W"' EXIT
export MXTK_LEAKGUARD_DENYFILE="$W/none" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1; unset LEAKGUARD_DENY
P=0; F=0; ok() { P=$((P+1)); echo "  ok   $1"; }; bad() { F=$((F+1)); echo "  FAIL $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -12 | sed 's/^/       /'; return 0; }
mkdir -p "$W/stub"; for c in gh gh.exe curl wget; do printf '#!/bin/sh\necho "%s $*" >> "%s/calls"\necho https://github.com/mendix/mendix-cli/issues/1\n' "$c" "$W" > "$W/stub/$c"; chmod +x "$W/stub/$c"; done
export PATH="$W/stub:$PATH" MXTK_GH="$W/stub/gh"
B="$W/p"; mkdir -p "$B/app" "$B/scripts" "$B/docs"; : > "$B/app/Zonktrack.mpr"; printf '# P\nBug filing: auto\n' > "$B/PROJECT.md"
( cd "$B" && git init -q . && git add PROJECT.md && git -c user.email=t@t -c user.name=t commit -qm i )
printf "(set-microflow! 'Haulage.ACT_Pallet_Weigh '(microflow Haulage.ACT_Pallet_Weigh (s1 change Pallet (set Haulage.Pallet.GrossTonnage \"1\"))))\n" > "$B/scripts/01.scm"
HM="/ho""me/jo"; ML="jo@""zonkco.example"   # split, so that the leak guard does not read them as real
run() { bash "$SUT" --project "$B" "$@" 2>&1; }
run --add --target mendixcli --mendixcli 0.9.0-beta --title "apply loses the index in ACT_Pallet_Weigh" --repro "Open $HM/z/Zonktrack.mpr, set Haulage.Pallet.GrossTonnage, password=hunter2secret" --expected "saved" --actual "MML1 for $ML" >/dev/null
run --add --target toolkit --mendixcli 0.9.0-beta --title "gate prints a wrong count" --repro "run the gate" --expected "3" --actual "4" >/dev/null
o="$(run)"; rc=$?
[ $rc -eq 0 ] && grep -q '2 ready, 0 held back' <<<"$o" && grep -q 'NOTE: no deny list' <<<"$o" && ok "D4 the preview works without a deny list and says so" || bad "D4 preview rc $rc" "$o"
o="$(run --draft)"; rc=$?; [ $rc -ne 0 ] && [ ! -e "$B/submissions" ] && ok "D4 --draft without a deny list writes nothing (exit $rc)" || bad "D4 draft rc $rc" "$o"
echo 'Initrode' > "$B/.leakguard-deny"; n=0
for a in "--file PBUG-01" "--file=PBUG-01" --all --auto "--import $W/x" --bundle "--to toolkit"; do
  o="$(printf 'y\ny\n' | run $a)"; rc=$?; [ $rc -ne 0 ] && grep -q 'Nothing was sent' <<<"$o" && n=$((n+1)) || bad "D1 $a: rc $rc" "$o"; done
[ $n = 7 ] && ok "D1 7 of 7 posting options refused" || bad "D1 $n of 7 refused"
o="$(run --draft)"; rc=$?; D="$(ls "$B"/submissions/PBUG-01-*.md 2>/dev/null)"
[ $rc -eq 0 ] && [ "$(ls "$B/submissions" | wc -l | tr -d ' ')" = 2 ] && grep -q '2 ready' <<<"$o" && ok "D3 two drafts written" || bad "D3 rc $rc" "$o"
printf '.leakguard-deny\n' > "$B/.gitignore"; o2="$(run)"
grep -q 'leakguard-deny lists the names.*git may take it' <<<"$o" && ! grep -q 'git may take it' <<<"$o2" && ok "D8 a deny list that git could take is named, an ignored one is not" || bad "D8" "$o"
left=""; for x in Zonktrack Haulage Pallet GrossTonnage hunter2secret zonkco "$HM"; do grep -qi -- "$x" "$D" && left="$left $x"; done
[ -f "$D" ] && [ -z "$left" ] && ok "D3 7 of 7 private strings are out of the draft (names read from scripts/*.scm and app/*.mpr)" || bad "D3 left:$left" "$(cat "$D" 2>/dev/null)"
grep -q 'github.com/mendix/mendix-cli/issues/new?' "$D" && grep -q 'github.com/MendixMau/ham-toolkit/issues/new?' "$B"/submissions/PBUG-02-*.md && ok "D3 each goes to its own tracker" || bad "D3 tracker" "$(grep -h github "$B"/submissions/*)"
echo 'edited by a person' >> "$D"; o="$(run --draft)"; tail -1 "$D" | grep -q 'edited by a person' && grep -q 'kept, it exists already' <<<"$o" && ok "D6 an edited draft is kept" || bad "D6" "$o"
printf '%s\n' '{"id":"PBUG-03","target":"mxcli","title":"old","repro":"a","expected":"b","actual":"c","status":"open"}' '{"id":"PBUG-04","target":"toolkit","title":"token","repro":"x A8f3K2m9Qz7Lp4Xw1Vb6Nc5Rd0Ty8Ue3Ig/Kq9 y","expected":"b","actual":"c","status":"open"}' 'not json' >> "$B/docs/bugs.jsonl"
o="$(run)"; grep -q '4 row(s) read, 4 open: 2 ready, 1 held back, 1 skipped; 1 line(s) could not be read' <<<"$o" && ok "D5 held back, skipped and unreadable are counted apart" || bad "D5" "$(tail -3 <<<"$o")"
o="$(run --links)"; grep -q 'A8f3K2m9' <<<"$o" && bad "D5 a held-back text was printed as a link" || ok "D5 no link for the held-back row"
run --sent PBUG-01 --url https://github.com/other/repo/issues/3 >/dev/null; r1=$?; run --sent PBUG-01 --url https://github.com/mendix/mendix-cli/issues/12 >/dev/null; r2=$?
[ $r1 -ne 0 ] && [ $r2 -eq 0 ] && grep '"PBUG-01"' "$B/docs/bugs.jsonl" | grep -q '"status": "filed".*issues/12' && ok "D6 --sent records an issue of the two trackers only" || bad "D6 sent $r1 $r2"
c="$(grep -nE 'urllib\.request|http\.client|import socket|import requests|issue", "create|"gh"' "$ENG")"; [ -z "$c" ] && ok "D2 no GitHub client or network module in the engine" || bad "D2" "$c"
[ ! -e "$W/calls" ] && ok "D1 no gh, curl or wget was called in the whole run" || bad "D1 calls" "$(cat "$W/calls")"
. "$ROOT/bin/lib/portable.sh"; require_py
"$PY" "$ROOT/project-bin/progress-report.py" "$B" --no-log --toolkit "$ROOT" --out "$W/r.html" >"$W/pr.log" 2>&1 || true
if [ -s "$W/r.html" ]; then
  grep -q "href='https://github.com/MendixMau/ham-toolkit/issues/new?" "$W/r.html" && ! grep -qE 'data-cmd|file-bugs.sh --project [^<]* --file' "$W/r.html" && grep -q 'nothing is sent until you press' "$W/r.html" && ok "D7 the progress page links to the form, and offers no posting command" || bad "D7" "$(grep -o 'bugs-part.*' "$W/r.html" | cut -c1-900)"
else bad "D7 no page" "$(cat "$W/pr.log")"; fi
echo "passed $P, failed $F"; [ $F = 0 ]
