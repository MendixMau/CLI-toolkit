#!/usr/bin/env bash
# Usage: bash tests/wave2/test-row-restore.sh project-bin/row.sh
#
# `bin/row.sh apply`: a row whose check FAILs is put back from a copy taken before the save; one whose check could not
# run, or passes, stays. Stub CLI: a script run edits the .mpr, changes one mprcontents unit and adds another;
# `app check` exits STUB_CHECK. The model holds uncommitted edits before the row: they must survive every case.
set -uo pipefail
SUT="${1:?usage: test-row-restore.sh /path/to/project-bin/row.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
PB="$(dirname "$SUT")"; PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/row-restore.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/cli" "$TMP/tmp"
cat > "$TMP/cli/mendix-linux" <<'E2'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) printf '  script run           Run a script\n  update               Update\n' ;;
  "script check") exit 0 ;;
  "script run") case " $* " in *" --dry-run "*) [ -z "${STUB_DRY_OUT:-}" ] || { cat "$STUB_DRY_OUT"; exit 64; }; exit 0 ;; esac
    [ "${STUB_RUN:-0}" = 0 ] || exit "$STUB_RUN"
    echo row >> "$3"; d=$(dirname "$3")/mprcontents
    if [ -d "$d" ]; then echo row >> "$d/aa/one.mxunit"; echo row > "$d/aa/new.mxunit"; fi ;;
  "app check") [ -z "${STUB_LOCK:-}" ] || printf '{"ProcessId":1,"MachineName":"elsewhere"}' > "$3.lock"
    echo "mendix app check: diagnostics: stub"; exit "${STUB_CHECK:-0}" ;;
esac
E2
chmod +x "$TMP/cli/mendix-linux"
mk() {  # mk <layout dir under the project>: committed model, then uncommitted edits to it and to another file
  rm -rf "$TMP/a b"; P="$TMP/a b"; A="$P$1"; mkdir -p "$P/bin" "$P/scripts" "$A/mprcontents/aa"
  for f in mendix-gate.sh mendix-bin.sh mendix-serve.sh mendix-java.sh; do cp "$PB/$f" "$P/bin/"; done
  cp "$SUT" "$P/bin/row.sh"; chmod +x "$P"/bin/*; echo 59999 > "$P/.mendix-port"
  printf '(import (scheme base) (mendix))\n(list)\n' > "$P/scripts/r1.scm"
  echo base > "$A/App.mpr"; echo base > "$A/mprcontents/aa/one.mxunit"; echo base > "$P/notes.md"
  git -C "$P" init -q; git -C "$P" add -A; git -C "$P" -c user.name=t -c user.email=t@t commit -qm base
  for f in "$A/App.mpr" "$A/mprcontents/aa/one.mxunit" "$P/notes.md"; do echo mine >> "$f"; done
  echo mine > "$A/mprcontents/aa/mine.mxunit"
}
snap() { (cd "$A" && find App.mpr mprcontents ../notes.md notes.md -type f 2>/dev/null | sort | xargs cksum); }
run() { env -u MENDIX_PROJECT -u MENDIX_MCP_URL -u MENDIX_MCP_PORT "$@" TMPDIR="$TMP/tmp" MENDIX_BIN="$TMP/cli/mendix-linux" sh "$P/bin/row.sh" apply r1 2>&1; }

for lay in "" /app; do
  echo "== layout ${lay:-/} =="
  mk "$lay"; before="$(snap)"; out="$(run STUB_CHECK=1)"; rc=$?
  [ $rc = 1 ] && [ "$(snap)" = "$before" ] && ok "check FAIL: exit 1, model as before the row, uncommitted edits kept" || bad "check FAIL (rc $rc)" "$out"
  mk "$lay"; before="$(snap)"; out="$(run STUB_CHECK=9)"; rc=$?
  [ $rc = 2 ] && [ "$(snap)" != "$before" ] && [ -f "$A/mprcontents/aa/new.mxunit" ] && ok "check could not run: exit 2, row stays saved" || bad "could not run (rc $rc)" "$out"
  mk "$lay"; out="$(run)"; rc=$?
  [ $rc = 0 ] && [ "$(cat "$A/App.mpr")" = "$(printf 'base\nmine\nrow')" ] && [ -f "$A/mprcontents/aa/new.mxunit" ] && ok "check PASS: exit 0, row and uncommitted edits kept" || bad "check PASS (rc $rc)" "$out"
done
mk ""; out="$(run STUB_CHECK=1 ROW_KEEP=1)"; rc=$?
[ $rc = 1 ] && [ -f "$A/mprcontents/aa/new.mxunit" ] && ok "ROW_KEEP=1: exit 1, row stays" || bad "ROW_KEEP (rc $rc)" "$out"
mk ""; rm -rf "$A/mprcontents"; before="$(snap)"; out="$(run STUB_CHECK=1)"; rc=$?
[ $rc = 1 ] && [ "$(snap)" = "$before" ] && ok "one-file .mpr: put back" || bad "one-file (rc $rc)" "$out"
mk ""; run STUB_RUN=5 >/dev/null; [ -z "$(ls "$TMP/tmp" | grep '^row')" ] && ok "no copy left in TMPDIR after any of these" || bad "copies left" "$(ls "$TMP/tmp")"
mk ""; out="$(run STUB_CHECK=1 STUB_LOCK=1)"; rc=$?; k="$(ls -d "$TMP"/tmp/row-before.* 2>/dev/null)"
[ $rc = 1 ] && [ -f "$A/mprcontents/aa/new.mxunit" ] && [ "$(cat "$k/model.mpr" 2>/dev/null)" = "$(printf 'base\nmine')" ] \
  && case "$out" in *"NOT put back"*"$k"*) true ;; *) false ;; esac && ok "app opened by another writer during the check: files left alone, the copy named" || bad "opened meanwhile (rc $rc)" "$out"

echo "== output (#45) =="
CAP="$(cd "$(dirname "$0")" && pwd)/fixtures/row-output/dry-run-2-errors.txt"
mk ""; before="$(snap)"; out="$(run STUB_DRY_OUT="$CAP")"; rc=$?; lg="$P/.mendix-serve/row-r1.log"
[ $rc = 1 ] && [ "$(snap)" = "$before" ] && [ "${#out}" -lt 2500 ] && [ "$(wc -c < "$CAP")" -gt 10000 ] \
  && ok "failed dry run: ${#out} characters printed of $(wc -c < "$CAP" | tr -d ' ')" || bad "dry run output (rc $rc, ${#out} characters)" "$(printf '%s' "$out" | cut -c1-300)"
for w in "row: dry run: FAILED (exit 64)" "(diagnostic error CE7823 " "(diagnostic error CE0109 " "(diagnostic warning CW0094 " \
         "the script would add 2 new errors" "row: full output: .mendix-serve/row-r1.log"; do
  case "$out" in *"$w"*) ok "names: $w" ;; *) bad "does not name: $w" "$(printf '%s' "$out" | cut -c1-300)" ;; esac
done
case "$(cat "$lg")" in *"$(cat "$CAP")"*) ok "the log holds the whole answer" ;; *) bad "log incomplete" "$(head -c 300 "$lg")" ;; esac
mk ""; out="$(run)"; case "$out" in *"row: lint: ok"*"row: dry run: ok"*"row: apply and save: ok"*"GATE check PASS"*) ok "a clean row: one line per step" ;; *) bad "clean row" "$out" ;; esac
{ echo 'warning: x'; echo 'Exception: boom'; } > "$TMP/warn.txt"
mk ""; out="$(run STUB_DRY_OUT="$TMP/warn.txt")"; rc=$?
[ $rc = 1 ] && case "$out" in *"warning: x"*"Exception: boom"*) true ;; *) false ;; esac && ok "a failure of unknown form after a warning is printed" || bad "unknown failure hidden (rc $rc)" "$out"
{ i=0; while [ $i -lt 45 ]; do echo "warning: w$i"; i=$((i+1)); done; echo 'error: late'; } > "$TMP/many.txt"
mk ""; out="$(run STUB_DRY_OUT="$TMP/many.txt")"
case "$out" in *"error: late"*"warning: w0"*"row: ... and 6 more"*) ok "an error after 45 warnings is listed first" ;; *) bad "error behind the 40-line cap" "$out" ;; esac
mk ""; echo file > "$P/.mendix-serve"; out="$(run STUB_DRY_OUT="$CAP")"; rc=$?
[ $rc = 1 ] && [ "${#out}" -gt 10000 ] && ok "no log possible: everything is printed" || bad "no log (rc $rc, ${#out} characters)"

echo "row-restore: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
