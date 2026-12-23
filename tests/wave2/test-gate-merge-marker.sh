#!/usr/bin/env bash
# Usage: bash tests/wave2/test-gate-merge-marker.sh [path-to-project-bin/mendix-gate.sh]
#
# mendix-gate.sh check/build FAIL while `mendix merge` left a modeler-merge-marker beside the .mpr. Captured on Mendix
# CLI 0.0.7-beta (2026-12-11), blank app from `mendix create-project`, constant MyFirstModule.Note set to different
# values in MINE and THEIRS, `mendix merge BASE MINE THEIRS` exit 2 (fixtures/merge-marker/):
#   modeler-merge-marker          the 0-byte file the merge wrote beside MINE's .mpr
#   merge-conflict.txt            the merge's own output ("1 conflict left in mine2/Blank.mpr, which keeps mine's side")
#   check-after-conflict-gnu.txt  `mendix check <MINE> --gnu --fail-on error` right after it: exit 0, 0 errors
# The CLI stand-in (named mendix-linux so the gate skips the JDK lookup) replays that capture for `check`, so the
# no-marker path is the real "0 errors" the gate used to PASS on. Layouts: ./, app/, apps/<App>/ (one app), and
# apps/ with two apps and MENDIX_PROJECT naming the second.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUT="${1:-$HERE/../../project-bin/mendix-gate.sh}"
[ -f "$SUT" ] || { echo "SKIP: subject not found at $SUT"; echo "SCORE: 0/0 nothing to test"; exit 0; }
FX="$HERE/fixtures/merge-marker"
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
# cd + pwd: macOS sets TMPDIR with a trailing slash, and the gate prints its root without the doubled one.
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/merge-marker.XXXXXX")" && pwd)"; trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/stub"
cat > "$WORK/stub/mendix-linux" <<STUB
#!/bin/sh
case "\$1" in check) cat "$FX/check-after-conflict-gnu.txt"; exit 0 ;; *) echo "stand-in: \$1 not captured" >&2; exit 2 ;; esac
STUB
chmod +x "$WORK/stub/mendix-linux"
G() { MENDIX_BIN="$WORK/stub/mendix-linux" sh "$WORK/p/bin/mendix-gate.sh" "$@"; }
mk() {  # mk <dir of the .mpr, relative to the project>
  rm -rf "$WORK/p"; mkdir -p "$WORK/p/bin" "$WORK/p/$1"
  cp "$SUT" "$WORK/p/bin/mendix-gate.sh"
  for f in mendix-bin.sh mendix-java.sh; do [ -f "$(dirname "$SUT")/$f" ] && cp "$(dirname "$SUT")/$f" "$WORK/p/bin/"; done
  : > "$WORK/p/$1/App.mpr"
}

[ -f "$FX/modeler-merge-marker" ] && [ ! -s "$FX/modeler-merge-marker" ] && ok "captured marker present (0 bytes, as mendix merge wrote it)" || bad "captured marker missing or not empty"
grep -q '^mendix check: diagnostics: 0 errors' "$FX/check-after-conflict-gnu.txt" && has "$(cat "$FX/merge-conflict.txt")" "1 conflict left" \
  && ok "captures agree: the merge left a conflict and check said 0 errors" || bad "captures"

for lay in . app apps/Hub multi; do
  dir=$lay; unset MENDIX_PROJECT
  if [ "$lay" = multi ]; then mk apps/Hub; mkdir -p "$WORK/p/apps/Desk"; : > "$WORK/p/apps/Desk/Desk.mpr"; dir=apps/Desk; export MENDIX_PROJECT="$WORK/p/apps/Desk/Desk.mpr"
  else mk "$dir"; fi
  ad="$WORK/p/$dir"; [ "$dir" = . ] && ad="$WORK/p"
  GL="$WORK/p/docs/progress/GATE-LOG.tsv"
  out=$(G check r1 2>&1); rc=$?
  [ $rc = 0 ] && has "$out" "GATE check PASS: mendix check: diagnostics: 0 errors" && ok "$lay: no marker, the captured check PASSes" || bad "$lay no marker (rc $rc)" "$out"
  cp "$FX/modeler-merge-marker" "$ad/"
  for g in check build; do
    out=$(G $g r1 2>&1); rc=$?
    want="GATE $g FAIL: unresolved merge: $ad/modeler-merge-marker"
    [ $rc = 1 ] && has "$out" "$want" && has "$out" "skills/mendixcli-existing-app.md" && [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] \
      && tail -1 "$GL" | grep -qE "^[0-9-]+ [0-9:]+	r1	$g	FAIL	0$" \
      && ok "$lay: marker → $g FAIL in one line, GATE-LOG r1 $g FAIL" || bad "$lay marker $g (rc $rc)" "$out | $(tail -1 "$GL")"
  done
  out=$(G all r1 2>&1); rc=$?
  [ $rc = 1 ] && ! has "$out" "GATE build" && ok "$lay: all stops at the check FAIL" || bad "$lay all (rc $rc)" "$out"
  echo "not verified yet" > "$ad/mendix-merge-pending"; mv "$ad/modeler-merge-marker" "$WORK/held"  # bin/mendix-merge.sh's own note, the marker lost in a commit
  for g in check build; do
    out=$(G $g r1 2>&1); rc=$?
    [ $rc = 1 ] && has "$out" "GATE $g FAIL: unresolved merge: $ad/mendix-merge-pending" && [ "$(printf '%s\n' "$out" | grep -c .)" = 1 ] \
      && ok "$lay: mendix-merge-pending without the marker → $g FAIL in one line" || bad "$lay pending $g (rc $rc)" "$out"
  done
  rm "$ad/mendix-merge-pending"; mv "$WORK/held" "$ad/modeler-merge-marker"
  if [ "$lay" = multi ]; then
    rm "$ad/modeler-merge-marker"; cp "$FX/modeler-merge-marker" "$WORK/p/apps/Hub/"
    out=$(G check r1 2>&1); rc=$?
    [ $rc = 0 ] && ok "multi: a marker beside the OTHER app does not fail the gated one" || bad "multi other app (rc $rc)" "$out"
    rm "$WORK/p/apps/Hub/modeler-merge-marker"
  else
    rm "$ad/modeler-merge-marker"; out=$(G check r1 2>&1); rc=$?
    [ $rc = 0 ] && ok "$lay: marker deleted (the remedy): PASS again" || bad "$lay removed (rc $rc)" "$out"
  fi
done
unset MENDIX_PROJECT

# Mendix CLI 0.0.11-beta (2026-12-16, engine 11.17): `mendix legacy merge` exit 2 still writes the marker, and
# `mendix app check` still says 0 errors (fixtures/merge-marker/cli-0.0.11/); the gate calls app check there.
F11="$FX/cli-0.0.11"
[ -f "$F11/modeler-merge-marker" ] && [ ! -s "$F11/modeler-merge-marker" ] && grep -q '^mendix app check: diagnostics: 0 errors' "$F11/check-after.txt" \
  && grep -q 'Conflicts found during merging' "$F11/merge-conflict.txt" && ok "0.0.11 captures: legacy merge left the marker, app check said 0 errors" || bad "0.0.11 captures"
cat > "$WORK/stub/mendix11-linux" <<STUB
#!/bin/sh
case "\$1 \${2:-}" in "--help ") echo '  script run          Run a Scheme script' ;; "app check") cat "$F11/check-after.txt"; exit 0 ;; *) echo "error: unknown command \$1" >&2; exit 2 ;; esac
STUB
chmod +x "$WORK/stub/mendix11-linux"
for lay in . app; do
  mk "$lay"; ad="$WORK/p/$lay"; [ "$lay" = . ] && ad="$WORK/p"
  out=$(MENDIX_BIN="$WORK/stub/mendix11-linux" sh "$WORK/p/bin/mendix-gate.sh" check r2 2>&1); rc=$?
  [ $rc = 0 ] && has "$out" "GATE check PASS: mendix app check: diagnostics: 0 errors" && ok "0.0.11 $lay: no marker, app check PASSes" || bad "0.0.11 $lay no marker (rc $rc)" "$out"
  cp "$F11/modeler-merge-marker" "$ad/"
  out=$(MENDIX_BIN="$WORK/stub/mendix11-linux" sh "$WORK/p/bin/mendix-gate.sh" check r2 2>&1); rc=$?
  [ $rc = 1 ] && has "$out" "GATE check FAIL: unresolved merge" && ok "0.0.11 $lay: marker -> check FAIL" || bad "0.0.11 $lay marker (rc $rc)" "$out"
done

echo ""
echo "SCORE: $P/$((P+F))"
[ "$F" -eq 0 ]
