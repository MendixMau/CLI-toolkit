#!/usr/bin/env bash
# test-state-fixture-template.sh — the state-fixture template (#566) on a real PostgreSQL:
# check / dry-run / set / revert, its guards, and its refusals.
#
# Usage: bash tests/wave2/test-state-fixture-template.sh   (no argument: the subject is the
#        template under templates/, found from this fixture's own location)
#
# Database: a throwaway cluster from initdb (looked up on PATH and under /usr/lib/postgresql/*/bin),
# as root run as the `postgres` or `nobody` user, since initdb refuses root), or, without that, an existing server named by
# FIXTURE_TEST_PGHOST / _PGPORT / _PGUSER / _PGPASSWORD, in which a scratch database is created
# and dropped. Neither available: every case SKIPs, stated, and the fixture exits 0.
#
# The table is Mendix-shaped ("<module>$<entity>", bigint id) — written by hand, because no
# Mendix runtime is available here to create one; the template only ever sees table/column
# names and SQL types, which is exactly what the hand-written table pins.
#
#   T1  check, no expected state            -> prints the value, exit 0
#   T2  dry-run                             -> exit 0, "would change", value unchanged after
#   T3  set, then check (no arg = last set) -> exit 0; check against the old value -> exit 1
#   T4  a second set, then revert           -> back to the value before the FIRST set
#   T5  a second revert                     -> refused (exit 3)
#   T6  guard: target earlier than now      -> refused (exit 4), value and saved state unchanged
#   T7  guard: clock running                -> refused, value unchanged
#   T8  row changed since set               -> revert refused, the later value kept
#   T9  drift: two rows match the key       -> check exit 2, set refused
#   T10 a quote in the target               -> refused by the cast, the table still there
#   T11 a remote PGHOST                     -> refused before any connection (exit 3)
#   T12 the password never appears in any output
#   T13 a NULL current value                -> refused before the write (exit 4), row and saved state unchanged
#   T14 PGHOSTADDR at a remote address, PGHOST empty -> refused before any connection (exit 3)
#   T16 a directory where the saved file should be -> refused BEFORE the transaction, row unchanged (also as root)
#   T17 the state folder cannot be made            -> the same
#   T18 the save fails after COMMIT                -> exit 5, the old value printed, no "saved" claim
#   T19 dry-run and set print the database name; EXTRA_SET_SQL is printed and revert leaves it
#   T20 a container address behind localhost       -> refused, accepted when named; a public one never
#   T21 a value with a line break                  -> refused before the write
#   T15 a saved value carrying `$fx$`       -> revert refuses as "changed since set", no SQL syntax error
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SUT="$HERE/../../templates/state-fixture.template.sh"
[ -f "$SUT" ] || { echo "FAIL template not found at $SUT"; exit 1; }

W="$(mktemp -d "${TMPDIR:-/tmp}/statefx.XXXXXX")" || exit 2
PASS=0; FAIL=0; ALL_OUT="$W/all-output.txt"; : > "$ALL_OUT"
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/  FAIL-detail: /'; }

# ── a database ──────────────────────────────────────────────────────────────────────────────
PGBIN=""
_on_path="$(command -v initdb 2>/dev/null)"
for d in ${_on_path:+"$(dirname "$_on_path")"} /usr/lib/postgresql/*/bin; do
  [ -x "$d/initdb" ] && [ -x "$d/pg_ctl" ] && { PGBIN="$d"; break; }
done
CLEANUP=""; AS=""; PGD="$W"
if [ -n "$PGBIN" ] && [ "$(id -u)" = 0 ]; then   # initdb refuses root: another user owns the cluster, in a folder of its own
  for u in postgres nobody; do
    id "$u" >/dev/null 2>&1 && command -v runuser >/dev/null 2>&1 || continue
    PGD="$(mktemp -d "${TMPDIR:-/tmp}/statefxdb.XXXXXX")" && chown "$u" "$PGD" && runuser -u "$u" -- test -w "$PGD" && { AS="runuser -u $u --"; break; }
    rmdir "$PGD" 2>/dev/null; PGD="$W"
  done
fi
if [ -n "$PGBIN" ] && { [ "$(id -u)" != 0 ] || [ -n "$AS" ]; }; then
  PW="fxpw-$$-not-echoed"
  printf '%s\n' "$PW" > "$PGD/pw"; [ -z "$AS" ] || chown "$u" "$PGD/pw"
  cd "$PGD" || exit 2   # the other user may not enter the caller's folder
  $AS "$PGBIN/initdb" -D "$PGD/data" -U fx --pwfile="$PGD/pw" -A scram-sha-256 >/dev/null 2>&1 \
    || { echo "  SKIP initdb failed"; cd /; rm -rf "$W" "$PGD"; exit 0; }
  PORT=$(( 20000 + $$ % 20000 ))
  $AS "$PGBIN/pg_ctl" -D "$PGD/data" -o "-p $PORT -k $PGD -c listen_addresses=localhost" -l "$PGD/pg.log" -w start >/dev/null 2>&1 \
    || { echo "  SKIP pg_ctl start failed"; cd /; rm -rf "$W" "$PGD"; exit 0; }
  CLEANUP="cd /; $AS \"$PGBIN/pg_ctl\" -D \"$PGD/data\" -m immediate stop >/dev/null 2>&1"
  [ -z "$AS" ] || CLEANUP="$CLEANUP; rm -rf \"$PGD\""
  export PGHOST=localhost PGPORT="$PORT" PGUSER=fx PGPASSWORD="$PW" PGDATABASE=postgres
elif [ -n "${FIXTURE_TEST_PGHOST:-}" ]; then
  _fxpw=${FIXTURE_TEST_PGPASSWORD:-}
  export PGHOST="$FIXTURE_TEST_PGHOST" PGPORT="${FIXTURE_TEST_PGPORT:-5432}" \
         PGUSER="${FIXTURE_TEST_PGUSER:-postgres}" PGPASSWORD=$_fxpw PGDATABASE=postgres
  PW="$PGPASSWORD"
else
  echo "  SKIP no initdb usable (absent, or root without a postgres or nobody user) and no FIXTURE_TEST_PGHOST — 21 cases not run"
  rm -rf "$W"; exit 0
fi
DB="statefx_$$"
psql -X -q -c "CREATE DATABASE $DB" >/dev/null 2>&1 || { echo "  SKIP cannot create a database"; eval "$CLEANUP"; rm -rf "$W"; exit 0; }
export PGDATABASE="$DB"
trap 'PGDATABASE=postgres psql -X -q -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; eval "$CLEANUP"; rm -rf "$W"' EXIT

q() { psql -X -q -At -c "$1"; }
q 'CREATE TABLE "scenario$scenarioclock" (id bigint PRIMARY KEY, currentmoment timestamp, paused boolean)' >/dev/null
q "INSERT INTO \"scenario\$scenarioclock\" VALUES (281474976710657, '2026-10-23 13:00', true)" >/dev/null
val() { q 'SELECT currentmoment FROM "scenario$scenarioclock" ORDER BY id LIMIT 1'; }

cp "$SUT" "$W/clock.sh"
export FIXTURE_STATE_DIR="$W/state"
run() { out="$(bash "$W/clock.sh" "$@" 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"; }

echo "== T1 check with no expected state =="
run check
[ "$rc" = 0 ] && case "$out" in *"2026-10-23 13:00:00"*) ok "T1 prints the value, exit 0" ;; *) bad "T1 value missing" "$out" ;; esac \
  || bad "T1 exit $rc" "$out"

echo "== T2 dry-run =="
run dry-run "2026-10-23 13:08"
[ "$rc" = 0 ] && case "$out" in *"would change 2026-10-23 13:00:00 -> 2026-10-23 13:08:00"*) ok "T2 dry-run reports the change" ;; *) bad "T2 output" "$out" ;; esac \
  || bad "T2 exit $rc" "$out"
[ "$(val)" = "2026-10-23 13:00:00" ] && ok "T2 value unchanged after dry-run" || bad "T2 dry-run wrote: $(val)"
[ ! -f "$W/state/scenario-clock.saved" ] && ok "T2 dry-run saved nothing" || bad "T2 dry-run wrote a saved state"

echo "== T3 set, check =="
run set "2026-10-23 13:08"
[ "$rc" = 0 ] && [ "$(val)" = "2026-10-23 13:08:00" ] && ok "T3 set wrote 13:08" || bad "T3 set rc=$rc val=$(val)" "$out"
run check;                       [ "$rc" = 0 ] && ok "T3 check (last set) exit 0" || bad "T3 check rc=$rc" "$out"
run check "2026-10-23 13:00";    [ "$rc" = 1 ] && ok "T3 check vs old value exit 1" || bad "T3 check-old rc=$rc" "$out"
run check "2026-10-23 13:08:00"; [ "$rc" = 0 ] && ok "T3 check with explicit expected exit 0" || bad "T3 explicit rc=$rc" "$out"

echo "== T4 second set, revert to before the first =="
run set "2026-10-23 13:12"
[ "$rc" = 0 ] || bad "T4 second set rc=$rc" "$out"
run revert
[ "$rc" = 0 ] && [ "$(val)" = "2026-10-23 13:00:00" ] && ok "T4 revert back to 13:00 (before the first set)" || bad "T4 revert rc=$rc val=$(val)" "$out"

echo "== T5 second revert =="
run revert
[ "$rc" = 3 ] && case "$out" in *"already reverted"*) ok "T5 second revert refused" ;; *) bad "T5 message" "$out" ;; esac || bad "T5 rc=$rc" "$out"

echo "== T6 guard: backwards =="
cp "$W/state/scenario-clock.saved" "$W/saved.before"
run set "2026-10-23 12:00"
[ "$rc" = 4 ] && case "$out" in *"FIXTURE REFUSED"*) ok "T6 refused with FIXTURE REFUSED" ;; *) bad "T6 message" "$out" ;; esac || bad "T6 rc=$rc" "$out"
[ "$(val)" = "2026-10-23 13:00:00" ] && ok "T6 value unchanged" || bad "T6 wrote $(val)"
cmp -s "$W/saved.before" "$W/state/scenario-clock.saved" && ok "T6 saved state untouched" || bad "T6 saved state changed"

echo "== T7 guard: clock running =="
q 'UPDATE "scenario$scenarioclock" SET paused = false' >/dev/null
run set "2026-10-23 13:08"
[ "$rc" = 4 ] && [ "$(val)" = "2026-10-23 13:00:00" ] && ok "T7 refused while running, value unchanged" || bad "T7 rc=$rc val=$(val)" "$out"
q 'UPDATE "scenario$scenarioclock" SET paused = true' >/dev/null

echo "== T8 changed since set =="
run set "2026-10-23 13:08"; [ "$rc" = 0 ] || bad "T8 setup set rc=$rc" "$out"
q "UPDATE \"scenario\$scenarioclock\" SET currentmoment = '2026-10-23 13:30'" >/dev/null
run revert
[ "$rc" = 4 ] && [ "$(val)" = "2026-10-23 13:30:00" ] && ok "T8 revert refused, later value kept" || bad "T8 rc=$rc val=$(val)" "$out"

echo "== T9 drift =="
q "INSERT INTO \"scenario\$scenarioclock\" VALUES (281474976710658, '2026-10-23 09:00', true)" >/dev/null
run check;  [ "$rc" = 2 ] && ok "T9 check DRIFTED exit 2" || bad "T9 check rc=$rc" "$out"
run set "2026-10-23 13:40"; [ "$rc" = 4 ] && ok "T9 set refused on 2 rows" || bad "T9 set rc=$rc" "$out"
q 'DELETE FROM "scenario$scenarioclock" WHERE id = 281474976710658' >/dev/null

echo "== T10 quote in the target =="
run set "2026-10-23 13:45'; DROP TABLE \"scenario\$scenarioclock\"; --"
[ "$rc" != 0 ] && [ "$(val)" = "2026-10-23 13:30:00" ] && ok "T10 refused, table intact" || bad "T10 rc=$rc val=$(val)" "$out"

echo "== T11 remote host =="
out="$(PGHOST=db.example.invalid bash "$W/clock.sh" check 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"
[ "$rc" = 3 ] && case "$out" in *"local test database only"*) ok "T11 remote host refused" ;; *) bad "T11 message" "$out" ;; esac || bad "T11 rc=$rc" "$out"

echo "== T13 NULL current value =="
cp "$W/state/scenario-clock.saved" "$W/saved.t13"
q 'UPDATE "scenario$scenarioclock" SET currentmoment = NULL' >/dev/null
run set "2026-10-23 13:50"
_v13="$(q 'SELECT coalesce(currentmoment::text, '"'"'NULL'"'"') FROM "scenario$scenarioclock"')"
[ "$rc" = 4 ] && [ "$_v13" = NULL ] && case "$out" in *"FIXTURE REFUSED"*NULL*) ok "T13 NULL refused before the write, row still NULL" ;; *) bad "T13 message" "$out" ;; esac \
  || bad "T13 rc=$rc value=$_v13 (a committed write here cannot be reverted)" "$out"
cmp -s "$W/saved.t13" "$W/state/scenario-clock.saved" && ok "T13 saved state untouched" || bad "T13 saved state changed or lost"
q "UPDATE \"scenario\$scenarioclock\" SET currentmoment = '2026-10-23 13:30'" >/dev/null

echo "== T14 remote PGHOSTADDR with no PGHOST =="
out="$(PGHOST= PGHOSTADDR=192.0.2.1 PGCONNECT_TIMEOUT=2 bash "$W/clock.sh" check 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"
[ "$rc" = 3 ] && case "$out" in *"local test database only"*) ok "T14 remote PGHOSTADDR refused" ;; *) bad "T14 message" "$out" ;; esac || bad "T14 rc=$rc" "$out"

echo "== T15 saved value carrying \$fx\$ =="
printf 'old=2026-10-23 13:00:00\nnew=x$fx$; DROP TABLE t; $fx$\nat=now\nused=0\n' > "$W/state/scenario-clock.saved"
run revert
[ "$rc" = 4 ] && [ "$(val)" = "2026-10-23 13:30:00" ] && case "$out" in *"changed since set"*) ok "T15 revert refused as changed since set, no syntax error" ;; *) bad "T15 message" "$out" ;; esac \
  || bad "T15 rc=$rc val=$(val)" "$out"

echo "== T16-T17 nowhere to save: nothing is changed =="
v0="$(val)"; mkdir -p "$W/s16/scenario-clock.saved"
out="$(FIXTURE_STATE_DIR="$W/s16" bash "$W/clock.sh" set "2026-10-23 14:00" 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"
[ "$rc" = 3 ] && [ "$(val)" = "$v0" ] && case "$out" in *"is not a file: nothing was changed"*) ok "T16 a directory where the file should be: refused, row unchanged" ;; *) bad "T16 message" "$out" ;; esac || bad "T16 rc=$rc val=$(val)" "$out"
: > "$W/plain"
out="$(FIXTURE_STATE_DIR="$W/plain/s17" bash "$W/clock.sh" set "2026-10-23 14:00" 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"
[ "$rc" = 3 ] && [ "$(val)" = "$v0" ] && case "$out" in *"nothing was changed"*) ok "T17 the folder cannot be made: refused, row unchanged" ;; *) bad "T17 message" "$out" ;; esac || bad "T17 rc=$rc val=$(val)" "$out"

echo "== T18 the save fails after COMMIT =="
# a psql that does the real work and then, once the transaction was committed, puts a directory in the file's place
REAL="$(command -v psql)"; mkdir -p "$W/bin18" "$W/s18"
printf '#!/usr/bin/env bash\nin="$(cat)"\ncase "$*" in *"-c "*) exec "%s" "$@" ;; esac\nprintf "%%s\\n" "$in" | "%s" "$@"; rc=$?\ncase "$in" in *COMMIT\\;*) mkdir -p "%s/s18/scenario-clock.saved" ;; esac\nexit $rc\n' "$REAL" "$REAL" "$W" > "$W/bin18/psql"; chmod +x "$W/bin18/psql"
out="$(PATH="$W/bin18:$PATH" FIXTURE_STATE_DIR="$W/s18" bash "$W/clock.sh" set "2026-10-23 14:00" 2>&1 </dev/null)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"
[ "$rc" = 5 ] && [ "$(val)" = "2026-10-23 14:00:00" ] && case "$out" in *"(saved "*) bad "T18 claims it saved" "$out" ;; *"could NOT be saved"*"'$v0'"*) ok "T18 exit 5, the old value is printed" ;; *) bad "T18 message" "$out" ;; esac || bad "T18 rc=$rc val=$(val)" "$out"
q "UPDATE \"scenario\$scenarioclock\" SET currentmoment = '2026-10-23 13:30'" >/dev/null

echo "== T19 the database is named; EXTRA_SET_SQL is not put back =="
q 'ALTER TABLE "scenario$scenarioclock" ADD COLUMN jumps int DEFAULT 0' >/dev/null
sed "s/^EXTRA_SET_SQL=''/EXTRA_SET_SQL=', jumps = 7'/" "$SUT" > "$W/extra.sh"
x19() { out="$(FIXTURE_STATE_DIR="$W/s19" bash "$W/extra.sh" "$@" 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"; }
x19 dry-run "2026-10-23 13:40"; case "$rc:$out" in 0:*"database '$DB' on "*"also writes, jumps = 7 (revert does NOT"*) ok "T19 dry-run names the database and the extra column" ;; *) bad "T19 dry-run rc=$rc" "$out" ;; esac
x19 set "2026-10-23 13:40"; case "$rc:$out" in 0:*"database '$DB' on "*"also writes, jumps = 7 (revert does NOT"*) ok "T19 set does too" ;; *) bad "T19 set rc=$rc" "$out" ;; esac
x19 revert; [ "$rc" = 0 ] && [ "$(val)" = "2026-10-23 13:30:00" ] && [ "$(q 'SELECT jumps FROM "scenario$scenarioclock"')" = 7 ] && ok "T19 revert puts back the one column, as the header says" || bad "T19 revert rc=$rc" "$out"

echo "== T20 the server address behind localhost =="
# a psql that answers the identity question as a container or a remote server would, the rest is real
mkdir -p "$W/bin20"; printf '#!/usr/bin/env bash\ncase "$*" in *inet_server_addr*) echo "$FAKE_ADDR|5432|appdb"; exit 0 ;; esac\nexec "%s" "$@"\n' "$REAL" > "$W/bin20/psql"; chmod +x "$W/bin20/psql"
x20() { out="$(PATH="$W/bin20:$PATH" FAKE_ADDR="$1" FIXTURE_ALLOW_HOST="$2" PGHOST=localhost bash "$W/clock.sh" check "2026-10-23 13:30" 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"; }
x20 172.17.0.2 "";           [ "$rc" = 3 ] && case "$out" in *"FIXTURE_ALLOW_HOST=172.17.0.2"*) ok "T20 container address refused, the advice names it" ;; *) bad "T20 message" "$out" ;; esac || bad "T20 rc=$rc" "$out"
x20 172.17.0.2 172.17.0.2;   [ "$rc" = 0 ] && ok "T20 following that advice works" || bad "T20 named rc=$rc" "$out"
x20 172.17.0.2 localhost;    [ "$rc" = 3 ] && ok "T20 naming another host does not accept it" || bad "T20 localhost rc=$rc" "$out"
x20 203.0.113.9 203.0.113.9; [ "$rc" = 3 ] && ok "T20 a public address is refused even when named" || bad "T20 public rc=$rc" "$out"

echo "== T21 a value that cannot be saved on one line =="
q 'CREATE TABLE "scenario$note" (id bigint PRIMARY KEY, body text)' >/dev/null; q "INSERT INTO \"scenario\$note\" VALUES (1, E'one\ntwo')" >/dev/null
sed -e 's/^TABLE=.*/TABLE='"'"'"scenario$note"'"'"'/' -e "s/^COL=.*/COL='body'/" -e "s/^TARGET_TYPE=.*/TARGET_TYPE='text'/" -e '/IF NOT cur.paused/,/^  END IF;/d' -e '/IF t::date/,/^  END IF;/d' "$SUT" > "$W/note.sh"
out="$(FIXTURE_STATE_DIR="$W/s21" bash "$W/note.sh" set three 2>&1)"; rc=$?; printf '%s\n' "$out" >> "$ALL_OUT"
[ "$rc" = 4 ] && [ "$(q 'SELECT body FROM "scenario$note"' | wc -l | tr -d ' ')" = 2 ] && case "$out" in *"line break or a tab"*) ok "T21 refused before the write" ;; *) bad "T21 message" "$out" ;; esac || bad "T21 rc=$rc" "$out"

echo "== T12 no password in output =="
if [ -n "${PW:-}" ] && grep -qF "$PW" "$ALL_OUT"; then bad "T12 the password appeared in output"; else ok "T12 password never printed"; fi

echo ""
echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
