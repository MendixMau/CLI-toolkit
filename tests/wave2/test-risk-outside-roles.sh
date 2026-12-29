#!/usr/bin/env bash
# Usage: bash tests/wave2/test-risk-outside-roles.sh [toolkit-root]
# The outside-roles half (SEC014) of `mendix-gate.sh risk-checks`, against captured CLI output (fixtures/risk-checks/CAPTURE.md):
# what is found and what is not in the seeded app, `Outside roles:` from PROJECT.md, NOT JUDGED and BLIND never read as clean,
# three layouts, lint keeps its exit code. Offline, ~5 s. It tests the gate and the captures; the .scm itself needs the CLI.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
. "$FX/risk-checks/common.sh"
for lay in . app apps/Hub; do
  new_project "$lay"; out="$(G ok "$P" risk-checks)"; rc=$?
  [ $rc = 0 ] && grep -q '^outside roles: COMPUTED 2 of 3 .* 5 findings on 9 ' <<<"$out" && [ "$(grep -c '^  OUTSIDE WRITE ' <<<"$out")" = 5 ] && ok "R1[$lay] 5 findings, exit 0" || bad "R1[$lay] (rc $rc)" "$out"
  head -1 "$f" 2>/dev/null | grep -qE '^risk-checks [0-9-]+ [0-9:]+ model [0-9]+-[0-9]+ .*App\.mpr$' && grep -q '^outside roles: COMPUTED ' "$f" && ! grep -qF "$P" "$f" && ok "R2[$lay] ${f##*/}: model checksum, no absolute path" || bad "R2[$lay]" "$(cat "$f" 2>&1)"
  [ "$(grep -c . "$P/docs/progress/GATE-LOG.tsv")" = 1 ] && [ "$(ls "$P/docs/progress" | wc -l)" = 2 ] && ok "R3[$lay] no GATE-LOG row, no left-over file" || bad "R3[$lay]"
  out="$(G early "$P" risk-checks)"; rc=$?
  [ $rc = 2 ] && grep -q '^outside roles: BLIND .*exit 64.*bin/risk-checks.scm.*used all its fuel' "$f" && ! grep -q 'COMPUTED' "$f" && ! grep -qF "$WORK" "$f" && ok "R4[$lay] a failed run is BLIND, exit 2" || bad "R4[$lay] (rc $rc)" "$out"
done
out="$(G ok "$P" risk-checks)"
w() { if grep -qE -- "$2" <<<"$out"; then ok "$1"; else bad "$1" "$out"; fi; }
no() { if grep -qE -- "$2" <<<"$out"; then bad "$1" "$out"; else ok "$1"; fi; }
w  "R5 anonymous write on every row"                         'OUTSIDE WRITE Visitor on [^ ]*Enquiry: write on every row, no XPath: 2 of 2'
w  "R5 anonymous delete on every row, read-only members"     'OUTSIDE WRITE Visitor on [^ ]*Upload: delete on every row, no XPath$'
w  "R5 inside an XPath: state, who, when and owner"          'OUTSIDE WRITE Partner on [^ ]*Parcel: write on the rows its XPath allows.*: Status \(state\), ApprovedBy \(who or when\), PaidAt \(who or when\), Parcel_Owner \(whose it is\)$'
w  "R5 a rule of the second module role counts"              'OUTSIDE WRITE Partner on [^ ]*ParcelLine: '
w  "R5 a state and a date inherited from the parent entity"  'OUTSIDE WRITE Partner on [^ ]*Claim: write on the rows its XPath allows.*: Status \(state\), ApprovedAt \(who or when\)$'
no "R6 not flagged: read only, memory only, an input inside an XPath, an inside role" 'OUTSIDE WRITE (Desk7|Clerk|Administrator|User) |OUTSIDE WRITE .*(Brochure|Filter)|Note \(|Amount \('
w  "R7 anonymous is certain, the others say they are a guess" 'outside: Visitor \(anonymous visitors, from the project security\)'
w  "R7 a guess by the rows the role sees"                    'outside: Desk7 \(a guess: it sees only its own rows on 2 of the 2 '
w  "R7 a role taken as inside is named"                      'taken as inside, nobody confirmed it: .*Clerk'
printf '# P\r\n- **Outside roles:** `Partner`, "Nobody".\r\n' > "$P/PROJECT.md"; out="$(G ok "$P" risk-checks)"
w  "R8 PROJECT.md decides: Partner named, not guessed"       'outside: Partner \(named in PROJECT.md\)'
w  "R8 a name that is no user role is said"                  'not a user role of this app: Nobody '
no "R8 and Desk7 is no longer guessed"                       'outside: Desk7'
rm "$P/PROJECT.md"; out="$(G inside "$P" risk-checks)"
w  "R9 no outside role found is NOT JUDGED, with what to do" '^outside roles: NOT JUDGED .*write in PROJECT.md: Outside roles:'
w  "R9 below Production the rules do not apply: said"        'the security level is not Production'
echo 'Outside roles: none' > "$P/PROJECT.md"; out="$(G inside "$P" risk-checks)"; w "R10 none is an answer" '^outside roles: COMPUTED 0 of 0 .*PROJECT.md says none'; rm "$P/PROJECT.md"
for c in "noown:no module of its own.*not read: .*MyFirstModule" "cut:no complete result"; do
  out="$(G "${c%%:*}" "$P" risk-checks)"; rc=$?; [ $rc = 2 ] && grep -qE "^outside roles: BLIND .*${c#*:}" <<<"$out" && ok "R11 ${c%%:*}: BLIND" || bad "R11 ${c%%:*} (rc $rc)" "$out"
done
out="$(G crlf "$P" risk-checks)"; [ $? = 0 ] && ! grep -q "$(printf '\r')" "$f" && ok "R12 CR LF from mendix.exe is read" || bad "R12" "$out"
out="$(G ok "$P" lint Orders)"; rc=$?; [ $rc = 0 ] && [ "$(grep -c '^risk-checks:   OUTSIDE WRITE ' <<<"$out")" = 5 ] && grep -q '^model-checks: app-rule 9: COMPUTED' <<<"$out" && ok "R13 lint runs it after model-checks" || bad "R13 (rc $rc)" "$out"
w  "R13 its short form says which roles are a guess"          '^risk-checks:   outside: Desk7 \(a guess: '
w  "R13 and which nobody confirmed as inside"                '^risk-checks:   taken as inside, nobody confirmed it: .*Clerk'
no "R13 no line on the Marketplace modules" '^risk-checks: not read: '
out="$(G ok "$P" risk-checks)"; w "R16 the full form says that Marketplace modules are not read" '^not read: System and [1-9][0-9]* Marketplace modules$'
w  "R16 and what the rule cannot see"                        '^not seen: whether an XPath is a good one; a state kept as Boolean or String; a date named like ApprovalDate; a second association to a user;'
rm "$P/bin/risk-checks.scm"; out="$(G ok "$P" lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q '^risk-checks: outside roles: BLIND no bin/risk-checks.scm' <<<"$out" && ok "R14 lint without the script: said, exit code its own" || bad "R14 (rc $rc)" "$out"
grep -q ' risk-checks.scm ' "$TK/bin/lib/install-manifest.sh" && ok "R15 in the install manifest (init and sync copy it)" || bad "R15"
echo "SCORE: $PASS/$((PASS+FAIL))"; [ "$FAIL" = 0 ]
