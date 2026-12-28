#!/usr/bin/env bash
# test-doc-pointers.sh — every pointer to a section of process/baseline-incident-history.md or docs/RELEASE-PROCESS.md
# lands on a heading that exists. check-dead-links.sh checks that the file is there, not the section.
# Usage: bash tests/wave2/test-doc-pointers.sh [toolkit-root]
set -u
ROOT="$(cd "${1:-$(dirname "$0")/../..}" && pwd)"
# shellcheck disable=SC1091
. "$ROOT/bin/lib/portable.sh"; require_py
W="$(mktemp -d "${TMPDIR:-/tmp}/ptr.XXXXXX")"; trap 'rm -rf "$W"' EXIT
FAIL=0
check() {
  "$PY" -I - "$(native_path "$1")" <<'PY'
import os, re, sys
root = sys.argv[1]; bad = 0
DOCS = {"process/baseline-incident-history.md": r"^## (\w+) ", "docs/RELEASE-PROCESS.md": r"^## (\w+)\. "}
files = ["CLAUDE.md", "CONTRIBUTING.md", "README.md"]
for top in ("skills", "agents", "templates", "bin", ".github"):
    for d, dirs, names in os.walk(os.path.join(root, top)):
        dirs[:] = [x for x in dirs if x != "node_modules"]
        files += [os.path.relpath(os.path.join(d, n), root) for n in names if n.endswith((".md", ".sh", ".yml"))]
for doc, head in DOCS.items():
    name = os.path.basename(doc); n = 0
    have = re.findall(head, open(os.path.join(root, doc), encoding="utf-8").read(), re.M)
    if len(have) != len(set(have)): print("twice in %s: %s" % (doc, have)); bad += 1
    for f in files:
        text = open(os.path.join(root, f), encoding="utf-8", errors="replace").read()
        for m in re.finditer(re.escape(name) + r"`?(\s*§\s*(\w+))?", text):
            line = text.count("\n", 0, m.start()) + 1
            if m.group(2):
                n += 1
                if m.group(2) not in have: print("%s:%d points at %s §%s, which has no heading" % (f, line, name, m.group(2))); bad += 1
            elif name.startswith("baseline") and f.startswith("skills"):
                print("%s:%d names %s without a section" % (f, line, name)); bad += 1
    print("%s: %d pointer(s), %d section(s)" % (doc, n, len(have)))
    if not n: print("no pointer found: nothing checked, which is not a pass"); bad += 1
sys.exit(1 if bad else 0)
PY
}
if check "$ROOT"; then echo "  ok   every pointer lands"; else echo "  FAIL a pointer lands nowhere"; FAIL=1; fi
# It can fail: take one cited section away.
cp -R "$ROOT/skills" "$ROOT/agents" "$ROOT/templates" "$ROOT/bin" "$ROOT/.github" "$ROOT/CLAUDE.md" "$ROOT/CONTRIBUTING.md" "$ROOT/README.md" "$W/"
mkdir "$W/process" "$W/docs"; cp "$ROOT/docs/RELEASE-PROCESS.md" "$W/docs/"
grep -v '^## ST1 ' "$ROOT/process/baseline-incident-history.md" > "$W/process/baseline-incident-history.md"
OUT="$(check "$W")" && { echo "  FAIL a missing section went unseen"; FAIL=1; }
case "$OUT" in *"source-triage.md:"*"§ST1, which has no heading"*) echo "  ok   a missing section is named with its file and line" ;; *) echo "  FAIL not named: $OUT"; FAIL=1 ;; esac
printf 'test-doc-pointers.sh: %d FAIL\n' "$FAIL"
[ "$FAIL" -eq 0 ]
