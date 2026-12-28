#!/usr/bin/env bash
# Usage: bash tests/wave2/test-teamserver-recovery.sh [toolkit-root]
# Runs the git blocks of skills/platform-link.md §3 (ts-recover) and skills/teamserver-alignment.md §5 (restore-model) AS PRINTED, only
# the first `M=` line and the restore arguments filled in, on throwaway repositories: model at the root and under app/. Offline, ~20 s.
# What must hold: no work is lost without a STOP, and a push is always a fast-forward (the bare repository refuses anything else).
# Not covered: a real Team Server, bin/mendix-merge.sh on a real model (test-mendix-merge.sh has that).
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"; TK="$(cd "$TK" && pwd)"
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/ts recovery.XXXXXX")" && pwd -P)"; trap 'rm -rf "$WORK"' EXIT  # a space in the path on purpose
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1 GIT_EDITOR=true
git config --global user.name t; git config --global user.email t@example.com; git config --global init.defaultBranch main; git config --global core.autocrlf false
PASS=0; FAIL=0
t() { if eval "$2"; then PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; else FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; printf '%s\n' "$out" | tail -15 | sed 's/^/         /'; fi; }
block() { awk -v k="$2" '/^```/ { if (on) exit; next } index($0, k) == 1 { on = 1 } on' "$TK/skills/$1"; }
block platform-link.md '# ts-recover, block 1' > "$WORK/b1"; block platform-link.md '# ts-recover, block 2' > "$WORK/b2"
block teamserver-alignment.md '# restore-model' > "$WORK/b3"
out=""; for b in b1 b2 b3; do t "the block $b is in the guide, closed" '[ "$(tail -1 "$WORK/$b")" = BLOCK ]'; done
run() { sed -e "s|^M=\\.\$|M=$2|" -e "s|^B= .*|B=${3:-}|" "$WORK/$1" > "$WORK/run.sh"; out="$(cd "$P" && bash "$WORK/run.sh" 2>&1)"; rc=$?; }
restore() { sed "s|-- <commit> App.mpr mprcontents|-- $*|" "$WORK/b3" > "$WORK/run.sh"; out="$(cd "$P" && bash "$WORK/run.sh" 2>&1)"; rc=$?; }
g() { git -C "$P" "$@"; }
put() { mkdir -p "$(dirname "$1")"; printf '%s\n' "$2" > "$1"; }
seed() {  # seed <M>: a project, pushed once to Team Server by the guide's adoption, and a colleague's clone of it
  M=$1; rm -rf "$WORK/r"; mkdir -p "$WORK/r"; P="$WORK/r/proj"; TS="$WORK/r/ts.git"; C="$WORK/r/col"; D="$P/$M"
  git init -q --bare "$TS"; git -C "$TS" config receive.denyNonFastForwards true
  git init -q "$C.0"; put "$C.0/App.mpr" template; git -C "$C.0" add App.mpr; git -C "$C.0" commit -qm "Initial app upload."; git -C "$C.0" push -q "$TS" main 2>/dev/null
  git init -q "$P"; put "$D/App.mpr" "index 1"; for u in a b c; do put "$D/mprcontents/$u.mxunit" "unit $u"; done
  for f in javasource/J.java theme/web/main.scss widgets/W.mpk themesource/T.scss; do put "$D/$f" "base
1
2
3
4
5
6
7
8
end"; done
  put "$P/docs/progress/GATE-LOG.tsv" x; put "$P/scripts/01.scm" row; put "$P/.gitignore" ".mendix-cache/"
  g add -A; g commit -qm "project"; g remote add teamserver "$TS"; g fetch -q teamserver
  if [ "$M" = . ]; then TREE=$(g rev-parse 'main^{tree}'); H=$(g rev-parse main); else g subtree split -q --prefix=app -b ts-export >/dev/null 2>&1; H=$(g rev-parse ts-export); TREE=$(g rev-parse 'ts-export^{tree}'); fi
  N=$(g commit-tree "$TREE" -p "$H" -p "$(g rev-parse teamserver/main)" -m "Adopt model"); g push -q teamserver "$N:refs/heads/main" 2>/dev/null
  if [ "$M" != . ]; then g branch -f ts-export "$N"; fi
  git clone -q "$TS" "$C"; }
theirs() { ( cd "$C" && put App.mpr "index 2 theirs" && put mprcontents/new.mxunit "unit new" && git rm -q mprcontents/b.mxunit && put mprcontents/a.mxunit "unit a theirs" \
  && put widgets/W.mpk "widget 2" && put themesource/T.scss "their style" && put modules/x.mxmodule "module" && put theme/web/main.scss "$(sed 's/^base/their first line/' theme/web/main.scss)" \
  && git add -A && git commit -qm "colleague" && git push -q origin main 2>/dev/null ); }
mine() { put "$D/javasource/J.java" "my java"; put "$D/theme/web/main.scss" "$(sed 's/^end/my last line/' "$D/theme/web/main.scss")"; put "$P/docs/note.md" mine; g add -A; g commit -qm "mine, outside the model"; }
all_in() { # the colleague's seven changes and mine, in the project
  [ "$(cat "$D/App.mpr")" = "index 2 theirs" ] && [ -f "$D/mprcontents/new.mxunit" ] && [ ! -e "$D/mprcontents/b.mxunit" ] && [ "$(cat "$D/mprcontents/a.mxunit")" = "unit a theirs" ] \
  && [ "$(cat "$D/widgets/W.mpk")" = "widget 2" ] && [ "$(cat "$D/themesource/T.scss")" = "their style" ] && [ "$(cat "$D/modules/x.mxmodule")" = module ] \
  && grep -q "their first line" "$D/theme/web/main.scss" && { [ "${1:-}" = theirs ] || { grep -q "my last line" "$D/theme/web/main.scss" && [ "$(cat "$D/javasource/J.java")" = "my java" ] && [ "$(cat "$P/docs/note.md")" = mine ]; }; }; }
same_ts() { [ "$(git -C "$TS" rev-parse 'main^{tree}')" = "$(if [ "$M" = . ]; then g rev-parse 'main^{tree}'; else g rev-parse "main:$M"; fi)" ]; }
untouched() { [ "$(g rev-parse main)" = "$1" ] && [ "$(git -C "$TS" rev-parse main)" = "$2" ]; }
clean() { local w; for w in merge base theirs; do [ ! -e "$P-ts/$w" ] || g worktree remove "$P-ts/$w" || return 1; done; rmdir "$P-ts" && g branch -qD ts-recover ts-before; }

for lay in . app; do
  echo "[$lay]"
  seed $lay; theirs; mine; H0=$(g rev-parse main); T0=$(git -C "$TS" rev-parse main)
  run b1 $lay; t "R1 colleague in and outside the model, mine committed and unpushed: merged beside the project" '[ $rc = 0 ] && grep -q "^MERGED" <<<"$out" && untouched $H0 $T0 && [ -z "$(g status --porcelain)" ]'
  t "R1 the file that both changed is named, no other" '[ "$(grep -c "^BOTH CHANGED" <<<"$out")" = 1 ] && grep -q "BOTH CHANGED.*main.scss" <<<"$out"'
  put "$P/docs/progress/GATE-LOG.tsv" "x
gate row"
  run b2 $lay; t "R1 pushed as a fast-forward; both sides' work is in the project" '[ $rc = 0 ] && all_in && same_ts && g merge-base --is-ancestor $H0 main && git -C "$TS" merge-base --is-ancestor $T0 main'
  t "R1 the gate row that step 2 wrote is still there" 'grep -q "gate row" "$P/docs/progress/GATE-LOG.tsv"'
  g commit -qam gate; clean; t "R1 cleaned up" '[ ! -e "$P-ts" ]'
  # the next round starts from the state that the first one made
  ( cd "$C" && git pull -q --ff-only 2>/dev/null; put App.mpr "index 3 theirs"; put mprcontents/d.mxunit d; git add -A; git commit -qm again; git push -q origin main 2>/dev/null )
  run b1 $lay; r1=$rc; run b2 $lay; t "R2 a second round, the colleague changed the model again: no false conflict" '[ $r1 = 0 ] && [ $rc = 0 ] && [ "$(cat "$D/App.mpr")" = "index 3 theirs" ] && [ -f "$D/mprcontents/d.mxunit" ] && same_ts'
  b=$(g rev-parse ts-before); g reset -q --keep ts-before; t "R2 back: reset --keep ts-before gives the old project" '[ "$(cat "$D/App.mpr")" = "index 2 theirs" ] && [ "$(g rev-parse main)" = $b ]'

  seed $lay; theirs; run b1 $lay; r1=$rc; run b2 $lay; t "R3 nothing of mine: theirs comes in whole" '[ $r1 = 0 ] && [ $rc = 0 ] && all_in theirs && same_ts'
  seed $lay; g rm -rq docs; mine; g rm -rq docs; g commit -qm nodocs; run b1 $lay; r1=$rc; put "$P/docs/progress/GATE-LOG.tsv" first; run b2 $lay; t "R4 nothing of theirs, and a first GATE-LOG not yet in git: my work is pushed" '[ $r1 = 0 ] && [ $rc = 0 ] && same_ts && [ "$(cat "$D/javasource/J.java")" = "my java" ]'

  seed $lay; theirs; mine; H0=$(g rev-parse main); T0=$(git -C "$TS" rev-parse main)
  echo dirty >> "$D/App.mpr"; run b1 $lay; t "S1 uncommitted model work: STOP, still there" '[ $rc != 0 ] && grep -q "STOP: there is uncommitted" <<<"$out" && grep -q dirty "$D/App.mpr" && untouched $H0 $T0 && [ ! -e "$P-ts" ]'; g checkout -q -- .
  put "$P/new.txt" u; run b1 $lay; t "S2 an untracked file: STOP" '[ $rc != 0 ] && [ -f "$P/new.txt" ] && [ ! -e "$P-ts" ]'; rm "$P/new.txt"
  if [ $lay = . ]; then wrong=app; else wrong=.; fi
  for w in $wrong nosuch; do run b1 $w; t "S3 wrong folder name '$w': STOP before anything" '[ $rc != 0 ] && grep -q "^STOP: " <<<"$out" && untouched $H0 $T0 && [ ! -e "$P-ts" ] && [ -z "$(g status --porcelain)" ] && ! g rev-parse -q --verify ts-before >/dev/null'; done
  run b1 $lay; run b1 $lay; t "S4 run twice: STOP, names the earlier run" '[ $rc != 0 ] && grep -q "earlier run" <<<"$out"'
  run b2 $wrong; t "S5 wrong folder in block 2: STOP, nothing pushed" '[ $rc != 0 ] && untouched $H0 $T0'
  put "$D/theme/web/late.scss" late; g add -A; g commit -qm "late work in the model folder"; H1=$(g rev-parse main)
  run b2 $lay; t "S6 I committed in the model folder after block 1: STOP, nothing pushed" '[ $rc != 0 ] && grep -q "^STOP: main has" <<<"$out" && untouched $H1 $T0'
  clean; run b1 $lay; r1=$rc
  ( cd "$C" && put widgets/W2.mpk late && git add -A && git commit -qm late && git push -q origin main 2>/dev/null ); T1=$(git -C "$TS" rev-parse main)
  run b2 $lay; t "S7 the colleague pushed after block 1: refused, STOP, both sides whole" '[ $r1 = 0 ] && [ $rc != 0 ] && grep -q "^STOP: refused" <<<"$out" && untouched $H1 $T1'
  clean; run b1 $lay; r1=$rc; run b2 $lay; t "S7 started again: all of it is in" '[ $r1 = 0 ] && [ $rc = 0 ] && all_in && [ -f "$D/widgets/W2.mpk" ] && [ -f "$D/theme/web/late.scss" ] && same_ts'

  seed $lay; theirs; put "$D/themesource/T.scss" "my style"; g commit -qam x; H0=$(g rev-parse main); T0=$(git -C "$TS" rev-parse main)
  run b1 $lay; t "C1 the same style file on both sides: STOP, a conflict beside the project" '[ $rc != 0 ] && grep -q "^STOP: conflicts" <<<"$out" && untouched $H0 $T0'
  run b2 $lay; t "C1 block 2 refuses the unfinished merge" '[ $rc != 0 ] && grep -q "^STOP: " <<<"$out" && untouched $H0 $T0'
  put "$P-ts/merge/themesource/T.scss" "their style and my style"; git -C "$P-ts/merge" add themesource; git -C "$P-ts/merge" commit -qm solved; run b2 $lay
  t "C1 solved and committed: both are in" '[ $rc = 0 ] && grep -q "their style and my" "$D/themesource/T.scss" && [ -f "$D/modules/x.mxmodule" ] && same_ts'

  seed $lay; theirs; put "$D/App.mpr" "index 2 mine"; put "$D/mprcontents/c.mxunit" "unit c mine"; put "$D/mprcontents/m.mxunit" m; g add -A; g commit -qm "my model work"; H0=$(g rev-parse main); T0=$(git -C "$TS" rev-parse main)
  run b1 $lay; X="$P-ts/merge"; t "M1 both changed the model: STOP; my model stands ready whole, with base and theirs beside it" '[ $rc != 0 ] && grep -q "^STOP: both sides changed the model" <<<"$out" && untouched $H0 $T0 && [ "$(cat "$X/App.mpr" "$X/mprcontents/c.mxunit" "$X/mprcontents/b.mxunit")" = "index 2 mine
unit c mine
unit b" ] && [ ! -e "$X/mprcontents/new.mxunit" ] && [ "$(cat "$P-ts/base/App.mpr")" = "index 1" ] && [ "$(cat "$P-ts/theirs/App.mpr")" = "index 2 theirs" ]'
  run b2 $lay; t "M1 block 2 refuses it" '[ $rc != 0 ] && untouched $H0 $T0'
  git -C "$X" commit -qm "looks finished"; run b2 $lay; t "M2 a plain commit without the model merge: STOP, nothing pushed" '[ $rc != 0 ] && grep -q "STOP: the model is not merged" <<<"$out" && untouched $H0 $T0'
  git -C "$X" add -A; git -C "$X" commit -qm "marker too"; run b2 $lay; t "M2 the marker committed: STOP" '[ $rc != 0 ] && untouched $H0 $T0'
  git -C "$X" rm -q MODEL-NOT-MERGED; git -C "$X" commit -qm "marker away"; run b2 $lay; t "M2 committed and removed again: STOP, it never leaves" '[ $rc != 0 ] && grep -q "is in a commit" <<<"$out" && untouched $H0 $T0'
  clean; run b1 $lay; rm -f "$X/MODEL-NOT-MERGED"  # what step 2 does after a real merge
  put "$X/App.mpr" "index merged"; put "$X/mprcontents/new.mxunit" "unit new"; put "$X/.mendix-cache/f" cache; git -C "$X" add -- '*.mpr' mprcontents; git -C "$X" commit -qm merged; put "$X/mprcontents/forgot.mxunit" u; run b2 $lay
  t "M1 a unit that was not added: STOP" '[ $rc != 0 ] && grep -q "not committed: ?? mprcontents/forgot" <<<"$out" && untouched $H0 $T0'; rm "$X/mprcontents/forgot.mxunit"; run b2 $lay
  t "M1 after the model merge: my unit, theirs, and their files outside the model are in" '[ $rc = 0 ] && [ "$(cat "$D/App.mpr")" = "index merged" ] && [ -f "$D/mprcontents/m.mxunit" ] && [ -f "$D/mprcontents/new.mxunit" ] && [ -f "$D/modules/x.mxmodule" ] && [ "$(cat "$D/widgets/W.mpk")" = "widget 2" ] && same_ts'

  seed $lay; put "$D/App.mpr" "index 2 x"; put "$D/mprcontents/x.mxunit" x; g add -A; g commit -qm "page x"; run b1 $lay; run b2 $lay; clean
  ( cd "$C" && git pull -q --ff-only 2>/dev/null; put App.mpr "index 1"; git rm -q mprcontents/x.mxunit; git add -A; git commit -qm "page x removed"; git push -q origin main 2>/dev/null )
  put "$D/javasource/J.java" "my java"; g commit -qam java; H0=$(g rev-parse main); T0=$(git -C "$TS" rev-parse main)
  run b1 $lay; if [ $lay = app ]; then t "U1 the colleague undid what I had pushed: STOP, both commits named" '[ $rc != 0 ] && grep -q "^STOP: one side went back" <<<"$out" && grep -q "page x removed" <<<"$out" && untouched $H0 $T0 && [ ! -e "$P-ts" ]'
    run b1 app HEAD~1; t "U1 another commit as B: STOP" '[ $rc != 0 ] && grep -q "STOP: B " <<<"$out"'; run b1 app "$(git -C "$TS" rev-parse main~1)"; fi
  r1=$rc; run b2 $lay; t "U2 the removal stays, my Java is in" '[ $r1 = 0 ] && [ $rc = 0 ] && [ ! -e "$D/mprcontents/x.mxunit" ] && [ "$(cat "$D/App.mpr")" = "index 1" ] && [ "$(cat "$D/javasource/J.java")" = "my java" ] && same_ts'
  clean; for b in ts-before ts-recover; do g branch $b main~1; run b1 $lay; t "S9 a branch $b is there: STOP with what to do, the branch stays" '[ $rc != 0 ] && grep -q "^STOP: the branch $b exists" <<<"$out" && g show-ref -q --verify refs/heads/$b && [ ! -e "$P-ts" ]'; g branch -qD $b; done

  seed $lay; if [ $lay = . ]; then A="App.mpr mprcontents"; else A="app/App.mpr app/mprcontents"; fi; good=$(g rev-parse main)
  put "$D/App.mpr" broken; put "$D/mprcontents/z.mxunit" z; g rm -q --cached "$D/mprcontents/a.mxunit"; rm "$D/mprcontents/a.mxunit"; g add -A; g commit -qm bad; bad=$(g rev-parse main)
  echo mywork >> "$D/App.mpr"; restore $good $A; t "B1 restore with uncommitted work: STOP, still there" '[ $rc != 0 ] && grep -q mywork "$D/App.mpr"'; g checkout -q -- .
  put "$D/mprcontents/u.mxunit" u; restore $good $A; t "B2 restore with an untracked unit: STOP" '[ $rc != 0 ] && [ -f "$D/mprcontents/u.mxunit" ]'; rm "$D/mprcontents/u.mxunit"
  restore $good ${A%mprcontents}mprcontent; t "B3 restore with a wrong folder name: STOP, nothing changed" '[ $rc != 0 ] && [ -z "$(g status --porcelain)" ] && [ "$(g rev-parse --abbrev-ref HEAD)" = main ]'
  g rm -q --cached "$D/mprcontents/c.mxunit"; echo c.mxunit >> "$P/.gitignore"; g commit -qam "c is ignored now"; bad=$(g rev-parse main); put "$D/mprcontents/c.mxunit" "only here"
  restore $good $A; t "B5 an ignored file that the old commit has: STOP, named, still there" '[ $rc != 0 ] && grep -q "STOP: git ignores.*c.mxunit" <<<"$out" && [ "$(cat "$D/mprcontents/c.mxunit")" = "only here" ]'; rm "$D/mprcontents/c.mxunit"
  restore $good $A; t "B4 restore: the model is that commit's, whole; main keeps the later work" '[ $rc = 0 ] && [ -z "$(g diff --cached --name-only $good -- $A)" ] && [ ! -e "$D/mprcontents/z.mxunit" ] && [ -f "$D/mprcontents/a.mxunit" ] && [ "$(g rev-parse main)" = $bad ]'
done
seed .; g checkout -q --orphan other; g commit -qm unrelated; g branch -M main; run b1 .; t "S8 no shared history (.): STOP, adopt first" '[ $rc != 0 ] && grep -q "no shared history" <<<"$out"'
seed app; put "$D/App.mpr" z; g add -A; g checkout -q --orphan other; g commit -qm unrelated; g branch -M main; run b1 app; t "S8 no shared state (app): STOP" '[ $rc != 0 ] && grep -q "no shared state" <<<"$out"'
echo "teamserver-recovery: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]
