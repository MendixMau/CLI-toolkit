#!/usr/bin/env bash
# bin/warm-app.sh up|check|test|status|mark|url|down — keep ONE warm app for the whole session, restarted only when the model moved.
#
#   up      start the MCP server if needed (bin/mendix-serve.sh start), then start the app — (start-app!) on CLI 0.x,
#           (start-app! 'keep-data) on 11.16.x (start_form below) — only when the saved model,
#           theme, widgets or JS actions changed since the served-model stamp, or the app does not answer. Prints the
#           `applied` word: reload (page/flow change, ~7 s), restart (domain/security, ~20 s), styling (SCSS, 0.4 s),
#           or `fresh` (nothing to do, 0 s).
#   check   [<row>] — the row gate on the warm server, one call: (check-build!), MxBuild on the files on disk, and
#           (app-diagnostics 'error 'storage), the CLI's own rules and its storage errors. ~2-4 s after a change (the first call of a session ~45 s: MxBuild
#           starts), against 8-14 s for `mendix-gate.sh check`, and stricter: `mendix app check` never parses an access rule's
#           XPath and never compiles Java. Field, CLI 0.9.0-beta: a rule on System.owner of an entity that stores no owner
#           (CE0161) and a Java syntax error both read `0 errors`, exit 0, at every report level; this went red on both.
#           PASS needs exactly (passed #t) and an empty list. Refused after a git pull or checkout under the running server,
#           which would go on checking the old model (bin/mendix-serve.sh stop, then again); a .mpr overwritten in place
#           (cp) is not noticed. A CLI without check-build!, or an app under apps/<App>/: use bin/mendix-gate.sh. Exit and GATE-LOG line (`check`) as the gate's: 0 PASS · 1 FAIL ·
#           2 could not run, or unsaved changes · 4 the server is held. The app does not have to run; one that does reads
#           stale afterwards (MxBuild wrote deployment/web), so `up` reloads it.
#   test    [<Module>|<Module.TEST_x>]... — `up`, then the native testflows on the warm app: (run-tests! 'X) per name, or
#           (run-tests!) for all. About 1 s when the app is fresh, 3 s with a reload, against ~55 s for `bin/mendix-gate.sh test`, which
#           builds and starts an app of its own. `up` first is the point: (run-tests!) runs the model the app SERVES, so
#           on a stale app a rule broken and saved after the last start still read passed (field, CLI 0.9). Refused on
#           unsaved changes for the same reason. The gate's verdicts and exit codes: 0 PASS (passed >= 1, 0 failed, 0
#           errors, and every testflow on disk ran: files changed under a running server, a git pull, leave tests it does not
#           know, and it skipped a red one without a word) · 1 FAIL with each message · 3 PENDING (no testflow ran) · 2 could not run · 4 the server is held.
#           What the count is for, and what it is not (field, CLI 0.9.0-beta): (start-app!) builds the files on disk, not the
#           server's memory, so a rule or an assert changed by a pull goes red here although the server still shows the old
#           one. Only the LIST of testflows comes from its memory: a new one is skipped (counted here), a removed one is
#           not run. The count proves that each testflow on disk ran, not that every rule has one. `(save!)` is no probe
#           for this: on such a server with nothing unsaved it answers (saved #t) and writes nothing.
#           One `test` line in docs/progress/GATE-LOG.tsv, as the gate writes it.
#   status  exit 0 when the app answers and the stamp matches the files on disk; 3 when stale or down (prints why).
#   mark    the lead ran (start-app!) through its own MCP client (mcp__mendix__apply): record the stamp for it. The stamp
#           is taken now, after that start: run it right after, with no save in between, or that save reads as served.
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
# app is built from (name, size and mtime of *.mpr, mprcontents/, theme/, themesource/, widgets/, javascriptsource/, javasource/ without
# its generated proxies/, userlib/, vendorlib/), taken BEFORE the start, so a save while it builds reads stale after it,
# the applied word, the URL, the time. It never holds a password: the (start-app!) result can carry sign-in
# credentials, so only its url and applied words are read from it, and it is never printed.
#
# SEVERAL CLIENTS. On CLI 0.9 this script works beside the lead's Claude session. Before 0.9 a server takes one client: when
# that session holds it, mcp-call.py gets HTTP 409, and `up` then exits 4 and says to run (start-app!) through mcp__mendix__apply, then `bin/warm-app.sh mark`. A reviewer never restarts the app.
# Exit: 0 ok · 1 the app did not start · 2 usage / no model · 3 stale or down (status) · 4 the server is held by another client (before CLI 0.9).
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
for sub in ('mprcontents', 'theme', 'themesource', 'widgets', 'javascriptsource', 'javasource', 'userlib', 'vendorlib'):
    for dp, dn, fn in os.walk(os.path.join(app, sub)):
        # javasource/<Module>/proxies is generated from the model by the start itself (as _common.sh mxtk_java_fp)
        if sub == 'javasource' and os.path.dirname(dp) == os.path.join(app, sub) and 'proxies' in dn: dn.remove('proxies')
        dn.sort()
        for f in sorted(fn):
            q = os.path.join(dp, f); st = os.stat(q)
            h.update(('%s|%d|%d\n' % (os.path.relpath(q, app), st.st_size, st.st_mtime_ns)).encode())
print(h.hexdigest())
PY
}
# web_mark: the content of two files the running app serves from deployment/web. `bin/mendix-gate.sh build` writes that
# folder under the app (field, CLI 0.9: the production stylesheet in place of the served one; on 11.16 page bundles went
# missing), and no model file changes with it. Two builds of one model differ here too, so any build under the app, the
# server's own (check-build!) included, costs one reload (~3 s) at the next `up`.
web_mark() { cat "$app/deployment/web/theme.compiled.css" "$app/deployment/web/dist/index.js" 2>/dev/null | cksum | tr ' ' -; }
served() { [ "$(field fingerprint)" = "$(fingerprint)" ] && { [ -z "$(field web)" ] || [ "$(field web)" = "$(web_mark)" ]; }; }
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
write_stamp() {  # <applied> <url> <by> <fingerprint>
  mkdir -p "$state"; umask 077
  printf 'fingerprint=%s\nweb=%s\napplied=%s\nurl=%s\nby=%s\nat=%s\n' "$4" "$(web_mark)" "$1" "$2" "$3" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$stamp.tmp" && mv "$stamp.tmp" "$stamp"
}

# settled <out> <rc>: a call that outlives one request answers `(in-progress ...)`; ask with a read until it finishes.
settled() {
  out="$1"; rc="$2"; local i=0
  while [ "$rc" -eq 0 ] && [ $i -lt 20 ]; do
    case "$out" in *"(in-progress"*) ;; *) break ;; esac
    out="$("$PY" "$here/mcp-call.py" read "(app-status)" --app "$name" 2>&1)"; rc=$?; i=$((i+1))
  done
}
# held: `test` cannot reach the server; name what the client that holds it runs, in the order that tests the saved model.
held() {
  if [ "$gate" = check ]; then
    echo "warm-app: another client (the lead's Claude session) holds the MCP server. Run (save!), then $CHECK through mcp__mendix__apply: clean is exactly ((build-checked (passed #t)) ()). After a git pull or checkout under that server use bin/mendix-gate.sh check" >&2
    test_note FAULT 0; exit 4
  fi
  local f="(run-tests!)"; [ -n "$what" ] && f="(run-tests! '${what%% *})"
  echo "warm-app: another client (the lead's Claude session) holds the MCP server. In this order: (save!), then $(start_form), both through mcp__mendix__apply; bin/warm-app.sh mark in the shell; then $f through mcp__mendix__apply" >&2
  test_note FAULT 0; exit 4
}
# test_note <result> <seconds>: the gate's log line (bin/mendix-gate.sh note()); a `test` line is no model change (gate-check 6).
gate=test
# The build first: an answer over 18000 characters is cut at its end, and the build verdict must not be what goes. 'storage:
# damaged units (a copied document with its inner ids kept: CE7609), which `mendix app check` reports and a build passes.
CHECK="(list (check-build!) (app-diagnostics 'error 'storage))"
test_note() {
  mkdir -p "$root/docs/progress"; local g="$root/docs/progress/GATE-LOG.tsv"
  [ -f "$g" ] || printf 'time\trow\tgate\tresult\tseconds\n' > "$g"
  printf '%s\t%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "${what:-all}" "$gate" "$1" "$2" >> "$g"
}

# gate_ready: what `check` and `test` need first: no unresolved merge, a server that answers, a model with nothing unsaved.
gate_ready() {
  if [ -e "$app/mendix-merge-pending" ]; then
    echo "GATE $gate FAIL: unresolved merge: $app/mendix-merge-pending exists. Its 'verify:' line is the command to run (exit 0 clears it), or put MINE's copy back and delete the file: skills/mendixcli-existing-app.md"
    test_note FAIL 0; exit 1
  fi
  if [ -e "$app/modeler-merge-marker" ]; then
    echo "GATE $gate FAIL: unresolved merge: $app/modeler-merge-marker exists. Resolve it in Studio Pro, or restore the .mpr from git and delete modeler-merge-marker, then re-run: skills/mendixcli-existing-app.md"
    test_note FAIL 0; exit 1
  fi
  "$here/mendix-serve.sh" start >/dev/null || { echo "GATE $gate COULD NOT RUN: bin/mendix-serve.sh start failed"; test_note FAULT 0; exit 2; }
  # (apps) prints (unsaved #f), or (unsaved #t) while the server holds changes no (save!) wrote: the app cannot be
  # serving those. Any other answer is not a yes.
  out="$("$PY" "$here/mcp-call.py" read "(apps)" --app "$name" 2>&1)"
  case "$out" in
    *"HTTP 409"*) held ;;
    *"(unsaved #t)"*) echo "GATE $gate REFUSED: the model has unsaved changes and the gate reads the saved one: (save!), then again"; test_note REFUSED 0; exit 2 ;;
    *"(unsaved #f)"*) ;;
    *) echo "GATE $gate COULD NOT RUN: (apps) did not say whether the model is saved: $(printf '%s' "$out" | head -c 300)"; test_note FAULT 0; exit 2 ;;
  esac
}

case "${1:-}" in
  up)
    "$here/mendix-serve.sh" start >/dev/null || { echo "warm-app: bin/mendix-serve.sh start failed" >&2; exit 1; }
    if [ "${2:-}" != --force ] && answers && served; then
      echo "warm-app: fresh — the app serves the saved model ($(base_url)); no start"; exit 0
    fi
    t0=$(date +%s)
    form="$(start_form)"; fp="$(fingerprint)"
    out="$("$PY" "$here/mcp-call.py" apply "$form" --app "$name" 2>&1)"; rc=$?
    # A cold start outlives one call: 0.0.11 answers `(in-progress "apply" (elapsed 60))` and keeps going; asking
    # again (a read) waits for it and returns `(job-finished <the start's result>)`. Never resend the start itself.
    settled "$out" "$rc"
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
    write_stamp "${applied:-unknown}" "${url%/}" warm-app "$fp"
    echo "warm-app: applied ${applied:-unknown} in $(( $(date +%s) - t0 )) s — $(base_url)" ;;
  check)
    gate=check; what="${2:--}"; gate_ready
    # The CLI's rules read the server's memory. After a pull or a checkout that is the old model, and it answered clean on
    # errors `mendix app check` finds in the files. The server writes its saves into the .mpr it opened; git puts a new file
    # in its place, so another inode than the one bin/mendix-serve.sh recorded means the server is behind.
    loaded="$(cat "$state/server.mpr" 2>/dev/null)"; now="$(ls -di "$mpr" | awk '{print $1}')"
    if [ -z "$loaded" ] || [ "$loaded" != "$now" ]; then
      [ -n "$loaded" ] && why="the model files were replaced under the MCP server (a git pull, a checkout), which still holds the old model" \
        || why="bin/mendix-serve.sh did not record which model file this server loaded (started by an older copy, or by another tool)"
      echo "GATE check REFUSED: $why. bin/mendix-serve.sh stop, then again; or bin/mendix-gate.sh check"; test_note REFUSED 0; exit 2
    fi
    t0=$(date +%s); out="$("$PY" "$here/mcp-call.py" apply "$CHECK" --app "$name" 2>&1)"; rc=$?; settled "$out" "$rc"
    t=$(( $(date +%s) - t0 )); case "$out" in *"HTTP 409"*) held ;; esac
    # PASS is one literal answer: built, and an empty list. An error of a shape nobody foresaw is then not a pass.
    case "$out" in
      *"((build-checked (passed #t)) ())"*) [ "$rc" -eq 0 ] && { echo "GATE check PASS: 0 errors (MxBuild on the warm server + the CLI's rules, ${t}s)"; test_note PASS "$t"; exit 0; } ;;
      *"(build-checked (passed #f)"*|*"(build-checked (passed #t))"*"(diagnostic error "*)
        errs="$(printf '%s' "$out" | grep -oE '\((diagnostic error [A-Z]+[0-9]+ [^"]*|compile-error "[^"]*" [0-9]+ |error )"([^"\\]|\\.)*"' | sed -E 's/^\(/  /' | awk '!seen[$0]++')"
        n="$(printf '%s\n' "$errs" | grep -cE '^  (diagnostic error|compile-error) ')"
        case "$out" in *"(truncated "*|*"(cut (limit"*) n="$n or more" ;; esac
        [ "$n" = 0 ] && n="the build failed and named no error in the model:" || n="$n error(s)"
        echo "GATE check FAIL: $n (MxBuild on the warm server + the CLI's rules, ${t}s)"
        if [ -n "$errs" ]; then printf '%s\n' "$errs" | head -40; else printf '%s' "$out" | head -c 600; echo; fi
        test_note FAIL "$t"; exit 1 ;;
    esac
    echo "GATE check COULD NOT RUN: $(printf '%s' "$out" | head -c 600)"; test_note FAULT "$t"; exit 2 ;;
  test)
    shift; what="$*"
    for n in "$@"; do case "$n" in *[!A-Za-z0-9_.]*|-*|'') echo "warm-app: test takes module or testflow names, not '$n'" >&2; exit 2 ;; esac; done
    gate_ready
    "$here/warm-app.sh" up || { rc=$?; [ $rc = 4 ] && held; test_note FAULT 0; exit 2; }
    mkdir -p "$state"
    disk="$("$PY" "$here/model-impact.py" testflows "$app" 2>"$state/testflows.err")" || {
      echo "GATE test COULD NOT RUN: the testflows on disk could not be listed ($(tail -1 "$state/testflows.err" | head -c 200)); use bin/mendix-gate.sh test with no app up"; test_note FAULT 0; exit 2; }
    disk="${disk//$'\r'/}"   # Python on Windows writes CRLF; a name with a CR matches nothing
    if [ $# -gt 0 ]; then disk="$(for n in "$@"; do printf '%s\n' "$disk" | awk -v n="$n" '$0 == n || index($0, n ".") == 1'; done | LC_ALL=C sort -u)"; fi
    t0=$(date +%s); np=0; nf=0; ne=0; bad=""; ran=""
    for n in "${@:-}"; do
      form="(run-tests!)"; [ -n "$n" ] && form="(run-tests! '$n)"
      out="$("$PY" "$here/mcp-call.py" apply "$form" --app "$name" 2>&1)"; rc=$?; settled "$out" "$rc"
      sum="$(printf '%s' "$out" | grep -oE '\(summary \(passed [0-9]+\) \(failed [0-9]+\) \(errors [0-9]+\)' | head -1)"
      case "$out" in *"HTTP 409"*) held ;; esac
      if [ "$rc" -ne 0 ] || [ -z "$sum" ]; then
        echo "GATE test COULD NOT RUN ($form): $(printf '%s' "$out" | head -c 400)"; test_note FAULT $(( $(date +%s) - t0 )); exit 2
      fi
      ran="$ran$(printf '%s' "$out" | grep -oE '\(test [A-Za-z0-9_.]+ ' | awk '{print $2}')"$'\n'
      set -- $(printf '%s' "$sum" | grep -oE '[0-9]+'); np=$((np+$1)); nf=$((nf+$2)); ne=$((ne+$3))
      bad="$bad$(printf '%s' "$out" | grep -oE '\(test [A-Za-z0-9_.]+ \(status (failed|error)[a-z]*\) \(duration-ms [0-9]+\) \(message "([^"\\]|\\.)*"' \
        | sed -E 's/^\(test ([^ ]+) \(status ([a-z]+)\).*\(message "(.*)"$/  \2 \1: \3/')"$'\n'
    done
    t=$(( $(date +%s) - t0 ))
    if [ $((nf+ne)) -gt 0 ]; then echo "GATE test FAIL: $np passed, $nf failed, $ne errors (${what:-all testflows}, warm app, ${t}s)"; printf '%s' "$bad" | sed '/^$/d'; test_note FAIL "$t"; exit 1; fi
    miss="$(printf '%s\n' "$disk" | while IFS= read -r n; do [ -n "$n" ] && ! grep -qxF -- "$n" <<<"$ran" && printf ' %s' "$n"; done)"
    if [ -n "$miss" ]; then
      echo "GATE test COULD NOT RUN: $(printf '%s\n' "$ran" | grep -c .) of $(printf '%s\n' "$disk" | grep -c .) testflows on disk ran; not known to the MCP server:$miss. The files changed under it (a git pull, a checkout): bin/mendix-serve.sh stop, then test again"
      test_note FAULT "$t"; exit 2
    fi
    if [ "$np" -lt 1 ]; then echo "GATE test PENDING: no testflow ran (${what:-all testflows}); a gate with nothing to run is not green"; test_note PENDING "$t"; exit 3; fi
    echo "GATE test PASS: $np passed, 0 failed, 0 errors (${what:-all testflows}, warm app, ${t}s)"; test_note PASS "$t" ;;
  status)
    if ! answers; then echo "warm-app: down — nothing answers at $(base_url)/"; exit 3; fi
    if [ "$(field fingerprint)" != "$(fingerprint)" ]; then echo "warm-app: stale — the saved model, theme or widgets changed after the last (start-app!) ($(field at))"; exit 3; fi
    served || { echo "warm-app: stale — another build (bin/mendix-gate.sh build) rewrote deployment/web under the app after the last (start-app!) ($(field at))"; exit 3; }
    echo "warm-app: fresh — applied $(field applied) at $(field at), $(base_url)"; exit 0 ;;
  mark)
    answers || { echo "warm-app: nothing answers at $(base_url)/ — start the app first" >&2; exit 3; }
    write_stamp "${2:-unknown}" "$(base_url)" lead "$(fingerprint)"; echo "warm-app: stamped the served model (by the lead)" ;;
  url) base_url; echo ;;
  form) start_form; echo ;;
  down)
    "$PY" "$here/mcp-call.py" apply "(stop-app!)" --app "$name" >/dev/null 2>&1 || true
    "$here/mendix-serve.sh" stop; rm -f "$stamp" ;;
  *) echo "usage: $0 up [--force]|check [<row>]|test [<Module>|<Module.TEST_x>]...|status|mark [applied]|url|form|down" >&2; exit 2 ;;
esac
