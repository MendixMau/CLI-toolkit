#!/usr/bin/env bash
# check-dead-links.sh — fail when a doc a session reads names a repo file that does not exist.
#
# WHY (issue #8). The lean cut removed 70 skills and the scripts they called, and the docs a session
# reads first (CLAUDE.md, README.md, CONVERSION-RUNBOOK.md, ROUTING.md, HAM-PORT.md) kept sending it to
# them: bug-logs/mxcli-bugs.md, bin/exec.sh, bin/bug-lookup.sh, skills/existing-app-change.md.
#
# Usage: bin/check-dead-links.sh [file ...]   default: the front-door docs above, docs/TRY-HAM.md, the intake template,
#        and every .md under skills/ agents/ templates/ ham/ (#35), except ham/MXCLI-TRANSLATIONS.md (a cut table)
# Exit:  0 every cited path exists · 1 at least one is missing (each printed as file:line path) · 2 bad invocation
#
# A token is a path under bin/ project-bin/ project-tests/ skills/ tests/ templates/ pipelines/ process/
# agents/ ham/ bug-logs/ ending .sh .js .py .md .tsv .json .html. It resolves when:
#   - the file exists at that path in the toolkit; or
#   - it is written bin/<x> and project-bin/<x> exists (project-bin/ is installed into a project's bin/); or
#   - it is in PROJECT_SIDE below (created by init-project.sh in a project, never in the toolkit); or
#   - it is written upstream/<path>: a file of MendixMau/mxcli-project-toolkit this fork does not carry (to read
#     there, never to run here; defined for readers in skills/conversion-runbook.md); or
#   - the line carries the marker "(cut in this fork)" — prose that names a removed file ON PURPOSE.
# The marker blinds its WHOLE line: put it on a line whose every path is cut, never one that also cites a live file.
# A leading ./ on a token is ignored. Relative file arguments resolve against the directory you ran from.
# A bare name in CUT_BARE (cut files that prose cites without a folder) is a miss too. Other bare names are not checked.
# Tokens with * < $ or { are patterns, not paths, and are skipped. Out of scope on purpose:
# ROUTING-MENDIXCLI.md and LEAN.md (they are the cut/translation tables and name removed files by design).
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
. "$ROOT/bin/lib/portable.sh"
require_py
FILES=()
if [ $# -gt 0 ]; then
  for a in "$@"; do case "$a" in /*) FILES+=("$a") ;; *) FILES+=("$PWD/$a") ;; esac; done
fi
cd "$ROOT" || exit 2
if [ ${#FILES[@]} -eq 0 ]; then
  FILES=(CLAUDE.md README.md CONVERSION-RUNBOOK.md ROUTING.md HAM-PORT.md docs/TRY-HAM.md bin/lib/intake-template.sh)
  while IFS= read -r f; do FILES+=("$f"); done < <(find skills agents templates ham -name '*.md' ! -name MXCLI-TRANSLATIONS.md | sort)
fi
for f in "${FILES[@]}"; do [ -f "$f" ] || { echo "check-dead-links: no such file: $f" >&2; exit 2; }; done
"$PY" -I - "${FILES[@]}" <<'PY'
import os, re, sys
PROJECT_SIDE = {"tests/" + n for n in ("lib.js results.jsonl journeys.js journey-times.json users.json look.js look-recipes.json "
                "integrity.js demo-coverage-skip.tsv restart.sh helpers.js final-unhappy.js").split()}
CUT_BARE = re.compile(r'(?<![\w/.-])(toolkit-guide\.html|existing-app-(?:change|assurance)\.md)')
MARK = "(cut in this fork)"
TOK = re.compile(r'(?<![\w/.<$*{-])(?:\./)?((?:bin|project-bin|project-tests|skills|tests|templates|pipelines|process|agents|ham|bug-logs)/[A-Za-z0-9_./-]*[A-Za-z0-9_]\.(?:sh|js|py|md|tsv|json|html))(?![\w*<{])')
bad = 0; n = 0
for f in sys.argv[1:]:
    for i, line in enumerate(open(f, encoding="utf-8"), 1):
        if MARK in line: continue
        for t in sorted(set(TOK.findall(line) + CUT_BARE.findall(line))):
            if "YYYY" in t: continue
            n += 1
            ok = os.path.exists(t) or t in PROJECT_SIDE or t.startswith("tests/e2e/artifacts/") or (t.startswith("bin/") and os.path.exists("project-" + t))
            if not ok:
                print("%s:%d %s" % (f, i, t)); bad += 1
print("check-dead-links: %d path(s) checked in %d file(s), %d missing" % (n, len(sys.argv) - 1, bad))
sys.exit(1 if bad else 0)
PY
