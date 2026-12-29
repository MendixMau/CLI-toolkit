#!/usr/bin/env bash
# mx-metadata-note.sh — write the note Mendix keeps with a commit (refs/notes/mx_metadata) for a commit made outside Studio Pro.
#
# WHY. Without that note Mendix Cloud makes no deployment package from the commit, Team Server shows no Mendix version for it,
# and the History pane of Studio Pro lists no changed documents. Every commit of an agent is such a commit. The Mendix page
# (https://docs.mendix.com/refguide/version-control-external-tools/, "Commit Metadata", read 2026-12-28) gives two ways out:
#   1. a person makes a new commit in Studio Pro on top and deploys that one. THIS IS THE ONE TO USE when somebody can.
#   2. attach the JSON yourself. The page adds that the format is internal, may change in any release without notice, and
#      that you should not build tools that depend on it. This script is way 2 without typing the JSON. It writes exactly
#      the fields on that page; after a Mendix upgrade read the page again before you trust it.
#
# Usage (run it from the toolkit clone; <project-dir> is anywhere in the git repository):
#   bin/mx-metadata-note.sh <project-dir> write [<commit>]     one commit, HEAD without a name. Also when it changed no model:
#                                                              the commit you deploy needs a note, whatever it changed
#   bin/mx-metadata-note.sh <project-dir> backfill <range>     every commit in origin/main..HEAD that changed the model
#   bin/mx-metadata-note.sh <project-dir> sync <remote>        fetch the notes of the remote, merge, push ours. Never forced.
#                                                              `git push` does not carry notes. A note whose commit is not on
#                                                              the remote stays here: push the branch first
#   --dry-run  say it, change nothing (also sync)    --force  replace the list of a note that has one (not for sync)
#   --mpr <path in the commit>  when a commit holds more than one    --branch <name>  Studio Pro leaves it empty on the main line
#
# WHAT IT READS. Git objects only: the version and the document tree from the .mpr in that commit, the changed documents from
# the .mxunit files that differ from the first parent. The .mpr is looked for at the top of the commit, then in app/, so a
# commit made for Team Server from an app/ project works. No chain step makes anything for it.
# WHAT IT LEAVES ALONE. A note that already lists changes stays, unless you say --force. One exception: --branch fills an empty
#   branch name in a note whose list is exactly what this script computes.
# WHEN BOTH SIDES HAVE A DIFFERENT NOTE FOR ONE COMMIT, sync keeps the remote's; ours only fills a missing or empty key.
#   Two exceptions. Only we changed it since the last sync (--force): ours. Both list changes, and theirs is exactly what this
#   script computes while ours is not: our list, because it then came from another tool; the remote's branch name and stories
#   stay. A list by an older version of this script can look like that. In a commit with several models the list cannot be
#   computed (sync has no --mpr), so there the remote's stays.
#
# WHAT IT DOES NOT SEE. A document that only moved to another folder (status Moved): its file does not change, so it is not in
# the list. An app in storage format 1 has one file. Then, in the commit that goes from format 1 to 2, and when the parent holds
# several models this one can come from, the list stays empty and the screen says so; the version, which a deployment needs, is there.
#
# TRIED. The reading of the documents comes from the older toolkit: there 3387 of 3389 entries equalled Studio Pro's own notes
# on 51 commits, and Studio Pro 11.15 showed 158 written notes in its History pane (2026-10-12). Here (2026-12-28), on the
# history of a food safety app built with this kit (Mendix 11.18, model under app/): 16 notes for 46 commits, 1,193 entries, the
# same documents as git's own list; type, name and module of all 603 documents still there equal the CLI's `legacy dump-mpr`.
# NOT TRIED: a push to Team Server, a deployment to Mendix Cloud, and Studio Pro reading a note of this version, which adds the
# keys SolutionVersion and MPRFormatVersion that the page asks for.
# Test: tests/wave2/test-mx-metadata-note.sh
#
# Exit: 0 done, or nothing to do · 1 no note written or pushed, with the reason · 2 usage
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/lib/portable.sh"
case "${1:-}" in -h|--help) sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//'; exit 0 ;; esac
[ $# -gt 0 ] && [ -d "$1" ] || { echo "usage: mx-metadata-note.sh <project-dir> write [<commit>] | backfill <range> | sync <remote>   (--help)" >&2; exit 2; }
cd "$1" || exit 2
shift
TOP="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "mx-metadata-note: not a git repository" >&2; exit 2; }
cd "$TOP" || exit 2     # paths in a commit are read from its top
require_py
"$PY" "$(native_path "$HERE/lib/mx-metadata-note.py")" "$@"
