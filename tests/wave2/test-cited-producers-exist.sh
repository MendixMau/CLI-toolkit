#!/usr/bin/env bash
# Usage: bash tests/wave2/test-cited-producers-exist.sh [repo-root]   (default: the repo this file is in)
#
# Every repo path cited as a producer or consumer in bin/lib/artifact-manifest.tsv (cols 4-5), and every
# governing skill and performer in bin/lib/obligations.tsv (cols 2, 9), must exist. A row that cites a
# cut script can only ever report PENDING/FAULT — issues #2, #3: 9 cut producers sat in these tables.
# Token shape: bin/, project-bin/, project-tests/, skills/, tests/ paths ending .sh .js .py .md .tsv .json .html.
# A token with <...>, ${...} or * is a pattern, not a path, and is skipped.
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
. "$(cd "$(dirname "$0")/../.." && pwd)/bin/lib/portable.sh"; require_py
"$PY" -I - "$(native_path "$ROOT")" <<'PY'
import os, re, sys
root = sys.argv[1]
TOK = re.compile(r'(?<![\w/.-])((?:bin|project-bin|project-tests|skills|tests)/[A-Za-z0-9_./-]*?\.(?:sh|js|py|md|tsv|json|html))(?![\w])')
bad = []; checked = 0
def rows(f):
    for l in open(os.path.join(root, f), encoding="utf-8"):
        if l.startswith('#') or not l.strip(): continue
        c = l.rstrip('\n').split('\t')
        if c[0] in ('artifact', 'obligation'): continue
        yield c
for c in rows('bin/lib/artifact-manifest.tsv'):
    for col in (3, 4):
        for t in set(TOK.findall(c[col] if len(c) > col else '')):
            checked += 1
            if not os.path.exists(os.path.join(root, t)): bad.append("artifact-manifest row %s cites missing %s" % (c[0], t))
for c in rows('bin/lib/obligations.tsv'):
    checked += 1
    if not os.path.exists(os.path.join(root, 'agents', c[1] + '-agent.md')):
        bad.append("obligations row %s: no agents/%s-agent.md" % (c[0], c[1]))
    for t in set(TOK.findall(c[8] if len(c) > 8 else '')):
        checked += 1
        if not os.path.exists(os.path.join(root, t)): bad.append("obligations row %s cites missing %s" % (c[0], t))
for b in bad: print("FAIL:", b)
print("test-cited-producers-exist: %d citations checked, %d missing" % (checked, len(bad)))
sys.exit(1 if bad else 0)
PY
