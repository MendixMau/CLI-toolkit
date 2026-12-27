#!/usr/bin/env bash
# test-true-reports.sh: the progress report follows the plan by itself, and a page with undrawn diagrams is named.
# The plan rows and the blueprint block below are copied from a finished trial build of this kit.
#
# Usage: bash tests/wave2/test-true-reports.sh [repo-root]   (default: the repo this file is in)
set -uo pipefail
ROOT="$(cd "${1:-$(dirname "$0")/../..}" && pwd)"
. "$ROOT/bin/lib/portable.sh"; require_py
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home" CLAUDE_CONFIG_DIR="$T/home/.claude"; mkdir -p "$HOME"
P="$T/a project"; mkdir -p "$P/architecture" "$P/scripts" "$P/bin"
printf '# Project\n\nEntry mode: requirements-driven\nBuild type: full\nToolkit: %s (Mendix CLI fork, branch ham)\n\n## Current stage\n\n**Stage 5**\n' "$ROOT" > "$P/PROJECT.md"
plan() { cat > "$P/architecture/build-plan.md" <<EOF
# Build plan

## Phase 1: Foundation

| # | Kind | Step | Produces | Depends on | Governing | State |
|---|---|---|---|---|---|---|
| 1 | BRIEF | Check the brief covers rows 2 and 3 | module brief | - | \`module-brief.md\` | $1 |
| 2 | BUILD | \`scripts/01-domain.scm\` | module roles, entities | 1 | \`mendixcli-build-loop.md\` | $1 |
| 3 | BUILD | \`scripts/02-shared.scm\` | dates, lock, audit | 2 | \`mendixcli-build-loop.md\` | $2 |
EOF
}
R="$P/architecture/progress-report.html"
refresh() { "$PY" -I "$ROOT/project-bin/progress-report.py" "$(native_path "$P")" --refresh "$@" 2>&1; }
built() { grep -oE '[0-9]+ of [0-9]+ plan rows built' "$R" 2>/dev/null | head -1; }

out="$(refresh)"; [ -z "$out" ] && [ ! -e "$R" ] && ok "no plan: no page, no word" || bad "no plan: $out"
plan built 'not built'; out="$(refresh)"
[ -z "$out" ] && [ "$(built)" = "2 of 3 plan rows built" ] && ok "refresh writes the page (2 of 3), quietly" || bad "first refresh: '$(built)' $out"
touch -t 203001010000 "$R"; cp -p "$R" "$T/was"; refresh >/dev/null
cmp -s "$R" "$T/was" && ok "nothing changed: the page is left alone" || bad "an unchanged page was rewritten"
plan built built; refresh >/dev/null
[ "$(built)" = "3 of 3 plan rows built" ] && ok "a row that closed is counted" || bad "stale: '$(built)'"
cp "$P/PROJECT.md" "$T/reg"; echo 'Progress report: off' >> "$P/PROJECT.md"; plan built 'not built'; refresh >/dev/null
[ "$(built)" = "3 of 3 plan rows built" ] && ok "Progress report: off writes nothing" || bad "off was ignored"
cp "$T/reg" "$P/PROJECT.md"; echo '<p>mine</p>' > "$R"; refresh >/dev/null
[ "$(cat "$R")" = '<p>mine</p>' ] && ok "a page somebody else wrote is not touched" || bad "overwrote a foreign page"
rm -f "$R"; rm -rf "$P/x"; mkdir "$R.d"; out="$(refresh --out "$R.d")"; rc=$?
[ "$rc" = 0 ] && [ "$(printf '%s\n' "$out" | grep -c 'page not updated')" = 1 ] && ok "a failure is one line and exit 0" || bad "failure: rc=$rc $out"
rmdir "$R.d" 2>/dev/null
# The project's own copy finds the toolkit through the Toolkit: line: the stage 0 artifacts come from its manifest.
cp "$ROOT/project-bin/progress-report.py" "$P/bin/"; printf 'x\n' > "$P/triage.md"
"$PY" -I "$P/bin/progress-report.py" "$(native_path "$P")" --out "$T/own.html" >/dev/null 2>&1
"$PY" -I "$P/bin/progress-report.py" "$(native_path "$P")" --out "$T/named.html" --toolkit "$(native_path "$ROOT")" >/dev/null 2>&1
if [ -s "$T/own.html" ] && [ "$(grep -v data-stamp "$T/own.html")" = "$(grep -v data-stamp "$T/named.html" | sed 's/named\.html/own.html/g')" ]; then ok "the Toolkit: line in PROJECT.md is read"; else bad "the project copy does not find the toolkit"; fi

# --- gate-check: a full run refreshes the page and names undrawn diagrams; a stage query writes nothing
printf '%s\n' '<h2>Wiring</h2><pre class="mermaid">flowchart LR' '  Start --&gt; Domain --&gt; Shared[Lock, dates, audit]</pre>' "<pre class='mermaid'>erDiagram" '  Profile }o--|| District : Profile_District</pre>' > "$P/architecture/blueprint.html"
plan built built; rm -f "$R"
bash "$ROOT/bin/gate-check.sh" "$P" 4 > "$T/q" 2>&1; [ ! -e "$R" ] && ok "a stage query writes no page" || bad "a stage query wrote the page"
bash "$ROOT/bin/gate-check.sh" "$P" > "$T/g" 2>&1
[ "$(built)" = "3 of 3 plan rows built" ] && ok "a full gate run writes the page" || bad "gate run: '$(built)'"
grep -q 'Diagrams: NOT DRAWN .* architecture/blueprint.html shows 2 diagram' "$T/g" && ok "2 undrawn diagrams are named" || bad "undrawn diagrams are not named"
printf '<pre class="mermaid"><svg></svg></pre>\n' > "$P/architecture/blueprint.html"
printf '<pre class="mermaid">flowchart LR</pre><script>mermaid.initialize({})</script>\n' > "$P/architecture/other.html"
bash "$ROOT/bin/gate-check.sh" "$P" > "$T/g" 2>&1; grep -q 'Diagrams:' "$T/g" && bad "a drawn page is named" || ok "drawn pages are not named"

# --- session logs: a run by hand shows their figures; an automatic refresh never does, and no row commit holds them
export GIT_CONFIG_GLOBAL="$T/gitconfig" GIT_CONFIG_NOSYSTEM=1; git config --global user.name t; git config --global user.email t@t
Q="$T/logged"; mkdir -p "$Q"; cp -R "$P/PROJECT.md" "$P/architecture" "$P/bin" "$Q/"; rm -f "$Q/architecture/"*.html
for f in row-close.sh row.sh _claims.sh _common.sh; do cp "$ROOT/project-bin/$f" "$Q/bin/"; done
P="$Q"; R="$P/architecture/progress-report.html"; plan built built
sed 's/^| 3 | BUILD | `scripts\/02-shared.scm`/| 3 | PROVE | the lock holds/; s/| built |$/| not built |/' "$P/architecture/build-plan.md" > "$T/pl"; cp "$T/pl" "$P/architecture/build-plan.md"
Qr="$(cd "$P" && pwd -P)"; L="$CLAUDE_CONFIG_DIR/projects/$(printf '%s' "$Qr" | sed 's/[^A-Za-z0-9]/-/g')"; mkdir -p "$L/plantedsession/subagents"
"$PY" -I - "$(native_path "$L")" "$(native_path "$Qr")" <<'EOF'
import json, sys, time, os
d, cwd = sys.argv[1:]; now = time.time() - 7200
ts = lambda s: time.strftime("%Y-%m-%dT%H:%M:%S.000Z", time.gmtime(now + s))
base = {"cwd": cwd, "sessionId": "plantedsession", "version": "1"}
def asst(i, s, content): return dict(base, type="assistant", uuid="u%d" % i, timestamp=ts(s), message={"id": "m%d" % i, "role": "assistant", "model": "planted-model", "content": content,
    "usage": {"input_tokens": 1234567, "output_tokens": 7654, "cache_read_input_tokens": 10, "cache_creation_input_tokens": 10}})
rows = [dict(base, type="user", uuid="u0", timestamp=ts(0), message={"role": "user", "content": "PLANTED prompt"}),
        asst(1, 60, [{"type": "tool_use", "id": "t1", "name": "Task", "input": {"description": "PLANTED errand", "prompt": "x", "subagent_type": "general-purpose"}}]),
        dict(base, type="user", uuid="u2", timestamp=ts(400), message={"role": "user", "content": [{"type": "tool_result", "tool_use_id": "t1", "content": "ok"}]}),
        asst(3, 3000, [{"type": "text", "text": "done"}])]
open(os.path.join(d, "plantedsession.jsonl"), "w").write("".join(json.dumps(r) + "\n" for r in rows))
sub = os.path.join(d, "plantedsession", "subagents")
open(os.path.join(sub, "agent-a1.jsonl"), "w").write("".join(json.dumps(dict(r, isSidechain=True, agentId="a1")) + "\n" for r in (asst(11, 70, []), asst(12, 390, []))))
json.dump({"description": "PLANTED errand", "agentType": "general-purpose", "toolUseId": "t1"}, open(os.path.join(sub, "agent-a1.meta.json"), "w"))
EOF
figures() { grep -oiE 'PLANTED|plantedsession|Your prompts|Waiting for you|active hours|estimated cost' "$@" | sort | uniq -c | tr -s ' \n' ' '; }
C="$P/.claude/progress-report-sessions.txt"
byhand() { "$PY" -I "$ROOT/project-bin/progress-report.py" "$(native_path "$P")" 2>&1; }
(cd "$P" && git init -q && git add PROJECT.md architecture bin && git commit -qm base)
out="$(byhand)"; case "$(figures "$R")" in *PLANTED*) [ -s "$C" ] && ! printf '%s' "$out" | grep -q WARNING ;; *) false ;; esac \
  && ok "by hand: the planted log is on the page; no warning while git does not track it" || bad "by hand: '$(figures "$R")' $out"
git -C "$P" add architecture/progress-report.html; out="$(byhand)"
printf '%s' "$out" | grep -q 'WARNING: git tracks this page' && ok "by hand on a tracked page: warned" || bad "no warning: $out"
rm -f "$C"; refresh >/dev/null
[ -z "$(figures "$R")" ] && [ "$(built)" = "0 of 3 plan rows built" ] && [ ! -e "$C" ] && ok "a refresh replaces it by a page without the figures and writes no session cache" || bad "refresh: '$(figures "$R")' '$(built)'"
refresh --session-log "$(native_path "$L")" >/dev/null; [ -z "$(figures "$R")" ] && ok "a refresh ignores --session-log too" || bad "refresh read a named log"
git -C "$P" add architecture; git -C "$P" commit -qm page
byhand >/dev/null; rm -f "$C"; out="$(cd "$P" && bash bin/row-close.sh 3 --note "lock holds" 2>&1)"; git -C "$P" show HEAD > "$T/show"; git -C "$P" show HEAD:architecture/progress-report.html > "$T/inhead"
[ "$(git -C "$P" log -1 --format=%s)" = "Row 3: lock holds" ] && grep -q '^+.*1 of 3 plan rows built' "$T/show" && [ -z "$(figures "$T/show" "$T/inhead")" ] && [ ! -e "$C" ] \
  && ok "row-close: the commit holds the new count and nothing of the log" || bad "row-close: $out '$(figures "$T/show")'"
echo 'Progress report: off' >> "$P/PROJECT.md"; plan built built; sed 's/^| 3 | BUILD | `scripts\/02-shared.scm`/| 3 | PROVE | the lock holds/; /^| 3 /s/| built |$/| not built |/' "$P/architecture/build-plan.md" > "$T/pl"; cp "$T/pl" "$P/architecture/build-plan.md"
byhand >/dev/null; out="$(cd "$P" && bash bin/row-close.sh 3 --note "again" 2>&1)"
[ "$(git -C "$P" log -1 --format=%s)" = "Row 3: again" ] && [ -z "$(git -C "$P" show --name-only --format= HEAD | grep progress-report)" ] && ok "a hand-made page the refresh did not replace is left out of the commit" || bad "off + by hand: $out"
# --- the figures of a replaced page are kept: the session logs may be gone by then
K="$P/.claude/progress-report-by-hand"; cp "$T/reg" "$P/PROJECT.md"; rm -f "$K"*; git -C "$P" add -A; git -C "$P" commit -qm state
rm -f "$P/.git/info/exclude"; byhand >/dev/null; cp "$R" "$T/hand"; mv "$CLAUDE_CONFIG_DIR/projects" "$T/gone"
out="$(refresh)"; cmp -s "$K.html" "$T/hand" && [ -z "$(figures "$R")" ] && [ "$(printf '%s\n' "$out" | grep -c 'is now .claude/progress-report-by-hand.html')" = 1 ] \
  && ok "a page made by hand is copied before a refresh replaces it, and one line says where" || bad "no copy: '$out'"
git -C "$P" status --porcelain --untracked-files=all | grep -q by-hand && bad "git shows the copy in a project without the ignore line" || ok "git does not see the copy in a project without the ignore line"
cp "$T/hand" "$R"; refresh >/dev/null; [ -s "$K.html" ] && [ ! -e "$K-2.html" ] && ok "the same page again: no second copy" || bad "a second copy of the same page"
{ sed '/generated-by/d' "$T/hand"; echo '<p>my note</p>'; } > "$R"; cp "$R" "$T/hand2"; out="$(refresh)"
cmp -s "$K.html" "$T/hand" && cmp -s "$K-2.html" "$T/hand2" && printf '%s' "$out" | grep -q 'by-hand-2.html' && ok "another page: a second copy, the first untouched, no generated-by comment needed" || bad "numbered copy: '$out'"
cp "$T/hand" "$R"; mv "$P/.claude" "$T/dot"; : > "$P/.claude"; out="$(refresh)"
cmp -s "$R" "$T/hand" && [ "$(printf '%s\n' "$out" | grep -c 'page not updated')" = 1 ] && ok "the copy fails: the page stays, one line" || bad "copy failed but: '$out'"
rm -f "$P/.claude"; mv "$T/dot" "$P/.claude"
cp "$T/hand2" "$R"; echo x >> "$R"; printf '!.claude/*\n' > "$P/.gitignore"; out="$(refresh)"
[ ! -e "$K-3.html" ] && printf '%s' "$out" | grep -q 'git does not ignore' && tail -1 "$R" | grep -qx x && ok "git would show the copy: none is made, the page stays" || bad "exposed copy: '$out'"
rm -f "$P/.gitignore" "$P/.git/info/exclude"; echo note > "$P/.claude/note.md"
sed '/^| 3 /s/| built |$/| not built |/' "$P/architecture/build-plan.md" > "$T/pl"; cp "$T/pl" "$P/architecture/build-plan.md"
out="$(cd "$P" && bash bin/row-close.sh 3 --note "named" .claude architecture 2>&1)"; f="$(git -C "$P" show --name-only --format= HEAD)"
[ "$(git -C "$P" log -1 --format=%s)" = "Row 3: named" ] && [ -s "$K-3.html" ] && printf '%s' "$f" | grep -q '.claude/note.md' && ! printf '%s' "$f" | grep -q by-hand && ! printf '%s' "$out" | grep -q 'row-close: WARNING' \
  && ok "row-close .claude in such a project: the copy is not in the commit" || bad "row-close .claude: $out / $f"
echo 'Progress report: off' >> "$P/PROJECT.md"; sed '/^| 3 /s/| built |$/| not built |/' "$P/architecture/build-plan.md" > "$T/pl"; cp "$T/pl" "$P/architecture/build-plan.md"; cp "$T/hand" "$R"
out="$(cd "$P" && bash bin/row-close.sh 3 --note "warned" architecture 2>&1)"
[ "$(git -C "$P" log -1 --format=%s)" = "Row 3: warned" ] && printf '%s' "$out" | grep -q 'WARNING: architecture/progress-report.html' && ok "row-close architecture with a page made by hand: warned, not refused" || bad "named folder: $out"

bash "$ROOT/bin/init-project.sh" "$T/new" >/dev/null 2>&1 </dev/null; [ -e "$T/new/.git" ] || git -C "$T/new" init -q
git -C "$T/new" check-ignore -q .claude/progress-report-sessions.txt && ok "a new project ignores the session cache" || bad "a new project would commit the session cache"
ign() { git -C "$T/new" check-ignore -q .claude/progress-report-by-hand.html && git -C "$T/new" check-ignore -q .claude/progress-report-by-hand-2.html; }
ign && ok "a new project ignores the copies" || bad "a new project would commit the copies"
grep -v by-hand "$T/new/.gitignore" > "$T/gi"; cp "$T/gi" "$T/new/.gitignore"; ign && bad "the ignore line is not what does it"
bash "$ROOT/bin/sync-project.sh" "$T/new" > "$T/s1" 2>&1; ign && [ "$(grep -c 'by-hand\*' "$T/new/.gitignore")" = 1 ] && bash "$ROOT/bin/sync-project.sh" "$T/new" > "$T/s2" 2>&1; [ "$(grep -c '^/.claude/progress-report-by-hand' "$T/new/.gitignore")" = 1 ] \
  && ok "sync adds the line once" || bad "sync: $(grep by-hand "$T/s1")"

echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
