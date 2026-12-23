#!/usr/bin/env bash
# Usage: bash tests/wave2/test-mendix-merge.sh [path-to-project-bin/mendix-merge.sh]
#
# mendix-merge.sh names what `mendix legacy merge` lost, also after the merge marker was deleted. The CLI stand-in replays
# real 0.9.0-beta output (fixtures/mendix-merge/CAPTURE.md): each stand-in .mpr holds the name of its captured dump, and
# `legacy merge` puts the captured result in MINE with the exit code and marker the CLI gave.
#   C   control: after a hand merge with the marker gone, mendix-gate.sh check PASSes on the lost role mapping
#   per layout (single tree, .mpr under app/; both in a folder with a space):
#   L   loss: exit 1, both lost items named, the mapping's FIX form, MINE's own removal not reported, MINE's copy whole
#   V   verify of that result with the marker deleted: still 1; of the repaired one: 0
#   G   marker deleted: mendix-gate.sh check FAILs on mendix-merge-pending until verify exits 0
#   N   clean merge, with a mapping THEIRS removed on purpose: 0
#   S   both sides set one property: 1, BOTH; --accept <key>: 0
#   F   could not: merge exit 129, a dump that fails, a dump that is no JSON, a marker already there: 2, never 0
#   R   CR LF output (mendix.exe): the same verdicts
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUT="${1:-$HERE/../../project-bin/mendix-merge.sh}"; PB="$HERE/../../project-bin"
FX="$HERE/fixtures/mendix-merge"; HELP="$HERE/fixtures/cli-0.9/help.txt"
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -12; }
has() { case "$1" in *"$2"*) return 0 ;; esac; return 1; }
[ -f "$SUT" ] || { echo "  FAIL - no subject at $SUT"; echo "SCORE: 0/1"; exit 1; }
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/mendix-merge.XXXXXX")" && pwd)"; trap 'rm -rf "$WORK"' EXIT
cat > "$WORK/mendix-linux" <<STUB
#!/bin/sh
FX='$FX'; cr() { if [ -n "\${CRLF:-}" ]; then sed "s/\$/\$(printf '\\r')/"; else cat; fi; }
case "\$1 \${2:-}" in
  "--help ") cr < '$HELP' ;;
  "app check") cat "\$FX/loss-check.txt" ;;
  "legacy merge")
    [ -z "\${MERGE_RC:-}" ] || { echo "Exception during merging:"; exit "\$MERGE_RC"; }
    c=\$(cat "\$4"); c=\${c%-mine}; cr < "\$FX/\$c-merge.txt"; echo "\$c-result" > "\$4"
    [ "\$c" = clean ] || { : > "\$(dirname "\$4")/modeler-merge-marker"; exit 2; } ;;
  "legacy dump-mpr")
    n=\$(cat "\$3"); [ "\$n" != "\${DUMP_BAD:-}" ] || exit 3
    if [ "\$n" = "\${DUMP_CUT:-}" ]; then head -c 900 "\$FX/\$n.json" > "\$5"; else cr < "\$FX/\$n.json" > "\$5"; fi ;;
  *) echo "stand-in: \$* not captured" >&2; exit 2 ;;
esac
STUB
chmod +x "$WORK/mendix-linux"; export MENDIX_BIN="$WORK/mendix-linux"
mk() {  # mk <case> <dir of the .mpr>: a project with MINE, and BASE and THEIRS beside it
  rm -rf "$WORK/my app" "$WORK/o"; ad="$WORK/my app/$2"; mkdir -p "$WORK/my app/bin" "$ad/mprcontents" "$WORK/o/base" "$WORK/o/theirs"
  cp "$SUT" "$WORK/my app/bin/mendix-merge.sh"; cp "$PB/mendix-bin.sh" "$PB/mendix-gate.sh" "$PB/mendix-java.sh" "$WORK/my app/bin/"
  echo "$1-mine" > "$ad/App.mpr"; echo unit > "$ad/mprcontents/u.mxunit"
  echo base > "$WORK/o/base/App.mpr"; echo "$1-theirs" > "$WORK/o/theirs/App.mpr"; echo "$1-mine" > "$WORK/o/before.mpr"
}
B="$WORK/o/base/App.mpr"; T="$WORK/o/theirs/App.mpr"; O="$WORK/o/before.mpr"
gate() { sh "$WORK/my app/bin/mendix-gate.sh" check r1 >/dev/null 2>&1; g=$?; }
M() { out=$(sh "$WORK/my app/bin/mendix-merge.sh" "$@" 2>&1); rc=$?; }
MAP="LOST 06b6f31f THEIRS project security > user role 'User': moduleRoles ModB.Clerk added, not in the result"

grep -q '^mendix app check: diagnostics: 0 errors' "$FX/loss-check.txt" && grep -q 'Conflicts found during merging' "$FX/loss-merge.txt" \
  && ok "captures: the merge had a conflict, app check said 0 errors" || bad "captures"
mk loss .; echo loss-result > "$ad/App.mpr"
out=$(sh "$WORK/my app/bin/mendix-gate.sh" check r1 2>&1); rc=$?
[ $rc = 0 ] && ok "C control: hand merge, marker gone, mendix-gate.sh check PASSes on the lossy merge" || bad "C (rc $rc)" "$out"

for lay in . app; do
  mk loss "$lay"; M "$B" "$ad/App.mpr" "$T"
  [ $rc = 1 ] && has "$out" "MERGE STOP" && ok "$lay L1 loss: exit 1" || bad "$lay L1 (rc $rc)" "$out"
  has "$out" "$MAP" && has "$out" "THEIRS project security: securityLevel changed" && has "$out" "; 2 lost, 0 accepted" \
    && ok "$lay L2 names the mapping and the security level, and nothing else" || bad "$lay L2" "$out"
  has "$out" "FIX (add-module-roles! 'User '(ModB.Clerk)) (save!)" && ok "$lay L3 the mapping's FIX form" || bad "$lay L3" "$out"
  has "$out" FeedbackModule && bad "$lay L4 MINE's own removal reported" "$out" || ok "$lay L4 a mapping MINE took off on purpose is not a loss"
  k=$(ls -d "$ad"/.mendix-cache/merge-before.*/ 2>/dev/null | head -1)
  [ -n "$k" ] && [ "$(cat "$k/App.mpr")" = loss-mine ] && [ -f "$k/mprcontents/u.mxunit" ] && ! ls -d "$ad"/.mendix-cache/merge-work.* >/dev/null 2>&1 \
    && ok "$lay L5 MINE from before is kept with its mprcontents, the dumps are gone" || bad "$lay L5" "$(ls -R "$ad/.mendix-cache" 2>&1)"
  rm -f "$ad/modeler-merge-marker"; gate
  [ $g = 1 ] && [ -s "$ad/mendix-merge-pending" ] && ok "$lay G1 marker deleted: the gate still FAILs" || bad "$lay G1 (gate $g)"
  M verify "$B" "$O" "$T" "$ad/App.mpr"
  [ $rc = 1 ] && has "$out" "$MAP" && ok "$lay V1 marker deleted: verify still exits 1 and names it" || bad "$lay V1 (rc $rc)" "$out"
  echo loss-repaired > "$ad/App.mpr"; M verify "$B" "$O" "$T" "$ad/App.mpr"
  [ $rc = 0 ] && has "$out" "MERGE VERIFIED" && ok "$lay V2 repaired: 0" || bad "$lay V2 (rc $rc)" "$out"
  gate; [ $g = 0 ] && [ ! -e "$ad/mendix-merge-pending" ] && ok "$lay G2 verify's 0 clears it: the gate PASSes" || bad "$lay G2 (gate $g)"
  mk clean "$lay"; M "$B" "$ad/App.mpr" "$T"
  [ $rc = 0 ] && has "$out" "MERGE PASS" && ! has "$out" LOST && [ ! -e "$ad/mendix-merge-pending" ] && ok "$lay N clean merge, THEIRS' own removal applied: 0" || bad "$lay N (rc $rc)" "$out"
  mk same "$lay"; M "$B" "$ad/App.mpr" "$T"; key=$(printf '%s\n' "$out" | awk '/^LOST .* BOTH /{print $2}')
  [ $rc = 1 ] && [ -n "$key" ] && has "$out" "constant 'Note': defaultValue changed, MINE changed it too" && ok "$lay S1 same property: 1, BOTH" || bad "$lay S1 (rc $rc)" "$out"
  M verify --accept "$key" "$B" "$O" "$T" "$ad/App.mpr"
  [ $rc = 0 ] && has "$out" "ACCEPTED $key" && ok "$lay S2 the owner's choice accepted: 0" || bad "$lay S2 (rc $rc)" "$out"
done

mk loss app
export MERGE_RC=129; M "$B" "$ad/App.mpr" "$T"; unset MERGE_RC
[ $rc = 2 ] && has "$out" "COULD NOT MERGE" && [ ! -e "$ad/mendix-merge-pending" ] && ok "F1 merge exit 129: 2, no merge left open" || bad "F1 (rc $rc)" "$out"
export DUMP_BAD=loss-theirs; M verify "$B" "$O" "$T" "$ad/App.mpr"; unset DUMP_BAD
[ $rc = 2 ] && has "$out" "COULD NOT COMPARE" && ok "F2 a dump fails: 2" || bad "F2 (rc $rc)" "$out"
export DUMP_BAD=loss-result; M "$B" "$ad/App.mpr" "$T"; unset DUMP_BAD; rm -f "$ad/modeler-merge-marker"; gate
[ $rc = 2 ] && [ $g = 1 ] && ok "F2b merged but not compared: 2, the gate FAILs" || bad "F2b (rc $rc, gate $g)" "$out"
rm -f "$ad/mendix-merge-pending"; echo loss-mine > "$ad/App.mpr"
export DUMP_CUT=loss-theirs; M verify "$B" "$O" "$T" "$ad/App.mpr"; unset DUMP_CUT
[ $rc = 2 ] && has "$out" "COULD NOT COMPARE" && ok "F3 a dump cut short: 2" || bad "F3 (rc $rc)" "$out"
: > "$ad/modeler-merge-marker"; M "$B" "$ad/App.mpr" "$T"
[ $rc = 2 ] && [ "$(cat "$ad/App.mpr")" = loss-mine ] && ok "F4 an unresolved merge in MINE: 2, nothing merged" || bad "F4 (rc $rc)" "$out"
export CRLF=1; mk loss app; M "$B" "$ad/App.mpr" "$T"; r1=$rc; o1=$out; mk clean app; M "$B" "$ad/App.mpr" "$T"; unset CRLF
[ $r1 = 1 ] && has "$o1" "$MAP" && [ $rc = 0 ] && ! has "$o1$out" $'\r' && ok "R CR LF from the CLI: same verdicts, no CR printed" || bad "R (rc $r1, $rc)" "$o1$out"

echo ""
echo "SCORE: $P/$((P+F))"
[ "$F" -eq 0 ]
