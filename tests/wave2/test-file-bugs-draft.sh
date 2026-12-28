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
#   D9 one fixture string per password form, path root, host and phone form: gone from the draft, or the row is held back
#   D10 ordinary words, test counts, versions, dates and routes stay readable
#   D11 no model names found is said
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

# --- D9: "<text>|<what must be gone>". Each string alone in a row of its own, so that one rule cannot hide another -----------
Z="$W/zonkclient"; mkdir -p "$Z/docs"; echo 'Initrode' > "$Z/.leakguard-deny"; S=/   # $S: split, for the leak guard
cat > "$W/forms" <<EOF
DEMO_PW=Zomer12x bin/x.sh|Zomer12x
export demoPw=Zomer12x|Zomer12x
DEMO_PW_ADMIN='Zomer 12x'|Zomer 12x
pw: Zomerdag|Zomerdag
pass: Zomerdag|Zomerdag
dbpass=Zomerdag|Zomerdag
"pass": "Zomerdag"|Zomerdag
passphrase: vier losse kleine woorden|woorden
passphrase=Zomerdag|Zomerdag
login --pass Zomerdag|Zomerdag
curl -u ann:Zomerdag x|Zomerdag
the password is Zomerdag|Zomerdag
password was still "Zomer dag"|Zomer dag
password Zomer12x works|Zomer12x
open ${S}root/clients/zonkco/a.mpr|zonkco
open ${S}opt/zonkco/a|zonkco
open ${S}srv/work/zonkco/a|zonkco
open ${S}tmp/zonkco/a|zonkco
open ${S}workspace/zonkco/a|zonkco
open ${S}mnt/c/zonkco/a|zonkco
open ${S}c/Work/zonkco/a|zonkco
open C:\\Work\\zonkco\\a.mpr|zonkco
open D:/Projects/zonkco/a.mpr|zonkco
open "${S}opt/north zonkco/a b/c.mpr"|zonkco
open \\\\filer\\zonkco\\a|zonkco
open $Z/app/a.mpr|zonkclient
open $W/hoofd/oldzonk/a|oldzonk
host=dbsrv01 port=5432|dbsrv01
Server=dbsrv01;Database=x|dbsrv01
call +31 6 1234 5678|1234
call 06-12345678|12345678
call (555) 123-4567|123-4567
call 0031 6 1234 5678|1234
call (020) 123 4567|123 4567
curl -uann:Zomerdag x|Zomerdag
mysql -h x -pZomerdag db|Zomerdag
password was changed to Zomerdag|Zomerdag
PASS=Zomer12x|Zomer12x
PASS=a1b2c3d4|a1b2c3d4
PASS: Zomer12x|Zomer12x
call 0031612345678|0031612345678
EOF
export HOME="$W/hoofd"; mkdir -p "$HOME"; tot=0; bads=""
"$PY" - "$W/forms" "$Z/docs/bugs.jsonl" <<'PYE'
import json, sys
with open(sys.argv[2], "w", encoding="utf-8") as f:
    for i, l in enumerate(open(sys.argv[1], encoding="utf-8").read().splitlines(), 1):
        f.write(json.dumps({"id": "PBUG-%02d" % i, "target": "toolkit", "title": "row %d" % i, "repro": "x " + l.rsplit("|", 1)[0] + "\nnext", "expected": "b", "actual": "c", "status": "open"}) + "\n")
PYE
z="$(bash "$SUT" --project "$Z" --draft 2>&1)"; rc=$?; i=0; held=0
while IFS= read -r l; do i=$((i+1)); tot=$((tot+1)); id="$(printf 'PBUG-%02d' $i)"; f="$(ls "$Z"/submissions/$id-*.md 2>/dev/null)"
  if [ -z "$f" ]; then held=$((held+1)); bads="$bads
no draft: $l"; elif grep -qF -- "${l##*|}" "$f"; then bads="$bads
kept: $l"; elif ! grep -q '^next' "$f"; then bads="$bads
lost the next line: $l"; fi
done < "$W/forms"
[ $tot = 41 ] && [ $rc = 0 ] && [ -z "$bads" ] && ok "D9 41 of 41 private strings are out of a draft that was written" || bad "D9 of $tot:" "$bads"
grep -q 'no module, entity or document name was found' <<<"$z" && ! grep -q 'no module, entity' <<<"$(run)" && ok "D11 no model names found is said, and only then" || bad "D11" "$z"
cat > "$W/keep" <<'EOF'
PASS=26 FAIL=0 and pass: 4
the password is not set
PASS: nothing owed, and PASS=refused
--check says the password file is missing
opens /p/orders on Mendix 11.18.0 with CLI 0.9.0-beta
on 2026-12-28 at 10:18, 4549 names, 339 pages
/usr/bin/env and scripts/tmp/x.scm and tests/data/y.json
host=localhost and host: the machine
check PASS 3f2a91c, PASS: 01-domain2.scm, PASS bin/x2.sh:12 and PASS UC-0012
find . -user:foo2 and docker run mysql:8 -p3306:3306 db
order id 0012345678905 and EAN: 0087654321098
EOF
"$PY" - "$W/keep" "$Z/docs/bugs.jsonl" <<'PYE'
import json, sys
json.dump({"id": "PBUG-90", "target": "toolkit", "title": "keep", "repro": open(sys.argv[1]).read(), "expected": "b", "actual": "c", "status": "open"}, open(sys.argv[2], "w"))
PYE
o="$(bash "$SUT" --project "$Z" 2>/dev/null)"; miss=""; k=0; while IFS= read -r l; do k=$((k+1)); grep -qF -- "$l" <<<"$o" || miss="$miss
$l"; done < "$W/keep"
[ $k = 11 ] && [ -z "$miss" ] && ok "D10 11 of 11 ordinary lines are unchanged" || bad "D10 changed:$miss" "$o"
echo "passed $P, failed $F"; [ $F = 0 ]
