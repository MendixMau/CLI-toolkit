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
# under "Not compared". What was made again inside a document (a new step in the place of the old one) the CLI lists without what is
# in it, so that part is read from the two documents; when it is not found there, it is under "Not compared" too.
# NOT SHOWN, only that it changed: the value of a constant, of a header, of a custom setting (but a few harmless ones), of anything
# named like a password, key or token; and inside any other text `Bearer ...`, `//user:pass@`, `key=...`. It goes by names: a
# secret typed in an expression or text that nothing names so IS shown, and other.diff is git's own text with nothing hidden.
# Read both before you paste them elsewhere.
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
g() { GIT_OPTIONAL_LOCKS=0 git -C "$REPO" -c core.quotepath=off "$@"; }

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
# What is not committed is in no report, so say it, also when there is nothing else to say.
NOTE=""
[ -z "$(g status --porcelain -- "$REL" "${PRE}mprcontents")" ] || NOTE="The app has changes that are not committed. They are not in this report."
_n=$(g status --porcelain -- . ":(exclude,literal)$REL" ":(exclude,literal)${PRE}mprcontents" ':(exclude)*docs/review/*' | wc -l | tr -d ' ')
[ "$_n" = 0 ] || NOTE="$NOTE${NOTE:+ }Files beside the model (Java, styling, scripts) that are not committed: $_n. Not in this report; see git status."
MB=$(g merge-base "$BASE" "$H") || die "'$HEAD_REF' and '$BASE' have no common commit here (a shallow clone? git fetch --unshallow)"
[ "$MB" != "$H" ] || die "nothing to review: $HEAD_REF has no commit that $BASE does not have.${NOTE:+ $NOTE}"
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
SECRET = re.compile(r'passw|passphrase|pwd|secret|token|credential|(api|private|access|account|encryption|shared|subscription) ?-?key|connection ?string|authorization', re.I)
HARMLESS = {'DTAPMode', 'DatabaseType', 'SessionTimeout', 'ClusterManagerActionInterval', 'ScheduledEventExecution'}   # custom settings
NOISE = {'GUID', 'Name', 'Documentation', 'Aria role', 'Tab index', 'Export level', 'Render type'}
GONE = '(not shown)'
MASKS = [(re.compile(r"\b(Bearer|Basic)(\s*'\s*\+\s*'[^']*'?)", re.I), r'\1 ' + GONE), (re.compile(r"\bBearer\s+(?!\(not)[^\s'\"<>]+", re.I), 'Bearer ' + GONE),
         (re.compile(r"(?:(?<=['\":] )|(?<=['\":])|\b(?!Basic\s+[a-z]+\b))Basic\s+(?!\(not)[^\s'\"<>]+"), 'Basic ' + GONE), (re.compile(r"//[^\s/@:'\"]*:(?!\d+/)[^\s'\"]*@"), '//' + GONE + '@'),
         (re.compile(r"""((?:[\w.-]*(?:key(?!word|board)|token|secret|passw(?:or)?d|passphrase|pwd|pass|credentials?|signature)[\w-]*|\bsig)\\?["']?\s*(?:!?=|:)\s*)"""
                     r"""(?!\$|\[%|(?:empty|true|false)\b|\(not)('\s*\+\s*'[^']*'?|\\"[^"]*"|"[^"]*"|'[^']*'|[^\s&;,'"\\)\]}]+)""", re.I), r'\1' + GONE)]
def mask(v):
    for r, t in MASKS: v = r.sub(t, v)
    return v
def one(v, n=300):
    v = mask(re.sub(r'\s+', ' ', str(v)).strip())
    return q(v if len(v) <= n else '%s … (cut here, %d characters in all)' % (v[:n], len(v))) if v else 'empty'
UNSEEN = 'changed in a part that is not shown here'
def arrow(b, m, n=300):
    x, y = (re.sub(r'\s+', ' ', v).strip() for v in (b, m))
    if x == y: return 'only spaces differ, in ' + one(m, n)
    x, y = mask(x), mask(y)
    if x == y: return '%s: %s' % (UNSEEN, one(m, n))
    k = next((i for i, (c, d) in enumerate(zip(x, y)) if c != d), min(len(x), len(y)))
    if k > n - 40: x, y = ('… ' + v[k - 60:] for v in (x, y))      # a long text: show where they part
    return '%s → %s' % (one(x, n), one(y, n))
ITEM = re.compile(r'(\d+|\+)\. (.*)', re.S)
def numbered(v):                                 # the CLI's list of parts: [(number, text)]. A `+` is a part that was not there before
    out = []
    for l in v.split('\n'):
        m = ITEM.match(l)
        if m: out.append((m.group(1), m.group(2).strip()))
        elif not out: return None
        else: out[-1] = (out[-1][0], out[-1][1] + ' ' + l.strip())
    return out
def lists(b, m):                                 # (new parts, parts that went, what else to say), or None when it is no such list
    x, y = numbered(b) if b else [], numbered(m) if m else []
    if x is None or y is None or not (x or y) or [n for n, _ in x] != [str(i + 1) for i in range(len(x))]: return None
    kept = [int(n) for n, _ in y if n != '+' and int(n) <= len(x)]; t = []
    if kept != sorted(kept): t.append('the same parts in another order (the old places, as they stand now: %s)' % ', '.join(map(str, kept)))
    was = dict(x); t += ['%s is now %s' % (one(was[n]), one(v)) for n, v in y if n in was and was[n] != v]
    return [v for n, v in y if n not in was], [v for n, v in x if int(n) not in kept], t
def delta(b, m):
    x, y = ([l.strip() for l in v.split('\n') if l.strip()] for v in (b, m)); X, Y = collections.Counter(x), collections.Counter(y)
    plus, minus = list((Y - X).elements()), list((X - Y).elements())
    t = ['added ' + ', '.join(one(l) for l in plus)] * bool(plus) + ['removed ' + ', '.join(one(l) for l in minus)] * bool(minus)
    if plus and minus and '; '.join(map(one, plus)) == '; '.join(map(one, minus)): t = [UNSEEN]
    return '; '.join(t) or ('the same lines in another order' if x != y else 'only spaces or empty lines differ')
def change(prop, b, m, hidden):
    if hidden: return '%s: %s (value not shown)' % (prop, 'set' if not b else 'emptied' if not m else 'changed')
    return '%s: %s' % (prop, delta(b, m) if '\n' in b or '\n' in m else arrow(b, m))

# ---------- parts made again, read from the documents: the CLI says that a part is new, not what is in it ----------
UID = re.compile(r'[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$')
CANVAS = {'RelativeMiddlePoint', 'Size', 'Line', 'CanvasWidth', 'CanvasHeight', 'OriginConnectionIndex', 'DestinationConnectionIndex'}
INNER = {'$ID', '$Type', 'GUID', 'DataStorageGuid', 'StableId'}
CALLED = ('Name', 'Key', 'UserName', 'VariableName', 'ChangeVariableName', 'OutputVariableName', 'ResultVariableName', 'Attribute', 'Association', 'Parameter', 'Constant', 'ConstantId', 'PropertyKey', 'LanguageCode', 'Microflow', 'Entity', 'Caption')
PLAIN = {'', 'Default', 'None', 'Rollback', 'Inherit', 'Activity', 'False', '0', '0;0'}      # left out of what a new part holds, and so are:
DULL = {'AutoGenerateCaption', 'Documentation', 'LanguageCode', 'RenderType', 'AriaRole', 'TabIndex', 'DisabledDuringExecution', 'TypePointer'}
SORT = {'Exclusive split': 'Decision', 'Exclusive merge': 'Merge', 'Inheritance split': 'Type decision', 'Entity impl': 'Entity', 'Create change': 'Create', 'Div container': 'Container'}
def spaced(k): return re.sub(r'(?<=[a-z])(?=[A-Z])', ' ', k).lower().capitalize()
def skip(k, v): return k in INNER or (k in CANVAS and (not isinstance(v, str) or bool(re.match(r'-?\d+;-?\d+$', v))))
def private(e, key, sec):
    """Is what stands in this element a value to hide? It goes by the name of the element, of its property, or of what it sets."""
    t = str(e.get('$Type')).split('$')[-1]
    if sec or SECRET.search(spaced(key)) or ('Header' in t and 'Value' in e) or t in ('Constant', 'ConstantValue') or (t == 'CustomSetting' and e.get('Name') not in HARMLESS): return True
    valued = any(k in e for k in ('Value', 'DefaultValue', 'InitialValue', 'Argument', 'ParameterValue', 'NewType'))
    return any(isinstance(e.get(k), str) and SECRET.search(spaced(e[k].split('.')[-1])) for k in CALLED if k not in ('Microflow', 'Entity', 'Caption') and (k != 'Name' or valued))
def hush(k, v, sec, e):
    if not isinstance(v, str) or not v: return False
    if SECRET.search(spaced(k)) and k not in CALLED: return True
    if not sec or not re.search('value|argument|expression|text', k, re.I): return False
    strict = 'Header' in str(e.get('$Type')) or str(e.get('$Type')).startswith(('Constants$', 'Settings$'))
    return strict or "'" in v or not re.match(r'(\$|@|empty$)', v)          # `$Order/Token` holds no secret, 'abc' may
def parts_of(o):
    if isinstance(o, dict):
        if '$ID' in o: yield o
        for v in o.values(): yield from parts_of(v)
    elif isinstance(o, list):
        for v in o: yield from parts_of(v)
def hushed(o, key='', sec=False):                # every value to hide in a document: the CLI may print one under another name
    if isinstance(o, dict):
        sec = private(o, key, sec)
        for k, v in o.items():
            if hush(k, v, sec, o): yield v
            else: yield from hushed(v, k, sec)
    elif isinstance(o, list):
        for v in o: yield from hushed(v, key, sec)

class Again:
    """Compares two states of one document, part by part, on the ids. rec: (property, what holds it, how, part, details), how = added, removed,
    again (in a list), moved, single (the one part of its property, made again) or other (that property holds another sort of part now, or none)."""
    def __init__(self, b, h):
        self.b, self.h = {e['$ID']: e for e in parts_of(b)}, {e['$ID']: e for e in parts_of(h)}
        self.pb, self.ph = {}, {}; self.up(b, None, self.pb); self.up(h, None, self.ph)
        self.map, self.rec, self.late = {}, [], []
        self.walk(b, h, '', '', False)
        for d, p, x, y in self.late:             # what points at a part is judged when every part has found its own again
            if self.map.get(x, x) != y: d.append('%s: %s → %s' % (p, self.at(x), self.at(y)))
    def up(self, o, i, E):                       # which part holds which
        if isinstance(o, dict):
            if '$ID' in o: E[o['$ID']] = i; i = o['$ID']
            for v in o.values(): self.up(v, i, E)
        elif isinstance(o, list):
            for v in o: self.up(v, i, E)
    def at(self, i):
        e = self.b.get(i) or self.h.get(i); return self.label(e) if e else 'another part' if i else 'nothing'
    def label(self, e):
        a = e.get('Action') if isinstance(e.get('Action'), dict) and str(e.get('$Type')).endswith('Activity') else e
        t = spaced(re.sub(r'(Action|ActionItem)$', '', str(a.get('$Type', '?')).split('$')[-1]) or 'Action')
        t = SORT.get(t, t)
        if 'OriginPointer' in e: return '%sflow %s to %s' % ('error ' if e.get('IsErrorHandler') else '', self.at(e['OriginPointer']), self.at(e.get('DestinationPointer')))
        kind = self.b.get(e.get('TypePointer')) or self.h.get(e.get('TypePointer')) or {}
        for x in (a.get('MicroflowCall') or {}, a, a.get('ResultHandling') or {}, kind):
            for k in CALLED:
                if isinstance(x, dict) and isinstance(x.get(k), str) and x[k] and not UID.match(x[k]): return '%s %s' % (t, one(x[k], 80))
        return t
    def norm(self, o, loc, old):                 # the content without ids, places and names that only follow a rename
        if isinstance(o, dict): return {k: self.norm(v, loc, old) for k, v in o.items() if k == '$Type' or not skip(k, v)}
        if isinstance(o, list): return [self.norm(v, loc, old) for v in o if not isinstance(v, int)]
        if isinstance(o, str): return ('#%d' % loc[o] if o in loc else self.map.get(o, o) if old else o) if UID.match(o) else new(o) if old else o
        return o
    def sig(self, e, old): return json.dumps(self.norm(e, {p['$ID']: i for i, p in enumerate(parts_of(e))}, old), sort_keys=True)
    def pointing(self, o):                       # does it point at another part? then it is compared after that part
        if isinstance(o, dict): return any(self.pointing(v) for k, v in o.items() if k not in INNER)
        if isinstance(o, list): return any(self.pointing(v) for v in o)
        return isinstance(o, str) and (o in self.b or o in self.h)
    def keys(self, b, h): return sorted((k for k in set(b) | set(h) if not skip(k, h.get(k, b.get(k)))), key=lambda k: (self.pointing(b.get(k)) or self.pointing(h.get(k)), k))
    def match(self, bl, hl):
        """(pairs with the same id, pairs made again, removed, added). Made again: the same content first, then the most alike of one sort."""
        bl, hl = mi.items(bl), mi.items(hl); ids = {e.get('$ID'): e for e in hl}
        same = [(e, ids[e['$ID']]) for e in bl if e.get('$ID') in ids]; k = {e['$ID'] for e, _ in same}
        moved = [(self.b[e['$ID']], e) for e in hl if e.get('$ID') not in k and e.get('$ID') in self.b]
        r = [e for e in bl if e.get('$ID') not in k and e.get('$ID') not in self.h]; a = [e for e in hl if e.get('$ID') not in k and e.get('$ID') not in self.b]
        pairs = []; sr, sa = [self.sig(e, True) for e in r], [self.sig(e, False) for e in a]
        for i, x in enumerate(sr):
            if x in sa: j = sa.index(x); pairs.append((r[i], a[j])); sa[j] = r[i] = None
        r = [e for e in r if e]; a = [e for e, x in zip(a, sa) if x is not None]
        if r and a:
            def bag(e, old): return set(re.findall(r'"[^"]*": (?:"(?:[^"\\]|\\.)*"|[\w.]+)', self.sig(e, old)))
            def sort_of(e): return (e.get('$Type'), (e.get('Action') or {}).get('$Type') if isinstance(e.get('Action'), dict) else None)
            br, ba = [bag(e, True) for e in r], [bag(e, False) for e in a]; lr, la = [new(self.label(e)) for e in r], [self.label(e) for e in a]; score = []
            for i, x in enumerate(r):
                for j, y in enumerate(a):
                    if sort_of(x) == sort_of(y) and 'OriginPointer' not in x:
                        n = len(br[i] & ba[j]) / float(max(len(br[i]), len(ba[j]), 1)) + (1 if lr[i] == la[j] else 0)
                        if n >= .5: score.append((-n, abs(i - j), i, j))
            for _, _, i, j in sorted(score):
                if r[i] and a[j]: pairs.append((r[i], a[j])); r[i] = a[j] = None
        return same, pairs, [e for e in r if e], [e for e in a if e], moved
    def whole(self, e, key='', sec=False):       # a part with what it holds
        t = []
        def go(o, p, key, sec):
            if isinstance(o, dict):
                sec = private(o, key, sec)
                for k in sorted(o):
                    v = o[k]
                    if skip(k, v) or v is None or k in DULL or str(v) in PLAIN: continue
                    if k == 'Type' and isinstance(v, dict) and str(v.get('$Type')).startswith('CustomWidgets$'): t.append('widget ' + one(v.get('WidgetId'))); continue
                    if isinstance(v, list): go(v, p, k, sec)
                    elif isinstance(v, dict):
                        n = len(t); go(v, p + [spaced(k)], k, sec); w = spaced(str(v.get('$Type')).split('$')[-1])
                        if len(t) == n and p == [] and not w.startswith('No ') and spaced(k) not in w: t.append('%s: %s' % (spaced(k), w))
                    elif UID.match(str(v)): t.extend(['%s %s' % (' > '.join(p + [spaced(k)]), self.at(v))] if v in self.b or v in self.h else [])
                    elif not (p == [] and one(v, 80) in self.label(e)): t.append('%s %s' % (' > '.join(p + [spaced(k)]), '(value not shown)' if hush(k, v, sec, o) else one(v)))
            else:
                for v in o:
                    if isinstance(v, dict): go(v, p + [self.label(v)], key, sec)
                    elif isinstance(v, str): t.append('%s %s' % (' > '.join(p + [spaced(key)]), '(value not shown)' if sec else one(v)))
        if 'OriginPointer' not in e: go(e, [], key, sec)
        else: go(e.get('CaseValues') or [], [], '', sec)
        if len(t) > 12: t = t[:12] + ['and %d more value(s), not listed here: read it in the app' % (len(t) - 12)]
        return self.label(e) + (' (%s)' % '; '.join(t) if t else '')
    def deep(self, b, h, p, d, key, sec, o):     # every difference between two parts that stand for one another
        if isinstance(b, dict) and isinstance(h, dict):
            if b.get('$Type') != h.get('$Type'): d.append('%s: %s → %s' % (p or 'it', self.whole(b, key, sec), self.whole(h, key, sec))); return
            if self.sig(b, True) == self.sig(h, False):
                self.map.update((x['$ID'], y['$ID']) for x, y in zip(parts_of(b), parts_of(h))); return
            if b.get('$ID'): self.map[b['$ID']] = h.get('$ID')
            if str(b.get('$Type')) == 'CustomWidgets$CustomWidgetType': d.append('the definition of the widget itself differs (another version of the widget?)')
            sec = private(b, key, sec) or private(h, key, sec)
            for k in self.keys(b, h): self.deep(b.get(k), h.get(k), (p + ' > ' if p else '') + spaced(k), d, k, sec, h)
        elif isinstance(b, list) or isinstance(h, list):
            b, h = b if isinstance(b, list) else [], h if isinstance(h, list) else []
            same, pairs, r, a, moved = self.match(b, h)
            for x, y in same + pairs + moved: self.deep(x, y, '%s > %s' % (p, self.label(y)), d, key, sec, o)
            d += ['%s: removed %s' % (p, self.whole(e, key, sec)) for e in r] + ['%s: added %s' % (p, self.whole(e, key, sec)) for e in a]
            place = {y['$ID']: i for i, y in enumerate(mi.items(h)) if y.get('$ID')}; to = {x['$ID']: place[y['$ID']] for x, y in same + pairs if x.get('$ID')}
            now = [to[e['$ID']] for e in mi.items(b) if e.get('$ID') in to]
            if now != sorted(now) and key not in ('Objects', 'Flows'): d.append(p + ': in another order')
            x, y = [new(v) for v in b if isinstance(v, str)], [v for v in h if isinstance(v, str)]
            if x != y: d.append('%s: %s' % (p, 'changed (value not shown)' if sec else delta('\n'.join(x), '\n'.join(y))))
        elif isinstance(b, dict) or isinstance(h, dict): d.append('%s: %s' % (p, 'removed ' + self.whole(b, key, sec) if isinstance(b, dict) else 'added ' + self.whole(h, key, sec)))
        elif isinstance(b, str) and isinstance(h, str) and (UID.match(b) or UID.match(h)): self.late.append((d, p, b, h))
        elif b != h and new(b if isinstance(b, str) else str(b)) != str(h): d.append(change(p, '' if b is None else str(b), '' if h is None else str(h), hush(key, b, sec, o) or hush(key, h, sec, o)))
    def held(self, E, i):                        # the nearest part with a name around this one
        while E.get(i):
            i = E[i]; e = (self.b if E is self.pb else self.h)[i]
            if e.get('Name') and E.get(i): return self.label(e)
        return 'the document itself'
    def walk(self, b, h, key, own, sec):         # parts with the same id: what differs in them the CLI prints. Look for the ones without
        if isinstance(b, dict) and isinstance(h, dict):
            if b.get('$Type') != h.get('$Type'): self.rec.append((key, own, 'other', self.label(h), ['%s → %s' % (self.whole(b, key, sec), self.whole(h, key, sec))])); return
            sec = private(b, key, sec) or private(h, key, sec)
            if key and (str(h.get('$Type')).endswith('Activity') or (h.get('Name') and h.get('Name') != own)): own = self.label(h)
            for k in self.keys(b, h):
                x, y = b.get(k), h.get(k)
                if isinstance(x, dict) and isinstance(y, dict) and x.get('$ID') != y.get('$ID'):
                    if x.get('$Type') == y.get('$Type'): d = []; self.deep(x, y, '', d, k, sec, h); self.rec.append((k, own, 'single', self.label(y), d))
                    self.walk(x, y, k, own, sec)                                                        # the CLI looks inside such a part too
                elif isinstance(x, dict) != isinstance(y, dict): self.rec.append((k, own, 'other', self.label(x or y), ['%s %s' % ('added' if y else 'removed', self.whole(y or x, k, sec))]))
                else: self.walk(x, y, k, own, sec)
        elif isinstance(b, list) and isinstance(h, list):
            same, pairs, r, a, moved = self.match(b, h)
            for x, y in same + moved: self.map[x['$ID']] = y['$ID']; self.walk(x, y, key, own, sec)
            for x, y in pairs: d = []; self.map[x['$ID']] = y['$ID']; self.deep(x, y, '', d, key, sec, h); self.rec.append((key, own, 'again', self.label(y), d))
            self.rec += [(key, own, 'moved', self.label(y), ['from %s to %s' % (self.held(self.pb, x['$ID']), self.held(self.ph, y['$ID']))]) for x, y in moved]
            for l, how in ((r, 'removed'), (a, 'added')): self.rec += [(key, own, how, self.whole(e, key, sec), []) for e in l]
def flat_name(p): return re.sub(r'[^a-z0-9]', '', p.split(' > ')[-1].lower())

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
            t.append('limit REMOVED, now every object; it was ' + one(a, 600) if not c else 'limit added: ' + one(c, 600) if not a else 'limit ' + arrow(a, c, 600))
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

def gens(P): return {P[k][0]: {'Persistable': False} if P[k][2].get('Source') else P[k][2].get('MaybeGeneralization') or {} for k in P if P[k][1] == 'Entity'}
GEN, GENH = gens(PB), gens(PH)
def stored(n, G=GEN, depth=0):                   # not: memory only (also by what it inherits from), a view, another app's
    g = G.get(n) or {}
    return bool(g.get('Persistable', True)) if not g.get('Generalization') or depth > 20 else stored(g['Generalization'], G, depth + 1)
WIDER = {('Integer', 'Long'), ('Integer', 'Decimal'), ('Long', 'Decimal'), ('AutoNumber', 'Long')}
def loses(o, a):                                 # what a changed type or length does to the values in the database
    (x, m), (y, n) = [(str(t.get('$Type')).split('$')[-1].replace('AttributeType', ''), t.get('Length')) for t in (v.get('NewType') or v.get('Type') or {} for v in (o, a))]
    if x == y == 'String': return ': **data loss**, a stored text longer than that does not fit' if n and (not m or n < m) else ''
    return '' if (x, y) in WIDER else ': **data loss possible**, Mendix converts some types and drops the stored values of the others at the first start of this version'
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
        if k in pb and t == 'Entity' and stored(pb[k][0]) != stored(n, GENH):
            L.append('Entity %s: %s' % (q(n), 'stored in the database → NOT stored any more: **data loss**, its rows are dropped at the first start of this version' if stored(pb[k][0]) else 'not stored → stored in the database'))
        if k in pb and t == 'Attribute' and new(attr(pb[k][2])) != attr(e):
            L.append('Attribute %s, type: %s → %s%s' % (q(n), attr(pb[k][2]), attr(e), ' (nothing stored in this app)' if owner(pb[k][0], t, pb[k][2]) in mem else loses(pb[k][2], e)))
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
        elif how == 'Moved': missing.append('%s: the CLI says "Moved", and it is on one side only' % label(u)); continue
        if how == 'Moved' and not det:
            if b['doc'] != h['doc']: missing.append('%s: moved, and its content differs too, which the CLI does not list' % label(u))
            continue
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
    skipped = flat = 0; said = said or own; lines = []; dom = u['type'] == 'DomainModels$DomainModel'
    want, parts2 = [], []                        # parts that are new or gone: (property, new, gone, words of the CLI)
    secrets = {re.sub(r'\s+', ' ', v).strip() for x in (b, h) for v in hushed((x or {}).get('doc'))}; secrets = {v for v in secrets if len(v) > 3}
    for c in det:
        what, props, ch = c.get('changeDescription') or '?', c.get('changeDetails') or [], c.get('change')
        if ch not in ('Added', 'Deleted', 'Modified', 'Moved') or (ch == 'Moved' and dom): missing.append('%s, %s: a sort of change this report does not know (%s)' % (label(u), what, ch)); continue
        if c.get('onlyVisualChanges'): flat += 1; continue
        if dom:
            if own and re.match(r'Access rule\b', what): continue
            if ch != 'Modified' and re.match(r'(Entity|Attribute|Association|Cross.?association)\b', what, re.I): continue
        def hide(p, *v):
            s = [x.strip() for x in p.split(' > ')]; val = bool(re.search('value|text|expression|argument', s[-1], re.I)); at = ' > '.join([what] + s[:-1])
            m = re.findall(r"Custom setting '([^']*)'", at)
            if SECRET.search(s[-1]) or (val and (u['type'] == 'Constants$Constant' or re.search(r'Constant value\b|header entr|headers? (>|\'|")', at, re.I) or (m and m[-1] not in HARMLESS) or SECRET.search(at))): return True
            return any(k == w or (len(k) > 7 and k in w) for w in (re.sub(r'\s+', ' ', x).strip() for x in v) for k in secrets)
        if ch != 'Modified': parts2.append((ch, what)); continue
        if not props: missing.append('%s, %s: changed, and the CLI does not say how' % (label(u), what)); continue
        t = []
        for p in props:
            n, x, y = p.get('property') or '?', p.get('baseValue') or '', p.get('mineValue') or ''
            if p.get('onlyVisualChanges'): flat += 1; continue
            if follows(x, y) or (n == 'Name' and any((x, y) == (k.split('.')[-1], v.split('.')[-1]) for k, v in ren.items())): skipped += 1; continue
            if re.match(r'Allowed (module )?roles$', n, re.I): out[SEC].append('%s, who may use it: %s' % (label(u), delta(x, y))); said = True; continue
            if dom and x != y and n in ('New type', 'New type > Length', 'New type > Enumeration', 'Maybe generalization > Persistable') and said: continue   # domain() said it
            l = lists(x, y)
            if l:
                if l[0] or l[1]: want.append((n, len(l[0]), len(l[1]), '%s, %s: new %s; gone %s' % (what, n, ', '.join(map(one, l[0])) or 'nothing', ', '.join(map(one, l[1])) or 'nothing')))
                if l[2]: t.append('%s: %s' % (n, '; '.join(l[2])))
                elif not (l[0] or l[1]): want.append((n, 1, 1, '%s, %s' % (what, n)))
            elif x == y: want.append((n, 1, 1, '%s, %s' % (what, n)))
            else: t.append(change(n, x, y, hide(n, x, y)))
        if t: lines.append('%s: %s' % (mask(what), '; '.join(t)))
    if b and h:
        A = Again(b['doc'], h['doc']); rec = A.rec; same_again = []
        for n in {flat_name(w[0]) for w in want}:
            plus, minus = (sum(w[i] for w in want if flat_name(w[0]) == n) for i in (1, 2)); r = [x for x in rec if x[0].lower() == n]
            if plus > sum(x[2] != 'removed' for x in r) or minus > sum(x[2] != 'added' for x in r):
                missing.extend('%s, %s: made again, the content may differ and the CLI does not show it' % (label(u), w[3]) for w in want if flat_name(w[0]) == n)
        if sum(c == 'Moved' for c, _ in parts2) > sum(r[2] == 'moved' for r in rec): missing.append('%s: a part was moved, and the documents do not show where: %s' % (label(u), ', '.join(mask(w) for c, w in parts2 if c == 'Moved')))
        for ch, how2, x, y in (('Added', 'removed', H, B), ('Deleted', 'added', B, H)):
            n = sum(c == ch for c, _ in parts2); fresh = {e['$ID'] for e in parts_of(x[uid]['doc'])} - {e['$ID'] for e in parts_of(y[uid]['doc'])}
            if n and (n > len(fresh) or not any(r[2] != how2 for r in rec)):
                missing.append('%s: %s %s, and the documents do not show what is in it' % (label(u), 'added' if ch == 'Added' else 'removed', ', '.join(mask(w) for c, w in parts2 if c == ch)))
        asked = {flat_name(w[0]) for w in want}
        for k, holder, how2, part, d in rec:
            if dom and (k in ('AccessRules', 'MemberAccesses') or (k in ('Entities', 'Attributes', 'Associations', 'CrossAssociations') and (how2 != 'again' or not d))):
                if k == 'MemberAccesses' and not own: same_again.append(part)
                continue                         # rules() and domain() said it
            if how2 == 'single' and k.lower() not in asked: continue                                    # the CLI prints what is in it
            where = ' in ' + holder if holder else ''
            if how2 in ('added', 'removed'): lines.append('%s%s: %s' % (how2, where, part))
            elif not d: same_again.append(part)
            elif how2 == 'moved': lines.append('moved %s: %s' % ('; '.join(d), part))
            elif how2 == 'other': lines.append('%s%s: %s' % (spaced(k), where, '; '.join(d)))
            else: lines.append('%s%s, made again and changed: %s' % (part, where, '; '.join(d[:40])))
            if len(d) > 40: missing.append('%s, %s: %d more differences than the 40 listed' % (label(u), part, len(d) - 40))
        if same_again: lines.append('made again with the same content, %d: %s' % (len(same_again), ', '.join(sorted(set(same_again))[:12]) + (' and others' if len(set(same_again)) > 12 else '')))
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
P('- never in this report: whether a change is right or works, the inside of a NEW document (read it whole), which of its settings a part added inside a document leaves at their default, and the lines of Java, styling and scripts')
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
