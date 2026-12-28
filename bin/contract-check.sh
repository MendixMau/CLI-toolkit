#!/usr/bin/env bash
# contract-check.sh — one contract file per API between the Mendix apps of one system: make both apps' JSON structure
#                     from it, and say when an app, or a change to the file, no longer keeps to it.
#
# WHY. The CLI answers questions about ONE model; nothing joins one app's reader to another app's publisher. A renamed
# field passes `app check` in both apps and the reader then stores an empty value without an error. The contract file is
# the one place both sides are compared with. It came back from the upstream toolkit rewritten: there it read mxcli's
# catalog and a snapshot per app; here it reads the OpenAPI file the publisher's team writes first.
#
# FILES (skills/multi-app-system.md; written by hand when a second app joins, there is no chain step that makes them):
#   <system>/system.tsv                 one TAB-separated row per app: name, path (.mpr or project root, relative to this
#                                       file), role publisher|consumer|both, url (optional). '#' = comment.
#   <system>/contracts/<id>.openapi.json  one OpenAPI file (JSON) per API version. Read here: info.version,
#                                       info.x-publisher, info.x-consumers, servers[0].url (the service's location), paths,
#                                       and per operation operationId, x-json-structure (the structure's name in every
#                                       app) and the 200 answer's application/json example (typed, no null).
#
# Usage:
#   bin/contract-check.sh form  <contract> <operationId> <Module> [--set]   print the create-json-structure! form (--set:
#                               set-json-snippet!, after the contract changed); paste it in the row script of EACH app
#   bin/contract-check.sh check [--registry FILE] [--baseline REV]          the files against git REV (default HEAD; in CI
#                               the merge base, HEAD equals the files there) and every app's SAVED model against the files
#   bin/contract-check.sh live  <contract> <operationId> <url>              one real answer against the contract; sign-in
#                               from CONTRACT_USER and CONTRACT_PASSWORD, never printed
# --registry defaults to $MXTK_SYSTEM_REGISTRY, then ./system.tsv.
#
# Rows: VIOLATION a breaking change under an unchanged major version, or a contract removed while it names consumers ·
#   BROKEN an app that does not keep to the file · STALE a consumer made from an older file (still works) · NOT BUILT ·
#   UNLISTED served or sent, not in the contract · ADDITIVE / OK. The last line carries the denominators.
# Exit: 0 every contract checked and kept · 1 VIOLATION or BROKEN · 3 nothing broken, but something is NOT BUILT or NOT
#   CHECKED · 2 cannot run (no registry, no contract, no model, no CLI, a malformed file).
#
# It cannot see: request bodies (counted), query parameters and status codes other than 200 in the model;
# OData services and business events (counted per app); whether the sending flow fills a field (use `live`: an export
# mapping leaves an empty field out of the answer).
#
# Field run (2026-12-28, CLI 0.9.0-beta, Mendix 11.18): two blank-app builds, an order app publishing one REST operation
# and a stock app reading it, contract made once: 1 of 1 contracts, 2 of 2 app sides, then the same pair with a renamed
# field (BROKEN in the publisher; VIOLATION once the file is changed the same way), then v2 beside v1 and v1 taken away
# (NOT CHECKED while the reader still held v1's address). tests/wave2/fixtures/contract-check/ holds the two models'
# verbatim answers. MXTK_CONTRACT_REPLAY=<dir> reads <dir>/<app>.out in place of the CLI (tests).
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$HERE/lib/portable.sh"
case "${1:-}" in -h|--help|"") sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//'; [ -n "${1:-}" ] && exit 0; exit 2 ;; esac
require_py
if [ "$1" = check ] && [ -z "${MXTK_CONTRACT_REPLAY:-}" ]; then
  . "$HERE/../project-bin/mendix-bin.sh"
  resolve_mendix_bin || { echo "contract-check: no Mendix CLI found (ham/INSTALL-CLI.md)" >&2; exit 2; }
  mendix_cmds
  MXTK_CONTRACT_CLI=$(native_path "$MENDIX"); MXTK_CONTRACT_RUN=$MX_RUN; export MXTK_CONTRACT_CLI MXTK_CONTRACT_RUN
fi
exec "$PY" "$(native_path "$HERE/lib/contract-check.py")" "$@"
