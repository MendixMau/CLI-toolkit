#!/usr/bin/env bash
# bin/warm-app.sh up|status|mark|url|down — keep ONE warm app for the whole session, restarted only when the model moved.
#
#   up      start the MCP server if needed (bin/mendix-serve.sh start), then start the app — (start-app!) on CLI 0.x,
#           (start-app! 'keep-data) on 11.16.x (start_form below) — only when the saved model,
#           theme, widgets or JS actions changed since the served-model stamp, or the app does not answer. Prints the
#           `applied` word: reload (page/flow change, ~7 s), restart (domain/security, ~20 s), styling (SCSS, 0.4 s),
#           or `fresh` (nothing to do, 0 s).
#   status  exit 0 when the app answers and the stamp matches the files on disk; 3 when stale or down (prints why).
#   mark    the lead ran (start-app!) through its own MCP client (mcp__mendix__apply): record the stamp for it.
#   url     print the app's base URL (env BASE, else the URL the last start returned, else the model's Default port).
#   form    print the start form this CLI takes (see start_form).
#   down    (stop-app!) and stop the server, only when bin/mendix-serve.sh started it here (end of session).
#
# WHY (speed experiment E1, CLI 0.0.11-beta, 2026-12-20). The 10-15 minutes of a review round were a fresh package
# build, not Mendix: on a running app `apply` + `(save!)` + `(start-app!)` serves a page change in ~7 s, a domain or
# security change in ~20 s and an SCSS change in 0.4 s, with the data kept. `mendix app run` never warms up (33-41 s
# every time) and stopping the server makes MxBuild cold again, so neither belongs in the loop. A `(start-app!)` with
# nothing changed still costs 8-9 s: the stamp is what lets a LOOK skip it.
#
# The stamp, .mendix-serve/served-model (git-ignored with the rest of .mendix-serve/): fingerprint of the files the
# app is built from (name, size and mtime of *.mpr, mprcontents/, theme/, themesource/, widgets/, javascriptsource/),
# the applied word, the URL, the time. It never holds a password: the (start-app!) result can carry sign-in
# credentials, so only its url and applied words are read from it, and it is never printed.
#
# ONE CLIENT PER SERVER. When the lead's Claude session holds the MCP server, mcp-call.py gets HTTP 409: `up` then exits
# 4 and says to run (start-app!) through mcp__mendix__apply, then `bin/warm-app.sh mark`. A reviewer never restarts the app.
# Exit: 0 ok · 1 the app did not start · 2 usage / no model · 3 stale or down (status) · 4 the server is held by another client.
set -u
here="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$here/.." && pwd)"
state="$root/.mendix-serve"; stamp="$state/served-model"
PY=""; for c in "${PYTHON:-}" python3 python; do  # portability-ok: interpreter probe
  [ -n "$c" ] && command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { PY="$c"; break; }
done
[ -n "$PY" ] || { echo "warm-app: no Python 3" >&2; exit 2; }
app=""; for d in "$root" "$root/app"; do ls "$d"/*.mpr >/dev/null 2>&1 && { app="$d"; break; }; done
[ -n "$app" ] || { echo "warm-app: no .mpr at $root or $root/app" >&2; exit 2; }
mpr="$(ls "$app"/*.mpr | head -1)"; name="$(basename "$mpr" .mpr)"

fingerprint() {
  "$PY" - "$app" <<'PY'
import hashlib, os, sys
app = sys.argv[1]; h = hashlib.sha256()
for top in sorted(os.listdir(app)):
    p = os.path.join(app, top)
    if top.endswith('.mpr') and os.path.isfile(p):
        st = os.stat(p); h.update(('%s|%d|%d\n' % (top, st.st_size, st.st_mtime_ns)).encode())
for sub in ('mprcontents', 'theme', 'themesource', 'widgets', 'javascriptsource'):
    for dp, dn, fn in os.walk(os.path.join(app, sub)):
        dn.sort()
        for f in sorted(fn):
            q = os.path.join(dp, f); st = os.stat(q)
            h.update(('%s|%d|%d\n' % (os.path.relpath(q, app), st.st_size, st.st_mtime_ns)).encode())
print(h.hexdigest())
PY
}
field() { [ -s "$stamp" ] && sed -n "s/^$1=//p" "$stamp" | head -1; }
# The data-keeping start depends on the CLI (mendixcli-gotchas.md): 0.x (0.0.7, 0.0.11, 0.9) keeps the data with a bare (start-app!) and
# 0.0.11 refuses 'keep-data (MML2002); 11.16.x empties the database without 'keep-data (ham/SMOKE-LINUX-11.16.1.md row 6).
# MXTK_START_FORM overrides; an unreadable version falls back to the bare form, which never errors on 0.0.11.
start_form() {
  [ -n "${MXTK_START_FORM:-}" ] && { printf '%s' "$MXTK_START_FORM"; return; }
  local v
  . "$here/mendix-bin.sh" 2>/dev/null && resolve_mendix_bin >/dev/null 2>&1 || true
  v="$("${MENDIX:-mendix}" --version 2>/dev/null | head -1 | grep -oE '[0-9]+\.[0-9]+' | head -1)"
  case "$v" in 0.*|'') printf '(start-app!)' ;; *) printf "(start-app! 'keep-data)" ;; esac
}
model_url() {
  "$PY" "$here/model-impact.py" inventory "$app" --module __none__ 2>/dev/null | "$PY" -c 'import json,sys; print(json.load(sys.stdin).get("defaultUrl") or "")' 2>/dev/null
}
base_url() { local u="${BASE:-$(field url)}"; [ -n "$u" ] || u="$(model_url)"; printf '%s' "${u%/}"; }
answers() { local c; c="$(curl -s -m 3 -o /dev/null -w '%{http_code}' "$(base_url)/" 2>/dev/null)"; [ "$c" = 200 ]; }
write_stamp() {  # <applied> <url> <by>
  mkdir -p "$state"; umask 077
  printf 'fingerprint=%s\napplied=%s\nurl=%s\nby=%s\nat=%s\n' "$(fingerprint)" "$1" "$2" "$3" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$stamp.tmp" && mv "$stamp.tmp" "$stamp"
}

case "${1:-}" in
  up)
    "$here/mendix-serve.sh" start >/dev/null || { echo "warm-app: bin/mendix-serve.sh start failed" >&2; exit 1; }
    if [ "${2:-}" != --force ] && answers && [ "$(field fingerprint)" = "$(fingerprint)" ]; then
      echo "warm-app: fresh — the app serves the saved model ($(base_url)); no start"; exit 0
    fi
    t0=$(date +%s)
    form="$(start_form)"
    out="$("$PY" "$here/mcp-call.py" apply "$form" --app "$name" 2>&1)"; rc=$?
    # A cold start outlives one call: 0.0.11 answers `(in-progress "apply" (elapsed 60))` and keeps going; asking
    # again (a read) waits for it and returns `(job-finished <the start's result>)`. Never resend the start itself.
    i=0
    while [ $rc -eq 0 ] && [ $i -lt 20 ]; do
      case "$out" in *"(in-progress"*) ;; *) break ;; esac
      out="$("$PY" "$here/mcp-call.py" read "(app-status)" --app "$name" 2>&1)"; rc=$?; i=$((i+1))
    done
    if [ $rc -ne 0 ]; then
      case "$out" in *"HTTP 409"*)
        echo "warm-app: another client (the lead's Claude session) holds the MCP server. Run $form through mcp__mendix__apply, then: bin/warm-app.sh mark" >&2; exit 4 ;; esac
      printf '%s\n' "$out" | sed -E 's/\(sign-in.*//' | head -c 600 >&2; echo >&2; exit 1
    fi
    applied="$(printf '%s' "$out" | grep -oE '\(applied [a-z-]+\)' | head -1 | sed -E 's/\(applied ([a-z-]+)\)/\1/')"
    url="$(printf '%s' "$out" | grep -oE '\(url "[^"]+"\)' | head -1 | sed -E 's/\(url "([^"]+)"\)/\1/')"
    # 11.16 / early 0.0.x: (app running (url …) (applied …)); 0.0.11: (app-started (state running) (url …) (applied …))
    case "$out" in *"(app running"*|*"(state running)"*) ;; *)
      echo "warm-app: $form did not report a running app:" >&2; printf '%s\n' "$out" | sed -E 's/\(sign-in.*//' | head -c 600 >&2; echo >&2; exit 1 ;; esac
    write_stamp "${applied:-unknown}" "${url%/}" warm-app
    echo "warm-app: applied ${applied:-unknown} in $(( $(date +%s) - t0 )) s — $(base_url)" ;;
  status)
    if ! answers; then echo "warm-app: down — nothing answers at $(base_url)/"; exit 3; fi
    if [ "$(field fingerprint)" != "$(fingerprint)" ]; then echo "warm-app: stale — the saved model, theme or widgets changed after the last (start-app!) ($(field at))"; exit 3; fi
    echo "warm-app: fresh — applied $(field applied) at $(field at), $(base_url)"; exit 0 ;;
  mark)
    answers || { echo "warm-app: nothing answers at $(base_url)/ — start the app first" >&2; exit 3; }
    write_stamp "${2:-unknown}" "$(base_url)" lead; echo "warm-app: stamped the served model (by the lead)" ;;
  url) base_url; echo ;;
  form) start_form; echo ;;
  down)
    "$PY" "$here/mcp-call.py" apply "(stop-app!)" --app "$name" >/dev/null 2>&1 || true
    "$here/mendix-serve.sh" stop; rm -f "$stamp" ;;
  *) echo "usage: $0 up [--force]|status|mark [applied]|url|form|down" >&2; exit 2 ;;
esac
