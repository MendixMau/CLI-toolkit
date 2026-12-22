#!/usr/bin/env bash
# test-dead-orders.sh — text that orders a command or file this toolkit does not have: the POC flow,
# the helper-brief rule and the review-checklist header.
#
# Usage: bash tests/wave2/test-dead-orders.sh [repo-root]   (default: the repo this file is in)
set -uo pipefail
ROOT="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
poc="$ROOT/skills/poc-build.md"

dead="$(grep -oE 'mxcli|exec\.sh|mdl-rules|check-page-shell|demo-login-tiles|security-check|page-fidelity|migrate-design-prototype|mdl-cannot-express' "$poc" | sort -u | tr '\n' ' ')"
[ -z "$dead" ] && ok "poc-build.md orders no cut command" || bad "poc-build.md still cites: $dead"
missing=""
for f in $(grep -oE '(bin|project-bin)/[A-Za-z0-9_.-]+\.(sh|js|py)|skills/[A-Za-z0-9_/-]+\.md' "$poc" | sort -u); do
  case "$f" in bin/*) [ -e "$ROOT/$f" ] || [ -e "$ROOT/project-$f" ] ;; *) [ -e "$ROOT/$f" ] ;; esac || missing="$missing $f"
done
[ -z "$missing" ] && ok "every script and skill poc-build.md cites exists" || bad "poc-build.md cites missing:$missing"
# The hand-over step runs the security check before it writes documents.
grep -q '^9\. \*\*Hand-over\*\*.*Security check first.*(role-matrix .*(access-view .*build release' "$poc" \
  && ok "hand-over starts with the security check" || bad "hand-over step does not start with the security check"

brief="$(grep 'brief that drives the app' "$ROOT/skills/dispatching.md")"
case "$brief" in
  "") bad "dispatching.md: the app-driving brief rule is gone" ;;
  *project-facts*) bad "dispatching.md orders project-facts, which does not exist" ;;
  *.mendix-port*tests/lib.js*) ok "dispatching.md names the facts to put in the brief by hand" ;;
  *) bad "dispatching.md brief rule names no facts" ;;
esac
head -8 "$ROOT/skills/review-checklists.md" | grep -q 'change-review' \
  && bad "review-checklists.md points to change-review.md, which does not exist" || ok "review-checklists.md has no change-review pointer"

echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
