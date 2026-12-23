#!/bin/sh
# bin/mendix-merge.sh [--accept <key>[,<key>...]] <base.mpr> <mine.mpr> <theirs.mpr>
# bin/mendix-merge.sh verify [--accept ...] <base.mpr> <mine-before.mpr> <theirs.mpr> <merged.mpr>
#
# `mendix legacy merge` (`merge` on 0.0.7) into MINE, then the question the CLI does not answer: is every change MINE and
# THEIRS made since BASE in the result? On a conflict it keeps MINE's whole unit (all of ProjectSecurity, say), so an
# unrelated change of THEIRS in that unit is gone, `mendix app check` says 0 errors, and the merge names no lost item
# (0.0.7-beta and 0.9.0-beta: ham/VENDOR-ISSUES.md V-16). The marker file it leaves is gitignored: a commit and a fresh
# clone lose it.
#   merge   copies MINE (.mpr + mprcontents/) to <MINE's folder>/.mendix-cache/merge-before.*/ first and leaves it there:
#           it is the way back, and the <mine-before> of `verify`. Then merges, then compares.
#   While something is lost or not compared, a file `mendix-merge-pending` stands beside the result; mendix-gate.sh and warm-app.sh
#   FAIL on it. Unlike the CLI's marker it is not gitignored, so it survives a commit. A merge or `verify` that exits 0 clears
#   it. Only this script writes it: after a hand merge nothing remembers the loss.
#   verify  only compares (reads, writes no model): a result merged earlier or elsewhere, marker or no marker. Run it before
#           further edits of the merged app: a later edit of something a side changed reads as a loss.
# Compared on `dump-mpr` of the four models, element by element: each addition, removal and changed property since
# BASE; lists of names (a user role's module roles) name by name. What a side itself removed since BASE is not a loss. Order
# within a list is not compared, and files beside the model (javasource/, themesource/, widgets/) are git's.
# Each item: LOST <key> <side> <where>: <what>. BOTH = the two sides changed the same property, so one had to go: once
# the owner chose, pass its key to --accept. Values are not printed (they can be passwords), names in a list are.
# Exit: 0 nothing lost, and the merge reported no conflict (verify: nothing lost) · 1 STOP: something is lost, or the merge
#       reported a conflict · 2 could not merge or could not compare (never read it as clean).
# Named by: skills/mendixcli-existing-app.md, "Diff and merge two copies" (every merge goes through this script).
# Field run 2026-12-23, a copy of a private multi-module app (Mendix 11.18, 16 modules, 1205 units, 36 MB), CLI 0.9.0-beta, Linux x64:
# 36 and 41 changes with no overlap but a role mapping on one user role: exit 1, that mapping named and nothing else;
# marker deleted: verify 1, gate FAIL; the FIX form applied: verify 0, app check 0 errors. The same without the mappings:
# exit 0, no false loss. Merge 6 s, comparison 22 s on top (blank app: 4.5 s and 11 s, also on 0.0.11 and 0.0.7;
# tests/wave2/fixtures/mendix-merge/CAPTURE.md). macOS and Git Bash are unrun.
. "$(dirname "$0")/mendix-bin.sh"
die() { echo "mendix-merge: $*" >&2; exit 2; }
usage() { sed -n '2,3p' "$0" | sed 's/^# /usage: /' >&2; exit 2; }
find_py() {  # as in mendix-gate.sh: a Python 3, probed by running it (the Windows Store stub answers `command -v` too)
  for _c in "${PYTHON:-}" python3 python py; do  # portability-ok: this IS the interpreter probe
    [ -n "$_c" ] || continue
    case "$(command -v "$_c" 2>/dev/null)" in *WindowsApps*|*windowsapps*) continue ;; esac
    "$_c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { echo "$_c"; return 0; }
  done; return 1
}
mode=merge; accept=
[ "${1:-}" != verify ] || { mode=verify; shift; }
if [ "${1:-}" = --accept ]; then accept=${2:-}; [ $# -ge 2 ] || usage; shift 2; fi
[ $mode = merge ] && want=3 || want=4
[ $# -eq $want ] || usage
for f in "$@"; do case "$f" in -*) usage ;; *.mpr) [ -f "$f" ] || die "no such file: $f" ;; *) die "not an .mpr: $f" ;; esac; done
base=$1; mine=$2; theirs=$3; res=${4:-$2}
resolve_mendix_bin || die "no mendix at $MENDIX (ham/INSTALL-CLI.md, or set MENDIX_BIN)"
[ -x "$MENDIX" ] || die "no mendix at $MENDIX (MENDIX_BIN)"
py=$(find_py) || die "no Python 3: the result cannot be compared"
mendix_cmds
rdir=$(cd "$(dirname "$res")" && pwd) || die "cannot read the folder of $res"
umask 077  # a dump holds the model's passwords, like the model itself
mkdir -p "$rdir/.mendix-cache" || die "cannot write in $rdir"
# The dumps sit beside the model, not in /tmp: a CLI in a container (bin/mendix-linux) sees only the project's folder.
work=$(mktemp -d "$rdir/.mendix-cache/merge-work.XXXXXX") || die "cannot write in $rdir/.mendix-cache"
trap 'rm -rf "$work"' EXIT; trap 'exit 2' HUP INT TERM

mrc=0; before=$mine; pend="$rdir/mendix-merge-pending"
if [ $mode = merge ]; then
  for f in "$pend" "$rdir/modeler-merge-marker"; do [ ! -e "$f" ] || die "$f: MINE still holds an unresolved merge; finish that one first. Nothing merged"; done
  mendix_lock_check "$mine" || die "nothing merged"
  keep=$(mktemp -d "$rdir/.mendix-cache/merge-before.XXXXXX") && before="$keep/$(basename "$mine")" && cp -p "$mine" "$before" \
    && { [ ! -d "$rdir/mprcontents" ] || cp -pR "$rdir/mprcontents" "$keep/mprcontents"; } || die "cannot copy MINE; nothing merged"
  echo "MINE as it was before the merge: $before"
  echo "bin/mendix-merge.sh merged into $(basename "$mine"), not verified yet: skills/mendixcli-existing-app.md" > "$pend" || die "cannot write $pend; nothing merged"
  "$MENDIX" ${MX_LEGACY:-} merge "$base" "$mine" "$theirs" > "$work/merge.txt" 2>&1; mrc=$?
  tr -d '\r' < "$work/merge.txt"
  case $mrc in 0|2) ;; *) rm -f "$pend"; die "COULD NOT MERGE (mendix merge exit $mrc). MINE's copy from before is $before" ;; esac
fi

again="$0 verify '$base' '$before' '$theirs' '$res'"
for s in base:"$base" mine:"$before" theirs:"$theirs" result:"$res"; do
  n=${s%%:*}; f=${s#*:}
  "$MENDIX" ${MX_LEGACY:-} dump-mpr "$f" --output-file "$work/$n.json" > "$work/dump.txt" 2>&1; rc=$?
  [ $rc -eq 0 ] && [ -s "$work/$n.json" ] || { tr -d '\r' < "$work/dump.txt" | tail -5 >&2
    die "COULD NOT COMPARE: dump-mpr of $f exit $rc. Retry: $again"; }
done
"$py" - "$work" "$accept" <<'PYEOF'
import hashlib, json, os, re, sys
from collections import Counter
work, accept = sys.argv[1], {k for k in sys.argv[2].split(',') if k}
try: sys.stdout.reconfigure(newline='\n', encoding='utf-8', errors='replace')
except AttributeError: pass

class El:
    __slots__ = ('type', 'name', 'up', 'slot', 'vals', 'sets', 'node')

def load(n):
    """{key: El}. Key: (unit $ID, unit $ID) for a document, (unit, $ID) for an element of a list, (unit, <owner>/<property>)
    for a single part: a rewritten part gets a new $ID while the merge matches it by its place."""
    with open(os.path.join(work, n + '.json'), encoding='utf-8-sig') as f: units = json.load(f)['units']
    if not units: raise ValueError(n + ': the dump holds no units')
    out = {}
    def walk(node, k, up, slot, place):
        e = El(); e.type = node.get('$Type', '?'); e.up = up; e.slot = slot; e.node = node
        e.vals = {'(type)': e.type, '(place)': place}; e.sets = {}; out[k] = e; unit = k[0]
        e.name = node.get('name') if isinstance(node.get('name'), str) else None
        if not e.name:
            c = node.get('caption')
            t = c.get('translations') if isinstance(c, dict) else None
            e.name = (t[0].get('text') if t else None) or node.get('userName') or None
        for p, v in node.items():
            if p.startswith('$') or v is None: continue
            if isinstance(v, dict) and '$ID' in v: walk(v, (unit, '%s/%s' % (k[1], p)), k, p, '')
            elif isinstance(v, list):
                e.sets[p] = Counter()
                for x in v:
                    if isinstance(x, dict) and '$ID' in x: walk(x, (unit, x['$ID']), k, p, '%s/%s' % (k[1], p))
                    else: e.sets[p][x if isinstance(x, str) else json.dumps(x, sort_keys=True)] += 1
            else: e.vals[p] = json.dumps(v, sort_keys=True)
    for u in units: walk(u, (u['$ID'],) * 2, None, '', u.get('$ContainerID', ''))
    return out
def text(node):                                  # what an element says, without its ids
    if isinstance(node, dict): return {p: text(v) for p, v in node.items() if p not in ('$ID', 'guid')}
    return [text(x) for x in node] if isinstance(node, list) else node
def twin(e, X, gone=None):                       # an element of X in the same list that says the same (and that `gone` lacks)
    o = X.get(e.up); xs = o.node.get(e.slot) if o else None
    if not isinstance(xs, list): return False
    t = text(e.node)
    return any(isinstance(x, dict) and not (gone and (e.up[0], x.get('$ID')) in gone) and text(x) == t for x in xs)

try: B, M, T, R = (load(n) for n in ('base', 'mine', 'theirs', 'result'))
except (OSError, ValueError, KeyError, TypeError, AttributeError) as x:
    print('COULD NOT COMPARE: a dump could not be read (%s: %s)' % (type(x).__name__, x)); sys.exit(2)
for n, X in (('MINE', M), ('THEIRS', T), ('the result', R)):
    if len({k[0] for k in X} & {k[0] for k in B}) * 2 < len({k[0] for k in B}):
        print('COULD NOT COMPARE: %s shares under half of BASE\'s documents: not copies of one app' % n); sys.exit(2)

def label(X, k):
    e = X[k]
    return '%s%s' % (re.sub(r'(?<=[a-z])(?=[A-Z])', ' ', e.type.split('$')[-1]).lower(), " '%s'" % e.name if e.name else '')
def where(X, k):
    parts, unit = [], k[0]
    while k is not None:
        if X[k].name or not parts or X[k].up is None: parts.append(label(X, k))
        k = X[k].up
    c, seen = X[(unit, unit)].vals['(place)'], {unit}     # up the folders to the module; the project holds itself
    while (c, c) in X and c not in seen:
        seen.add(c); e = X[(c, c)]
        if e.type.startswith('Projects$Module'): parts.append("module '%s'" % e.name); break
        c = e.vals['(place)']
    return ' > '.join(reversed(parts))
def shown(v): return v if re.match(r'^\w[\w .-]*$', v) and len(v) < 120 else '(a value)'

lost, fix, changes = [], {}, Counter()
def add(side, both, X, k, what, detail=''):
    key = hashlib.sha1('\0'.join((side,) + k + (what, detail)).encode('utf-8')).hexdigest()[:8]
    lost.append((key, side, both, where(X, k), what))

def compare(side, S, O, other):
    for k, s in S.items():
        b, r, o = B.get(k), R.get(k), O.get(k)
        if b is None:
            if twin(s, B, S): continue            # the same element under a new id
            changes[side] += 1
            if r is None:
                if (s.up is None or s.up in R or s.up in B) and not twin(s, R, B): add(side, False, S, k, 'added, not in the result')
                continue
        same = b is not None and b.vals == s.vals and b.sets == s.sets
        if same: continue
        if r is None:                             # b is not None here: the element went, the change with it
            changes[side] += 1
            add(side, True, S, k, 'changed, but %s' % ('%s deleted it' % other if o is None else 'it is not in the result'))
            continue
        bv, bs = (b.vals, b.sets) if b else ({}, {})
        for p in sorted(set(s.vals) | set(bv)):
            v = s.vals.get(p)
            if v == bv.get(p): continue
            if b: changes[side] += 1
            if r.vals.get(p) == v: continue
            both = b is not None and o is not None and o.vals.get(p) not in (bv.get(p), v)
            add(side, both, S, k, ({'(place)': 'moved', '(type)': 'replaced by another kind'}.get(p) or p + ' changed') + (', %s changed it too' % other if both else '') + '; the result does not have it')
        for p in sorted(set(s.sets) | set(bs)):
            sv, bb, rv = s.sets.get(p, Counter()), bs.get(p, Counter()), r.sets.get(p, Counter())
            role = s.type == 'Security$UserRole' and p == 'moduleRoles'
            for x in sorted((sv - bb)):
                if b: changes[side] += 1
                if rv[x] < sv[x]:
                    add(side, False, S, k, '%s %s added, not in the result' % (p, shown(x)), x)
                    if role: fix.setdefault((r.name, 'add'), []).append((lost[-1][0], x))
            for x in sorted((bb - sv)):
                if b: changes[side] += 1
                if rv[x] > sv[x]:
                    add(side, False, S, k, '%s %s removed, still in the result' % (p, shown(x)), x)
                    if role: fix.setdefault((r.name, 'remove'), []).append((lost[-1][0], x))
    for k, b in B.items():
        if k in S or twin(b, S, B): continue
        changes[side] += 1
        if k in R and (b.up is None or b.up in S):
            both = k in O and (O[k].vals != b.vals or O[k].sets != b.sets)
            add(side, both, B, k, 'removed%s, still in the result' % (', %s changed it' % other if both else ''))

compare('THEIRS', T, M, 'MINE'); compare('MINE', M, T, 'THEIRS')
open_ = [x for x in lost if x[0] not in accept]
for key, side, both, at, what in lost:
    print('%s %s %s %s%s: %s' % ('ACCEPTED' if key in accept else 'LOST', key, side, 'BOTH ' if both else '', at, what))
keys = {x[0] for x in open_}
for (role, how), xs in sorted(fix.items()):
    names = [x for key, x in xs if key in keys]
    if names and how == 'add': print("FIX (add-module-roles! '%s '(%s)) (save!)" % (role, ' '.join(dict.fromkeys(names))))
    elif names: print("FIX user role '%s': take out %s with set-module-roles!, then (save!)" % (role, ', '.join(dict.fromkeys(names))))
for k in sorted(accept - {x[0] for x in lost}): print('note: --accept %s names no item of this comparison' % k)
if not changes['THEIRS']: print('note: THEIRS has no change since BASE: are these the right files?')
print('compared: %d changes by THEIRS and %d by MINE since BASE; %d lost, %d accepted' % (changes['THEIRS'], changes['MINE'], len(open_), len(lost) - len(open_)))
sys.exit(1 if open_ else 0)
PYEOF
crc=$?
case $crc in 0|1) ;; *) die "COULD NOT COMPARE. Retry: $again" ;; esac
if [ $crc -eq 1 ]; then
  echo "MERGE STOP: $res lacks the LOST items above, whatever mendix app check says. Re-apply each (mendix ${MX_RUN:-script run} <mpr> -e with the FIX forms, the MCP server, or Studio Pro; not bin/row.sh apply, whose gate fails until this is done and undoes it) and let the owner choose for BOTH, or copy $before and its mprcontents back and delete $pend. Then: $again (after verify, --accept <key>,... for what the owner gave up). Do not commit or delete modeler-merge-marker before that exits 0."
  exit 1
fi
rm -f "$pend"
if [ $mrc -eq 2 ]; then
  echo "MERGE STOP: mendix merge reported a conflict, but every change is in $res. Look at it in Studio Pro, or with the owner's word delete $rdir/modeler-merge-marker, then run bin/mendix-gate.sh check."
  exit 1
fi
if [ $mode = verify ]; then echo "MERGE VERIFIED: nothing lost in $res. A modeler-merge-marker beside it can go now; then bin/mendix-gate.sh check."
else echo "MERGE PASS: nothing lost in $res. Next: bin/mendix-gate.sh check."; fi
exit 0
