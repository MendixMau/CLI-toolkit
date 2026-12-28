#!/usr/bin/env bash
# file-bugs.sh: a project's log of tool bugs (docs/bugs.jsonl), and a redacted draft per bug. IT NEVER SENDS ANYTHING.
#
#   bin/file-bugs.sh [--project DIR]            # preview: redacted title and text per open bug; writes nothing
#   bin/file-bugs.sh --add --target mendixcli|toolkit --title T --repro R --expected E --actual A \
#                    [--workaround W] [--mendixcli V] [--mendix V] [--log FILE [--log-lines N]]
#   bin/file-bugs.sh --draft                    # submissions/<id>-<title>.md per open bug that passes the scan
#   bin/file-bugs.sh --links | --json           # the prefilled new-issue form and a search link, per bug
#   bin/file-bugs.sh --sent PBUG-02 --url <issue address>    # after a PERSON sent it
#
# WHY. A finding that stays in a project's log reaches nobody, and one that is posted from a script can carry a
# customer's name into a public tracker. So: redact, scan, draft, stop. There is no GitHub client and no network call in the
# engine (bin/lib/file-bugs.py); --file, --all, --auto, --import, --bundle and --to of the older kit are refused. The
# project's Claude Code permissions deny them too (bin/install-claude-permissions.sh).
#
# TARGETS. mendixcli = https://github.com/mendix/mendix-cli/issues, toolkit = https://github.com/MendixMau/ham-toolkit/issues.
# Both public. Which one: skills/upstream-feedback.md. A row with the older target `mxcli` is skipped with a line.
#
# REDACTION. Paths: this project's folder, the home folder, drive letters, and the roots of _ROOTS in the engine (/home, /root,
# /opt, /srv, /tmp, ...; an absolute path under another root stays). User and host names, host= values, mail addresses, phone
# numbers, IPs, tokens, passwords in the forms password/pw/pass/passphrase = or : value, --pass value, -u name:value, mysql -pvalue and
# "password is value" (a value of up to three digits after pw or pass stays, and so do words, commit ids, file names and IDs like UC-0012 after PASS in capitals; after PASS= only words), URLs other than the two trackers, and the project's own names: the .mpr, modules from PROJECT.md, and every Module.Name in scripts/*.scm (and
# mdlsource/ of an older project). Plus a deny list, REQUIRED for --draft, --links and --json: <project>/.leakguard-deny
# or $LEAKGUARD_DENY. The result is scanned again; a row that still looks private is held back and counted.
# With no model name found it says so. It is a filter, not a promise: a person reads the draft.
#
# Exit: 0 done, held-back rows included (the last line counts them) · 1 refused or no docs/bugs.jsonl · 2 usage.
# Producer of docs/bugs.jsonl: --add. Readers: this script, project-bin/progress-report.py (Bugs tab), bin/gate-check.sh
# and bin/harvest-learnings.sh (one line that counts open rows).
set -eu
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/lib/portable.sh"
require_py
exec "$PY" -I "$SCRIPT_DIR/lib/file-bugs.py" "$@"
