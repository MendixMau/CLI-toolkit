#!/usr/bin/env bash
# review-branch.sh — what a branch changed in the app, in words a person can review: who may do what first, then data,
# settings, logic and pages, and at the end what could not be compared.
#
#   bin/review-branch.sh [--base REF] [--head REF]             the report on the screen (Markdown)
#   bin/review-branch.sh [--base REF] [--head REF] --out DIR   DIR/model-changes.md, commits.txt and other.diff
#                                                              (the pack of skills/change-review.md)
# WHY. git shows a changed model as binary files. The CLI has the comparison, `mendix legacy diff BASE MINE out.json`, and this
# script stands on it. What that leaves to do by hand: it wants both sides as folders, names an added, removed or moved
# document only by its id, does not say WHOSE access rule changed, repeats a rename at every place that follows it, prints
# passwords and constant values, and its exit code never says whether anything differs.
#
# Compared: the merge base of --base and --head against --head, both from git (default base: origin's default branch, else
# main or master; default head: HEAD). What landed on the base meanwhile is not in it, and neither is work that is not
# committed: a note says so. Nothing in the app changes; the copies lie in <app>/.mendix-cache/ and go away again.
# Model: the project folder, its app/, the one app under apps/, or MENDIX_PROJECT=<.mpr>. Storage format 2 (mprcontents/).
#
# The check on itself: every document whose stored content or place differs must be in the CLI's list. One that is not is named
# under "Not compared". For a password, a key or a constant it says that the value changed, never the value.
# It cannot see: whether a change is right or works; Java, styling and widgets beyond a list of files; the inside of a new
# document (nothing to compare with: read it whole); a detail the CLI itself does not print.
#
# Exit: 0 everything was compared (also when nothing changed, and then it says so) · 3 the report is there and something in it
#       was NOT compared · 2 no report (no base, no CLI, a failed comparison)
# Not a gate: no stage or status reads it. Input: git and the CLI only, so no chain step has to make anything for it.
# Field run: skills/change-review.md, "The pack". Reads the units on disk with model-impact.py, its sibling.
# Bash 3.2; macOS and Git Bash are unrun.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
die() { echo "review-branch: $*" >&2; exit 2; }
usage() { sed -n '5,7p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
BASE=""; HEAD_REF=HEAD; OUT=""
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//'; exit 0 ;;
    --base|--head|--out) { [ $# -ge 2 ] && [ -n "$2" ]; } || usage
      case "$1" in --base) BASE=$2 ;; --head) HEAD_REF=$2 ;; --out) OUT=$2 ;; esac; shift 2 ;;
    *) echo "review-branch: unknown argument $1" >&2; usage ;;
  esac
done
. "$HERE/_common.sh"
. "$HERE/mendix-bin.sh"
command -v mendix_cmds >/dev/null 2>&1 || die "bin/mendix-bin.sh is older than this script (bin/sync-project.sh)"
[ -f "$HERE/model-impact.py" ] || die "no model-impact.py beside this script (bin/sync-project.sh)"
find_py() {  # as in mendix-merge.sh: a Python 3, probed by running it (the Windows Store stub answers `command -v` too)
  for _c in "${PYTHON:-}" python3 python py; do  # portability-ok: this IS the interpreter probe
    [ -n "$_c" ] || continue
    case "$(command -v "$_c" 2>/dev/null)" in *WindowsApps*|*windowsapps*) continue ;; esac
    "$_c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { echo "$_c"; return 0; }
  done; return 1
}
PY=$(find_py) || die "no Python 3"
MPR=$(find_project_mpr "$PROJECT_ROOT") && [ -f "$MPR" ] || die "no .mpr in $PROJECT_ROOT, its app/ or one app under apps/ (or set MENDIX_PROJECT)"
APP=$(cd "$(dirname "$MPR")" && pwd -P)
REPO=$(git -C "$APP" rev-parse --show-toplevel 2>/dev/null) || die "$APP is not in a git repository"
PRE=$(git -C "$APP" rev-parse --show-prefix); REL=$PRE$(basename "$MPR")      # relative to the repository
g() { git -C "$REPO" -c core.quotepath=off "$@"; }

if [ -z "$BASE" ]; then
  BASE=$(g symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
  for c in origin/main origin/master main master; do
    [ -z "$BASE" ] || break
    g rev-parse -q --verify "$c^{commit}" >/dev/null 2>&1 && BASE=$c
  done
fi
[ -n "$BASE" ] || die "no base branch found; pass --base REF"
H=$(g rev-parse -q --verify "$HEAD_REF^{commit}") || die "no commit '$HEAD_REF'"
g rev-parse -q --verify "$BASE^{commit}" >/dev/null || die "no commit '$BASE'"
[ "$HEAD_REF" != HEAD ] || HEAD_REF=$(g symbolic-ref -q --short HEAD || echo HEAD)
MB=$(g merge-base "$BASE" "$H") || die "'$HEAD_REF' and '$BASE' have no common commit here (a shallow clone? git fetch --unshallow)"
[ "$MB" != "$H" ] || die "nothing to review: $HEAD_REF has no commit that $BASE does not have"
MB8=$(printf %.8s "$MB"); H8=$(printf %.8s "$H")

# The app at a commit: the same path, else the one .mpr that commit has (an app that moved to app/, or was renamed).
mpr_at() {
  if g cat-file -e "$1:$REL" 2>/dev/null; then echo "$REL"; return 0; fi
  _l=$(g ls-tree -r --name-only "$1" | grep '\.mpr$') && [ "$(printf '%s\n' "$_l" | wc -l)" -eq 1 ] && printf '%s\n' "$_l"
}
BREL=$(mpr_at "$MB") || die "the base $MB8 has no app at $REL and not exactly one .mpr elsewhere: nothing to compare with"
HREL=$(mpr_at "$H") || die "$HEAD_REF has no app at $REL and not exactly one .mpr elsewhere"
dir_of() { case "$1" in */*) echo "${1%/*}/" ;; esac; }
BDIR=$(dir_of "$BREL"); HDIR=$(dir_of "$HREL")

umask 077   # the copies hold what the model holds, passwords too
mkdir -p "$APP/.mendix-cache" && WORK=$(mktemp -d "$APP/.mendix-cache/review.XXXXXX") && [ -n "$WORK" ] || die "cannot write in $APP/.mendix-cache"
trap 'rm -rf "${WORK:?}"' EXIT; trap 'exit 2' HUP INT TERM
unpack() {  # unpack <base|head> <commit> <its .mpr> <the folder of that>
  _s=$(printf %.8s "$2")
  g cat-file -e "$2:${4}mprcontents" 2>/dev/null || die "the app at $_s has no mprcontents/ folder (storage format 1): not comparable here. On a copy of each side: mendix legacy apply-mpr-format-v2, then mendix legacy diff"
  mkdir "$WORK/$1" && GIT_LITERAL_PATHSPECS=1 g archive --format=tar -o "$WORK/$1.tar" "$2" "$3" "${4}mprcontents" \
    && (cd "$WORK/$1" && tar -xf - < "$WORK/$1.tar") || die "could not take the app out of commit $_s"
  case "$(head -c 13 "$WORK/$1/$3" 2>/dev/null)" in "SQLite format") ;; *) die "$3 at $_s is not a model file (a git LFS pointer? git lfs pull)" ;; esac
}
unpack base "$MB" "$BREL" "$BDIR"; unpack head "$H" "$HREL" "$HDIR"

g log --no-merges --format='%h %s' "$MB..$H" > "$WORK/commits" || die "git log failed"
NOTE=""
[ -z "$(g status --porcelain -- "$REL" "${PRE}mprcontents")" ] || NOTE="The app has changes that are not committed. They are not in this report."
SAME=0; CONV=""
if [ "$BREL" = "$HREL" ] && g diff --quiet "$MB" "$H" -- "$HREL" "${HDIR}mprcontents"; then SAME=1
else
  resolve_mendix_bin
  [ -n "${MENDIX:-}" ] && [ -x "$MENDIX" ] || die "no Mendix CLI at ${MENDIX:-(none)} (ham/INSTALL-CLI.md, or set MENDIX_BIN)"
  mendix_cmds
  # Another Mendix version on the branch: the CLI compares one version only. So our copy of the base is converted first.
  VERS=$("$PY" -c 'import sqlite3, sys
for p in sys.argv[1:]: print(sqlite3.connect(p).execute("select _ProductVersion from _MetaData").fetchone()[0])' "$WORK/base/$BREL" "$WORK/head/$HREL" 2>/dev/null | tr -d '\r' | tr '\n' ' ')
  case "$VERS" in *' '*' ') ;; *) die "COULD NOT COMPARE: the Mendix version of a side could not be read" ;; esac
  VB=${VERS%% *}; VH=${VERS#* }; VH=${VH% }
  if [ "$VB" != "$VH" ]; then
    CONV="$VB $VH"
    [ -n "${MX_TARGET:-}" ] || die "Mendix $VB on the base, $VH on the branch: this CLI cannot convert to a chosen version, so nothing was compared"
    (cd "$APP" && "$MENDIX" app convert -p -s "$MX_TARGET" "$VH" "$WORK/base/${BDIR:-.}") > "$WORK/diff.txt" 2>&1 || {
      tr -d '\r' < "$WORK/diff.txt" | grep -v '^$' | tail -4 >&2
      die "COULD NOT COMPARE: Mendix $VB on the base, $VH on the branch, and the copy of the base could not be converted. This is not 'no changes'"; }
  fi
  (cd "$APP" && "$MENDIX" ${MX_LEGACY:-} diff "$WORK/base/$BREL" "$WORK/head/$HREL" "$WORK/diff.json") > "$WORK/diff.txt" 2>&1; RC=$?
  if [ $RC -ne 0 ] || [ ! -s "$WORK/diff.json" ]; then
    tr -d '\r' < "$WORK/diff.txt" | grep -v '^$' | tail -4 >&2
    die "COULD NOT COMPARE: mendix legacy diff gave exit $RC and no list. This is not 'no changes'"
  fi
fi
beside() { g diff "$@" "$MB" "$H" -- . ":(exclude,literal)$HREL" ":(exclude,literal)${HDIR}mprcontents" ":(exclude,literal)$BREL" ":(exclude,literal)${BDIR}mprcontents" ':(exclude)*docs/review/*'; }
beside --name-status -M > "$WORK/files" || die "git could not list the files beside the model"

"$PY" - "$HERE/model-impact.py" "$WORK/base/$BREL" "$WORK/head/$HREL" "$WORK" "$SAME" "$BASE" "$MB8" "$HEAD_REF" "$H8" "$NOTE" "$CONV" > "$WORK/report.md" <<'PYEOF'
import collections, importlib.util, json, os, re, sys
sys.dont_write_bytecode = True
try: sys.stdout.reconfigure(newline='\n', encoding='utf-8', errors='replace')
except AttributeError: pass
lib, bmpr, hmpr, work, same, base, mb, head, hs, note, conv = sys.argv[1:12]
same = same == '1'
spec = importlib.util.spec_from_file_location('model_impact', lib); mi = importlib.util.module_from_spec(spec); spec.loader.exec_module(mi)
B, H = mi.tree(os.path.dirname(bmpr)), mi.tree(os.path.dirname(hmpr))
if not B or not H: sys.exit('review-branch: a side holds no documents')
diffs = []
if not same:
    with open(os.path.join(work, 'diff.json'), encoding='utf-8-sig') as f: diffs = json.load(f)['unitDifferences']   # another form of the list: an error, so exit 2

# ---------- names ----------
KIND = {'DomainModels$DomainModel': 'Domain model', 'Security$ProjectSecurity': 'App security', 'Security$ModuleSecurity': 'Security',
        'Settings$ProjectSettings': 'App settings', 'Navigation$NavigationDocument': 'Navigation', 'Texts$SystemTextCollection': 'System texts',
        'Projects$ModuleImpl': 'Module', 'Projects$Project': 'App'}
def kind(u): return KIND.get(u['type']) or re.sub(r'(?<=[a-z])(?=[A-Z])', ' ', str(u['type']).split('$')[-1]).lower().capitalize()
def q(s): return '`%s`' % str(s).replace('`', "'")
def label(u):
    if u['type'] == 'Projects$ModuleImpl': return 'Module ' + q(u['name'])
    if u.get('name') and u['module']: return '%s %s' % (kind(u), q(u['qname']))
    return kind(u) + (' of module ' + q(u['module']) if u['module'] else '')
def items(e, p): return mi.items((e or {}).get(p))
def names(e, p): return [x for x in ((e or {}).get(p) or []) if isinstance(x, str)]

# ---------- what was renamed: the same id under another name ----------
def parts(u):                                    # id: (qualified name, kind, element) of a domain model
    out = {}
    for e in items(u['doc'], 'Entities'):
        n = '%s.%s' % (u['module'], e.get('Name')); out[e['$ID']] = (n, 'Entity', e)
        for a in items(e, 'Attributes'): out[a['$ID']] = ('%s.%s' % (n, a.get('Name')), 'Attribute', a)
    for p in ('Associations', 'CrossAssociations'):
        for a in items(u['doc'], p): out[a['$ID']] = ('%s.%s' % (u['module'], a.get('Name')), 'Association', a)
    return out
ren = {}
for k in set(B) & set(H):
    b, h = B[k], H[k]
    if not (b.get('name') and h.get('name')) or b['name'] == h['name'] or b['type'] in ('Projects$Folder', 'Projects$ModuleSettings'): continue
    if b['type'] == 'Projects$ModuleImpl': ren[b['name']] = h['name']
    else: ren[b['qname']] = h['qname']
PB, PH = ({k: v for u in U.values() if u['type'] == 'DomainModels$DomainModel' for k, v in parts(u).items()} for U in (B, H))
for k in set(PB) & set(PH):
    if PB[k][2].get('Name') != PH[k][2].get('Name'): ren[PB[k][0]] = PH[k][0]
keys = sorted(ren, key=len, reverse=True)
rx = re.compile(r'(?<![\w.])(?:%s)(?!\w)' % '|'.join(re.escape(k) + ('' if '.' in k else r'(?=\.)') for k in keys)) if keys else None
def new(v): return rx.sub(lambda x: ren[x.group(0)], v) if rx and v else v
def follows(b, m): return b != m and new(b) == new(m)

# ---------- values ----------
SECRET = re.compile(r'passw|secret|token|credential|(api|private|access|encryption) ?key|connection ?string', re.I)
LIST = re.compile(r'\n|^(\d+|\+)\. ')            # more lines, or a numbered list of one
NOISE = {'GUID', 'Name', 'Documentation', 'Aria role', 'Tab index', 'Export level', 'Render type'}
def one(v, n=300):
    v = re.sub(r'\s+', ' ', v).strip()
    return q(v if len(v) <= n else '%s … (cut here, %d characters in all)' % (v[:n], len(v))) if v else 'empty'
def lines_of(v): return collections.Counter(re.sub(r'^(\d+|\+)\. ', '', l).strip() for l in v.split('\n') if l.strip())
def delta(b, m):
    x, y = lines_of(b), lines_of(m); plus, minus = list((y - x).elements()), list((x - y).elements())
    t = ['added ' + ', '.join(one(l) for l in plus)] * bool(plus) + ['removed ' + ', '.join(one(l) for l in minus)] * bool(minus)
    return '; '.join(t) or 'the same lines in another order'
def change(prop, b, m, hidden):
    if hidden: return '%s: %s (value not shown)' % (prop, 'set' if not b else 'emptied' if not m else 'changed')
    if b == m: return '%s: changed, and the CLI prints the same text for both (%s)' % (prop, one(b, 60))
    return '%s: %s' % (prop, delta(b, m) if LIST.search(b) or LIST.search(m) else '%s → %s' % (one(b), one(m)))

# ---------- access rules, read from the documents: the CLI does not say whose rule it is ----------
RIGHT = {'None': 'no rights', 'ReadOnly': 'read', 'ReadWrite': 'read and write'}
def right(v): return RIGHT.get(v, str(v))
def mname(m): return m.get('Attribute') or m.get('Association') or '?'
def roles(r): return ', '.join(x.split('.')[-1] for x in names(r, 'AllowedModuleRoles')) or 'no role'
def rule_text(r):
    by = collections.defaultdict(list)
    for m in items(r, 'MemberAccesses'): by[m.get('AccessRights')].append(mname(m).split('.')[-1])
    t = [w for w, p in (('create', 'AllowCreate'), ('delete', 'AllowDelete')) if r.get(p)]
    t += ['%s %s' % (right(k), ', '.join(by[k])) for k in ('ReadWrite', 'ReadOnly') if by.get(k)] or ['no member']
    return '; '.join(t + ['only where ' + one(r['XPathConstraint'], 600) if r.get('XPathConstraint') else 'on every object'])
RULE = ('$ID', 'AllowedModuleRoles', 'AllowCreate', 'AllowDelete', 'DefaultMemberAccessRights', 'XPathConstraint', 'MemberAccesses')   # each said in words below
def rules(b, h, name):
    x, y, out = {r['$ID']: r for r in items(b, 'AccessRules')}, {r['$ID']: r for r in items(h, 'AccessRules')}, []
    def say(r, t): out.append('%s for **%s**: %s' % (q(name), roles(r), t))
    for k in x:
        if k not in y: say(x[k], 'rule REMOVED (it gave: %s)' % rule_text(x[k]))
    for k, r in y.items():
        o = x.get(k)
        if o is None: say(r, 'NEW rule: ' + rule_text(r)); continue
        t = []
        if sorted(new(v) for v in names(o, 'AllowedModuleRoles')) != sorted(names(r, 'AllowedModuleRoles')): t.append('the roles were ' + roles(o))
        for p, w in (('AllowCreate', 'create'), ('AllowDelete', 'delete')):
            if o.get(p) != r.get(p): t.append('may %s: %s → %s' % (w, 'yes' if o.get(p) else 'no', 'yes' if r.get(p) else 'no'))
        if o.get('DefaultMemberAccessRights') != r.get('DefaultMemberAccessRights'):
            t.append('a member added later gets %s → %s' % (right(o.get('DefaultMemberAccessRights')), right(r.get('DefaultMemberAccessRights'))))
        a, c = o.get('XPathConstraint') or '', r.get('XPathConstraint') or ''
        if a != c and not follows(a, c):
            t.append('limit REMOVED, now every object; it was ' + one(a, 600) if not c else 'limit added: ' + one(c, 600) if not a else 'limit %s → %s' % (one(a, 600), one(c, 600)))
        old = {new(mname(m)): m.get('AccessRights') for m in items(o, 'MemberAccesses')}
        for m in items(r, 'MemberAccesses'):
            was = old.get(mname(m), 'None')
            if was != m.get('AccessRights'): t.append('%s: %s → %s' % (mname(m).split('.')[-1], right(was), right(m.get('AccessRights'))))
        t += ['%s changed' % p for p in sorted(set(o) | set(r)) if o.get(p) != r.get(p) and p not in RULE and not follows(str(o.get(p)), str(r.get(p)))]
        if t: say(r, '; '.join(t))
    return out
def attr(a):
    t = a.get('NewType') or a.get('Type') or {}; s = re.sub(r'AttributeType$', '', str(t.get('$Type', '?')).split('$')[-1])
    return s + (' of ' + q(t['Enumeration']) if t.get('Enumeration') else '') + (' (%s)' % (t['Length'] or 'unlimited') if 'Length' in t else '')

SEC, DATA, SET, LOGIC, PAGE, REST = 'Who may do what', 'Data', 'Settings, constants and services', 'Logic', 'Pages and navigation', 'Other documents'
def section(t):
    s = str(t)
    if s.startswith('Security$'): return SEC
    if s.startswith(('DomainModels$', 'Enumerations$', 'Projects$ModuleImpl')): return DATA
    if s.startswith(('Settings$', 'Constants$', 'ScheduledEvents$', 'Queues$')) or re.search(r'Rest|OData|WebService|Mapping|JsonStructure|MessageDefinition|XmlSchema|BusinessEvent|DatabaseConn', s): return SET
    if s.startswith(('Microflows$', 'Workflows$', 'JavaActions$', 'JavaScriptActions$')): return LOGIC
    if s.startswith(('Forms$', 'Pages$', 'Navigation$', 'Menus$', 'Texts$', 'Images$', 'CustomIcons$')): return PAGE
    return REST
def place(U, u):
    p, c = [], u['container']
    while c in U and U[c]['type'] == 'Projects$Folder': p.insert(0, U[c]['name'] or '?'); c = U[c]['container']
    return '/'.join([u['module'] or '(app)'] + p)

out, missing = collections.defaultdict(list), []
follow, visual, moved, vendor = [], [], [], collections.defaultdict(lambda: collections.defaultdict(list))
LOST = 'its stored values are dropped at the first start of this version'

GEN = {PB[k][0]: {'Persistable': False} if PB[k][2].get('Source') else PB[k][2].get('MaybeGeneralization') or {} for k in PB if PB[k][1] == 'Entity'}
def stored(n, depth=0):                          # not: memory only (also by what it inherits from), a view, another app's
    g = GEN.get(n) or {}
    return bool(g.get('Persistable', True)) if not g.get('Generalization') or depth > 20 else stored(g['Generalization'], depth + 1)
def domain(b, h):
    """Entities, attributes, associations and access of one of our modules; b or h is None for a new or removed one."""
    L, S = out[DATA], out[SEC]
    eb, eh = ({e['$ID']: e for e in items((u or {}).get('doc'), 'Entities')} for u in (b, h))
    mod = (h or b)['module']; n0 = len(S); n1 = len(L)
    for k, e in eh.items(): S.extend(rules(eb.get(k), e, '%s.%s' % (mod, e.get('Name'))))
    for k, e in eb.items():
        if k not in eh and h: S.extend(rules(e, None, '%s.%s' % (mod, e.get('Name'))))
    pb, ph = parts(b) if b else {}, parts(h) if h else {}
    goneE = {pb[k][0] for k in pb if pb[k][1] == 'Entity' and k not in ph}; newE = {ph[k][0] for k in ph if ph[k][1] == 'Entity' and k not in pb}
    mem = {pb[k][0] for k in pb if pb[k][1] == 'Entity' and not stored(pb[k][0])}
    def owner(n, t, e): return n.rsplit('.', 1)[0] if t == 'Attribute' else pb.get(e.get('ParentPointer'), (n,))[0] if t == 'Association' else n
    again = {(v[0], v[1]): v[2] for v in pb.values()}; now = {(v[0], v[1]) for v in ph.values()}
    for k, (n, t, e) in pb.items():
        if k in ph or (n, t) in now or (t != 'Entity' and owner(n, t, e) in goneE): continue
        L.append('REMOVED %s %s%s' % (t.lower(), q(n), ' (nothing stored in this app)' if owner(n, t, e) in mem else ': **data loss**, ' + LOST))
    for k, (n, t, e) in ph.items():
        o = again.get((n, t))
        if o is not None and k not in pb:
            if t == 'Attribute' and owner(n, t, e) in goneE and owner(n, t, e) in newE: continue
            if o.get('GUID') != e.get('GUID') and owner(n, t, e) not in mem: L.append('%s %s was removed and made again under the same name: **data loss**, for the database it is another one and %s' % (t, q(n), LOST))
            else: L.append('%s %s was removed and made again under the same name%s' % (t, q(n), ', now ' + attr(e) if t == 'Attribute' else ''))
        elif k not in pb and not (t == 'Attribute' and owner(n, t, e) in newE):
            L.append('NEW %s %s%s' % (t.lower(), q(n), ', ' + attr(e) if t == 'Attribute' else ': ' + (', '.join('%s %s' % (a.get('Name'), attr(a)) for a in items(e, 'Attributes')) or 'no attributes') if t == 'Entity' else ''))
    return len(S) > n0, len(L) > n1

# ---------- the documents ----------
seen, touched, mods = set(), 0, set()
gone_mods = {u['name'] for k, u in B.items() if u['type'] == 'Projects$ModuleImpl' and k not in H}
new_mods = {u['name'] for k, u in H.items() if u['type'] == 'Projects$ModuleImpl' and k not in B}
def order(d): u = H.get(d.get('id')) or B.get(d.get('id')) or {}; return (u.get('module') or '', u.get('qname') or '')
for d in sorted(diffs, key=order):
    uid, how = d.get('id'), d.get('change'); b, h = B.get(uid), H.get(uid); u = h or b
    if u is None: missing.append('a %s with id %s is in the CLI\'s list and in neither copy' % (d.get('type'), uid)); continue
    seen.add(uid); touched += 1; mods.add(u['module'])
    det = d.get('changeDetails') or []
    if how not in ('Added', 'Deleted', 'Modified', 'Moved') or (how == 'Modified' and not det) or (how == 'Modified' and not (b and h)):
        missing.append('%s: the CLI says "%s" and gives no detail' % (label(u), how)); continue
    if u['appstore']: vendor[u['module']][how].append(label(u)); continue
    if how == 'Moved' or (b and h and b['container'] != h['container']):
        if b and h: moved.append('moved: %s: %s → %s' % (label(u), q(place(B, b)), q(place(H, h))))
        if how == 'Moved' and not det: continue
    L = out[section(u['type'])]
    if how in ('Added', 'Deleted'):
        word = 'NEW' if how == 'Added' else 'REMOVED'
        if u['type'] == 'Projects$Folder': moved.append('folder %s: %s' % ('new' if h else 'removed', q(place(H if h else B, u) + '/' + str(u['name'])))); continue
        if u['type'] == 'DomainModels$DomainModel': domain(b, h); continue
        whole = u['module'] in (new_mods if how == 'Added' else gone_mods)
        if whole and u['type'] in ('Projects$ModuleSettings', 'Security$ModuleSecurity'): continue
        L.append('%s %s' % (word, label(u)))
        ar = names(u['doc'], 'AllowedModuleRoles')
        if how == 'Added' and ar: out[SEC].append('%s is new and open to %s' % (label(u), ', '.join(q(x) for x in ar)))
        continue
    own, said = domain(b, h) if u['type'] == 'DomainModels$DomainModel' else (False, False)
    skipped = flat = 0; said = said or own; lines = []
    for c in det:
        what, props, ch = c.get('changeDescription') or '?', c.get('changeDetails') or [], c.get('change')
        if ch not in ('Added', 'Deleted', 'Modified'): missing.append('%s, %s: a sort of change this report does not know (%s)' % (label(u), what, ch)); continue
        if c.get('onlyVisualChanges'): flat += 1; continue
        if u['type'] == 'DomainModels$DomainModel':
            if own and re.match(r'Access rule\b', what): continue
            if ch != 'Modified' and re.match(r'(Entity|Attribute|Association|Cross.?association)\b', what, re.I): continue
        const = u['type'] == 'Constants$Constant' or bool(re.match(r'Constant value', what, re.I))
        def hide(p, ctx=what): return bool(SECRET.search(p)) or (const and bool(re.search('value', p, re.I))) or (bool(SECRET.search(ctx)) and bool(re.search('value', p, re.I)))
        if ch != 'Modified':
            v = [(p.get('property') or '?', p.get('mineValue' if ch == 'Added' else 'baseValue') or '') for p in props]
            v = ['%s %s' % (p, '(value not shown)' if hide(p) else one(x, 160)) for p, x in v if x and p not in NOISE]
            lines.append('%s: %s%s' % ('added' if ch == 'Added' else 'removed', what, ' (%s)' % '; '.join(v) if v else '')); continue
        if not props: missing.append('%s, %s: changed, and the CLI does not say how' % (label(u), what)); continue
        t = []
        for p in props:
            n, x, y = p.get('property') or '?', p.get('baseValue') or '', p.get('mineValue') or ''
            if p.get('onlyVisualChanges'): flat += 1; continue
            if follows(x, y) or (n == 'Name' and any((x, y) == (k.split('.')[-1], v.split('.')[-1]) for k, v in ren.items())): skipped += 1; continue
            if re.match(r'Allowed (module )?roles$', n, re.I): out[SEC].append('%s, who may use it: %s' % (label(u), delta(x, y))); said = True; continue
            t.append(change(n, x, y, hide(n)))
        if t: lines.append('%s: %s' % (what, '; '.join(t)))
    if lines: L.append((label(u), lines))
    elif said: pass
    elif skipped and b['qname'] != h['qname']: pass       # the rename itself: listed by name below
    elif skipped: follow.append(label(u))
    elif flat: visual.append(label(u))
    else: missing.append('%s: changed, and nothing of it could be put in words' % label(u))

# ---------- the check on the CLI's list ----------
for k in sorted(set(B) | set(H), key=lambda k: (H.get(k) or B[k])['qname']):
    b, h = B.get(k), H.get(k)
    if k in seen: continue
    if b and h and b['container'] == h['container']:
        with open(b['path'], 'rb') as f1, open(h['path'], 'rb') as f2:
            if f1.read() == f2.read(): continue
    missing.append('%s: %s, and the CLI\'s list does not name it' % (label(h or b), 'new' if not b else 'removed' if not h else 'its stored content or its place differs'))

if conv:
    out[SET].insert(0, '**Mendix version %s → %s.** The base was converted to it before comparing, so what the conversion itself rewrote is not in this list' % tuple(conv.split(' ')))

# ---------- the page ----------
def read(n):
    with open(os.path.join(work, n), encoding='utf-8', errors='replace') as f: return [l for l in f.read().split('\n') if l]
commits, files = read('commits'), [l.split('\t') for l in read('files')]
P = print
P('# What %s changes against %s\n' % (q(head), q(base)))
P('From %s (where the two parted) to %s, %d commit(s). ' % (q(mb), q(hs), len(commits)) + ('**No file of the model changed.**' if same else
  '**%d document(s) of the model changed, in %d module(s)%s.**' % (touched, len(mods - {None}), ' and in the app itself' if None in mods else ''))
  + (' **%d thing(s) NOT compared: see the end.**' % len(missing) if missing else ''))
if note: P('\n> ' + note)
for s in (SEC, DATA, SET, LOGIC, PAGE, REST):
    if out[s]: P('\n## %s\n' % s)
    for x in out[s]:
        if isinstance(x, str): P('- ' + x)
        elif len(x[1]) == 1: P('- %s. %s' % (x[0], x[1][0]))
        else:
            P('- ' + x[0])
            for l in x[1]: P('  - ' + l)
if vendor:
    P('\n## Marketplace modules\n')
    def ver(U, m): return next((u['doc'].get('AppStoreVersion') or 'unknown' for u in U.values() if u['type'] == 'Projects$ModuleImpl' and u['name'] == m), None)
    for m in sorted(vendor):
        v1, v2 = ver(B, m), ver(H, m); n = ', '.join('%d %s' % (len(x), k.lower()) for k, x in sorted(vendor[m].items()))
        if v1 != v2: P('- %s %s: %s, not listed one by one' % (q(m), 'new, version ' + v2 if v1 is None else 'removed' if v2 is None else 'version %s → %s' % (v1, v2), n))
        else: P('- %s **changed here while its version stayed %s**, so the next update of the module overwrites it. %s: %s' % (q(m), v2, n, '; '.join(x for l in vendor[m].values() for x in l)))
if ren or follow or visual or moved:
    P('\n## Names and places\n')
    for k in sorted(ren): P('- renamed: %s → %s' % (q(k), q(ren[k])))
    for x in moved: P('- ' + x)
    if follow: P('- only follow a rename, %d: %s' % (len(follow), ', '.join(follow)))
    if visual: P('- only moved on the canvas, %d: %s' % (len(visual), ', '.join(visual)))
if files:
    P('\n## Files beside the model\n\nListed by git, not judged here: `git diff %s %s -- <path>`.\n' % (mb, hs))
    by = collections.OrderedDict()
    for f in files: by.setdefault('/'.join(f[-1].split('/')[:-1][:2]) or '(top folder)', []).append(f)
    for k, l in by.items():
        P('- %s, %d: %s%s' % (q(k), len(l), ', '.join('%s %s' % (x[0][0], q(' → '.join(x[1:]))) for x in l[:12]), ' and %d more, not listed here' % (len(l) - 12) if len(l) > 12 else ''))
P('\n## Not compared\n')
for x in missing: P('- **' + x + '**')
if not missing: P('- nothing was left out: ' + ('the model is the same on both sides' if same else 'each document that differs on disk is in the list the CLI gave (%d)' % touched))
P('- never in this report: whether a change is right or works, the inside of a NEW document (read it whole), and the lines of Java, styling and scripts')
sys.exit(3 if missing else 0)
PYEOF
rc=$?
case $rc in 0|3) ;; *) die "COULD NOT COMPARE: the list could not be read (exit $rc). This is not 'no changes'" ;; esac
if [ -n "$OUT" ]; then
  umask 022
  mkdir -p "$OUT" && cat "$WORK/report.md" > "$OUT/model-changes.md" && cat "$WORK/commits" > "$OUT/commits.txt" && beside > "$OUT/other.diff" || die "cannot write in $OUT"
  sed -n '3p' "$OUT/model-changes.md"; echo "report: $OUT/model-changes.md"
else cat "$WORK/report.md"; fi
[ $rc = 0 ] || echo "review-branch: NOT everything was compared; the end of the report names what" >&2
exit $rc
