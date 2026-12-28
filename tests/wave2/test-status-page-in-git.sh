#!/usr/bin/env bash
# test-status-page-in-git.sh: index.html, the status page gate-check.sh writes, can be committed and read by anybody.
#   S1 no folder of the machine that wrote it is in the page (project, toolkit, home)
#   S2 every link on it opens a page that git holds; a git-ignored page and single wireframes are not linked
#   S3 a second run changes nothing; a clone under another folder name changes nothing either
#   S4 git ignores the page: said by gate-check and by sync-project, .gitignore is not edited
#   S5 a page of the project's own is still never overwritten
#
# Usage: bash tests/wave2/test-status-page-in-git.sh [path-to-bin]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; BIN="${1:-$ROOT/bin}"; BIN="$(cd "$BIN" && pwd)"
W="$(mktemp -d "${TMPDIR:-/tmp}/status-page.XXXXXX")"; trap 'rm -rf "$W"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 HOME="$W/home"; mkdir -p "$HOME"
P=0; F=0; ok() { P=$((P+1)); echo "  ok   $1"; }; bad() { F=$((F+1)); echo "  FAIL $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -12 | sed 's/^/       /'; return 0; }
R="$HOME/work/zonk"; mkdir -p "$R/analysis" "$R/architecture" "$R/design/wireframes" "$R/docs/judge-1" "$R/reports" "$R/architecture/modules"
printf '# Project\n\n**Entry mode:** requirements-driven\n' > "$R/PROJECT.md"
for f in analysis/triage.html architecture/blueprint.html "design/my page.html" design/wireframes/A.html design/wireframes/B.html docs/judge-1/report.html reports/private.html; do echo '<p>x</p>' > "$R/$f"; done
printf '/reports/private.html\n' > "$R/.gitignore"; g() { git -C "$1" -c user.email=t@t -c user.name=t "${@:2}"; }
g "$R" init -q .; g "$R" add -A; g "$R" commit -qm i
o="$(bash "$BIN/gate-check.sh" "$R" 2>&1 </dev/null)"; I="$R/index.html"
[ -s "$I" ] || { bad "no index.html was written, nothing was tested" "$o"; echo "passed $P, failed $F"; exit 1; }
hit=""; for x in "$R" "$BIN" "$(dirname "$BIN")" "$HOME" "$W" work/zonk; do grep -qF -- "$x" "$I" && hit="$hit $x"; done
[ -z "$hit" ] && ok "S1 none of 6 folder names of this machine is in the page" || bad "S1:$hit" "$(grep -nF -- "$W" "$I" | cut -c1-200)"
g "$R" add -A; g "$R" commit -qm pages; n=0; dead=""
while IFS= read -r l; do [ -n "$l" ] || continue; n=$((n+1)); f="$(printf '%s' "$l" | sed 's/%20/ /g')"; [ -n "$(g "$R" ls-files -- "$f")" ] || dead="$dead $f"; done <<EOF
$(grep -o 'href="[^"]*"' "$I" | sed 's/^href="//; s/"$//')
EOF
[ "$n" -ge 4 ] && [ -z "$dead" ] && ok "S2 $n of $n links open a page that git holds" || bad "S2 $n links, dead:$dead"
! grep -q 'private.html\|wireframes/A.html' "$I" && grep -q '2 wireframe page' "$I" && ok "S2 the git-ignored page and single wireframes are not linked; wireframes are counted" || bad "S2 list" "$(sed -n '/class="pages"/,/<.ul>/p' "$I")"
grep -q 'commit it with this gate' <<<"$o" && ok "S4 the run says to commit it" || bad "S4 commit line" "$(tail -4 <<<"$o")"
bash "$BIN/gate-check.sh" "$R" >/dev/null 2>&1 </dev/null; g "$R" add -A; g "$R" commit -qm settle >/dev/null; bash "$BIN/gate-check.sh" "$R" >/dev/null 2>&1 </dev/null
[ -z "$(g "$R" status --porcelain -- index.html)" ] && ok "S3 a run with nothing new leaves the page alone" || bad "S3" "$(g "$R" diff -- index.html | tail -8)"
C="$W/other-name"; git clone -q "$R" "$C"; bash "$BIN/gate-check.sh" "$C" >/dev/null 2>&1 </dev/null
d="$(g "$C" diff -- index.html | grep '^[-+]' | grep -v '^[-+][-+]')"; [ -z "$d" ] && ok "S3 a clone with another folder name leaves it alone too" || bad "S3 clone" "$d"
printf '/index.html\n' >> "$R/.gitignore"; g "$R" rm -q --cached index.html; cp "$R/.gitignore" "$W/gi"; echo x > "$R/architecture/new.html"
o="$(bash "$BIN/gate-check.sh" "$R" 2>&1 </dev/null)"; o2="$(bash "$BIN/sync-project.sh" --dry-run "$R" 2>&1 </dev/null)"
grep -q 'git ignores it' <<<"$o" && grep -q "Note: git ignores index.html" <<<"$o2" && cmp -s "$W/gi" "$R/.gitignore" && ok "S4 an ignored page is named by the gate and by sync, and .gitignore is not edited" || bad "S4" "$(grep -n 'index.html' <<<"$o
$o2")"
echo '<h1>Our own page</h1>' > "$I"; bash "$BIN/gate-check.sh" "$R" >/dev/null 2>&1 </dev/null; grep -q 'Our own page' "$I" && ok "S5 a page the project wrote itself is kept" || bad "S5 overwritten"

# S6: Git Bash says /c/Work/acme where a Windows program wrote C:/Work/acme or C:\Work\acme. The function itself, with those folders
o="$(sed -n '/^board_portable()/,/^}/p' "$BIN/gate-check.sh" > "$W/bp.sh"; . "$W/bp.sh"; cd() { :; }; pwd() { echo /c/Work/acme; }; PROJECT_DIR=x; TOOLKIT_DIR=/d/kit; HOME=/c/People/jo
  printf '%s\n' 'a C:/Work/acme/x.html b' 'a c:\Work\acme\x.html b' 'a /c/Work/acme b' 'a D:/kit/bin/y b' 'a C:/People/jo/z b' 'a C:/Work/acme-other/x b' | board_portable)"
w="$(printf '%s\n' 'a x.html b' 'a x.html b' 'a this project b' 'a &lt;toolkit&gt;/bin/y b' 'a ~/z b' 'a C:/Work/acme-other/x b')"
[ "$o" = "$w" ] && ok "S6 5 of 5 drive-letter forms are out, another folder's name stays" || bad "S6" "$o"
echo "passed $P, failed $F"; [ $F = 0 ]
