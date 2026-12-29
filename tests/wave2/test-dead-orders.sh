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

dead="$(grep -oE 'mxcli|exec\.sh|mdl-rules|check-page-shell|security-check|page-fidelity|migrate-design-prototype|mdl-cannot-express' "$poc" | sort -u | tr '\n' ' ')"
[ -z "$dead" ] && ok "poc-build.md orders no cut command" || bad "poc-build.md still cites: $dead"
missing=""
for f in $(grep -oE '(bin|project-bin)/[A-Za-z0-9_.-]+\.(sh|js|py)|skills/[A-Za-z0-9_/-]+\.md' "$poc" | sort -u); do
  case "$f" in bin/*) [ -e "$ROOT/$f" ] || [ -e "$ROOT/project-$f" ] ;; *) [ -e "$ROOT/$f" ] ;; esac || missing="$missing $f"
done
[ -z "$missing" ] && ok "every script and skill poc-build.md cites exists" || bad "poc-build.md cites missing:$missing"
# The hand-over step runs the security check before it writes documents.
grep -q '^9\. \*\*Hand-over\*\*.*[Tt]hen the security check, before the documents.*(role-matrix .*(access-view .*build release.*Then the documents' "$poc" \
  && ok "hand-over runs the security check before the documents" || bad "hand-over step does not run the security check before the documents"

brief="$(grep 'brief that drives the app' "$ROOT/skills/dispatching.md")"
case "$brief" in
  "") bad "dispatching.md: the app-driving brief rule is gone" ;;
  *project-facts*) bad "dispatching.md orders project-facts, which does not exist" ;;
  *.mendix-port*tests/lib.js*) ok "dispatching.md names the facts to put in the brief by hand" ;;
  *) bad "dispatching.md brief rule names no facts" ;;
esac
head -8 "$ROOT/skills/review-checklists.md" | grep -q 'change-review.md' && [ -f "$ROOT/skills/change-review.md" ] \
  && ok "review-checklists.md points to change-review.md, which exists" || bad "review-checklists.md: the change-review pointer or its file is missing"

# The scan itself (#35): green on this repo; a cut path or a cut bare name is red, its upstream/ form is not.
bash "$ROOT/bin/check-dead-links.sh" >/dev/null 2>&1 && ok "check-dead-links.sh: no missing file" || bad "check-dead-links.sh is red"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
sed -n '/upstream\/process\//p' "$ROOT/skills/conversion-runbook.md" > "$T/up.md"; sed 's|upstream/||g' "$T/up.md" > "$T/cut.md"
echo 'read `architecture-views-design-note.md`' > "$T/bare.md"
[ -s "$T/up.md" ] && bash "$ROOT/bin/check-dead-links.sh" "$T/up.md" >/dev/null 2>&1 && ok "upstream/<path> passes" || bad "upstream/<path> passes"
# Bare script names, and text a script prints. A comment, a marked line and an off region are not orders.
printf 'run `build-plan-status.sh`\n' > "$T/script.md"
printf 'echo "run bin/build-plan-status.sh --html"\n' > "$T/printed.sh"
printf 'print("run verify-module.sh")\n' > "$T/printed.py"
{ printf '# was verify-module.sh\n'; printf 'echo "exec.sh is gone" # (cut in this fork)\n'
  printf '# check-dead-links: off (old projects)\n'; printf 'echo "exec.sh"\n# check-dead-links: on\n'; } > "$T/quiet.sh"
bash "$ROOT/bin/check-dead-links.sh" "$T/quiet.sh" >/dev/null 2>&1 && ok "comment, marker and off region are quiet" || bad "comment, marker or off region is red"
printf 'echo "run exec.sh"\n' >> "$T/quiet.sh"
bash "$ROOT/bin/check-dead-links.sh" "$T/quiet.sh" >/dev/null 2>&1; [ $? = 1 ] && ok "the scan resumes after the off region" || bad "the off region never ends"
printf 'run `gate-check.sh` and `bin/row.sh`\n' > "$T/good.md"
bash "$ROOT/bin/check-dead-links.sh" "$T/good.md" >/dev/null 2>&1 && ok "names that exist pass" || bad "a name that exists is red"
# A file that came back: upstream/<it>, and a marker on a line whose files are all here.
printf 'read `upstream/skills/poc-build.md`\n' > "$T/back.md"
printf '`bin/gate-check.sh` (cut in this fork)\n' > "$T/marked.md"
printf '`bin/gate-check.sh`, `exec.sh` (cut in this fork)\n' > "$T/mixed.md"
bash "$ROOT/bin/check-dead-links.sh" "$T/mixed.md" >/dev/null 2>&1 && ok "a marked line that names a removed file passes" || bad "a needed marker is red"
bash "$ROOT/bin/check-dead-links.sh" | grep -q 'skipped by its own off marker: .* in bin/doctor.sh' && ok "skipped lines are printed per file" || bad "skipped lines are not printed"
mkdir -p "$T/kit"; cp -R "$ROOT"/. "$T/kit/" 2>/dev/null; rm -rf "$T/kit/.git"
K="$T/kit/bin"; kit() { out="$(bash "$K/check-dead-links.sh" 2>&1)"; rc=$?; }
region='# check-dead-links: off (new)\necho "exec.sh"\n'; on='# check-dead-links: on\n'
printf "$region$on" > "$K/new-region.sh"; kit
[ $rc = 1 ] && case "$out" in *"bin/new-region.sh:1 off region 1, 0 listed"*) true ;; *) false ;; esac && ok "a region in an unlisted file is red" || bad "an unlisted region: rc=$rc"
rm "$K/new-region.sh"; cp "$K/gate-check.sh" "$T/gc"; printf "$region$on" >> "$K/gate-check.sh"; kit
[ $rc = 1 ] && case "$out" in *"off region 2, 1 listed"*) true ;; *) false ;; esac && ok "one region more than listed is red" || bad "an extra region: rc=$rc"
grep -v 'check-dead-links: on' "$T/gc" > "$K/gate-check.sh"; kit
[ $rc = 1 ] && case "$out" in *"never closed"*) true ;; *) false ;; esac && ok "an unclosed region is red" || bad "an unclosed region: rc=$rc"
awk '{ print } /check-dead-links: off \(/ { print "echo one more line" }' "$T/gc" > "$K/gate-check.sh"; echo 'echo one more line' >> "$K/app-report.sh"; kit
[ $rc = 0 ] && ok "more lines inside listed regions stay green" || bad "a longer region is red: $(printf '%s' "$out" | grep -v skipped | head -3)"
for f in back.md marked.md cut.md bare.md script.md printed.sh printed.py; do
  bash "$ROOT/bin/check-dead-links.sh" "$T/$f" >/dev/null 2>&1; [ $? = 1 ] && ok "$f citation is red" || bad "$f citation is red"
done

echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
