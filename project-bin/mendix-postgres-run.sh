#!/bin/sh
# bin/mendix-postgres-run.sh <package.zip|unzipped-dir> [--no-start] — run a portable package against PostgreSQL.
#
# WHY. `mendix run-app` is HSQLDB only: it ignores MX_* / MXRUNTIME_* database settings (L-19). The route that works is
# the package from `create-portable-package`: write its etc/configurations/Default.conf, then run bin/start.
# The values are written INLINE into Default.conf. `include file("etc/Default")` is silently ignored (no logs, no
# admin user, errors 560 / "Security level should be set to CHECKEVERYTHING", L-20): never use it.
#
# Env (database): DATABASE_URL=postgres://user:pass@host:port/db  — or MX_DB_HOST (localhost) MX_DB_PORT (5432)
#   MX_DB_NAME MX_DB_USER MX_DB_PASSWORD. DATABASE_URL wins. A password with / @ : ? # is not parsed from a URL: use MX_DB_*.
# Env (app): MX_ADMIN_USER (MxAdmin), MX_ADMIN_PASSWORD (required, 12+ chars, CW8465), MX_SECURITY_LEVEL (CHECKEVERYTHING),
#   MX_APP_PORT (8080, only waited on, not written), MX_CONF_EXTRA (extra `Key = value` lines, newline separated).
# A directory is used in place; a zip is unzipped to <zip dir>/<zip name>.run (replaced if present).
# Start: bin/start in the background, log <package>/log/start.out (0600), waits up to 180 s for HTTP on MX_APP_PORT.
# Exit: 0 started (or --no-start: configured) · 1 started but nothing answered · 2 usage / missing input.
#
# Keys written (Default.conf, `Key = "value"`; an existing line for the key is replaced, else appended):
#   DatabaseType DatabaseJdbcUrl DatabaseName DatabaseUserName DatabasePassword AdminUserName AdminPassword SecurityLevel
# STATUS: field-unproven. The key names follow the runtime's settings reference; they were NOT run against a 11.16.1
# package (no CLI available to the author). On the first real run read Default.conf as the package wrote it and correct
# this list (one line each) before relying on it.
# Producer of the input: bin/mendix-gate.sh build --keep (prints `package: <dir>/app.zip`), or create-portable-package.
die() { echo "mendix-postgres-run: $*" >&2; exit 2; }
pkg=${1:-}; start=1; [ "${2:-}" = "--no-start" ] && start=0
[ -n "$pkg" ] || die "usage: $0 <package.zip|unzipped-dir> [--no-start]"
if [ -n "${DATABASE_URL:-}" ]; then
  eval "$(python3 -I - <<'PY'
import os, shlex
from urllib.parse import urlparse, unquote
u = urlparse(os.environ["DATABASE_URL"])
for k, v in (("H", u.hostname or "localhost"), ("P", str(u.port or 5432)), ("N", unquote(u.path.lstrip("/"))),
             ("U", unquote(u.username or "")), ("W", unquote(u.password or ""))):
    print("_%s=%s" % (k, shlex.quote(v)))
PY
)" || die "cannot parse DATABASE_URL"
  MX_DB_HOST=$_H; MX_DB_PORT=$_P; MX_DB_NAME=$_N; MX_DB_USER=$_U; MX_DB_PASSWORD=$_W
fi
db_host=${MX_DB_HOST:-localhost}; db_port=${MX_DB_PORT:-5432}
[ -n "${MX_DB_NAME:-}" ] && [ -n "${MX_DB_USER:-}" ] || die "set DATABASE_URL, or MX_DB_NAME and MX_DB_USER (and MX_DB_PASSWORD)"
[ -n "${MX_ADMIN_PASSWORD:-}" ] || die "set MX_ADMIN_PASSWORD (12+ characters; shorter fails CW8465)"
[ ${#MX_ADMIN_PASSWORD} -ge 12 ] || die "MX_ADMIN_PASSWORD must be 12+ characters (CW8465)"
case "$pkg" in
  *.zip) [ -f "$pkg" ] || die "no such file: $pkg"
    dir="${pkg%.zip}.run"; rm -rf "$dir"; mkdir -p "$dir" && unzip -q "$pkg" -d "$dir" || die "unzip failed" ;;
  *) dir=$pkg ;;
esac
[ -d "$dir/etc/configurations" ] || die "$dir has no etc/configurations (is this an unzipped portable package?)"
conf="$dir/etc/configurations/Default.conf"; touch "$conf"; chmod 600 "$conf"
esc() { printf %s "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
setkey() {  # setkey Key value — replace the key's line, else append; the value is a quoted string
  k=$1; v=$(esc "$2"); tmp=$(mktemp "$conf.XXXXXX")
  grep -vE "^[[:space:]]*$k[[:space:]]*[=:]" "$conf" > "$tmp"; printf '%s = "%s"\n' "$k" "$v" >> "$tmp"
  cat "$tmp" > "$conf"; rm -f "$tmp"
}
setkey DatabaseType PostgreSQL
setkey DatabaseJdbcUrl "jdbc:postgresql://$db_host:$db_port/$MX_DB_NAME"
setkey DatabaseName "$MX_DB_NAME"
setkey DatabaseUserName "$MX_DB_USER"
setkey DatabasePassword "${MX_DB_PASSWORD:-}"
setkey AdminUserName "${MX_ADMIN_USER:-MxAdmin}"
setkey AdminPassword "$MX_ADMIN_PASSWORD"
setkey SecurityLevel "${MX_SECURITY_LEVEL:-CHECKEVERYTHING}"
[ -z "${MX_CONF_EXTRA:-}" ] || printf '%s\n' "$MX_CONF_EXTRA" >> "$conf"
echo "mendix-postgres-run: wrote $conf (db $db_host:$db_port/$MX_DB_NAME as $MX_DB_USER, admin ${MX_ADMIN_USER:-MxAdmin}, no include file())"
[ $start = 1 ] || exit 0
[ -x "$dir/bin/start" ] || die "$dir/bin/start missing or not executable"
command -v java >/dev/null 2>&1 || { . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 2; }
mkdir -p "$dir/log"; : > "$dir/log/start.out"; chmod 600 "$dir/log/start.out"
( cd "$dir" && nohup bin/start </dev/null >>log/start.out 2>&1 & echo $! > "$dir/log/start.pid" )
port=${MX_APP_PORT:-8080}; i=0
while [ $i -lt 180 ]; do
  c=$(curl -s -m 3 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/" 2>/dev/null)
  case "$c" in 2??|3??|401|403) echo "mendix-postgres-run: answering on http://127.0.0.1:$port/ (HTTP $c, pid $(cat "$dir/log/start.pid"))"; exit 0 ;; esac
  sleep 2; i=$((i+2)); done
echo "mendix-postgres-run: nothing answered on $port after 180 s; last log lines:" >&2
tail -15 "$dir/log/start.out" | sed -E 's/((assword|PASSWORD)[^A-Za-z0-9]{1,4})[^ ,)"]+/\1<redacted>/g' >&2; exit 1
