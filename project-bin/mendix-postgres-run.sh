#!/bin/sh
# bin/mendix-postgres-run.sh <package.zip|unzipped-dir> [--no-start] — run a portable package against PostgreSQL.
#
# WHY. `mendix app run` (run-app before 0.0.11) is HSQLDB only: it ignores MX_* / MXRUNTIME_* database settings (L-19). The route that works is
# the package from `app build` (create-portable-package): write its etc/configurations/Default.conf, then run bin/start.
# The values are written INLINE into Default.conf. An `include file(...)` of YOUR OWN file added to the package config
# was silently ignored in the smoke run (no logs, no admin user, errors 560 / "Security level should be set to
# CHECKEVERYTHING", L-20): never do that. (The package's own etc/Default includes work: it runs from the package root.)
#
# Env (database): DATABASE_URL=postgres://user:pass@host:port/db  — or MX_DB_HOST (localhost) MX_DB_PORT (5432)
#   MX_DB_NAME MX_DB_USER MX_DB_PASSWORD. DATABASE_URL wins. A password with / @ : ? # is not parsed from a URL: use MX_DB_*.
# Env (app): MX_ADMIN_USER (MxAdmin), MX_ADMIN_PASSWORD (required, 12+ chars, CW8465),
#   MX_M2EE_PASSWORD (admin API, default = MX_ADMIN_PASSWORD), MX_APP_PORT (8080, written as runtime.http.port),
#   MX_CONF_EXTRA (extra HOCON lines, newline separated). The security level is the MODEL's (init-project --blank sets CheckEverything).
# A directory is used in place; a zip is unzipped to <zip dir>/<zip name>.run (replaced if present).
# Start: bin/start in the background, log <package>/log/start.out (0600), waits up to 180 s for HTTP on MX_APP_PORT, and
# stops waiting when that process has ended.
# Exit: 0 started (or --no-start: configured) · 1 started but nothing answered · 2 usage / missing input.
#
# Format (read from a real 11.16.1 package, etc/example.conf): HOCON. bin/start loads etc/Default, which includes
# etc/configurations/Default.conf; this script appends a marked block of runtime.params.* / runtime.adminUser.* /
# admin.adminPassword assignments (later wins over the package's HSQLDB lines) and replaces that block on a re-run.
# Producer of the input: bin/mendix-gate.sh build --keep (prints `package: <dir>/app.zip`), or `mendix app build`.
die() { echo "mendix-postgres-run: $*" >&2; exit 2; }
pkg=${1:-}; start=1; [ "${2:-}" = "--no-start" ] && start=0
[ -n "$pkg" ] || die "usage: $0 <package.zip|unzipped-dir> [--no-start]"
if [ -n "${DATABASE_URL:-}" ]; then
  _py=
  for _c in python3 python py; do "$_c" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1 && { _py=$_c; break; }; done  # portability-ok: POSIX sh cannot source _common.sh, so probe python3/python/py by running each
  [ -n "$_py" ] || die "DATABASE_URL needs Python 3 to parse (tried python3, python, py); or set MX_DB_HOST/PORT/NAME/USER/PASSWORD"  # portability-ok: names the probe list
  _pg_parse='import os, shlex, sys
from urllib.parse import urlparse, unquote
try:
    u = urlparse(os.environ["DATABASE_URL"]); port = u.port
except Exception:
    sys.exit(1)
if u.scheme not in ("postgres", "postgresql"):
    sys.exit(1)
for k, v in (("H", u.hostname or "localhost"), ("P", str(port or 5432)), ("N", unquote(u.path.lstrip("/"))),
             ("U", unquote(u.username or "")), ("W", unquote(u.password or ""))):
    print("_%s=%s" % (k, shlex.quote(v)))
'
  parsed=$("$_py" -I -c "$_pg_parse" 2>/dev/null) || die "cannot parse DATABASE_URL (need postgres://user:pass@host:port/db)"
  eval "$parsed"
  MX_DB_HOST=$_H; MX_DB_PORT=$_P; MX_DB_NAME=$_N; MX_DB_USER=$_U; MX_DB_PASSWORD=$_W
fi
db_host=${MX_DB_HOST:-localhost}; db_port=${MX_DB_PORT:-5432}
[ -n "${MX_DB_NAME:-}" ] && [ -n "${MX_DB_USER:-}" ] || die "set DATABASE_URL, or MX_DB_NAME and MX_DB_USER (and MX_DB_PASSWORD)"
[ -n "${MX_ADMIN_PASSWORD:-}" ] || die "set MX_ADMIN_PASSWORD (12+ characters; shorter fails CW8465)"
[ ${#MX_ADMIN_PASSWORD} -ge 12 ] || die "MX_ADMIN_PASSWORD must be 12+ characters (CW8465)"
case "$pkg" in *.zip) dir="${pkg%.zip}.run" ;; *) dir=$pkg ;; esac
# before anything is rewritten or deleted: never touch the files of a running instance
op=$(cat "$dir/log/start.pid" 2>/dev/null)
if [ -n "$op" ] && kill -0 "$op" 2>/dev/null; then die "an instance of this package is already running (pid $op); stop it first (kill $op)"; fi
case "$pkg" in
  *.zip) [ -f "$pkg" ] || die "no such file: $pkg"
    rm -rf "$dir"; mkdir -p "$dir" && unzip -q "$pkg" -d "$dir" || die "unzip failed" ;;
esac
[ -d "$dir/etc/configurations" ] || die "$dir has no etc/configurations (is this an unzipped portable package?)"
conf="$dir/etc/configurations/Default.conf"; touch "$conf"; chmod 600 "$conf"
# The dev-only MicroflowConstants custom setting (bin/run-settings.scm, B-2) replaces the constants object of
# etc/constants/defaults.conf in a package: every constant reads empty. bin/mendix-gate.sh build strips it; a package
# made by hand still has it, so drop it here too (field round 3). A package made by hand also still runs as DTAPMode D
# with the model's admin password: `bin/mendix-gate.sh release-strip <dir>` makes it production-clean.
sed -i.bak '/^[[:space:]]*MicroflowConstants[[:space:]]*=[[:space:]]*"/d' "$conf" && rm -f "$conf.bak"
esc() { printf %s "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
# Default.conf is HOCON; a later assignment overrides an earlier one, so the block is APPENDED (after the package's own
# HSQLDB lines) and replaced on a re-run. etc/Default (what bin/start loads) already includes this file, then
# etc/variables.conf, so env-variable overrides of the package still win.
tmp=$(mktemp "$conf.XXXXXX")
sed '/^# >>> mendix-postgres-run/,/^# <<< mendix-postgres-run/d' "$conf" > "$tmp"
{
  # printf '%s\n', never echo: dash's echo expands backslash sequences inside the (already escaped) password
  q() { printf '%s = "%s"\n' "$1" "$(esc "$2")"; }
  printf '%s\n' "# >>> mendix-postgres-run (written inline; no include file())"
  printf '%s\n' "runtime.params.DatabaseType = POSTGRESQL"
  q runtime.params.DatabaseHost "$db_host:$db_port"
  q runtime.params.DatabaseName "$MX_DB_NAME"
  q runtime.params.DatabaseUserName "$MX_DB_USER"
  q runtime.params.DatabasePassword "${MX_DB_PASSWORD:-}"
  q runtime.adminUser.name "${MX_ADMIN_USER:-MxAdmin}"
  q runtime.adminUser.password "$MX_ADMIN_PASSWORD"
  printf '%s\n' "runtime.http.port = ${MX_APP_PORT:-8080}"
  q admin.adminPassword "${MX_M2EE_PASSWORD:-$MX_ADMIN_PASSWORD}"
  [ -z "${MX_CONF_EXTRA:-}" ] || printf '%s\n' "$MX_CONF_EXTRA"
  printf '%s\n' "# <<< mendix-postgres-run"
} >> "$tmp"
cat "$tmp" > "$conf"; rm -f "$tmp"
echo "mendix-postgres-run: wrote $conf (db $db_host:$db_port/$MX_DB_NAME as $MX_DB_USER, admin ${MX_ADMIN_USER:-MxAdmin}, no include file())"
[ $start = 1 ] || exit 0
[ -x "$dir/bin/start" ] || die "$dir/bin/start missing or not executable"
. "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 2  # bin/start uses $JAVA_HOME; the PATH java may be 21
mkdir -p "$dir/log"; : > "$dir/log/start.out"; chmod 600 "$dir/log/start.out"
( cd "$dir" && nohup bin/start </dev/null >>log/start.out 2>&1 & echo $! > "$dir/log/start.pid" )
port=${MX_APP_PORT:-8080}; i=0
while [ $i -lt 180 ]; do
  c=$(curl -s -m 3 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/" 2>/dev/null)
  case "$c" in 2??|3??|401|403) echo "mendix-postgres-run: answering on http://127.0.0.1:$port/ (HTTP $c, pid $(cat "$dir/log/start.pid"))"; exit 0 ;; esac
  kill -0 "$(cat "$dir/log/start.pid" 2>/dev/null)" 2>/dev/null || { why="bin/start ended after $i s"; break; }
  sleep 2; i=$((i+2)); done
echo "mendix-postgres-run: nothing answered on $port (${why:-waited 180 s}); last log lines:" >&2
tail -15 "$dir/log/start.out" | sed -E 's/((assword|PASSWORD)[ ]*[=:][ ]*)[^ ,)"]+/\1<redacted>/g' >&2; exit 1
