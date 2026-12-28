#!/usr/bin/env bash
# parity-check.sh — is every file of the old toolkit accounted for here? For maintainers; it reports, it never blocks.
#
#   bin/parity-check.sh <old-toolkit-checkout> [--list STATE] [--table FILE]
#
# WHY. In 2026-11 a trim took out whole folders that had nothing to do with mxcli, and nobody saw it for weeks. The old
# toolkit keeps getting new files too. bin/lib/parity.tsv holds one decision per old path; this names what has none:
#   UNDECIDED  an old path that is not here and matches no row, or was added there after the pinned commit
#   SHORTER    a file in both, over 80 words, that has more than 40% fewer words here and no row of its own
#   LOST       a row says "here" or "partly, in <file>", and that file is not here
#   RETURNED   a row says the file is out or missing, but it is here again: drop the row
#   STALE      a row that matches nothing
# `partly` is counted apart: a part is here, column 4 names what is missing. A row with a known missing part is never "here".
# It compares paths and lengths. Whether "here" is true is a person's reading; the row says where to look.
# NOT REPORTED: a file that is on both sides or has a row, and whose TEXT changed there after the pinned commit. For that:
#   git -C <old-toolkit> diff --stat <pinned commit>
#
#   --list STATE   print the old paths in that state (or `undecided`), one per line; `missing` lists all three missing-*
#   --table FILE   another decision table (tests)
#
# INPUT. The table is written by hand (the producer is the PR that adds, drops or brings back a file). The old toolkit is
# any checkout of it; this needs no network. Exit 0 whatever it finds, 2 when it could not compare. Python 3 stdlib.
# Field run 2026-12-28: old toolkit at 6d62513 (1,978 files) against this repo.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$HERE/lib/portable.sh"
usage() { sed -n '4p' "$0" | sed 's/^# *//' >&2; exit 2; }
OLD=""; LIST=""; TABLE="$HERE/lib/parity.tsv"
while [ $# -gt 0 ]; do
  case "$1" in
    --list) LIST="${2:-}"; [ -n "$LIST" ] || usage; shift ;;
    --table) TABLE="${2:-}"; [ -n "$TABLE" ] || usage; shift ;;
    -*) usage ;;
    *) [ -z "$OLD" ] || usage; OLD="$1" ;;
  esac
  shift
done
[ -n "$OLD" ] || usage
NEW="$(cd "$HERE/.." && pwd)"
for d in "$OLD" "$NEW"; do
  [ -d "$d" ] && [ -z "$(git -C "$d" rev-parse --show-prefix 2>/dev/null || echo x)" ] || {
    echo "parity-check: $d is not the top of a git checkout; nothing compared, which is not a pass" >&2; exit 2; }
done
[ -r "$TABLE" ] || { echo "parity-check: no table at $TABLE; nothing compared" >&2; exit 2; }
require_py
PYTHONIOENCODING=utf-8 "$PY" - "$(native_path "$(cd "$OLD" && pwd)")" "$(native_path "$NEW")" "$(native_path "$TABLE")" "$LIST" <<'PY'
import os, re, subprocess, sys
old, new, table, want = sys.argv[1:5]
def stop(m): sys.stderr.write("parity-check: %s\n" % m); sys.exit(2)
sys.excepthook = lambda t, v, tb: (sys.stderr.write("parity-check: %s: %s\n" % (t.__name__, v)), os._exit(2))
def git(d, *a):
    r = subprocess.run(["git", "-C", d, "-c", "core.quotePath=false"] + list(a), stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    return r.returncode, r.stdout.decode("utf-8", "replace")
def files(d): return sorted(l for l in git(d, "ls-files")[1].splitlines() if l and os.path.lexists(os.path.join(d, l)))
o, n = files(old), files(new)
if not o or not n: stop("no tracked files in one of the two checkouts; nothing compared, which is not a pass")
have = set(n); dirs = set()
for f in n:
    while "/" in f: f = f.rsplit("/", 1)[0]; dirs.add(f)

def rx(g):
    out, i = "", 0
    while i < len(g):
        if g.startswith("**", i): out += ".*"; i += 2; continue
        out += "[^/]*" if g[i] == "*" else re.escape(g[i]); i += 1
    return re.compile("^" + out + "$")
STATES = ("here", "partly", "out-mxcli", "out-other", "optional", "owner", "in-progress", "missing-high", "missing-medium", "missing-low", "shorter")
rows, pin = [], ""
for k, l in enumerate(open(table, encoding="utf-8"), 1):
    l = l.rstrip("\r\n")
    m = re.match(r"#\s*upstream:\s*(\S+)", l)
    if m: pin = m.group(1)
    if not l.strip() or l.startswith("#"): continue
    f = l.split("\t")
    if len(f) != 4 or f[1] not in STATES or not f[0] or not f[2] or not f[3].strip():
        stop("%s line %d is not `path, state, where, why` with a known state: %s" % (os.path.basename(table), k, l[:80]))
    rows.append(dict(line=k, glob=f[0], state=f[1], where=f[2], why=f[3], rx=rx(f[0]), hits=0))
if not rows: stop("the table has no rows; nothing compared")
if not pin: stop("the table has no `# upstream: <commit>` line; nothing compared, which is not a pass")
rc, t = git(old, "ls-tree", "-r", "--name-only", pin)
# Without that commit a wide row would match every file added since, and the answer would read "0 undecided".
if rc != 0: stop("the old checkout does not hold the pinned commit %s (a shallow clone?); nothing compared, which is not a pass. Fix: git -C <old-toolkit> fetch --unshallow" % pin[:9])
atpin = set(t.splitlines())

def decide(p):
    for r in rows:
        exact = r["glob"] == p
        if r["rx"].match(p) and (exact or p in atpin): r["hits"] += 1; return r
gone = [p for p in o if p not in have]
state = {}
for p in gone:
    r = decide(p)
    state[p] = r["state"] if r and r["state"] != "shorter" else "undecided"
both = [p for p in o if p in have]
def words(d, p):
    b = open(os.path.join(d, p), "rb").read()
    return None if b"\0" in b[:8000] else len(b.split())
short = []
for p in both:
    r = next((r for r in rows if r["glob"] == p), None)
    a = words(old, p); b = words(new, p)
    if a is None or b is None or a <= 80 or b * 100 >= a * 60: continue
    if r and (r["state"] == "shorter" or r["state"].startswith("missing")): r["hits"] += 1; state[p] = r["state"]
    else: short.append((p, a, b))
if want:
    hit = [p for p in sorted(state) if state[p] == want or (want == "missing" and state[p].startswith("missing"))]
    if want not in STATES + ("undecided", "missing"): stop("no state called %s" % want)
    if hit: print("\n".join(hit))
    sys.exit(0)

print("parity-check: old toolkit %d files, %d of them not here under the same path, %d in both. Table: %d rows, pinned at %s"
      % (len(o), len(gone), len(both), len(rows), pin[:9]))
for s in STATES + ("undecided",):
    c = sum(1 for p in state if state[p] == s)
    if c or s == "undecided": print("  %-15s %5d" % (s, c))
und = [p for p in gone if state[p] == "undecided"]
for p in und[:60]: print("  UNDECIDED  %s%s" % (p, "" if p in atpin else "   (added there after the pinned commit)"))
if len(und) > 60: print("  UNDECIDED  ... %d more: --list undecided" % (len(und) - 60))
for p, a, b in short: print("  SHORTER    %s   %d words there, %d here, no row says why" % (p, a, b))
lost = [r for r in rows if r["state"] in ("here", "partly") and r["where"] not in have and r["where"].rstrip("/") not in dirs]
back = [(r, p) for r in rows if r["state"] not in ("here", "shorter") and "*" not in r["glob"] for p in [r["glob"]] if p in have and p not in state]
for r in lost: print("  LOST       line %d says %s is in %s, which is not here" % (r["line"], r["glob"], r["where"]))
for r, p in back: print("  RETURNED   line %d: %s is here again, drop the row" % (r["line"], p))
known = {id(r) for r, _ in back}
stale = [r for r in rows if not r["hits"] and id(r) not in known]
for r in stale: print("  STALE      line %d: %s (%s) decides nothing" % (r["line"], r["glob"], r["state"]))
print("parity-check: %d undecided, %d shorter without a reason, %d lost, %d returned, %d stale. This is a report, it blocks nothing."
      % (len(und), len(short), len(lost), len(back), len(stale)))
PY
