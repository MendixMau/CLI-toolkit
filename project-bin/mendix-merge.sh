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
#   While something is lost or not compared, a file `mendix-merge-pending` (it holds the verify line) stands beside the result;
#   mendix-gate.sh and warm-app.sh FAIL on it. Unlike the CLI's marker it is not gitignored, so it survives a commit. A merge or
#   `verify` that exits 0 clears it, and so does a merge that failed or was interrupted with MINE still byte for byte its copy.
#   Only this script writes it: after a hand merge nothing remembers the loss.
#   verify  only compares (reads, writes no model): a result merged earlier or elsewhere, marker or no marker. Run it before
#           further edits of the merged app: a later edit of something a side changed reads as a loss.
# Compared on `dump-mpr` of the four models, element by element: each addition, removal and changed property since
# BASE; lists of names (a user role's module roles) name by name. What a side itself removed since BASE is not a loss.
# Order: when a side changed the relative order of items BASE has too, the result must have that order. Not compared: where an
# added item stands, and the order of lists of names and of lists without a meaning in their order (UNORDERED below); a side's
# change there is a `note:`. Files beside the model (javasource/, themesource/, widgets/) are git's.
# Each item: LOST <key> <side> <where>: <what>. BOTH = the two sides changed the same property, so one had to go: once
# the owner chose, pass its key to --accept. CONFLICT <key> <where>: the CLI reported a conflict there and the comparison finds
# nothing missing: look, then --accept. Values are not printed (they can be passwords), names in a list are.
# Exit: 0 nothing lost and no conflict left unexplained · 1 STOP: a LOST or CONFLICT item that is not accepted · 2 could not merge
#       or could not compare, THEIRS without any change in `verify` included (never read it as clean).
# Named by: skills/mendixcli-existing-app.md, "Diff and merge two copies" (every merge goes through this script).
# Field run 2026-12-23, a copy of a private multi-module app (Mendix 11.18, 16 modules, 1205 units, 36 MB), CLI 0.9.0-beta, Linux x64:
# 36 and 41 changes with no overlap but a role mapping on one user role: exit 1, that mapping named and nothing else;
# marker deleted: verify 1, gate FAIL; the FIX form applied: verify 0, app check 0 errors. The same without the mappings:
# exit 0, no false loss (run again with the order check). Merge 6 s, comparison 22 s on top (blank app: 4.5 s and 11 s, also on 0.0.11 and 0.0.7;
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
command -v mendix_cmds >/dev/null 2>&1 || die "bin/mendix-bin.sh is older than this script (bin/sync-project.sh). Nothing merged"
mendix_cmds
rdir=$(cd "$(dirname "$res")" && pwd) || die "cannot read the folder of $res"
umask 077  # a dump holds the model's passwords, like the model itself
mkdir -p "$rdir/.mendix-cache" || die "cannot write in $rdir"
# The dumps sit beside the model, not in /tmp: a CLI in a container (bin/mendix-linux) sees only the project's folder.
work=$(mktemp -d "$rdir/.mendix-cache/merge-work.XXXXXX") || die "cannot write in $rdir/.mendix-cache"
mrc=0; before=$mine; pend="$rdir/mendix-merge-pending"; phase=; keep=
unchanged() {  # MINE is still what was copied
  cmp -s "$mine" "$before" || return 1
  if [ -d "$rdir/mprcontents" ] || [ -d "$keep/mprcontents" ]; then diff -r "$rdir/mprcontents" "$keep/mprcontents" >/dev/null 2>&1; fi
}
finish() {  # every way out: a half copy goes; a merge that did not end stays pending unless MINE is untouched
  trap '' HUP INT TERM  # a second Ctrl-C must not cut this short
  case $phase in
    copy) [ -z "$keep" ] || rm -rf "$keep" ;;
    merge) if unchanged; then rm -rf "$pend" "$keep"; echo "mendix-merge: MINE is unchanged; nothing merged" >&2
      else echo "mendix-merge: MINE CHANGED: $mine may hold half a merge. Replace the .mpr and mprcontents/ by those in $keep, then delete $pend" >&2; fi ;;
  esac
  rm -rf "$work"
}
trap finish EXIT; trap 'exit 2' HUP INT TERM
rel() {  # a path for the pending file, which may be committed: relative to the project, else only the file's name
  _d=$(cd "$(dirname "$1")" && pwd); case "$_d/" in "$root"/*) _d="$_d/$(basename "$1")"; echo "'${_d#"$root"/}'" ;; *) echo "'<$2: $(basename "$1")>'" ;; esac
}
root=$(cd "$(dirname "$0")/.." && pwd)
if [ $mode = merge ]; then
  for f in "$pend" "$rdir/modeler-merge-marker"; do [ ! -e "$f" ] || die "$f: MINE still holds an unresolved merge; finish that one first. Nothing merged"; done
  mendix_lock_check "$mine" || die "nothing merged"
  phase=copy; keep=$(mktemp -d "$rdir/.mendix-cache/merge-before.XXXXXX") && before="$keep/$(basename "$mine")" && cp -p "$mine" "$before" \
    && { [ ! -d "$rdir/mprcontents" ] || cp -pR "$rdir/mprcontents" "$keep/mprcontents"; } || die "cannot copy MINE; nothing merged"
  echo "MINE as it was before the merge: $before"
  phase=merge
  { echo "bin/mendix-merge.sh merged into $(basename "$mine"), not verified yet (skills/mendixcli-existing-app.md). In the project folder:"
    echo "verify: bin/mendix-merge.sh verify $(rel "$base" BASE) $(rel "$before" 'MINE before the merge') $(rel "$theirs" THEIRS) $(rel "$res" MERGED)"
    echo "A name in <> lies outside the project; without .mendix-cache/ (a fresh clone) take MINE from before the merge out of git."
    echo "conflicts: not listed yet"  # a comparison that ends replaces this by one 'conflict <document id>' line for each it cannot place
  } > "$pend" || die "cannot write $pend"
  "$MENDIX" ${MX_LEGACY:-} merge "$base" "$mine" "$theirs" > "$work/merge.txt" 2>&1; mrc=$?
  tr -d '\r' < "$work/merge.txt"
  case $mrc in 0|2) ;; *) die "COULD NOT MERGE (mendix merge exit $mrc)" ;; esac
  # exit 2 is a conflict, and on a CLI that lacks the command "wrong arguments": then MINE is untouched and has no marker
  [ $mrc -eq 0 ] || [ -e "$rdir/modeler-merge-marker" ] || ! unchanged || die "COULD NOT MERGE (mendix merge exit 2, no conflict written)"
  echo "merge exit $mrc" >> "$pend" || die "cannot write $pend"
  phase=
fi

again="$0 verify '$base' '$before' '$theirs' '$res'"
for s in base:"$base" mine:"$before" theirs:"$theirs" result:"$res"; do
  n=${s%%:*}; f=${s#*:}
  "$MENDIX" ${MX_LEGACY:-} dump-mpr "$f" --output-file "$work/$n.json" > "$work/dump.txt" 2>&1; rc=$?
  [ $rc -eq 0 ] && [ -s "$work/$n.json" ] || { tr -d '\r' < "$work/dump.txt" | tail -5 >&2
    die "COULD NOT COMPARE: dump-mpr of $f exit $rc. Retry: $again"; }
done
[ $mode = merge ] && how=merge$mrc || { [ -e "$rdir/modeler-merge-marker" ] && how=marker || how=verify; }
"$py" - "$work" "$accept" "$how" "$res" "$pend" <<'PYEOF'
import hashlib, json, os, re, sqlite3, sys, uuid
from collections import Counter
work, accept = sys.argv[1], {k for k in sys.argv[2].split(',') if k}
how, res, pend = sys.argv[3:6]                   # how: merge0, merge2, marker (verify beside a marker), verify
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
# each parameter mapping names its parameter, each design (and widget) property its key: their place says nothing
UNORDERED = set('designProperties properties parameterMappings '
                'objects flows entities associations crossAssociations accessRules memberAccesses moduleRoles userRoles demoUsers '
                'annotations translations configurations constantValues'.split())
def order(L, A):                                 # the ids of list L; an item under a new id gets the id A has for the same text
    ids, new = {x['$ID'] for x in L}, {x['$ID'] for x in A}
    free = [(x['$ID'], text(x)) for x in A if x['$ID'] not in ids] if new - ids and ids - new else []
    out = []
    for x in L:
        i = x['$ID']
        if i not in new and free:
            t = text(x); hit = next((f for f in free if f[1] == t), None)
            if hit: free.remove(hit); i = hit[0]
        out.append(i)
    return out
def swapped(L, A):                               # the pairs of L's order that A has the other way round
    a = {i: n for n, i in enumerate(order(A, A))}; l = [i for i in order(L, A) if i in a]
    if all(a[x] < a[y] for x, y in zip(l, l[1:])): return set()
    return {(x, y) for n, x in enumerate(l) for y in l[n + 1:] if a[x] > a[y]}
def items(e, p):
    v = e.node.get(p) if e else None
    return [x for x in v if isinstance(x, dict) and '$ID' in x] if isinstance(v, list) else []
def names(e, p):
    v = e.node.get(p) if e else None
    return [x if isinstance(x, str) else json.dumps(x, sort_keys=True) for x in v if not (isinstance(x, dict) and '$ID' in x)] if isinstance(v, list) else []
def kept(A, B): return [x for x in A if x in B]
def shown(v): return v if re.match(r'^\w[\w .-]*$', v) and len(v) < 120 else '(a value)'

lost, fix, changes, notes = [], {}, Counter(), []
def add(side, both, X, k, what, detail=''):
    key = hashlib.sha1('\0'.join((side,) + k + (what, detail)).encode('utf-8')).hexdigest()[:8]
    lost.append((key, side, both, where(X, k), what)); hit.add(k[0])

def compare(side, S, O, other):
    for k, s in S.items():
        b, r, o = B.get(k), R.get(k), O.get(k)
        if b is None:
            if twin(s, B, S): continue            # the same element under a new id
            changes[side] += 1
            if r is None:
                if (s.up is None or s.up in R or s.up in B) and not twin(s, R, B): add(side, False, S, k, 'added, not in the result')
                continue
        moved = [] if b is None else [(p, w) for p, w in ((p, swapped(items(s, p), items(b, p))) for p in s.sets if s.node[p]) if w]
        for p, w in moved:
            changes[side] += 1
            if r is None: continue
            rs = order(items(r, p), items(b, p)); at = {i: n for n, i in enumerate(rs)}
            if all(at[x] < at[y] for x, y in w if x in at and y in at): continue
            if p in UNORDERED: notes.append('%s changed the order of %s in %s, the result has another: that order carries no meaning, not compared' % (side, p, where(S, k)))
            else:
                both = o is not None and bool(swapped(items(o, p), items(b, p)))
                add(side, both, S, k, p + ' order changed' + (', %s changed it too' % other if both else '') + '; the result does not have it')
        for p in s.sets if b is not None and r is not None else ():
            sn, bn = names(s, p), names(b, p)
            if sn != bn and kept(sn, bn) != kept(bn, sn):
                changes[side] += 1; rn = names(r, p)
                if kept(sn, rn) != kept(rn, sn): notes.append('%s changed the order of the names in %s of %s, the result has another: not compared' % (side, p, where(S, k)))
        same = b is not None and b.vals == s.vals and b.sets == s.sets and not (moved and r is None)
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

hit = set()                                      # the documents with a lost item
compare('THEIRS', T, M, 'MINE'); compare('MINE', M, T, 'THEIRS')
if how in ('marker', 'verify') and not changes['THEIRS']:
    print("COULD NOT COMPARE: THEIRS has no change since BASE: are these the right files?"); sys.exit(2)

# A conflict the CLI reported in a document where nothing is missing is one this comparison cannot place. The .mpr records the
# conflicted documents (Unit.ContentsConflicts), also after a repair, so what was unexplained at the merge is in the pending file.
def recorded():
    try:
        with open(res, 'rb') as f: f.read(1)
        c = sqlite3.connect('file:%s?mode=ro' % os.path.abspath(res).replace('\\', '/').replace('%', '%25').replace('?', '%3f').replace('#', '%23'), uri=True)
        try: rows = c.execute("select UnitID from Unit where coalesce(ContentsConflicts, '') <> '' or coalesce(TreeConflict, 0) <> 0").fetchall()
        finally: c.close()
        return {str(uuid.UUID(bytes_le=bytes(u))) for u, in rows}
    except (OSError, ValueError, TypeError, sqlite3.Error): return None
try:
    with open(pend, encoding='utf-8') as f: noted = f.read().splitlines()
except OSError: noted = None
if how == 'merge0': conflicts = set()
elif how == 'merge2': conflicts = {u for u in recorded() or () if u not in hit} or (set() if lost else {'?'})
elif noted is not None and 'conflicts: not listed yet' in noted:  # the merge's own comparison did not end: ask the .mpr
    if 'merge exit 0' in noted: conflicts = set()
    else:
        rec = recorded()
        if not rec:
            print('COULD NOT COMPARE: the merge ended with a conflict or broke off before the comparison, and the .mpr does not say where. Put MINE back and merge again'); sys.exit(2)
        conflicts = {u for u in rec if u not in hit}
elif noted is not None: conflicts = {l.split()[1] for l in noted if l.startswith('conflict ')}
else: conflicts = {u for u in recorded() or () if u not in hit} or ({'?'} if how == 'marker' and not lost else set())
if noted is not None and 'conflicts: not listed yet' in noted:
    with open(os.path.join(work, 'pending'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(''.join(l + '\n' for l in [l for l in noted if l != 'conflicts: not listed yet'] + ['conflict ' + u for u in sorted(conflicts)]))
    os.replace(os.path.join(work, 'pending'), pend)
for u in sorted(conflicts):
    at = where(R, (u, u)) if (u, u) in R else 'a document the .mpr does not name'
    if noted is None and how == 'verify': notes.append('the .mpr records a merge conflict in %s, and nothing is missing there by this comparison: look at it if nobody has' % at); continue
    lost.append((hashlib.sha1(('conflict\0' + u).encode('utf-8')).hexdigest()[:8], '', False, at, 'the CLI reported a conflict here, and this comparison cannot say what was lost (see the notes, or Studio Pro)'))
open_ = [x for x in lost if x[0] not in accept]
for key, side, both, at, what in lost:
    print(' '.join(x for x in ('ACCEPTED' if key in accept else 'LOST' if side else 'CONFLICT', key, side, 'BOTH' if both else '', at) if x) + ': ' + what)
keys = {x[0] for x in open_}
for (role, how), xs in sorted(fix.items()):
    names = [x for key, x in xs if key in keys]
    if names and how == 'add': print("FIX (add-module-roles! '%s '(%s)) (save!)" % (role, ' '.join(dict.fromkeys(names))))
    elif names: print("FIX user role '%s': take out %s with set-module-roles!, then (save!)" % (role, ', '.join(dict.fromkeys(names))))
for k in sorted(accept - {x[0] for x in lost}): print('note: --accept %s names no item of this comparison' % k)
for n in notes: print('note: ' + n)
if not changes['THEIRS']: print('note: THEIRS has no change since BASE: are these the right files?')
print('compared: %d changes by THEIRS and %d by MINE since BASE; %d lost or in conflict, %d accepted. Not compared: the place of added items, the order of lists of names' % (changes['THEIRS'], changes['MINE'], len(open_), len(lost) - len(open_)))
sys.exit(1 if open_ else 0)
PYEOF
crc=$?
case $crc in 0|1) ;; *) die "COULD NOT COMPARE. Retry: $again" ;; esac
if [ $crc -eq 1 ]; then
  echo "MERGE STOP: $res is not known to hold every change (LOST and CONFLICT items above), whatever mendix app check says. Re-apply each (mendix ${MX_RUN:-script run} <mpr> -e with the FIX forms, the MCP server, or Studio Pro; not bin/row.sh apply, whose gate fails until this is done and undoes it) and let the owner choose for BOTH and CONFLICT, or copy $before and its mprcontents back and delete $pend. Then: $again (after verify, --accept <key>,... for what the owner gave up or looked at). Do not commit or delete modeler-merge-marker before that exits 0."
  exit 1
fi
rm -f "$pend"
if [ $mode = verify ]; then echo "MERGE VERIFIED: nothing lost in $res but what the lines above say was accepted or not compared. A modeler-merge-marker beside it can go now; then bin/mendix-gate.sh check."
else echo "MERGE PASS: nothing lost in $res (see 'Not compared' above). Next: bin/mendix-gate.sh check."; fi
exit 0
