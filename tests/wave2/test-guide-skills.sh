#!/usr/bin/env bash
# Fixture for the guide skills: the skill stubs, the checks on the routing table's `#@` lines, the brief's Skills section.
#
# Usage: bash tests/wave2/test-guide-skills.sh bin/render-routing.sh
#
# Everything runs in a scratch copy of the toolkit and scratch projects. The plan is the capture fixtures/plan-render/single-brd.
#   T1  init writes one stub per `#@stub`, no guide text, and keeps the grep ROUTING.md line
#   T2  sync of a project without stubs: stubs come; the user's text, own skill and helper files stay; a second sync
#       changes no file
#   T3  a guide that leaves the `#@stub` list: its unedited stub goes, an edited one stays and is named; CRLF is not an edit
#   T4  nothing is written or removed through a symlink: the skills folder, one skill's folder, one SKILL.md
#   T5  --check fails, and names it, on each broken directive, and on stubs over their budget
#   T6  plan-render: named guides keep their heading, always-guides are a line apart, look-alike words match no row type,
#       a row with no skill and no reason is a warning and exit 0
set -uo pipefail

SUT="${1:?usage: test-guide-skills.sh /path/to/bin/render-routing.sh}"
case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$(cd "$(dirname "$SUT")/.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; return 0; }
chk() { if [ "$1" = 0 ]; then ok "$2"; else bad "$2" "${3:-}"; fi; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/guide-skills.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT; TMP="$(cd "$TMP" && pwd)"  # macOS: TMPDIR ends in "/"
TK="$TMP/kit"; mkdir -p "$TK"
( cd "$SRC" && tar -cf - --exclude='.git' --exclude='.claude' . ) | ( cd "$TK" && tar -xf - )
TSV="$TK/bin/lib/skill-routing.tsv"
sums() { ( cd "$1" && find . -type f ! -path './.git/*' ! -name '*.bak*' | LC_ALL=C sort | while IFS= read -r f; do cksum "$f"; done ); }

echo "== T1: init =="
P="$TMP/p"; mkdir "$P"
bash "$TK/bin/init-project.sh" "$P" --no-toolchain > "$TMP/init.txt" 2>&1; chk $? "init exits 0" "$(tail -3 "$TMP/init.txt")"
grep -q 'Grep .*ROUTING.md' "$P/CLAUDE.local.md"; chk $? "CLAUDE.local.md has the grep ROUTING.md line"
want="$(grep '^#@stub' "$TSV" | cut -f2 | LC_ALL=C sort)"; have="$(ls "$P/.claude/skills" | LC_ALL=C sort)"
[ -n "$want" ] && [ "$want" = "$have" ]; chk $? "one skill per #@stub line ($(printf '%s\n' "$want" | wc -l | tr -d ' '))" "$have"
have_stubs="$have"
big="$(cd "$P/.claude/skills" && wc -w */SKILL.md | awk '$2 != "total" && $1 > 100')"
[ -z "$big" ]; chk $? "a stub is a pointer (100 words at most), not a copy" "$big"

echo "== T2: sync of a project without stubs =="
O="$TMP/old"; cp -R "$P" "$O"; rm -rf "$O/.claude/skills"
sed 's/^tools: .*/tools: Read, Bash/' "$O/.claude/agents/review-agent.md" > "$TMP/a" && cat "$TMP/a" > "$O/.claude/agents/review-agent.md"
tools="$(grep '^tools:' "$O"/.claude/agents/*.md)"
echo "OWN LINE BELOW THE BLOCK" >> "$O/CLAUDE.local.md"
mkdir -p "$O/.claude/skills/parallel-journeys" "$O/.claude/skills/team-skill"
echo "our own text" > "$O/.claude/skills/parallel-journeys/SKILL.md"; echo "team" > "$O/.claude/skills/team-skill/SKILL.md"
before="$(sums "$O")"
dry="$(bash "$TK/bin/sync-project.sh" "$O" --dry-run 2>&1)"
[ "$before" = "$(sums "$O")" ] && printf '%s' "$dry" | grep -q 'would be — Created: .claude/skills/'; chk $? "dry run names the skills and writes nothing"
out="$(bash "$TK/bin/sync-project.sh" "$O" 2>&1)"
[ "$(ls "$O/.claude/skills" | grep -v '^team-skill$' | LC_ALL=C sort)" = "$have_stubs" ]; chk $? "sync writes the same stubs init does"
tail -1 "$O/CLAUDE.local.md" | grep -q 'OWN LINE BELOW THE BLOCK'; chk $? "the user's text in CLAUDE.local.md stays"
[ "$(cat "$O/.claude/skills/parallel-journeys/SKILL.md")" = "our own text" ] && printf '%s' "$out" | grep -q 'parallel-journeys is yours'
chk $? "a project's own skill of the same name is kept and named" "$out"
[ "$(cat "$O/.claude/skills/team-skill/SKILL.md")" = team ]; chk $? "another skill of the project is untouched"
[ -n "$tools" ] && [ "$tools" = "$(grep '^tools:' "$O"/.claude/agents/*.md)" ] && ! printf '%s' "$tools" | grep -q Skill
chk $? "no helper's tools line changes, and none has Skill" "$(grep '^tools:' "$O"/.claude/agents/*.md)"
H="$TMP/hand"; cp -R "$P" "$H"   # its routing set replaced by a hand-written section, which sync does not touch
awk '/^## Baseline routing/ { print; print "- our own list"; s = 1; next } /ROUTING:END/ { s = 0; next } !s' "$P/CLAUDE.local.md" > "$H/CLAUDE.local.md"
! printf '%s' "$out" | grep -q 'does not reference the Baseline routing set' && bash "$TK/bin/sync-project.sh" "$H" 2>&1 | grep 'does not reference the Baseline routing set' > /dev/null
chk $? "sync says the routing set is missing only when it is"
one="$(sums "$O")"; bash "$TK/bin/sync-project.sh" "$O" > /dev/null 2>&1; two="$(sums "$O")"
[ "$one" = "$two" ]; chk $? "a second sync changes no file" "$(printf '%s\n%s\n' "$one" "$two" | sort | uniq -u)"

echo "== T3: a guide leaves the list =="
S="$O/.claude/skills"
echo "a note of ours" >> "$S/data-integrity-pack/SKILL.md"
awk '{ printf "%s\r\n", $0 }' "$S/microflow-preflight/SKILL.md" > "$TMP/a" && cat "$TMP/a" > "$S/microflow-preflight/SKILL.md"
awk '{ printf "%s\r\n", $0 }' "$S/empty-widget-triage/SKILL.md" > "$TMP/a" && cat "$TMP/a" > "$S/empty-widget-triage/SKILL.md"
crlf="$(cksum < "$S/empty-widget-triage/SKILL.md")"
cp "$TSV" "$TMP/tsv"; grep -v '^#@stub.*\(microflow-preflight\|data-integrity-pack\)' "$TMP/tsv" > "$TSV"
out="$(bash "$TK/bin/sync-project.sh" "$O" 2>&1)"; cp "$TMP/tsv" "$TSV"
[ ! -e "$S/microflow-preflight" ]; chk $? "its unedited stub (CRLF line ends) is removed" "$out"
grep -q 'a note of ours' "$S/data-integrity-pack/SKILL.md" && printf '%s' "$out" | grep -q 'data-integrity-pack was a toolkit guide skill and you edited it'; chk $? "its edited stub is kept and named" "$out"
[ "$crlf" = "$(cksum < "$S/empty-widget-triage/SKILL.md")" ]; chk $? "CRLF alone is no reason to rewrite"

echo "== T4: symlinked skills folder =="
L="$TMP/link"; cp -R "$P" "$L"; rm -rf "$L/.claude/skills"; mkdir "$TMP/shared"
if ln -s "$TMP/shared" "$L/.claude/skills" 2>/dev/null && [ -L "$L/.claude/skills" ]; then
  out="$(bash "$TK/bin/sync-project.sh" "$L" 2>&1)"
  [ -z "$(ls -A "$TMP/shared")" ] && printf '%s' "$out" | grep -q 'skills is a symlink'; chk $? "nothing written through the link, and it says so"
  L2="$TMP/link2"; cp -R "$P" "$L2"; S="$L2/.claude/skills"
  mv "$S/workflow-structure-rules" "$TMP/shared/dir"; ln -s "$TMP/shared/dir" "$S/workflow-structure-rules"
  mv "$S/microflow-preflight/SKILL.md" "$TMP/shared/file.md"; ln -s "$TMP/shared/file.md" "$S/microflow-preflight/SKILL.md"
  one="$(sums "$TMP/shared")"
  cp "$TSV" "$TMP/tsv"; grep -v '^#@stub.*\(microflow-preflight\|workflow-structure-rules\)' "$TMP/tsv" > "$TSV"
  bash "$TK/bin/sync-project.sh" "$L2" > /dev/null 2>&1; cp "$TMP/tsv" "$TSV"
  [ "$one" = "$(sums "$TMP/shared")" ] && [ -L "$S/workflow-structure-rules" ] && [ -L "$S/microflow-preflight/SKILL.md" ]; chk $? "a linked skill folder and a linked SKILL.md are not removed"
  sed 's/^\(#@short.microflow-preflight.\)/\1Changed. /; s/^\(#@short.workflow-structure-rules.\)/\1Changed. /' "$TMP/tsv" > "$TSV"
  out="$(bash "$TK/bin/sync-project.sh" "$L2" 2>&1)"; ! cmp -s "$TSV" "$TMP/tsv"; ch=$?; cp "$TMP/tsv" "$TSV"
  [ "$ch" = 0 ] && [ "$one" = "$(sums "$TMP/shared")" ] && [ "$(printf '%s\n' "$out" | grep -c 'is a link to a skill of your own')" = 2 ]; chk $? "nor rewritten when the trigger changes; both are named" "$out"
else echo "  NOT RUN: no symlinks here (Git Bash)"; fi

echo "== T5: --check =="
RR="$TK/bin/render-routing.sh"
out="$(bash "$RR" --check 2>&1)"; rc=$?
[ "$rc" = 0 ] && printf '%s' "$out" | grep -q "Skill stubs: $(printf '%s\n' "$have_stubs" | wc -l | tr -d ' '), "; chk $? "green on the real table" "$out"
red() { # red <label> <text to find>
  local o r; o="$(bash "$RR" --check 2>&1)"; r=$?
  [ "$r" = 2 ] && printf '%s' "$o" | grep -q "$2"; chk $? "$1" "rc=$r $o"
}
printf '#@short\tno-such-guide\tsome trigger\n' >> "$TSV"; red "a directive for no guide" 'no-such-guide (no on-demand row'; cp "$TMP/tsv" "$TSV"
printf '#@row\tprobe\tx\tmicroflow-preflight§No Such Heading\n' >> "$TSV"; red "a #@row heading that is not there" 'has no heading starting "No Such Heading"'; cp "$TMP/tsv" "$TSV"
MXTK_STUB_BUDGET_CHARS=200 red "stubs over their budget" 'skill stubs take'
probe() { printf "$1" >> "$TSV"; red "$2" "$3"; cp "$TMP/tsv" "$TSV"; }   # one bad line at the end of the table
probe '#@row\tprobe\ta(b\tmicroflow-preflight\n' "a #@row regex that does not compile" '#@row probe: the regex does not compile'
probe '#@row\tprobe\tmicroflow-preflight\n' "a #@row line of 3 fields" '#@row probe'
probe '#@row\tprobe\tx\ty\tmicroflow-preflight\n' "a #@row line of 5 fields" '#@row probe'
probe '#@short\tmicroflow-preflight\tanother trigger\n' "a second #@short for one guide" 'microflow-preflight (twice)'
probe '#@short\tload-test\tsome trigger\n' "a #@short nothing uses" 'load-test (no #@stub line'

echo "== T6: the brief's Skills section =="
B="$TMP/plan"; mkdir -p "$B/analysis/idea/knowledge-base/brd"; FX="$HERE/fixtures/plan-render/single-brd"
cp -R "$FX/architecture" "$FX/docs" "$B/"; cp "$FX"/brd/*.brd.json "$B/analysis/idea/knowledge-base/brd/"
out="$(bash "$TK/bin/plan-render.sh" "$B" 2>&1)"; rc=$?
[ "$rc" = 0 ] && printf '%s' "$out" | grep -q 'WARN: 1 of 20 BUILD/FIX rows have no Skills and no reason' && printf '%s' "$out" | grep -q 'row 20b'
chk $? "the one row without a skill is a warning, exit 0" "$out"
c="$(grep -l '^## Skills' "$B"/docs/briefs/*.md | wc -l | tr -d ' ')"; [ "$c" = 20 ]; chk $? "20 of 20 briefs have a Skills section" "$c"
skl() { sed -n '/^## Skills/,/^## [^S]/p' "$B/docs/briefs/$1.md"; }
line="$(skl 03 | grep '^Always yours, by your role file: ')"
printf '%s' "$line" | grep -q 'security-is-not-a-later-script' && ! skl 03 | grep 'Over the limit' | grep -q 'security-is-not'
chk $? "an entity row naming an always-guide has it on the Always yours line, never as overflow" "$(skl 03)"
skl 06 | grep -q 'microflow-preflight.md` § Tier first (the plan row names it)'; chk $? "a guide the row names keeps its heading" "$(skl 06)"
bash "$TK/bin/plan-render.sh" "$B" --check > /dev/null 2>&1; chk $? "--check is up to date after the render"

# the same plan with row 20b's step and Skills cell changed: look-alike words, a list cell, a reason, the row's own heading
cell() { # cell <step> <skills>
  awk -v s="$1" -v k="$2" 'BEGIN { FS = OFS = "|" } $2 == " 20b " { $4 = " " s " "; $5 = " x "; $7 = " " k " " } { print }' "$FX/architecture/build-plan.md" > "$B/architecture/build-plan.md"
  out="$(bash "$TK/bin/plan-render.sh" "$B" 2>&1)"
}
cell 'the rest of the filters, BatchNumber, Email and Phone attributes' '—'
skl 20b | grep -q 'no row type asks for one'; chk $? "rest / BatchNumber / Email attributes are no row type" "$(skl 20b)"
cell 'REST call, nightly job, send an e-mail' '—'
[ "$(skl 20b | grep -c '(row type: ')" = 3 ] && printf '%s' "$out" | grep -q 'row 20b'; chk $? "REST, nightly job and send an e-mail are" "$(skl 20b)"
cell 'page Ticket_Edit with a save button, ACT_Ticket_Save' '—'
skl 20b | sed '/^Over the limit/,$d' | grep -q 'learned-microflow-patterns.md' && skl 20b | grep 'Over the limit' | grep -q 'learned-page-patterns.md'
chk $? "a page row with an ACT_ flow gets the microflow guide within the limit" "$(skl 20b)"
cell 'x' '- microflow-preflight'
skl 20b | grep -q 'microflow-preflight.md`.*the plan row names it' && ! printf '%s' "$out" | grep -q 'row 20b'; chk $? "a \"- name\" cell names a guide" "$(skl 20b)"
cell 'x' '`microflow-preflight` § Own heading'
skl 20b | grep -q 'microflow-preflight.md` § Own heading'; chk $? "the row's own heading wins" "$(skl 20b)"
cell 'REST call' 'none: one label'
skl 20b | grep -q 'None, says the plan row: one label' && ! printf '%s' "$out" | grep -q 'row 20b'; chk $? "a reason is accepted" "$(skl 20b)"

echo; echo "test-guide-skills: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
