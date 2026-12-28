#!/usr/bin/env bash
# demo-login-tiles.sh: one button per demo user on the app's own sign-in page, on the builder's machine only.
#
#   DEMO_PW=... bin/demo-login-tiles.sh          write the tiles (users: tests/users.json, {"role label": "login name"})
#   bin/demo-login-tiles.sh --remove             take them out again
#   bin/demo-login-tiles.sh --check              0 = no tiles, or tiles whose password file is untracked and ignored
#   bin/demo-login-tiles.sh --check --strict     0 = no tiles at all. bin/mendix-gate.sh runs this before every build that
#                                                leaves the machine (row `release`, --keep) and REFUSES on 1
#   --project DIR                                the project root (default: the folder above this script)
#
# WHAT IT WRITES, per app folder (the root, app/, apps/*/) that has a sign-in page:
#   theme/web/demo-login.local.js   names AND the password. Not written before it is ignored in the repository
#                                   that holds this folder (it can be another one than the project's); with no repository
#                                   yet, before an ignore line for a later `git init` stands in the app folder's .gitignore.
#                                   The bare name also goes in the project root's .gitignore, when that repository holds the folder.
#                                   Git gives any other error: refused, nothing written.
#   theme/web/login.html            a loader between <!-- DEMO-LOGIN-BEGIN --> and <!-- DEMO-LOGIN-END -->: no name, no
#                                   password; it does nothing unless the address is localhost, 127.0.0.1 or [::1]
#   deployment/web/                 the same two, when the app was built here before: that is the copy a running app
#                                   serves, so a browser reload shows the tiles
#
# WHY IT MUST GO BEFORE A DEPLOY. The host check hides the buttons, not the file: demo-login.local.js is a static file,
# and on a server anybody who knows its address can read every name and the password.
#
# The strict check reads files, never the word of a person. It prints how many pages it read, and answers 3, not 0, when
# there was no sign-in page to read. The package itself is read once more by `mendix-gate.sh release-strip`.
# Never prints a password. Exit: 0 done or clean · 1 check failed · 2 usage · 3 could not run, nothing changed.
# Producer: a person or agent before a demo (skills/live-demo-autopilot.md, poc-build.md); nothing runs the write step by itself.
set -uo pipefail
MODE=add; STRICT=0; root="$(cd "$(dirname "$0")/.." && pwd)"
while [ $# -gt 0 ]; do
  case "$1" in
    --remove) MODE=remove ;;
    --check) MODE=check ;;
    --strict) STRICT=1 ;;
    --project) [ -d "${2:-}" ] || { echo "usage: --project <dir>" >&2; exit 2; }; root="$(cd "$2" && pwd)"; shift ;;
    -h|--help) sed -n '2,28p' "$0"; exit 0 ;;
    *) echo "usage: demo-login-tiles.sh [--remove | --check [--strict]] [--project DIR]" >&2; exit 2 ;;
  esac
  shift
done
[ "$STRICT" = 0 ] || [ "$MODE" = check ] || { echo "usage: --strict goes with --check" >&2; exit 2; }
NAME=demo-login.local.js
B='<!-- DEMO-LOGIN-BEGIN -->'; E='<!-- DEMO-LOGIN-END -->'
webs() {  # every web folder of every app in the project, one per line
  for _a in "$root" "$root"/app "$root"/apps/*; do
    for _w in "$_a/theme/web" "$_a/deployment/web"; do [ ! -d "$_w" ] || printf '%s\n' "$_w"; done
  done
}
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_PREFIX  # set by git inside a hook: they would answer for another folder
TMPG=""; trap '[ -z "$TMPG" ] || rm -rf "$TMPG"' EXIT
gits() {  # gits <web folder>: GS=repo|none|err, GTOP=its repository, GMSG=what git said. Only "no repository here or above" is `none`
  GTOP="$(LC_ALL=C git -C "$1" rev-parse --show-toplevel 2>&1)" && { GS=repo; GTOP="$(cd "$GTOP" 2>/dev/null && pwd -P)" && [ -n "$GTOP" ] || { GS=err; GMSG="its repository folder cannot be opened"; }; return 0; }
  GMSG="$(printf '%s\n' "$GTOP" | head -1)"; GTOP=""
  case "$GMSG" in *"not a git repository (or any"*) GS=none ;; *) GS=err ;; esac
}
appdir() { (cd "$1/../.." && pwd); }
# tracked <web folder>: 0 yes, 1 no, 2 git gave an error. After gits.
tracked() {
  [ "$GS" = repo ] || return 1
  _t="$(git -C "$1" ls-files -- "$NAME" 2>/dev/null)" || return 2
  [ -n "$_t" ]
}
# ignored <web folder>: after gits. With no repository the question goes to an empty one made for it, with the app folder as its
# files: that is what a later `git init` there would answer.
ignored() {
  case "$GS" in
    repo) git -C "$1" check-ignore -q -- "$NAME" 2>/dev/null ;;
    none) [ -n "$TMPG" ] || { TMPG="$(mktemp -d "${TMPDIR:-/tmp}/tiles-git.XXXXXX")" && git init -q "$TMPG" >/dev/null 2>&1 || return 1; }
      _a="$(appdir "$1")"; git -C "$_a" --git-dir="$TMPG/.git" --work-tree="$_a" check-ignore -q -- "${1#"$_a"/}/$NAME" 2>/dev/null ;;
    *) return 1 ;;
  esac
}
addline() {  # addline <folder> <line>: at the end of its .gitignore, with the line ends that file has
  gi="$1/.gitignore"; nl=""; eol=""
  [ -s "$gi" ] && [ -n "$(tail -c 1 "$gi")" ] && nl=1
  if [ -f "$gi" ] && [ "$(tr -cd '\r' < "$gi" | wc -c | tr -d ' ')" -gt 0 ]; then eol=$(printf '\r'); fi
  { [ -z "$nl" ] || printf '%s\n' "$eol"; printf '%s%s\n' "$2" "$eol"; } 2>/dev/null >> "$gi"
}
# block <page>: none | empty | filled | broken
block() {
  awk -v b="$B" -v e="$E" '
    index($0, b) { nb++; inb = 1; next }
    index($0, e) { ne++; if (!inb) bad = 1; inb = 0; next }
    inb && $0 !~ /^[ \t\r]*$/ { n++ }
    /demo-login\.local\.js/ && !inb { stray = 1 }
    END { if (nb + ne == 0) print (stray ? "filled" : "none"); else if (nb != 1 || ne != 1 || bad) print "broken"; else print (n || stray ? "filled" : "empty") }' "$1"
}

if [ "$MODE" = check ]; then
  pages=0; folders=0; tiles=0; bad=0; ign=0; norepo=0
  gits "$root"; rtop="$GTOP"
  while IFS= read -r w; do
    [ -n "$w" ] || continue
    folders=$((folders + 1)); rel="${w#"$root"/}"
    if [ -e "$w/$NAME" ]; then
      tiles=1
      if [ "$STRICT" = 1 ]; then echo "FAIL $rel/$NAME is there: demo names and the password, as a file that ships with the app"; bad=1; fi
      gits "$w"; tracked "$w"; t=$?
      if [ "$GS" = err ] || [ $t = 2 ]; then echo "FAIL $rel/$NAME holds a password, and git did not say whether it would take it: ${GMSG:-git ls-files failed}"; bad=1
      elif [ $t = 0 ]; then echo "FAIL $rel/$NAME is in git and holds a password: git rm --cached it and change the password"; bad=1
      elif ! ignored "$w"; then
        if [ "$GS" = none ]; then echo "FAIL $rel/$NAME holds a password; there is no git repository yet, and no ignore line for a later one"
        else echo "FAIL $rel/$NAME is not git-ignored and holds a password"; fi; bad=1
      elif [ "$GS" = none ]; then norepo=$((norepo + 1)); else ign=$((ign + 1)); fi
    else gits "$w"   # gone from the disk, still in git: the project's own repository is read below, one of theme/ or app/ here
      if [ "$GTOP" != "$rtop" ] && tracked "$w"; then echo "FAIL $rel/$NAME is in git and holds a password: git rm --cached it and change the password"; bad=1; fi
    fi
    if [ -f "$w/login.html" ]; then
      pages=$((pages + 1)); st="$(block "$w/login.html")"
      case "$st" in
        filled) tiles=1; [ "$STRICT" = 0 ] || { echo "FAIL $rel/login.html has the tiles in it"; bad=1; }
          # git's own copy, not the file: a loader that was committed reaches every clone
          if git -C "$w" show :./login.html 2>/dev/null | grep -qF "$B"; then
            echo "NOTE $rel/login.html is in git with the tiles' loader in it (no name, no password): take it out with --remove and commit"; fi ;;
        broken) tiles=1; echo "FAIL $rel/login.html has a broken pair of DEMO-LOGIN markers: repair it by hand"; bad=1 ;;
      esac
    fi
  done <<EOF
$(webs)
EOF
  # anywhere in the project's repository, also in a folder this script does not know; a file that is in git and no longer on
  # disk (after --remove) is still in every clone. The loop above reported the known ones that are on disk.
  stray="$(git -C "$root" ls-files -- ":(glob)**/$NAME" 2>/dev/null)"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    [ ! -e "$root/$f" ] || case "$f" in theme/web/*|deployment/web/*|app/theme/web/*|app/deployment/web/*|apps/*/theme/web/*|apps/*/deployment/web/*) continue ;; esac
    echo "FAIL $f is in git and holds a password: git rm --cached it and change the password"; bad=1
  done <<EOF
$stray
EOF
  if [ "$bad" = 1 ]; then
    [ "$STRICT$tiles" != 11 ] || echo "Run: bin/demo-login-tiles.sh --remove"
    exit 1
  fi
  [ "$pages" -gt 0 ] || { echo "demo-login-tiles: NOTHING READ: no theme/web/login.html or deployment/web/login.html under the project ($folders web folder(s) found)"; exit 3; }
  if [ "$tiles" = 1 ]; then echo "demo-login-tiles: tiles present; password file(s): $ign ignored by the repository that holds them, $norepo with no repository yet and an ignore line for a later one ($pages sign-in page(s) read)"
  else echo "demo-login-tiles: no tiles ($pages sign-in page(s) read in $folders web folder(s))"; fi
  exit 0
fi

PY=""
for _c in "${PYTHON:-}" python3 python py; do  # portability-ok: this IS the interpreter probe
  [ -n "$_c" ] || continue
  case "$(command -v "$_c" 2>/dev/null)" in *WindowsApps*|*windowsapps*) continue ;; esac
  "$_c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { PY="$_c"; break; }
done
[ -n "$PY" ] || { echo "demo-login-tiles: no Python 3; nothing was changed" >&2; exit 3; }

if [ "$MODE" = add ]; then
  case "${DEMO_PW:-}" in *[![:space:]]*) ;; *) echo "demo-login-tiles: DEMO_PW is not set (skills/mendixcli-build-loop.md \"Demo passwords\"); nothing was changed" >&2; exit 3 ;; esac
  n=0
  while IFS= read -r w; do   # ask first, for every folder: a refusal changes nothing
    [ -n "$w" ] && [ -f "$w/login.html" ] || continue
    rel="${w#"$root"/}"; n=$((n + 1))
    case "$(block "$w/login.html")" in broken) echo "demo-login-tiles: $rel/login.html has a broken pair of DEMO-LOGIN markers; nothing was changed" >&2; exit 3 ;; esac
    gits "$w"; tracked "$w"; t=$?
    if [ "$GS" = err ] || [ $t = 2 ]; then echo "demo-login-tiles: git gives an error for $rel, so nobody knows whether it would take the password file: ${GMSG:-git ls-files failed}. Repair that first; nothing was changed" >&2; exit 3; fi
    [ $t = 1 ] || { echo "demo-login-tiles: $rel/$NAME is in git; git rm --cached it first; nothing was changed" >&2; exit 3; }
  done <<EOF
$(webs)
EOF
  gits "$root"; rtop="$GTOP"; holds=0
  hasbare() { [ -f "$root/.gitignore" ] && tr -d '\r' < "$root/.gitignore" 2>/dev/null | grep -qxF "$NAME"; }
  while IFS= read -r w; do   # then the ignore line, in the repository that holds the folder; then the password
    [ -n "$w" ] && [ -f "$w/login.html" ] || continue
    rel="${w#"$root"/}/$NAME"; gits "$w"
    if ! ignored "$w"; then
    # In the app folder's .gitignore: read by a repository there, by any above it, and by one that is made later in either place.
    d="$(appdir "$w")"; line="${w#"$d"/}/$NAME"
    if [ "$GS" = repo ]; then case "$(cd "$d" && pwd -P)/" in "${GTOP%/}/"*) ;; *)   # theme/ is a repository of its own
      d="$GTOP"; line="$(git -C "$w" rev-parse --show-prefix 2>/dev/null)$NAME" ;; esac; fi
    addline "$d" "/$line"
    ignored "$w" || { echo "demo-login-tiles: git does not ignore $rel (is $d/.gitignore writable, or is there a later '!' line?); no password was written" >&2; exit 3; }
    echo "added /$line to $d/.gitignore"
    fi
    [ "$GS" = repo ] && [ "$GTOP" = "$rtop" ] && holds=1
  done <<EOF
$(webs)
EOF
  # The bare name too, in the project root, when that is the repository that holds a folder: a theme/ that is moved later (to
  # app2/) leaves its line behind. After the loop: before it, it would hide that a folder has no line of its own.
  if [ "$holds" = 1 ] && ! hasbare; then addline "$root" "$NAME"; if hasbare; then echo "added $NAME to $root/.gitignore"; fi; fi
  [ "$n" -gt 0 ] || { echo "demo-login-tiles: no theme/web/login.html under the project; nothing was changed" >&2; exit 3; }
fi

webs | DEMO_PW="${DEMO_PW:-}" "$PY" -c '
import json, os, re, sys
mode, root, name, B, E = sys.argv[1:6]
webs = [os.path.normpath(x) for x in sys.stdin.read().splitlines() if x.strip()]
rel = lambda p: os.path.relpath(p, root).replace(os.sep, "/")
def stop(why): sys.stderr.write("demo-login-tiles: %s; nothing was changed\n" % why); sys.exit(3)
def read(p):
    with open(p, encoding="utf-8", errors="surrogateescape", newline="") as f: return f.read()
def write(p, t, private=False):
    if private and not os.path.exists(p): os.close(os.open(p, os.O_WRONLY | os.O_CREAT, 0o600))
    with open(p, "w", encoding="utf-8", errors="surrogateescape", newline="") as f: f.write(t)
BLOCK = """<style>
  .demo-login { margin-top: 1.5rem; padding-top: 1rem; border-top: 1px solid rgba(128, 128, 128, .4); }
  .demo-login[hidden] { display: none; }
  .demo-login p { font-size: .8em; opacity: .7; margin: 0 0 .5rem; }
  .demo-login div { display: flex; flex-wrap: wrap; gap: .5rem; }
  .demo-login button { font: inherit; color: inherit; background: transparent; border: 1px solid currentColor; border-radius: 6px; padding: .4rem .7rem; min-height: 44px; text-align: left; cursor: pointer; max-width: 100%; overflow-wrap: anywhere; }
  .demo-login small { display: block; opacity: .7; }
</style>
<section id="demoLogin" class="demo-login" aria-label="Demo sign-in" hidden></section>
<script>
(function () {
  if (["localhost", "127.0.0.1", "[::1]"].indexOf(location.hostname) < 0) { return; }
  var box = document.getElementById("demoLogin");
  function put(id, v) { var el = document.getElementById(id); el.value = v; el.dispatchEvent(new Event("input", { bubbles: true })); }
  var s = document.createElement("script");
  s.src = "NAME";
  s.onload = function () {
    var d = window.__DEMO_LOGIN__; window.__DEMO_LOGIN__ = undefined;
    if (!d || !d.users || !d.users.length) { return; }
    var p = document.createElement("p"), list = document.createElement("div");
    p.textContent = "Demo sign-in, this machine only";
    d.users.forEach(function (u) {
      var b = document.createElement("button"), r = document.createElement("small");
      b.type = "button"; b.textContent = u.login; r.textContent = u.label; b.appendChild(r);
      b.addEventListener("click", function () { put("usernameInput", u.login); put("passwordInput", d.pw); document.getElementById("loginButton").click(); });
      list.appendChild(b);
    });
    box.appendChild(p); box.appendChild(list); box.hidden = false;
  };
  document.head.appendChild(s);
})();
</script>""".replace("NAME", name)
def splice(t, inner):
    nl = "\r\n" if "\r\n" in t else "\n"
    inner = (inner.replace("\n", nl) + nl) if inner else ""
    i = t.find(B)
    if i >= 0:
        a = t.index("\n", i) + 1; z = t.rindex("\n", 0, t.index(E)) + 1
        return t[:a] + inner + t[z:]
    m = re.search(r"</form>[^\n]*\n?", t)
    head = t[:m.end()]
    return head + ("" if head.endswith("\n") else nl) + B + nl + inner + E + nl + t[m.end():]
pages = [os.path.join(w, "login.html") for w in webs if os.path.isfile(os.path.join(w, "login.html"))]
if mode == "remove":
    done = 0
    for w in webs:
        f = os.path.join(w, name)
        if os.path.exists(f): os.remove(f); print("removed " + rel(f)); done += 1
    for p in pages:
        t = read(p)
        if t.count(B) + t.count(E) == 0: continue
        if t.count(B) != 1 or t.count(E) != 1 or t.index(E) < t.index(B):
            sys.stderr.write("demo-login-tiles: %s has a broken pair of DEMO-LOGIN markers: repair it by hand\n" % rel(p)); sys.exit(3)
        a = t.rfind("\n", 0, t.index(B)) + 1; z = t.find("\n", t.index(E)); z = len(t) if z < 0 else z + 1
        write(p, t[:a] + t[z:]); print("took the tiles out of " + rel(p)); done += 1
    print("demo-login-tiles: %d file(s) changed, %d sign-in page(s) read" % (done, len(pages))); sys.exit(0)
uf = os.path.join(root, "tests", "users.json")
try: raw = json.loads(read(uf))
except (OSError, ValueError) as e: stop("tests/users.json cannot be read (%s)" % type(e).__name__)
if not isinstance(raw, dict): stop("tests/users.json is not {\"role label\": \"login name\"}")
users, seen = [], set()
for label, login in raw.items():
    if isinstance(login, str) and login.strip() and login not in seen: seen.add(login); users.append({"login": login, "label": str(label)})
if not users: stop("no login name in tests/users.json (%d entries)" % len(raw))
for p in pages:
    t = read(p); miss = [i for i in ("loginForm", "usernameInput", "passwordInput", "loginButton") if not re.search("id=[\"\x27]%s[\"\x27]" % i, t)]
    if miss: stop("%s has no element with id %s, which the Mendix sign-in script needs" % (rel(p), ", ".join(miss)))
    if B not in t and "</form>" not in t: stop("%s has no </form> to put the tiles after" % rel(p))
data = "// demo-login-tiles.sh: HOLDS A PASSWORD. Never commit or deploy. --remove deletes it.\nwindow.__DEMO_LOGIN__ = " + json.dumps({"pw": os.environ["DEMO_PW"], "users": users}).replace("<", "\\u003c") + ";\n"
for p in pages:
    write(os.path.join(os.path.dirname(p), name), data, True)
    t = read(p); n = splice(t, BLOCK)
    if n != t: write(p, n)
    print("tiles in " + rel(p))
print("demo-login-tiles: %d tile(s): %s" % (len(users), ", ".join(u["login"] for u in users)))
print("Not compared with the model: a tile signs in only while the model holds these demo users with this DEMO_PW.")
print("Before the app leaves this machine: bin/demo-login-tiles.sh --remove (a release build refuses until then).")
' "$MODE" "$root" "$NAME" "$B" "$E"
