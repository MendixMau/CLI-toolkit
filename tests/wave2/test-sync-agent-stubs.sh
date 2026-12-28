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
echo "S7 a project made by init: its filled agent files follow the toolkit while nobody edits them"
# Before: init filled the slots, sync called every filled file "completed", and it stayed at the first day's version.
G checkout -q HEAD~1; P="$WORK/seven"; mkdir -p "$P"; AD="$P/.claude/agents"
bash "$TK/bin/init-project.sh" "$P" --no-toolchain >/dev/null 2>&1 </dev/null; cp -R "$P" "$WORK/eight"
[ "$(grep -c . "$AD/.toolkit-owned" 2>/dev/null)" = 8 ] && ok "init records all 8 agent files" || bad "init recorded $(grep -c . "$AD/.toolkit-owned" 2>/dev/null) of 8"
G checkout -q -; tune < "$AD/architect-agent.md" > "$WORK/arch7"; cp "$WORK/arch7" "$AD/architect-agent.md"
sync
for a in build ba; do grep -q 'fixture v2' "$AD/$a-agent.md" && ok "untouched $a-agent takes the current template" || bad "$a-agent stayed at the old template" "$(grep "$a-agent" <<<"$OUT")"; done
grep -qE '\{\{(PROJECT|GLOSSARY|BRD_PATH)' "$AD/ba-agent.md" && bad "ba-agent came back with open slots" || ok "and it is still filled"
cmp -s "$AD/architect-agent.md" "$WORK/arch7" && ok "an edited one is kept" || bad "architect-agent OVERWRITTEN"
case "$OUT" in *"Kept: .claude/agents/architect-agent.md is completed"*) ok "and reported" ;; *) bad "edited one not reported" "$OUT" ;; esac
sync; case "$OUT" in *"Refreshed: .claude/agents/"*) bad "a second sync refreshes again" "$OUT" ;; *) ok "a second sync has nothing to do" ;; esac

echo "S8 a project made before the record existed: the toolkit's own history proves the file unedited"
P="$WORK/eight"; AD="$P/.claude/agents"; rm -f "$AD/.toolkit-owned"; printf 'our own rule\n' >> "$AD/build-agent.md"; cp "$AD/build-agent.md" "$WORK/b8"; rm -f "$AD/judge-agent.md"
# Same number of lines as the template, one word different, so only the comparison of the bytes can tell.
awk '/^model:/ && !d { print "model: opus-tuned"; d=1; next } { print }' "$AD/architect-agent.md" > "$WORK/a8"; cp "$WORK/a8" "$AD/architect-agent.md"
sed 's/ the / THE /' "$AD/gate-agent.md" > "$WORK/g8"; cp "$WORK/g8" "$AD/gate-agent.md"
cp -R "$P" "$WORK/cut"
B="$(cksum "$AD/ba-agent.md")"
OUT="$(bash "$TK/bin/sync-project.sh" "$P" --dry-run 2>&1)"
[ "$B" = "$(cksum "$AD/ba-agent.md")" ] && [ ! -e "$AD/.toolkit-owned" ] && ok "--dry-run writes nothing" || bad "--dry-run wrote"
sync
grep -q 'fixture v2' "$AD/ba-agent.md" && ok "untouched ba-agent refreshed" || bad "ba-agent not refreshed" "$(grep agents/ <<<"$OUT")"
cmp -s "$AD/build-agent.md" "$WORK/b8" && ok "an edited one is kept" || bad "build-agent OVERWRITTEN"
cmp -s "$AD/architect-agent.md" "$WORK/a8" && ok "one with only another model: line is kept" || bad "architect-agent with its own model: OVERWRITTEN"
cmp -s "$AD/gate-agent.md" "$WORK/g8" && ok "one with only a word changed is kept" || bad "gate-agent with a changed word OVERWRITTEN"
case "$OUT" in *"no full git history"*) bad "history called missing in a full clone" "$OUT" ;; *) ok "a full clone does not blame its history" ;; esac
[ -f "$AD/judge-agent.md" ] && ! grep -q '{{PROJECT}}' "$AD/judge-agent.md" && ok "a missing agent file comes back filled" || bad "judge-agent missing or raw"
echo "S9 a toolkit without its history says so, and keeps the file"
for k in zip shallow; do
  rm -rf "$WORK/$k"; if [ "$k" = zip ]; then cp -R "$TK" "$WORK/zip"; rm -rf "$WORK/zip/.git"; else git clone -q --depth 1 "file://$TK" "$WORK/shallow"; fi
  P="$WORK/p-$k"; cp -R "$WORK/cut" "$P"; AD="$P/.claude/agents"; B="$(cksum < "$AD/ba-agent.md")"
  sed "s#$TK/#$WORK/$k/#g" "$P/CLAUDE.local.md" > "$WORK/cl"; cp "$WORK/cl" "$P/CLAUDE.local.md"
  OUT="$(bash "$WORK/$k/bin/sync-project.sh" "$P" 2>&1)"
  [ "$B" = "$(cksum < "$AD/ba-agent.md")" ] && ok "$k: kept" || bad "$k: ba-agent changed without proof"
  case "$OUT" in *"ba-agent.md is completed"*"no full git history"*) ok "$k: and says why" ;; *) bad "$k: no word about the history" "$(grep agents/ <<<"$OUT")" ;; esac
done

echo "S10 a folder name with # and & (project and toolkit)"
P="$WORK/new R#D & co"; mkdir -p "$P"; AD="$P/.claude/agents"; TK2="$WORK/kit #1 & more"; cp -R "$TK" "$TK2"
git -C "$TK2" checkout -q HEAD~1; bash "$TK2/bin/init-project.sh" "$P" --no-toolchain > "$WORK/i10" 2>&1 </dev/null; I=$?
[ "$I" = 0 ] && grep -qF 'R#D & co' "$AD/ba-agent.md" && ! grep -q '{{PROJECT}}' "$AD"/*.md && ok "init fills the name as it is" || bad "init rc=$I" "$(tail -5 "$WORK/i10")"
for rec in with without; do
  [ "$rec" = with ] && cp -R "$P" "$WORK/keep10" || { rm -rf "$P"; cp -R "$WORK/keep10" "$P"; rm -f "$AD/.toolkit-owned"; }
  git -C "$TK2" checkout -q -f master 2>/dev/null || git -C "$TK2" checkout -q -f main
  OUT="$(bash "$TK2/bin/sync-project.sh" "$P" 2>&1)"
  grep -q 'fixture v2' "$AD/ba-agent.md" && grep -qF 'R#D & co' "$AD/ba-agent.md" && ok "sync $rec a record refreshes it" || bad "sync $rec a record" "$(tail -8 <<<"$OUT")"
done
echo "passed $PASS, failed $FAIL"; [ "$FAIL" = 0 ]
