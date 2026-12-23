#!/usr/bin/env bash
# test-sync-agent-stubs.sh: sync-project.sh refreshes an agent stub only when nobody touched it.
# Ported from upstream PR #983 (cases T9 and T10 of its test-sync-past-stock.sh, their #914 and #926), on this fork's
# templates: ba-agent and architect-agent are the fillable stubs, build-agent (upstream's mdl-agent) has no stub banner.
# The history is built here: the toolkit tree under test is committed to a throwaway repo as v1, then three templates
# get a v2. On the old sync a stub with an open slot was overwritten on every run, tuned model: line included.
#
# Usage: bash tests/wave2/test-sync-agent-stubs.sh [path-to-sync-project.sh]
set -uo pipefail
SYNC0="${1:-$(cd "$(dirname "$0")/../.." && pwd)/bin/sync-project.sh}"
SRC="$(cd "$(dirname "$SYNC0")/.." && pwd)"
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/agent-stubs.XXXXXX")" && pwd -P)" || exit 2; trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n%s\n' "$1" "${2:-}"; }
TK="$WORK/tk"; mkdir "$TK"
(cd "$SRC" && tar cf - agents bin project-bin skills templates README.md ROUTING.md ROUTING-MENDIXCLI.md) | (cd "$TK" && tar xf -)
G() { git -C "$TK" -c user.email=t@t -c user.name=t "$@"; }
G init -q && G add -A && G commit -qm v1 || { echo "FIXTURE ERROR: v1 commit"; exit 2; }
cp -R "$TK/agents" "$WORK/v1"
for a in ba architect build; do printf '\n<!-- fixture v2 -->\n' >> "$TK/agents/$a-agent.md"; done
G commit -qam v2 || { echo "FIXTURE ERROR: v2 commit"; exit 2; }
proj() { mkdir -p "$WORK/$1/.claude/agents"; printf '# PROJECT.md\n' > "$WORK/$1/PROJECT.md"; P="$WORK/$1"; AD="$P/.claude/agents"; }
v1stub() { sed "s/{{PROJECT}}/${2:-$(basename "$P")}/g" "$WORK/v1/$1-agent.md"; }
sync() { OUT="$(bash "$TK/bin/sync-project.sh" "$P" 2>&1)"; }
tune() { awk '/^model:/ && !d { print "model: opus-tuned"; print "effort: high"; d=1; next } { print }'; }
now()  { sed "s/{{PROJECT}}/$(basename "$P")/g" "$TK/agents/$1-agent.md"; }

echo "S1 an unedited older stub is refreshed; edited ones are kept"
proj one
v1stub ba > "$AD/ba-agent.md"
v1stub architect | tune > "$AD/architect-agent.md"; cp "$AD/architect-agent.md" "$WORK/arch"
v1stub build | tune > "$AD/build-agent.md"; cp "$AD/build-agent.md" "$WORK/build"
sync
now ba | cmp -s - "$AD/ba-agent.md" && ok "unedited ba-agent takes the current template" || bad "ba-agent not refreshed" "$OUT"
case "$OUT" in *"Refreshed: .claude/agents/ba-agent.md (unedited stub from the toolkit of 20"*) ok "the line names the version it replaced" ;; *) bad "no dated Refreshed line" "$OUT" ;; esac
cmp -s "$AD/architect-agent.md" "$WORK/arch" && ok "a tuned model:/effort: in architect-agent survives" || bad "architect-agent OVERWRITTEN"
case "$OUT" in *"Kept: .claude/agents/architect-agent.md is a stub that is not provably an unedited"*) ok "and is reported" ;; *) bad "edited stub not reported" "$OUT" ;; esac
cmp -s "$AD/build-agent.md" "$WORK/build" && ok "a tuned build-agent survives" || bad "build-agent OVERWRITTEN"
sync; cmp -s "$AD/architect-agent.md" "$WORK/arch" && ok "a second sync still keeps it" || bad "second sync overwrote it"

echo "S2 one slot filled, the rest open: kept"
proj two; v1stub ba | awk '!d && sub(/\{\{GLOSSARY\}\}/, "claim = Schaden") { d=1 } { print }' > "$AD/ba-agent.md"; cp "$AD/ba-agent.md" "$WORK/half"
grep -q 'claim = Schaden' "$WORK/half" || { echo "FIXTURE ERROR: ba-agent has no GLOSSARY slot"; exit 2; }
sync; cmp -s "$AD/ba-agent.md" "$WORK/half" && ok "a half-filled ba-agent survives" || bad "half-filled ba-agent OVERWRITTEN"

echo "S3 CRLF copy, and a project folder renamed since install: still recognised as unedited"
proj three; v1stub ba | sed 's/$/\r/' > "$AD/ba-agent.md"; v1stub architect old-name > "$AD/architect-agent.md"; sync
now ba | cmp -s - "$AD/ba-agent.md" && ok "CRLF stub refreshed" || bad "CRLF stub not refreshed" "$OUT"
now architect | cmp -s - "$AD/architect-agent.md" && ok "stub rendered with the old folder name refreshed" || bad "renamed project not recognised" "$OUT"

echo "S4 the only open slot spans two lines"
proj four; v1stub ba | sed -E '/DOUBLE_BRACE/!s/\{\{[^}]*\}\}/filled/g' > "$AD/ba-agent.md"
printf 'Sources: {{LOCAL_SOURCES\n  one hint per line}}\n' >> "$AD/ba-agent.md"; cp "$AD/ba-agent.md" "$WORK/multi"; sync
case "$OUT" in *"Kept: .claude/agents/ba-agent.md is a stub that is not provably"*) ok "seen as a stub, not called completed" ;; *) bad "called completed" "$(printf '%s' "$OUT" | grep ba-agent)" ;; esac
cmp -s "$AD/ba-agent.md" "$WORK/multi" && ok "and not overwritten" || bad "OVERWRITTEN"

echo "S5 no git history: nothing is refreshed on a guess"
proj five; v1stub ba > "$AD/ba-agent.md"; cp "$AD/ba-agent.md" "$WORK/nohist"; mv "$TK/.git" "$WORK/git"; sync; mv "$WORK/git" "$TK/.git"
cmp -s "$AD/ba-agent.md" "$WORK/nohist" && ok "kept without history" || bad "refreshed with nothing to prove it"

echo "S6 the refuse-check in the templates finds a slot over two lines"
CMD="sed 's/{{DOUBLE_BRACE}}//g' <this file> | tr '\\n' ' ' | grep -o '{{[^{}]*}}'"
for a in ba architect; do grep -qF -- "$CMD" "$SRC/agents/$a-agent.md" && ok "$a-agent names the line-joining check" || bad "$a-agent names another check"; done
[ "$(sed 's/{{DOUBLE_BRACE}}//g' "$WORK/multi" | tr '\n' ' ' | grep -o '{{[^{}]*}}' | grep -c .)" = 1 ] && ok "it finds exactly that slot" || bad "it does not find the slot"
echo "passed $PASS, failed $FAIL"; [ "$FAIL" = 0 ]
