#!/bin/sh
# bin/mendix-mcp.sh — the stdio entry `.mcp.json` names for the server `mendix` (issue #30).
#
# WHY. `.mcp.json` used to be {"type":"http","url":"${MENDIX_MCP_URL}", Bearer ${MENDIX_MCP_TOKEN}}. Claude Code reads
# MCP servers once, at start; in a cloud or unattended session nothing sets those two variables before it starts, so
# the server never connected and mcp__mendix__read / mcp__mendix__apply were missing for the whole session (field
# report 2026-11-19: a build stopped at row 3 of 63). A stdio entry needs no variable: Claude Code starts this
# script, the script starts (or reuses) the project's HTTP server and relays to it.
#
# What it does: bin/mendix-serve.sh start (a no-op when a server already answers), then bin/mendix-mcp-bridge.py.
# Producer: bin/init-project.sh writes the .mcp.json entry and installs both files into <project>/bin/.
# Python: python3, then python (a name on PATH is not an interpreter on Windows: each candidate must run).
root=$(cd "$(dirname "$0")/.." && pwd)
PY=
for c in "${MXTK_PYTHON:-}" python3 python; do
  [ -n "$c" ] || continue
  if "$c" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 6) else 1)' >/dev/null 2>&1; then PY=$c; break; fi
done
[ -n "$PY" ] || { echo "mendix-mcp: no Python 3 found (tried MXTK_PYTHON, python3, python)" >&2; exit 1; }
exec "$PY" "$root/bin/mendix-mcp-bridge.py" "$root"
