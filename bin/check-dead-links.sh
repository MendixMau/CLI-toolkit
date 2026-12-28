#!/usr/bin/env bash
# check-dead-links.sh — fail when a doc a session reads names a repo file that does not exist.
#
# WHY (issue #8). The lean cut removed 70 skills and the scripts they called, and the docs a session
# reads first (CLAUDE.md, README.md, CONVERSION-RUNBOOK.md, ROUTING.md, HAM-PORT.md) kept sending it to
# them: bug-logs/mxcli-bugs.md, bin/exec.sh, bin/bug-lookup.sh, skills/existing-app-change.md.
#
# Bare names and printed text joined later: the first version read only names with a folder in front, in docs, and said
# "0 missing" while sync wrote a cut script into a project's CLAUDE.md and the module loop ordered page-fidelity.js.
#
# Usage: bin/check-dead-links.sh [file ...]   default: the front-door docs, docs/TRY-HAM.md, docs/RELEASE-PROCESS.md, the issue and PR templates,
#        every .md under skills/ agents/ templates/ ham/ (#35), and every script and table under bin/ project-bin/
#        templates/. A file argument is read as a script when it ends .sh .js .py .tsv .awk, else as a doc.
# Exit:  0 every cited file exists · 1 at least one is missing or named as gone while it is here (each printed as file:line name) · 2 bad invocation
#
# In a doc every line counts. In a script or table only lines that are not a comment: what it prints, or writes into a
# project, is an order too. Three kinds of name are checked:
#   path   under bin/ project-bin/ project-tests/ skills/ tests/ templates/ pipelines/ process/ agents/ ham/ bug-logs/
#          (in a script: only bin/ project-bin/ skills/ agents/ process/ bug-logs/). It resolves when the file exists
#          there, or as project-bin/<x> for bin/<x> (installed into a project's bin/), or it is in PROJECT_SIDE.
#   script any other name ending .sh .js .py, with or without a folder: a file of that name exists in the toolkit, or it
#          is in NOT_OURS (a project's own file, or an example name).
#   cut    a .md .html .star name in bin/lib/cut-names.txt (guides and pages this fork removed). A name that comes back
#          passes at once: the file exists.
# Skipped: upstream/<path> (a file of the upstream toolkit, to read there; defined in skills/conversion-runbook.md),
# names with * < $ { (patterns), a name built from a variable ($DIR/x.sh: code, not an order), and
#   - a line with the marker "(cut in this fork)": it names a removed file ON PURPOSE. The marker blinds its WHOLE line.
#   - in a script, the lines from "check-dead-links: off (<reason>)" to "check-dead-links: on", or to the end of the
#     file: code that only runs in a project that still has the old files. The skipped lines are printed per file. A
#     default run fails on a region bin/lib/dead-link-regions.txt does not list, and on one that is never closed.
# The other way round is a problem too: `upstream/<path>` when that path is in this toolkit, and a marked line whose
# files are all here. Both appear when a removed file comes back.
# Out of scope on purpose: ROUTING-MENDIXCLI.md, LEAN.md, HAM-PORT.md's own cut table lines, ham/MXCLI-TRANSLATIONS.md.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
. "$ROOT/bin/lib/portable.sh"
require_py
FILES=(); SCOPE=named
if [ $# -gt 0 ]; then
  for a in "$@"; do case "$a" in /*) FILES+=("$a") ;; *) FILES+=("$PWD/$a") ;; esac; done
fi
cd "$ROOT" || exit 2
if [ ${#FILES[@]} -eq 0 ]; then
  SCOPE=all
  FILES=(CLAUDE.md README.md CONVERSION-RUNBOOK.md ROUTING.md HAM-PORT.md docs/TRY-HAM.md docs/RELEASE-PROCESS.md)
  while IFS= read -r f; do FILES+=("$f"); done < <(
    find skills agents templates ham .github -name '*.md' ! -name MXCLI-TRANSLATIONS.md | sort
    find bin project-bin templates -type f \( -name '*.sh' -o -name '*.js' -o -name '*.py' -o -name '*.tsv' -o -name '*.awk' \) \
      ! -name check-dead-links.sh | sort)
fi
for f in "${FILES[@]}"; do [ -f "$f" ] || { echo "check-dead-links: no such file: $f" >&2; exit 2; }; done
"$PY" -I - "$SCOPE" "${FILES[@]}" <<'PY'
import os, re, sys
PROJECT_SIDE = {"tests/" + n for n in ("lib.js results.jsonl journeys.js journey-times.json users.json look.js look-recipes.json "
                "integrity.js demo-coverage-skip.tsv restart.sh helpers.js final-unhappy.js").split()}
# Bare script names that are no toolkit file: a project's own, a tool's, or an example in prose.
NOT_OURS = set("""lib.js demo-login.local.js helpers.js look.js integrity.js final-unhappy.js restart.sh project.config.js run-all-seeds.sh
    Next.js Node.js mermaid.js mermaid.min.js axe.min.js metro.config.js search.py install.sh x.js M.P.js checker.sh common.sh patch.py serve.sh
    create-app.js cutover-walkthrough.sh discover-widgets.js discover.js e2e-db-smoke.js e2e-demo.js e2e-01-empty-submit.js
    e2e-02-partial-fill.js e2e-03-happy-path.js e2e-04-robustness.js login_i18n.js blank-fix.sh ham-run.sh mx-platform.sh
    journey-compile.js Atlas_Core.Atlas_SideBar.js""".split())
SCRIPT = (".sh", ".js", ".py", ".tsv", ".awk")
CUT = {l.strip() for l in open("bin/lib/cut-names.txt", encoding="utf-8") if l.strip() and not l.startswith("#")}
HAVE = set(os.listdir("."))
for top in ("bin", "project-bin", "project-tests", "skills", "tests", "templates", "pipelines", "agents", "ham", "docs", "examples", ".github"):
    for d, dirs, names in os.walk(top):
        dirs[:] = [x for x in dirs if x != "node_modules"]
        HAVE.update(names)
MARK = "(cut in this fork)"
TOK = re.compile(r'(?<![\w/.<$*{}%~-])(?:\./)?((?:[A-Za-z0-9_.-]+/)*[A-Za-z0-9_][A-Za-z0-9_.-]*\.(?:sh|js|py|md|tsv|json|html|star))(?![\w*<{-])')
DOC_TOP = ("bin", "project-bin", "project-tests", "skills", "tests", "templates", "pipelines", "process", "agents", "ham", "bug-logs")
SCR_TOP = ("bin", "project-bin", "skills", "agents", "process", "bug-logs")
# The regions a default run accepts, per file. Counted in regions, not lines: an edit inside a region changes nothing.
LISTED = dict(l.split() for l in open("bin/lib/dead-link-regions.txt", encoding="utf-8") if l.strip() and not l.startswith("#"))
WHOLE = sys.argv[1] == "all"
bad = n = 0; off = {}
def missing(t, scr):
    """None: not a name this check knows; else True (missing) or False (resolves)."""
    parts = t.split("/"); base = parts[-1]
    if "upstream" in parts[:-1] or "YYYY" in t: return None
    if len(parts) > 1 and parts[0] in (SCR_TOP if scr else DOC_TOP):
        return not (os.path.exists(t) or t in PROJECT_SIDE or t.startswith("tests/e2e/artifacts/")
                    or (parts[0] == "bin" and os.path.exists("project-" + t)))
    if base.endswith((".sh", ".js", ".py")): return base not in HAVE and base not in NOT_OURS
    if base in CUT: return base not in HAVE
    return None
def report(f, i, what):
    global bad
    print("%s:%d %s" % (f, i, what)); bad += 1
for f in sys.argv[2:]:
    scr = f.endswith(SCRIPT); skip = False; regions = []
    for i, line in enumerate(open(f, encoding="utf-8", errors="replace"), 1):
        if scr:
            if "check-dead-links: off (" in line: skip = True; regions.append(i)
            elif "check-dead-links: on" in line: skip = False
            if skip: off[f] = off.get(f, 0) + 1; continue
            if re.match(r"\s*(?:#|//|\*|/\*)", line): continue
        toks = sorted(set(TOK.findall(line)))
        for t in toks:   # the file came back: the pointer to the other repository is the dead order now
            here = t[len("upstream/"):] if t.startswith("upstream/") else ""
            if "/" in here and os.path.exists(here): n += 1; report(f, i, "%s: %s is in this toolkit, drop upstream/" % (t, here))
        found = [(t, m) for t, m in ((t, missing(t, scr)) for t in toks) if m is not None]
        if MARK in line:
            if found and not any(m for _, m in found): report(f, i, "%s: every file this line names is here, drop the marker %s" % (found[0][0], MARK))
            continue
        for t, m in found:
            n += 1
            if m: report(f, i, t)
    if WHOLE and regions:
        want = LISTED.get(f, "0"); most = 1 if want == "end" else int(want)
        if len(regions) > most: report(f, regions[most], "off region %d, %d listed for this file. Fix the text, or list the region in bin/lib/dead-link-regions.txt and say why" % (len(regions), most))
        if skip and want != "end": report(f, regions[-1], "this off region is never closed: add a line with check-dead-links: on")
total = sum(off.values())
for f in sorted(off, key=off.get, reverse=True): print("  skipped by its own off marker: %5d line(s) in %s" % (off[f], f))
print("check-dead-links: %d name(s) checked in %d file(s), %d problem(s), %d line(s) skipped" % (n, len(sys.argv) - 2, bad, total))
sys.exit(1 if bad else 0)
PY
