#!/usr/bin/env bash
# plan-render.sh — generate what the build plan's row table already implies. One generator, any project.
#
# WHY THIS EXISTS (lean research, 2026-12-16). Agents in 4 of 5 field builds wrote a throwaway generator for the
# same three things (gen_plan.py, gen_brd.py, scripts/gen/gen_ledgers.py, …): the coverage ledger's Table 1, the
# test-plan rows, and a per-row reading pack. Each one hard-coded its own project (sampleappa's mapped every BRD
# element to a row by module and kind, so its ledger claimed 4,441 leaves that the plan itself never claimed).
# Table 1 carries no information beyond the plan's `claims:` blocks (skills/coverage-ledger.md says it is their
# join), so it is generated here and only Table 2 — the authored "not built, because" decisions — stays by hand.
#
# Usage: bin/plan-render.sh <project-dir> [--check] [--adopt] [--plan <file>] [--no-briefs]
#   --check     write nothing; exit 1 when any generated block would change (CI / a gate can use it)
#   --adopt     a ledger file that still holds a hand-written Table 1 (a `| pointer | type | title | slice |
#               writeMode | acceptance | status |` table outside the markers): replace that table with the
#               generated block. Without it such a file is left alone and named on stdout.
#   --plan F    the plan (default <project>/architecture/build-plan.md)
#
# INPUTS (and their mandatory producers — CLAUDE.md "a producer for every consumer"):
#   architecture/build-plan.md   Stage 4, skills/brd-to-build-plan.md: the `| # | Kind | Step | … |` row table and
#                                the `claims:` block under each row (Step 5b; read by project-bin/_claims.sh, the one
#                                reader of all five block shapes)
#   *.brd.json                   Stage 2, found by bin/lib/discover-brds.sh (any entry mode)
#   docs/progress/TEST-PLAN.md   Stage 5 start (mendixcli-build-loop.md / journey-proof.md); optional here
#
# OUTPUTS — only the text between `<!-- plan-render:<name> BEGIN … -->` and `<!-- plan-render:<name> END -->`
# is ever rewritten; everything outside the markers is hand text and is kept byte for byte. No dates or run ids
# go inside a block, so a second run with unchanged inputs changes nothing (idempotent; --check proves it).
#   1. ledger       Table 1 of the coverage ledger: one row per claim pointer, in plan order. Per BRD it goes to
#                   architecture/modules/*/coverage-ledger/<BRDID>.md when that per-BRD file exists, else to
#                   architecture/coverage-ledger.md. Wildcard claims are FLAGGED and COUNTED APART: the block's
#                   summary says how many leaves are claimed by an exact pointer and how many only through a
#                   wildcard (research trace gap 3: `/useCases/3/* (41)` makes "0 unclaimed" true while saying nothing
#                   about which acceptance criteria were built). The acceptance cell of a use-case claim is the join
#                   to TEST-PLAN.md (the test ids naming that use case, or NO TEST) instead of boilerplate.
#                   The verdict stays bin/coverage-check.sh's: it is run on every ledger file written.
#   2. test-stubs   TEST-PLAN.md: one stub row per BRD use case that no test row names. The stub id is the use-case
#                   id with `T-` in front (UC012 -> T-UC012; UC-F002-01 -> T-UC-F002-01). Existing tests are never
#                   touched; a test outside the block that names the use-case id retires its stub on the next run.
#                   This is the requirement -> test gap report. `F002-UC01` names that use case of F002 only, however
#                   the BRD writes it (`UC01` or `F002-UC01`), and `F002-UC02, UC03` in one cell reads UC03 as F002's.
#                   An id that holds its BRD's id (`UC-F003-07`) is that use case, also after another BRD's id in the cell;
#                   `F002-UC-F003-07` contradicts itself and names nothing.
#                   A bare `UC01` counts for the last BRD named before it in its cell; else for the one BRD that has
#                   it, unless the row names only other BRDs; two BRDs have it: for the one the row names. When that
#                   cannot be told it is credited to none and printed as `ambiguous:`. An `F009-UC01` no BRD has is
#                   printed as unknown.
#   3. briefs       docs/briefs/<row>.md, one per BUILD/FIX row or row with claims: the row, its claims, the access
#                   cells naming what it produces, the tests naming its use cases, and the BRD fragments it claims, and
#                   the SKILLS of the helper brief: the row's Skills cell, then the guides its row type asks for (`#@row`
#                   lines of bin/lib/skill-routing.tsv), 3 at most; guides its role file has it read anyway are a line apart. A BUILD/FIX row that says `none` without a
#                   reason, or nothing, is a WARN line —
#                   capped at 2,000 words (fragments past the cap are listed with the jq line that prints them).
#
# NOT YET (first slice): a BRD is routed to a per-module ledger file only through the per-BRD directory form; the
# canonical architecture/modules/<M>/coverage-ledger.md and flat <M>-coverage-ledger.md shapes are not written.
#
# --adopt never replaces a hand Table 1 with fewer rows than it holds ("not comparable", the file is left untouched).
# When test rows exist but none names a use-case id, use cases are "not comparable": no stubs, the BRDs no test
# names (by BRD id) are reported instead.
#
# Nothing blocks: exit 0 rendered (use cases with no test are reported, not failed) · 1 --check found drift ·
# 2 could not run (no plan, no BRD, no Python 3, bad JSON).
#
# Field runs (2026-12-16, read-only copies): three HAM builds — a one-BRD requirements build (PurchaseRequests
# lean, 20 use cases), a five-BRD one (purchase requests) and a nine-BRD migration (sampleappa). Results are in the
# fixture tests/wave2/test-plan-render.sh and its captures under tests/wave2/fixtures/plan-render/.
#
# Bash 3.2 + Python 3 (lib/portable.sh resolves it; Git Bash paths go through native_path).
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TK="$(cd "$HERE/.." && pwd)"
# shellcheck disable=SC1091
. "$HERE/lib/discover-brds.sh"
# shellcheck disable=SC1091
. "$HERE/lib/portable.sh"
. "$HERE/lib/test-plan.sh"
# shellcheck disable=SC1091
. "$TK/project-bin/_claims.sh"

usage() { sed -n '11,17p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

PROJECT_DIR=""; CHECK=0; ADOPT=0; PLAN=""; BRIEFS=1
while [ $# -gt 0 ]; do
  case "$1" in
    --check) CHECK=1 ;;
    --adopt) ADOPT=1 ;;
    --no-briefs) BRIEFS=0 ;;
    --plan) PLAN="${2:-}"; shift ;;
    -h|--help) usage ;;
    -*) echo "plan-render: unknown option $1" >&2; usage ;;
    *) PROJECT_DIR="$1" ;;
  esac
  shift
done
[ -n "$PROJECT_DIR" ] && [ -d "$PROJECT_DIR" ] || usage
PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"
[ -n "$PLAN" ] || PLAN="$PROJECT_DIR/architecture/build-plan.md"
[ -f "$PLAN" ] || { echo "plan-render: no build plan at $PLAN (Stage 4, skills/brd-to-build-plan.md)" >&2; exit 2; }
BRD_FILES="$(discover_brds "$PROJECT_DIR")"
[ -n "$BRD_FILES" ] || { echo "plan-render: no *.brd.json under $PROJECT_DIR (bin/lib/discover-brds.sh paths)" >&2; exit 2; }
require_py

TMPD="$(mktemp -d "${TMPDIR:-/tmp}/plan-render.XXXXXX")" || exit 2
trap 'rm -rf "$TMPD"' EXIT
TEST_PLAN="$(mxtk_test_plan_file "$PROJECT_DIR")" || TEST_PLAN="$MXTK_TEST_PLAN"
[ "$TEST_PLAN" = "$MXTK_TEST_PLAN" ] || echo "plan-render: NOTE: the test plan is at the old path $TEST_PLAN, used there; move it to $MXTK_TEST_PLAN" >&2
mxtk_extract_claims_tsv "$PLAN" > "$TMPD/claims.tsv" 2> "$TMPD/claims-diag.tsv"

# Every path goes through native_path, one line at a time: MSYS converts only the first line of a multi-line env
# value, so on Git Bash the 2nd..Nth BRD would reach a native Python as /c/... (facts-lock.sh documents the same).
NATIVE_BRDS="$(printf '%s\n' "$BRD_FILES" | while IFS= read -r _f; do [ -n "$_f" ] && native_path "$_f"; done)"
PROJECT_DIR="$(native_path "$PROJECT_DIR")" PLAN="$(native_path "$PLAN")" BRD_FILES="$NATIVE_BRDS" \
CLAIMS_TSV="$(native_path "$TMPD/claims.tsv")" CLAIMS_DIAG="$(native_path "$TMPD/claims-diag.tsv")" \
PAIRS="$(native_path "$TMPD/pairs.tsv")" TEST_PLAN="$TEST_PLAN" \
ROUTING_TSV="$(native_path "$TK/bin/lib/skill-routing.tsv")" SKILL_ROOT="$(native_path "$TK")" \
CHECK="$CHECK" ADOPT="$ADOPT" BRIEFS="$BRIEFS" "$PY" - <<'PY'
import json, os, re, sys

P = os.environ["PROJECT_DIR"]; PLAN = os.environ["PLAN"]
CHECK = os.environ["CHECK"] == "1"; ADOPT = os.environ["ADOPT"] == "1"; BRIEFS = os.environ["BRIEFS"] == "1"
BUDGET = 2000
rel = lambda p: os.path.relpath(p, P).replace(os.sep, "/")

def read(p):
    try:
        with open(p, encoding="utf-8") as f: return f.read()
    except FileNotFoundError: return None

# ---------------------------------------------------------------- BRDs
brds = []   # dicts: file, primary, ids, data, leaves(list), leafset
for f in [l for l in os.environ["BRD_FILES"].splitlines() if l.strip()]:
    f = f.strip()
    try: data = json.loads(read(f))
    except Exception as e: print("plan-render: %s is not valid JSON (%s)" % (f, e), file=sys.stderr); sys.exit(2)
    stem = os.path.basename(f)[:-len(".brd.json")] if f.endswith(".brd.json") else os.path.basename(f)
    fpart = stem.split("-")[0]
    did = data.get("id") if isinstance(data, dict) and isinstance(data.get("id"), str) else None
    primary = fpart if re.match(r"^F\d+$", fpart) else (did or stem)
    # Leaf enumeration: the same rule as bin/coverage-check.sh §4.1 — every value that is not an object or array is
    # a leaf (false and null included); an empty container is not. Used here for the summary counts only; the
    # verdict is the engine's, run afterwards on the written ledger.
    lv = []
    def walk(v, path):
        if isinstance(v, dict):
            for k in v: walk(v[k], path + [str(k)])
        elif isinstance(v, list):
            for i, x in enumerate(v): walk(x, path + [str(i)])
        else: lv.append("/" + "/".join(path))
    walk(data, [])
    brds.append(dict(file=f, primary=primary, ids={stem, fpart} | ({did} if did else set()), data=data, leaves=lv, leafset=set(lv)))

def brd_by_id(x):
    for b in brds:
        if x in b["ids"]: return b
    return None

def getpath(data, segs):
    v = data
    for s in segs:
        if isinstance(v, list):
            if not s.isdigit() or int(s) >= len(v): return None
            v = v[int(s)]
        elif isinstance(v, dict):
            if s not in v: return None
            v = v[s]
        else: return None
    return v

def label(el):
    if isinstance(el, dict):
        for k in ("id", "name", "title"):
            if isinstance(el.get(k), str) and el[k].strip():
                t = el[k].strip()
                if k == "id" and isinstance(el.get("title") or el.get("name"), str): t += " " + (el.get("title") or el.get("name"))
                return t
    if isinstance(el, str): return el[:60]
    return ""

# ---------------------------------------------------------------- use cases
ucs = []   # dict: brd, idx, id, title, actors, key
for b in brds:
    sec = b["data"].get("useCases") if isinstance(b["data"], dict) else None
    items = list(enumerate(sec)) if isinstance(sec, list) else (list(sec.items()) if isinstance(sec, dict) else [])
    for i, u in items:
        if not isinstance(u, dict): continue
        uid = u.get("id") if isinstance(u.get("id"), str) and u.get("id").strip() else None
        ucs.append(dict(brd=b, idx=str(i), id=uid, title=(u.get("title") or u.get("name") or "").strip(),
                        actors=", ".join(a for a in (u.get("actors") or []) if isinstance(a, str))))

# ---- use-case ids: one reading for the BRD side and the test side.
# `F002-UC01` in a BRD and `F002-UC01` in a test row are the same id, and so are `UC01` inside BRD F002 and `F002-UC01`.
# An id is therefore read as (feature, UC part): the feature is what stands before `UC`, else the BRD that holds it.
def ukey(s):
    return ".".join(str(int(t)) if t.isdigit() else t for t in re.findall(r"[A-Z]+|\d+", s.upper()))
UCPART = re.compile(r"(?<![A-Za-z])UC(?![A-Za-z])", re.I)
for u in ucs:
    u["key"] = ukey(u["id"]) if u["id"] else None
    m = UCPART.search(u["id"]) if u["id"] else None
    u["feat"] = ukey(u["id"][:m.start()]) if m else ""          # "" = the id names no feature
    u["part"] = ukey(u["id"][m.start():]) if m else u["key"]
    u["holder"] = {ukey(i) for i in u["brd"]["ids"]}
FEATURES = {u["feat"] for u in ucs if u["feat"]} | {ukey(i) for b in brds for i in b["ids"]}
keycount = {}
for u in ucs:
    if u["key"]: keycount[u["key"]] = keycount.get(u["key"], 0) + 1
for u in ucs:
    u["clash"] = bool(u["key"]) and keycount[u["key"]] > 1
    base = u["id"] if u["id"] else "%s-UC%s" % (u["brd"]["primary"], int(u["idx"]) + 1 if u["idx"].isdigit() else u["idx"])
    base = re.sub(r"\s+", "-", base)
    u["tid"] = "T-" + (u["brd"]["primary"] + "-" + base if u["clash"] else base)

# ---------------------------------------------------------------- markdown tables
def cells(line):
    s = line.strip()
    if not s.startswith("|"): return None
    out, cur, tick = [], "", False
    for ch in s[1:]:
        if ch == "`": tick = not tick
        if ch == "|" and not tick: out.append(cur.strip()); cur = ""
        else: cur += ch
    if cur.strip(): out.append(cur.strip())
    return out
clean = lambda c: re.sub(r"[`*]", "", c).strip()
is_sep = lambda cs: all(re.match(r"^:?-{2,}:?$", c.strip()) for c in cs if c.strip()) and any(c.strip() for c in cs)

# ---------------------------------------------------------------- plan rows
plan_text = read(PLAN); plan_lines = plan_text.splitlines()
rows, order, hdr, cols = {}, [], None, None
for ln in plan_lines:
    cs = cells(ln)
    if cs is None: hdr = None; continue
    if hdr is None:
        low = [clean(c).lower() for c in cs]
        if "kind" in low and low[0] in ("#", "id", "row", "nr", "no", "step"):
            cols = {"kind": low.index("kind")}
            for i, h in enumerate(low):
                for name in ("step", "produces", "depends", "skills", "state"):
                    if h.startswith(name) and name not in cols: cols[name] = i
            hdr = ln
        continue
    if is_sep(cs): continue
    rid = clean(cs[0]); kind = clean(cs[cols["kind"]]) if cols["kind"] < len(cs) else ""
    if not rid or not re.match(r"^[A-Z][A-Z-]*$", kind): continue
    get = lambda n: cs[cols[n]] if n in cols and cols[n] < len(cs) else ""
    if rid not in rows: order.append(rid)
    rows[rid] = dict(id=rid, kind=kind, step=get("step"), produces=get("produces"), line=ln, hdr=hdr, claims=[],
                     skills=get("skills") if "skills" in cols else None)

def find_row(t):
    t = clean(t)
    if t.startswith("|"):
        cs = cells(t); t = clean(cs[0]) if cs else t
    t = re.sub(r"^(rows?|step)\s*[:#]?\s*", "", t, flags=re.I)
    m = re.match(r"[A-Za-z0-9][A-Za-z0-9._-]*", t)
    t = m.group(0) if m else t
    if t in rows: return t
    for r in order:
        if r.lower() == t.lower() or (r.isdigit() and t.isdigit() and int(r) == int(t)): return r
    return None

# ---------------------------------------------------------------- claims
claims, orphan, unresolved = [], [], []
for ln in open(os.environ["CLAIMS_TSV"], encoding="utf-8"):
    f = ln.rstrip("\n").split("\t")
    if len(f) < 8: continue
    rowtxt, ptr, cnt = f[3], f[4], (None if f[5] == "-" else int(f[5]))
    rid = find_row(rowtxt)
    c = dict(row=rid, rowtxt=rowtxt, ptr=ptr, count=cnt, brd=None, path=None, kind="", n=0, leaves=[], note="")
    if ptr.startswith("/"):
        if len(brds) == 1: c["brd"], c["path"] = brds[0], ptr
        else: c["note"] = "bare pointer with %d BRDs: prefix it with the BRD id" % len(brds)
    else:
        b = brd_by_id(ptr.split("/")[0])
        if b: c["brd"], c["path"] = b, "/" + ptr.split("/", 1)[1]
        else: c["note"] = "names no BRD of this project"
    if ".." in ptr: c["kind"], c["note"] = "range", "range: expanded by coverage-check.sh only"
    elif c["brd"]:
        p, lv = c["path"], c["brd"]["leaves"]
        if p.endswith("/*"):
            base = p[:-2]; c["leaves"] = [x for x in lv if x.startswith(base + "/")]
            c["kind"] = "wildcard"
        elif "*" in p: c["kind"] = "malformed"
        elif p in c["brd"]["leafset"]: c["leaves"] = [p]; c["kind"] = "leaf"
        elif any(x.startswith(p + "/") for x in lv): c["kind"] = "container"; c["note"] = "a container is not a claim (claim its leaves or /…/* (N))"
        else: c["kind"] = "phantom"
        c["n"] = len(c["leaves"])
        if c["kind"] == "wildcard" and not c["leaves"]: c["kind"] = "phantom"
    claims.append(c)
    if rid is None: orphan.append(c)
    else: rows[rid]["claims"].append(c)
    if c["brd"] is None: unresolved.append(c)

def elem_of(c):
    segs = c["path"].strip("/").split("/") if c["path"] else []
    segs = [s for s in segs if s != "*"]
    return segs[:2] if len(segs) >= 2 else segs

def claim_uc(c):
    if not c["brd"]: return None
    e = elem_of(c)
    if len(e) == 2 and e[0] == "useCases":
        for u in ucs:
            if u["brd"] is c["brd"] and u["idx"] == e[1]: return u
    return None

# ---------------------------------------------------------------- tests
BEG = "<!-- plan-render:%s BEGIN"
END = "<!-- plan-render:%s END -->"
def outside(text, name):
    if text is None: return ""
    i = text.find(BEG % name); j = text.find(END % name)
    return text if i < 0 or j < 0 else text[:i] + text[j + len(END % name):]

tp_path = os.path.join(P, *os.environ["TEST_PLAN"].split("/"))
tp_text = read(tp_path)
tests, test_hdr = [], None
hdr_seen = None
for ln in outside(tp_text, "test-stubs").splitlines():
    cs = cells(ln)
    if cs is None: hdr_seen = None; continue
    if hdr_seen is None: hdr_seen = cs; continue
    if is_sep(cs): continue
    tid = clean(cs[0])
    if re.match(r"^T-[A-Za-z0-9._-]+$", tid):
        tests.append((tid, ln))
        if test_hdr is None: test_hdr = hdr_seen

MENTION = re.compile(r"UC[-_]?[A-Za-z0-9]*(?:[-_.][A-Za-z0-9]+)*")
RANGE = re.compile(r"UC[-_]?0*(\d+)\s*(?:\.\.|–|-|to)\s*(?:UC[-_]?)?0*(\d+)")
PREFIX = re.compile(r"(?<![A-Za-z0-9])([A-Za-z][A-Za-z0-9]*(?:[-_]?\d+)?)[-_ /:.(]{0,2}$")   # the word right before a mention: F002-UC01, F002 UC01
# A feature named as a word in a row: a BRD id holding a letter and a digit (the 01 of 01-orders would match inside UC-01),
# or an F<n> no BRD has. A plain word id ("Orders") is left
# out: it stands in Module cells without naming a BRD.
FEATWORD = re.compile(r"(?<![A-Za-z0-9])(?:%s)(?![A-Za-z0-9])" % "|".join(
    [re.escape(i) for i in sorted({i for b in brds for i in b["ids"] if re.search(r"\d", i) and re.search(r"[A-Za-z]", i)}, key=len, reverse=True)] + [r"F\d+"]))
by_part = {}
for u in ucs:
    if u["part"]: by_part.setdefault(u["part"], []).append(u)
for u in ucs: u["tests"] = []
names_word = lambda i, ln: re.search(r"(?<![A-Za-z0-9])%s(?![A-Za-z0-9])" % re.escape(i), ln)

def resolve(part, feat, carried, other, ln):
    """(use cases a mention names, the ones it could mean when that cannot be told). feat = the feature written before
    it; carried = the last feature named before it in the same cell (`F002-UC02, UC03`); other = one in brackets behind it."""
    cand = by_part.get(part, [])
    def of(f): return [u for u in cand if u["feat"] == f] or [u for u in cand if f in u["holder"]]
    if feat: return of(feat), []                                 # F002-UC01 is never UC01 of another feature
    if len(cand) == 1 and any("." + h + "." in part for h in cand[0]["holder"]): return cand, []   # UC-F003-07 names its BRD itself
    if carried and other and not set(map(id, of(carried))) & set(map(id, of(other))): return [], cand   # `F002-UC02, UC01 (F001)`
    if carried: return of(carried), ([] if of(carried) else cand)   # `F002-UC02, UC05` and F002 has no UC05: cannot be told
    if len(cand) <= 1:                                           # one BRD has it: unless the row names only other BRDs
        row = {ukey(w) for w in FEATWORD.findall(ln)}
        return ([], cand) if cand and row and not row & (cand[0]["holder"] | {cand[0]["feat"]}) else (cand, [])
    named = [u for u in cand if any(names_word(i, ln) for i in u["brd"]["ids"])]
    return (named, []) if len({u["brd"]["primary"] for u in named}) == 1 else ([], cand)

ambiguous = []   # (test id, UC as written, use cases it could mean)
unknown = []     # "T-02 names F009-UC01": a feature-prefixed id no BRD has
for tid, ln in tests:
    for cell_text in cells(ln):
        carried, last = "", 0
        words = [(m.start(), ukey(m.group(0))) for m in FEATWORD.finditer(cell_text)]
        found = [(m.start(), m.group(0), [ukey(m.group(0))]) for m in MENTION.finditer(cell_text)]
        for m in RANGE.finditer(cell_text):
            a, z = int(m.group(1)), int(m.group(2))
            if a < z <= a + 50: found.append((m.start(), m.group(0), ["UC.%d" % k for k in range(a, z + 1)]))
        found.sort(key=lambda f: f[0])
        for pos, txt, parts in found:
            for s, w in words:
                if last <= s < pos: carried = w
            last = pos
            end = pos + len(txt); nxt = min([f[0] for f in found if f[0] >= end] or [len(cell_text)])
            other = next((w for s, w in words if end <= s < nxt and cell_text[s - 1] == "("), "")
            pm = PREFIX.search(cell_text[:pos])
            feat = ukey(pm.group(1)) if pm else ""
            if feat not in FEATURES and not re.match(r"F\.\d+$", feat): feat = ""
            if feat: carried = feat
            for part in parts:
                hit, maybe = resolve(part, feat, carried, other, ln)
                if feat and not hit and re.search(r"\d", txt) and "%s names %s-%s" % (tid, pm.group(1), txt) not in unknown:
                    unknown.append("%s names %s-%s" % (tid, pm.group(1), txt))
                for u in hit:
                    if tid not in u["tests"]: u["tests"].append(tid)
                if maybe and (tid, txt) not in [(t, x) for t, x, _ in ambiguous]: ambiguous.append((tid, txt, maybe))
untested = [u for u in ucs if not u["tests"]]
# BRD-level citations ("F002 confirm (rule 4)"): a test row naming a BRD id as a word covers that BRD, not a use case.
brd_tests = {}
for b in brds:
    ids = sorted(i for i in b["ids"] if i)
    brd_tests[b["primary"]] = [tid for tid, ln in tests if any(re.search(r"(?<![A-Za-z0-9])%s(?![A-Za-z0-9])" % re.escape(i), ln) for i in ids)]
untested_brds = [b["primary"] for b in brds if not brd_tests[b["primary"]]
                 and not any(u["tests"] for u in ucs if u["brd"] is b)]   # named by BRD id, or through a use case
# Not comparable: tests exist but not one names a use-case id. Then a use case with no test id is a citation style, not
# a gap, and 55 TODO stubs would be noise (sampleappa field run): report the BRDs no test names instead, write no stubs.
# An ambiguous mention is a use-case id: those tests stay comparable, so the ambiguity is reported.
UC_COMPARABLE = not (tests and ucs and not ambiguous and not any(u["tests"] for u in ucs))
def acceptance(u):
    if u["tests"]: return ", ".join(u["tests"])
    if UC_COMPARABLE: return "NO TEST"
    t = brd_tests.get(u["brd"]["primary"]) or []
    return ("BRD-level: " + ", ".join(t[:6]) + (" …" if len(t) > 6 else "")) if t else "NO TEST (BRD named by no test)"
claimed_uc = set()
for c in claims:
    u = claim_uc(c)
    if u: claimed_uc.add(id(u))
    elif c["brd"] and c["path"] in ("/useCases/*",):
        for u in ucs:
            if u["brd"] is c["brd"]: claimed_uc.add(id(u))
unclaimed_uc = [u for u in ucs if id(u) not in claimed_uc]

# ---------------------------------------------------------------- block writer
changed, notes = [], []
def block(name, body):
    return "%s (bin/plan-render.sh; generated, edits inside are overwritten) -->\n%s%s\n" % (BEG % name, body, END % name)

def splice(text, name, blk, insert_at=None):
    i = text.find(BEG % name); j = text.find(END % name)
    if i >= 0 and j >= 0:
        j2 = j + len(END % name)
        if text[j2:j2 + 1] == "\n": j2 += 1
        return text[:i] + blk + text[j2:]
    if insert_at is None:
        return text + ("" if text.endswith("\n") else "\n") + "\n" + blk
    return text[:insert_at] + blk + text[insert_at:]

def write(path, new):
    old = read(path)
    if old == new: return
    changed.append(rel(path))
    if CHECK: return
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f: f.write(new)

def line_offsets(text):
    offs, o = [], 0
    for ln in text.splitlines(True): offs.append(o); o += len(ln)
    offs.append(o); return offs

def hand_table1(text):
    """(start, end) char span of a hand-written 7-column `| pointer | …` table outside the ledger block, plus a
    directly preceding `## BUILDABLE` heading; None when there is none."""
    out = outside(text, "ledger")
    if out != text: text_scan = text  # spans are computed on the real text; skip lines inside the block
    lines = text.splitlines(True); offs = line_offsets(text)
    inblk = False
    for k, ln in enumerate(lines):
        if (BEG % "ledger") in ln: inblk = True
        if (END % "ledger") in ln: inblk = False; continue
        if inblk: continue
        cs = cells(ln)
        if cs and len(cs) == 7 and clean(cs[0]).lower() == "pointer":
            e = k
            while e + 1 < len(lines) and lines[e + 1].strip().startswith("|"): e += 1
            s = k
            p = k - 1
            while p >= 0 and not lines[p].strip(): p -= 1
            hd = lines[p].strip() if p >= 0 else ""
            if hd.startswith("#") and re.search(r"\bBUILDABLE\b", hd, re.I) and not re.search(r"NON-BUILDABLE", hd, re.I): s = p
            end = offs[e + 1]
            while end < len(text) and text[end] == "\n": end += 1
            return (offs[s], end, k + 1)
    return None

cell = lambda s: str(s).replace("|", "\\|").replace("\n", " ")

# ---------------------------------------------------------------- 1. ledger
per_brd_files = {}
mods = os.path.join(P, "architecture", "modules")
if os.path.isdir(mods):
    for m in sorted(os.listdir(mods)):
        d = os.path.join(mods, m, "coverage-ledger")
        if not os.path.isdir(d): continue
        for fn in sorted(os.listdir(d)):
            if not fn.endswith(".md"): continue
            b = brd_by_id(fn[:-3]) or brd_by_id(fn[:-3].split("-")[0])
            if b and b["primary"] not in per_brd_files: per_brd_files[b["primary"]] = os.path.join(d, fn)
proj_ledger = os.path.join(P, "architecture", "coverage-ledger.md")
targets = {}
for b in brds: targets.setdefault(per_brd_files.get(b["primary"], proj_ledger), []).append(b)
pairs = []
ledger_stats = []
for path in sorted(targets):
    tb = targets[path]
    lines_out = []
    for b in tb:
        cl = [c for c in claims if c["brd"] is b]
        exact = set(); wild = set()
        for c in cl:
            (wild if c["kind"] == "wildcard" else exact).update(c["leaves"])
        wonly = wild - exact
        nclaimed = len(exact | wild)
        nw = sum(1 for c in cl if c["kind"] == "wildcard")
        bad = [c for c in cl if c["kind"] in ("phantom", "container", "malformed")]
        mism = [c for c in cl if c["kind"] == "wildcard" and c["count"] is not None and c["count"] != c["n"]]
        ledger_stats.append((b, len(b["leaves"]), nclaimed, len(exact), len(wonly), nw, len(cl), bad, mism))
        lines_out.append("%s: %d leaves · %d claimed by %d claim(s) · **%d by an exact pointer, %d only through "
                         "%d wildcard(s)** (element claimed, its leaves and acceptance criteria not checked one by one) · "
                         "%d claimed by no row (Table 2 must ledger them, or a row must claim them)%s%s"
                         % (b["primary"], len(b["leaves"]), nclaimed, len(cl), len(exact), len(wonly), nw,
                            len(b["leaves"]) - nclaimed,
                            " · %d bad claim(s): %s" % (len(bad), ", ".join("%s (%s)" % (c["ptr"], c["kind"]) for c in bad[:5])) if bad else "",
                            " · %d count mismatch(es): %s" % (len(mism), ", ".join("%s declared %d, actual %d" % (c["ptr"], c["count"], c["n"]) for c in mism[:5])) if mism else ""))
        pairs.append((path, b["file"]))
    body = "## BUILDABLE (generated from %s `claims:`)\n\n" % rel(PLAN)
    body += "\n".join("- " + l for l in lines_out) + "\n\n"
    body += "| pointer | type | title | slice | writeMode | acceptance | status |\n|---|---|---|---|---|---|---|\n"
    for c in claims:
        if c["brd"] not in tb: continue
        ptr = c["ptr"] + (" (%d)" % c["count"] if c["count"] is not None else "")
        e = elem_of(c)
        el = getpath(c["brd"]["data"], e) if e else None
        title = label(el) or (e[0] if e else "")
        typ = {"wildcard": "WILDCARD %d leaves" % c["n"], "leaf": "leaf"}.get(c["kind"], c["kind"].upper())
        r = rows.get(c["row"]) if c["row"] else None
        sm = re.search(r"scripts/[A-Za-z0-9_./-]+", r["step"]) if r else None
        u = claim_uc(c)
        acc = acceptance(u) if u else "-"
        body += "| `%s` | %s | %s | %s | %s | %s | CLAIMED |\n" % (
            cell(ptr), typ, cell(title[:70]), cell("row " + c["row"] if c["row"] else "no row: " + c["rowtxt"][:30]),
            cell(sm.group(0) if sm else "-"), cell(acc))
    blk = block("ledger", body)
    text = read(path)
    if text is None:
        new = "# Coverage ledger\n\nTable 1 below is generated by `bin/plan-render.sh` from the build plan's `claims:`; " \
              "Table 2 is authored: every leaf no row claims, with a category and a reason (skills/coverage-ledger.md).\n\n" \
              + blk + "\n## NON-BUILDABLE\n\n| pointer | category | reason |\n|---|---|---|\n"
    else:
        h = hand_table1(text)
        if (BEG % "ledger") in text and not h:
            write(path, splice(text, "ledger", blk)); continue
        if h and not ADOPT:
            notes.append("ledger: %s has a hand-written Table 1 (line %d) — left alone; --adopt replaces it when the plan claims at least as many rows as it maps (else not comparable, kept)" % (rel(path), h[2]))
            continue
        if h:
            nhand = sum(1 for l in text[h[0]:h[1]].splitlines() if l.strip().startswith("|")) - 2
            ngen = sum(1 for c in claims if c["brd"] in tb)
            # --adopt never destroys hand text: a plan that claims fewer rows than the hand table maps was not the
            # source of that table (sampleappa field run: 259 hand rows in 9 ledgers, 0 plan claims -> UNCLAIMED 3,738).
            if ngen < nhand:
                why = ("hand Table 1 maps rows, the plan has no claims:" if not claims else
                       "hand Table 1 maps %d row(s), the plan claims %d for this file" % (nhand, ngen))
                notes.append("ledger: %s — not comparable: %s (%d hand row(s)); left untouched. Add claims: to the "
                             "plan rows, then --adopt" % (rel(path), why, nhand))
                continue
            notes.append("ledger: %s — --adopt replaced a hand Table 1 of %d row(s) with %d generated row(s)"
                         % (rel(path), nhand, ngen))
            new = splice(text[:h[0]] + text[h[1]:], "ledger", blk + "\n", insert_at=h[0])
        else:
            nb = re.search(r"^#+\s*NON-BUILDABLE", text, re.M | re.I)
            new = splice(text, "ledger", blk + "\n" if nb else blk, insert_at=nb.start() if nb else None)
    write(path, new)

with open(os.environ["PAIRS"], "w") as f:
    for a, b in pairs: f.write("%s\t%s\n" % (a, b))

# ---------------------------------------------------------------- 2. test stubs
if ucs and not UC_COMPARABLE:
    if tp_text is not None and (BEG % "test-stubs") in tp_text:   # an earlier run's stubs: replaced by the note, never kept
        write(tp_path, splice(tp_text, "test-stubs", block("test-stubs", "### Use cases with no test (generated)\n\n"
              "Not comparable: no test row names a use-case id (the tests cite BRDs and rules), so no stubs. "
              "BRDs no test names: %s.\n" % (", ".join(untested_brds) or "none"))))
elif ucs:
    hdr = test_hdr or ["Id", "Module", "Kind", "Run", "Requirement", "Actors", "Journey", "Positive control"]
    hl = [clean(h).lower() for h in hdr]
    body = "### Use cases with no test (generated)\n\n"
    if untested:
        body += ("%d of %d BRD use cases are named by no test row above. One stub each, its id from the use-case id. "
                 "To write the test, copy the stub above this block and fill it in; a test that names the use-case "
                 "id retires the stub on the next run.\n\n" % (len(untested), len(ucs)))
        body += "| " + " | ".join(hdr) + " |\n|" + "---|" * len(hdr) + "\n"
        for u in untested:
            cs = []
            for i, h in enumerate(hl):
                if i == 0: cs.append(u["tid"])
                elif h.startswith("module"): cs.append("-")
                elif h == "kind": cs.append("journey")
                elif h == "run": cs.append("-")
                elif "requirement" in h: cs.append("%s %s (%s)" % (u["id"] or "useCases/" + u["idx"], u["title"], u["brd"]["primary"]))
                elif "actor" in h or "persona" in h: cs.append(u["actors"] or "-")
                else: cs.append("TODO")
            body += "| " + " | ".join(cell(x) for x in cs) + " |\n"
    else:
        body += "All %d BRD use cases are named by a test row.\n" % len(ucs)
    blk = block("test-stubs", body)
    if tp_text is None:
        new = "# TEST-PLAN\n\nOne row per test: `| Id | Module | Kind | Run | Requirement | … |`, the Requirement cell naming the BRD use-case ids it proves.\n\n" + blk
    elif (BEG % "test-stubs") in tp_text:
        new = splice(tp_text, "test-stubs", blk)
    else:
        lines = tp_text.splitlines(True); offs = line_offsets(tp_text); at = None
        last_t = None
        for k, ln in enumerate(lines):
            cs = cells(ln)
            if cs and re.match(r"^T-[A-Za-z0-9._-]+$", clean(cs[0])): last_t = k
            elif last_t is not None and cs is None: break
        if last_t is not None: at = offs[last_t + 1]
        new = splice(tp_text, "test-stubs", ("\n" + blk) if at is not None else blk, insert_at=at)
    write(tp_path, new)

# ---------------------------------------------------------------- 3. briefs
access_tables = []   # (source, header line, [row lines])
srcs = [PLAN]
if os.path.isdir(mods):
    for m in sorted(os.listdir(mods)):
        f = os.path.join(mods, m, "module-brief.md")
        if os.path.isfile(f): srcs.append(f)
for s in srcs:
    cur = None
    for ln in (read(s) or "").splitlines():
        cs = cells(ln)
        if cs is None: cur = None; continue
        if cur is None:
            if clean(cs[0]).lower() in ("element", "elements"): cur = (rel(s), ln, []); access_tables.append(cur)
            else: cur = False
            continue
        if cur is False or is_sep(cs): continue
        cur[2].append(ln)

STOP = {"pages", "page", "all", "other", "the", "and", "none", "entity", "entities", "microflow", "microflows", "menu", "item"}
def elem_tokens(c0):
    c0 = re.sub(r"\([^)]*\)", " ", c0.replace("`", "").replace("**", ""))   # a single * is a wildcard here
    toks = []
    for t in re.findall(r"[A-Za-z_][\w.*]*", c0):
        t = t.split(".")[-1] if not t.endswith(".*") else t
        if len(t.rstrip("*")) >= 3 and t.lower() not in STOP: toks.append(t)
    return toks
def row_words(r):
    ws = set()
    for t in re.findall(r"[\w.]+", r["step"] + " " + r["produces"]):
        ws.add(t); ws.add(t.split(".")[-1])
    return ws

# ---- skills: the plan row's Skills cell, then what its row type asks for (`#@row` lines of the routing table).
# Field run (2026-12-27): 8 of 17 BUILD rows said `none`, no brief had a SKILLS section, and the nightly-job row's script
# committed inside a loop, which the guide nobody named tells you not to do.
guide_path, row_types, always = {}, [], set()   # always: baseline for the build helper, takes no slot
for ln in (read(os.environ["ROUTING_TSV"]) or "").splitlines():
    f = ln.split("\t")
    if ln.startswith("#@row\t"):   # a broken line is render-routing.sh --check's to refuse; here it must not stop the briefs
        try: row_types.append((f[1], re.compile(f[2]), [g.strip() for g in f[3].split(",")]))
        except (re.error, IndexError) as e: print("  WARN: skipped a broken #@row line in %s: %s (%s)" % (os.environ["ROUTING_TSV"], f[1] if len(f) > 1 else ln, e))
    elif not ln.startswith("#") and len(f) >= 7:
        guide_path[f[0]] = f[1]
        if f[5] == "baseline" and re.search(r"(^|,)(all|build)(,|$)", f[3]) and re.search(r"(^|,)(-|5)(,|$)", f[4]): always.add(f[0])
SERVER_SKILL = re.compile(r"^mendix(-[a-z-]+)?$")
def row_type_guides(r):
    """[(guide, heading, row type)] in table order."""
    txt = [r["step"], r["produces"]]
    for c in r["claims"]:
        e = elem_of(c)
        if not c["brd"] or not e: continue
        txt += ["claims:" + e[0], label(getpath(c["brd"]["data"], e))]
    txt, out = "\n".join(txt), []
    for typ, rx, gs in row_types:
        if rx.search(txt): out += [tuple((g.split("§") + [""])[:2]) + (typ,) for g in gs]
    return out
def skill_cell(r):
    """(guides named, server skills named, reason given for none, is it none or blank)"""
    plain = clean(r["skills"] or "")
    text = re.sub(r"^[-*\u2013\u2014\s]+", "", plain)            # "- name" is a list, a lone dash is none
    m = re.match(r"(?:none|n/?a)\b[\s:;,.(\u2013\u2014-]*(.*?)\)?$", text, re.I | re.S)
    names = [] if m else [t for t in re.findall(r"[a-z][a-z0-9-]+", text.lower()) if t in guide_path]
    server = [] if m else [t for t in re.findall(r"mendix[a-z-]*", text.lower()) if SERVER_SKILL.match(t) and t not in guide_path]
    dash = plain != text and not names and not server
    empty = not text or bool(m) or dash
    reason = m.group(1).strip() if m else text if dash else ""
    return list(dict.fromkeys(names)), list(dict.fromkeys(server)), reason, empty
def cell_section(r, g):
    """The heading the plan row itself writes behind a guide: `guide` § heading"""
    m = re.search(r"(?<![a-z0-9-])%s(?:\.md)?`?\s*\u00a7\s*([^,;`|<]+)" % re.escape(g), r["skills"] or "", re.I)
    return m.group(1).strip() if m else ""
def skills_section(r):
    """The brief's SKILLS lines, and a warning for the plan's author or None."""
    named, server, reason, empty = skill_cell(r)
    fits = row_type_guides(r); known = {}
    for t, _, gs in row_types:
        for g in gs:
            if "\u00a7" in g: known.setdefault(*g.split("\u00a7", 1))
    for g, sec, _ in fits:
        if sec: known[g] = sec
    derived = [d for d in fits if d[0] not in named]
    path = lambda g: "`<toolkit>/%s`" % guide_path.get(g, "skills/%s.md" % g)
    def line(g, why):
        sec = cell_section(r, g) or known.get(g, "")
        return "- %s%s (%s)" % (path(g), " \u00a7 %s" % sec if sec else "", why)
    pick = [(g, "the plan row names it") for g in named]
    if not (empty and reason): pick += [(g, "row type: " + typ) for g, _, typ in derived]
    seen = set(); pick = [x for x in pick if not (x[0] in seen or seen.add(x[0]))]
    yours = [g for g, _ in pick if g in always]
    out = [line(g, why) for g, why in pick if g not in always]
    cut, out = out[3:], out[:3]
    if server: out.append("- on the MCP server: %s" % ", ".join("`(skill '%s)`" % x for x in server))
    if empty and reason: out = ["None, says the plan row: %s" % reason]
    elif not out and not yours: out = ["None named, and no row type asks for one."]
    if yours: out += ["", "Always yours, by your role file: " + ", ".join(path(g) for g in yours)]
    if cut: out += ["", "Over the limit of 3, open only if you get stuck: " + ", ".join(re.search(r"`[^`]*`", x).group(0) for x in cut)]
    out += ["", "`<toolkit>` is the Toolkit root in `CLAUDE.local.md`."]
    warn = None
    if empty and not reason and r["skills"] is not None and r["kind"] in ("BUILD", "FIX"):
        warn = "%s: `%s`%s" % (r["id"], clean(r["skills"]) or "blank", " -> " + ", ".join("`%s`" % d[0] for d in derived[:3]) if derived else " -> no row type fits; write `none: <reason>`")
    return out, warn

nbrief, maxw, over = 0, 0, []
if BRIEFS:
    bdir = os.path.join(P, "docs", "briefs")
    for rid in order:
        r = rows[rid]
        if r["kind"] not in ("BUILD", "FIX") and not r["claims"]: continue
        ws = row_words(r)
        out = ["# Brief — row %s" % rid, "",
               "Everything this row needs from the plan and the BRDs; read this instead of the whole plan. "
               "Generated from `%s`; re-run `bin/plan-render.sh` after the row table changes." % rel(PLAN), "",
               "## Row", "", r["hdr"], "|" + "---|" * len(cells(r["hdr"])), r["line"], ""]
        cl = r["claims"]
        out += ["## Claims (%d pointer(s), %d leaves)" % (len(cl), sum(c["n"] for c in cl)), ""]
        if not cl: out.append("None. A BUILD row names the BRD leaves it discharges (brd-to-build-plan.md Step 5b).")
        for c in cl:
            e = elem_of(c); el = getpath(c["brd"]["data"], e) if c["brd"] and e else None
            out.append("- `%s`%s — %s%s" % (c["ptr"], " (%d)" % c["count"] if c["count"] is not None else "",
                       label(el) or (e[0] if e else "?"),
                       " · wildcard over %d leaves" % c["n"] if c["kind"] == "wildcard" else (" · " + c["kind"] if c["kind"] != "leaf" else "")
                       + (" · " + c["note"] if c["note"] else "")))
        out += ["", "## Skills (at most 3; open each before you write)", ""] + skills_section(r)[0]
        out += ["", "## Access cells", ""]
        hits = 0
        for src, h, lines in access_tables:
            got = []
            for ln in lines:
                toks = elem_tokens(cells(ln)[0])
                if any((t.endswith("*") and any(w.startswith(t.rstrip("*").split(".")[-1]) for w in ws)) or (t in ws) for t in toks):
                    got.append(ln)
            if got:
                hits += len(got)
                out += ["From `%s`:" % src, "", h, "|" + "---|" * len(cells(h))] + got + [""]
        if not hits: out += ["No access-table row (a table headed `Element`) names an element this row produces.", ""]
        tids = []
        for c in cl:
            u = claim_uc(c)
            if u:
                tids.append("- %s %s: %s" % (u["id"] or "useCases/" + u["idx"], u["title"],
                            acceptance(u) + (" (stub %s in TEST-PLAN.md)" % u["tid"] if not u["tests"] and UC_COMPARABLE else "")))
        if tids: out += ["## Tests naming its use cases", ""] + tids + [""]
        out += ["## BRD fragments it claims", ""]
        seen, left = set(), []
        words = len(" ".join(out).split())
        for c in cl:
            if not c["brd"]: continue
            e = elem_of(c); k = (c["brd"]["primary"], tuple(e))
            if k in seen or not e: continue
            seen.add(k)
            frag = getpath(c["brd"]["data"], e)
            js = json.dumps(frag, ensure_ascii=False, indent=1)
            piece = ["### %s /%s" % (c["brd"]["primary"], "/".join(e)), "", "```json", js, "```", ""]
            jq = "jq '.%s' %s" % ("".join("[%s]" % s if s.isdigit() else "[%s]" % json.dumps(s) for s in e), rel(c["brd"]["file"]))
            pw = len(" ".join(piece).split())
            if words + pw > BUDGET - 80: left.append("- `%s`" % jq); continue
            out += piece; words += pw
        if left: out += ["Not inlined (%d-word budget); print each with:" % BUDGET, ""] + left + [""]
        body = "\n".join(out) + "\n"
        path = os.path.join(bdir, re.sub(r"[^A-Za-z0-9._-]", "_", rid) + ".md")
        text = read(path)
        new = splice(text, "brief", block("brief", body)) if text is not None else block("brief", body)
        write(path, new)
        nbrief += 1
        n = len(body.split()); maxw = max(maxw, n)
        if n > BUDGET: over.append("%s (%d)" % (rid, n))

# ---------------------------------------------------------------- report
nb = sum(1 for r in rows.values() if r["kind"] == "BUILD")
nocl = [rid for rid in order if rows[rid]["kind"] == "BUILD" and not rows[rid]["claims"]]
print("plan-render: %s" % P)
print("  plan: %s · %d rows (%d BUILD) · %d claim pointer(s) on %d row(s)" % (rel(PLAN), len(rows), nb, len(claims),
      sum(1 for r in rows.values() if r["claims"])))
if nocl: print("  BUILD rows with no claims: %d of %d (%s)" % (len(nocl), nb, ", ".join(nocl[:20]) + (" …" if len(nocl) > 20 else "")))
skill_warn = [w for w in (skills_section(rows[rid])[1] for rid in order) if w]
if skill_warn:
    print("  WARN: %d of %d BUILD/FIX rows have no Skills and no reason (a warning, nothing is blocked). By row type:" % (
          len(skill_warn), sum(1 for r in rows.values() if r["kind"] in ("BUILD", "FIX"))))
    for w in skill_warn: print("    row " + w)
    print("    Write the guides in the Skills cell, or `none: <reason>` (skills/brd-to-build-plan.md, Row schema).")
if orphan: print("  claims under no plan row: %d (first: %s)" % (len(orphan), orphan[0]["rowtxt"][:50]))
if unresolved: print("  claims with no BRD: %d (%s)" % (len(unresolved), "; ".join("%s: %s" % (c["ptr"], c["note"]) for c in unresolved[:3])))
diag = [l for l in open(os.environ["CLAIMS_DIAG"], encoding="utf-8") if l.strip()]
if diag: print("  claims lines not read: %d (project-bin/_claims.sh diagnostics)" % len(diag))
for b, nl, ncl, ne, nw, nwc, ncls, bad, mism in ledger_stats:
    print("  ledger %s: %d leaves · %d claimed · %d exact · %d wildcard-only (%d wildcard claims) · %d unclaimed by rows%s"
          % (b["primary"], nl, ncl, ne, nw, nwc, nl - ncl, " · %d bad · %d count mismatch" % (len(bad), len(mism)) if bad or mism else ""))
print("  use cases: %d · claimed by no row: %d%s" % (len(ucs), len(unclaimed_uc),
      " (" + ", ".join(u["id"] or u["tid"] for u in unclaimed_uc[:15]) + ")" if unclaimed_uc else ""))
if not UC_COMPARABLE:
    print("  tests: %d test row(s) · use cases: not comparable — %s; no stubs written" % (len(tests),
          "no test row names a use-case id a BRD has" if unknown else "no test row names a use-case id (tests cite BRDs and rules)"))
    print("  BRDs no test names: %d of %d%s" % (len(untested_brds), len(brds), " (" + ", ".join(untested_brds) + ")" if untested_brds else ""))
else:
    print("  tests: %d test row(s) · use cases with no test: %d of %d" % (len(tests), len(untested), len(ucs)))
    for tid, txt, maybe in ambiguous[:20]:
        print("  ambiguous: %s names %s, a use case of %s; credited to none, write %s-%s" % (tid, txt,
              " and ".join(sorted({u["brd"]["primary"] for u in maybe})), sorted({u["brd"]["primary"] for u in maybe})[0], txt))
    if len(ambiguous) > 20: print("  ambiguous: %d more" % (len(ambiguous) - 20))
    if untested_brds: print("  BRDs no test names: %d of %d (%s)" % (len(untested_brds), len(brds), ", ".join(untested_brds)))
if unknown: print("  unknown use cases (no BRD has them): %s%s" % ("; ".join(unknown[:20]), " …" if len(unknown) > 20 else ""))
for u in (untested if UC_COMPARABLE else []): print("    %s  %s %s (%s)" % (u["tid"], u["id"] or "useCases/" + u["idx"], u["title"], u["brd"]["primary"]))
if BRIEFS: print("  briefs: %d under docs/briefs/ · largest %d words%s" % (nbrief, maxw, " · over %d: %s" % (BUDGET, ", ".join(over)) if over else ""))
for n in notes: print("  " + n)
if CHECK:
    print("  --check: %s" % ("would change: " + ", ".join(changed) if changed else "up to date"))
    sys.exit(1 if changed else 0)
print("  written: %s" % (", ".join(changed) if changed else "nothing (up to date)"))
PY
rc=$?
[ "$rc" = 0 ] || exit "$rc"
[ "$CHECK" = 1 ] && exit 0

# The verdict is the engine's (bin/coverage-check.sh): run it on each ledger file this run owns a block in.
if [ -s "$TMPD/pairs.tsv" ]; then
  while IFS="$(printf '\t')" read -r led brd; do
    grep -q 'plan-render:ledger BEGIN' "$led" 2>/dev/null || continue
    out="$(bash "$HERE/coverage-check.sh" --summary "$brd" "$led" 2>&1)"
    printf '  engine %s: %s\n' "$(basename "$brd")" "$(printf '%s\n' "$out" | awk '/^  [A-Za-z-]+: *[0-9]/ { gsub(/^  /, ""); gsub(/: */, " "); printf "%s · ", $0 }' | sed 's/ · $//')"
  done < "$TMPD/pairs.tsv"
fi
exit 0
