#!/usr/bin/env bash
# Fixture for bin/mx-metadata-note.sh: the note Mendix keeps with a commit, for a commit made outside Studio Pro.
# usage: bash tests/wave2/test-mx-metadata-note.sh bin/mx-metadata-note.sh
#
# Golden input is captured, not written: fixtures/mx-metadata-note/ holds four real .mxunit files of the Mendix template
# (module, microflow, domain model, module security), their rows of the Unit table and the real .mpr schema. The test puts
# them in throwaway git repositories, model at the top and model under app/. Remotes are local bare repositories: no Team
# Server is touched. The field run is in the script's header.
set -uo pipefail
SUT="${1:-bin/mx-metadata-note.sh}"; case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
TK="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FX="$TK/tests/wave2/fixtures/mx-metadata-note"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/mx-metadata-note.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }
is()  { [ "$2" = "$3" ] && ok "$1" || bad "$1" "want $3
got  $2"; }
. "$TK/bin/lib/portable.sh"; require_py
export GIT_TERMINAL_PROMPT=0 GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$WORK/gitconfig"
printf '[user]\n\tname = t\n\temail = t@t\n[core]\n\tautocrlf = false\n' > "$WORK/gitconfig"

MOD=16747dc6-b6b7-42ae-aabf-255dca2aeeaf; MF=4a8475b3-14cb-4100-8963-58f2fd3a0be8
DM=84776610-13b2-48cb-a265-d5e984d63129; MS=3f64baa2-b85c-4999-9a3c-3cc38382eb54
PL=0f0f0f0f-1111-4222-8333-444444444444   # a project-level unit: real ModuleSecurity bytes, placed under the root
nmd()    { bash "$SUT" . "$@"; }
save()   { git add -A >/dev/null; git commit -qm "$1"; }
put()    { git notes --ref=mx_metadata add -f -m "$1" "$2" 2>/dev/null; }

# mkmodel <model-dir> <unit>... : write <model-dir>/App.mpr (real schema + captured rows) and the units
mkmodel() {
  local d="$1"; shift
  "$PY" - "$FX" "$d" "$@" <<'PY'
import os, sqlite3, sys, shutil
fx, d, units = sys.argv[1], sys.argv[2], sys.argv[3:]
rows = {}
for line in open(f"{fx}/unit-rows.tsv", encoding="utf-8"):
    if line.startswith("#"): continue
    u, c, n = line.rstrip("\n").split("\t"); rows[u] = (c, n)
def blob(g):
    b = bytes.fromhex(g.replace("-", "")); return b[3::-1] + b[5:3:-1] + b[7:5:-1] + b[8:]
root = "4d827743a25b514b800e658754fc369b"
pl = "0f0f0f0f-1111-4222-8333-444444444444"
mpr = f"{d}/App.mpr"
if os.path.exists(mpr): os.unlink(mpr)
db = sqlite3.connect(mpr); db.executescript(open(f"{fx}/schema.sql", encoding="utf-8").read())
db.execute("insert into _MetaData values (2,'11.18.0','11.18.0','')")
cdir = f"{d}/mprcontents"; shutil.rmtree(cdir, ignore_errors=True)
for u in units:
    src = "3f64baa2-b85c-4999-9a3c-3cc38382eb54" if u == pl else u
    key = blob(u).hex()
    c, n = (root, "ProjectSecurity") if u == pl else rows[key]
    db.execute("insert into Unit (UnitID, ContainerID, ContainmentName) values (?,?,?)", (blob(u), bytes.fromhex(c), n))
    os.makedirs(f"{cdir}/{u[:2]}/{u[2:4]}", exist_ok=True)
    shutil.copy(f"{fx}/{src}.mxunit", f"{cdir}/{u[:2]}/{u[2:4]}/{u}.mxunit")
db.commit(); db.close()
PY
}
note()   { git notes --ref=mx_metadata show "${1:-HEAD}" 2>/dev/null; }
field()  { "$PY" -c "import json,sys;n=json.load(sys.stdin);print(json.dumps(sorted((c['Status'],c['UnitType'],c['UnitName'],c['Module']) for c in n['ModelChanges'])))"; }
newrepo() { mkdir -p "$1"; cd "$1" && git init -q . && git symbolic-ref HEAD refs/heads/main && echo readme > README.md && save init; }
bare()    { git init -q --bare "$1" && git -C "$1" symbolic-ref HEAD refs/heads/main; }

echo "T1 a model commit: real names, types and module, and every key the Mendix page asks for"
P="$WORK/single"; newrepo "$P"; mkmodel "$P" $MOD $MF $DM $MS; save "add module"
nmd write --dry-run >/dev/null; note >/dev/null && bad "--dry-run wrote a note" || ok "--dry-run writes nothing"
nmd write >/dev/null
is "4 Added entries, Studio Pro's shape" "$(note | field)" '[["Added", "DomainModels$DomainModel", "", "MyFirstModule"], ["Added", "Microflows$Microflow", "MyFirstLogic", "MyFirstModule"], ["Added", "Projects$ModuleImpl", "MyFirstModule", "MyFirstModule"], ["Added", "Security$ModuleSecurity", "", "MyFirstModule"]]'
is "all six keys, version from the commit's .mpr" "$(note | "$PY" -c "import json,sys;n=json.load(sys.stdin);n['ModelChanges']=0;print(json.dumps(n,sort_keys=True))")" '{"BranchName": "", "MPRFormatVersion": "Version2", "ModelChanges": 0, "ModelerVersion": "11.18.0", "RelatedStories": [], "SolutionVersion": ""}'

echo "T2 modified, deleted and project-level documents"
"$PY" - "$P/mprcontents/${MF:0:2}/${MF:2:2}/$MF.mxunit" <<'PY'
import sys; p=sys.argv[1]; b=open(p,'rb').read(); assert b'client' in b; open(p,'wb').write(b.replace(b'client', b'CLIENT', 1))
PY
save "edit microflow"; nmd write >/dev/null
is "Modified" "$(note | field)" '[["Modified", "Microflows$Microflow", "MyFirstLogic", "MyFirstModule"]]'
mkmodel "$P" $MOD $DM $MS; save "drop microflow"; nmd write >/dev/null
is "Deleted, named from the parent commit" "$(note | field)" '[["Deleted", "Microflows$Microflow", "MyFirstLogic", "MyFirstModule"]]'
mkmodel "$P" $MOD $DM $MS $PL; save "project unit"; nmd write HEAD >/dev/null
is "outside a module: empty name and module" "$(note | field)" '[["Added", "Security$ModuleSecurity", "", ""]]'

echo "T3 the commit you deploy needs a note, also when it changed no model"
echo more >> README.md; save docs
is "backfill leaves a docs commit out" "$(nmd backfill HEAD~1..HEAD | grep "note(s) for")" "written: 0 note(s) for 1 commit(s)"
nmd write --branch feature/x >/dev/null
is "write gives it a version and an empty list" "$(note | "$PY" -c "import json,sys;n=json.load(sys.stdin);print(n['ModelerVersion'],n['ModelChanges'],n['BranchName'])")" "11.18.0 [] feature/x"

echo "T4 backfill: a history without notes; again changes nothing; a note with a list is left alone"
git update-ref -d refs/notes/mx_metadata
is "4 model commits of 6" "$(nmd backfill HEAD | grep "note(s) for")" "written: 4 note(s) for 6 commit(s)"
is "again: nothing" "$(nmd backfill HEAD | grep "note(s) for")" "written: 0 note(s) for 6 commit(s)"
put '{"ModelerVersion":"11.18.0","ModelChanges":[{"Status":"Moved","UnitName":"FromStudioPro"}],"From":"sp"}' HEAD~1
nmd backfill HEAD >/dev/null; nmd write HEAD~1 | grep -q 'left alone' && note HEAD~1 | grep -q FromStudioPro && ok "Studio Pro's list stays, and write says so" || bad "overwritten" "$(note HEAD~1)"
nmd write HEAD~1 --force >/dev/null; note HEAD~1 | grep -q FromStudioPro && bad "--force kept the list" || { note HEAD~1 | grep -q '"From":"sp"' && ok "--force replaces the list, other keys stay" || bad "--force lost a key" "$(note HEAD~1)"; }
put '{"ModelerVersion":"9.9.9","ModelChanges":[]}' HEAD~1; nmd write HEAD~1 >/dev/null
note HEAD~1 | grep -q '"ModelerVersion":"9.9.9"' && note HEAD~1 | grep -q '"SolutionVersion":""' && ok "a half note: its version stays, missing keys and the list are added" || bad "half note" "$(note HEAD~1)"
put 'by hand' HEAD~1; nmd write HEAD~1 | grep -q 'not a JSON object' && [ "$(note HEAD~1)" = "by hand" ] && ok "a note that is no JSON is left alone" || bad "text note" "$(note HEAD~1)"
nmd write HEAD~1 --force | grep -q 'not a JSON object' && git notes --ref=mx_metadata remove HEAD~1 2>/dev/null; nmd write HEAD~1 >/dev/null

echo "T5 model under app/, a symlink at the top; and the commit made from it for Team Server, model at the top"
T="$WORK/twotree"; newrepo "$T"; mkdir -p app; mkmodel "$T/app" $MOD $MF; ln -s app/App.mpr App.mpr 2>/dev/null; save "two-tree"
nmd write >/dev/null; two='[["Added", "Microflows$Microflow", "MyFirstLogic", "MyFirstModule"], ["Added", "Projects$ModuleImpl", "MyFirstModule", "MyFirstModule"]]'
is "app/ layout" "$(note | field)" "$two"
bash "$SUT" "$T/app" write HEAD | grep -q 'left alone' && ok "started from a folder inside the repository" || bad "subfolder"
SPLIT="$(git commit-tree HEAD:app -m "for Team Server")"
nmd write "$SPLIT" >/dev/null; is "the commit is asked for its .mpr, not the folder" "$(note "$SPLIT" | field)" "$two"
mkdir -p a; cp app/App.mpr app/Copy.mpr; save "second model"
out="$(nmd write 2>&1)"; rc=$?; [ $rc -eq 1 ] && printf '%s' "$out" | grep -q '2 .mpr files' && ok "two models: refused, names them" || bad "two models (rc $rc)" "$out"
nmd write --mpr app/App.mpr >/dev/null && note | grep -q 11.18.0 && ok "--mpr chooses" || bad "--mpr"

echo "T6 what cannot be known is refused, never guessed"
S="$WORK/shallow"; git clone -q --depth 1 "file://$P" "$S"; cd "$S"
out="$(nmd write 2>&1)"; rc=$?; [ $rc -eq 1 ] && printf '%s' "$out" | grep -q 'unshallow' && ! note >/dev/null && ok "end of a shallow clone: no list of everything as Added" || bad "shallow (rc $rc)" "$out"
N="$WORK/nomodel"; newrepo "$N"; out="$(nmd write 2>&1)"; rc=$?
[ $rc -eq 1 ] && printf '%s' "$out" | grep -q 'holds no .mpr' && ok "no model: exit 1" || bad "no model (rc $rc)" "$out"
echo broken > App.mpr; save broken; out="$(nmd write 2>&1)"; rc=$?
[ $rc -eq 1 ] && ! note >/dev/null && printf '%s' "$out" | grep -q 'cannot be read as an .mpr' && ok "a broken .mpr: exit 1, no note" || bad "broken (rc $rc)" "$out"
nmd backfill >/dev/null 2>&1; [ $? -eq 2 ] && ok "backfill without a range is a usage error" || bad "backfill without a range"

echo "T7 sync: publish, retry once, report a second refusal"
R="$WORK/remote.git"; bare "$R"; cd "$P"; git remote add teamserver "$R"; git push -q teamserver main
git -C "$R" rev-parse -q --verify refs/notes/mx_metadata >/dev/null && bad "git push carried the notes" || ok "git push does not carry notes"
out="$(nmd sync teamserver 2>&1)"; is "first sync, remote has no notes yet" "$? $(git -C "$R" rev-parse refs/notes/mx_metadata)" "0 $(git rev-parse refs/notes/mx_metadata)"
printf '#!/bin/sh\n[ -f "$GIT_DIR/once" ] && exit 0\ntouch "$GIT_DIR/once"; exit 1\n' > "$R/hooks/pre-receive"; chmod +x "$R/hooks/pre-receive"
put '{"ModelerVersion":"11.18.0","ModelChanges":[],"From":"retry"}' HEAD
nmd sync teamserver >/dev/null 2>&1 && [ "$(git -C "$R" rev-parse refs/notes/mx_metadata)" = "$(git rev-parse refs/notes/mx_metadata)" ] && ok "refused once: lands the second time" || bad "retry"
printf '#!/bin/sh\nexit 1\n' > "$R/hooks/pre-receive"; put '{"ModelerVersion":"11.18.0","ModelChanges":[],"From":"retry2"}' HEAD
out="$(nmd sync teamserver 2>&1)"; rc=$?; [ $rc -eq 1 ] && printf '%s' "$out" | grep -q 'rejected twice' && ok "refused twice: exit 1 and says so" || bad "twice (rc $rc)" "$out"
rm -f "$R/hooks/pre-receive"; nmd sync teamserver >/dev/null 2>&1
out="$(nmd sync nowhere 2>&1)"; [ $? -eq 1 ] && ok "a remote that does not answer: exit 1" || bad "unknown remote" "$out"

echo "T8 sync with a colleague who noted too"
C="$WORK/clone"; git clone -q "$R" "$C"; cd "$C"; git fetch -q origin refs/notes/mx_metadata:refs/notes/mx_metadata
put '{"ModelerVersion":"11.18.0","ModelChanges":[{"Status":"Modified"}],"From":"them"}' HEAD~3      # changed only there
put '{"ModelerVersion":"11.18.0","BranchName":"rel","RelatedStories":["ST-1"],"ModelChanges":[],"From":"them"}' HEAD~2                           # on both sides, theirs empty
put '{"ModelerVersion":"11.18.0","ModelChanges":[{"Status":"Added"}],"From":"them-sp"}' HEAD~1      # on both sides, theirs lists changes
git push -q origin refs/notes/mx_metadata:refs/notes/mx_metadata 2>/dev/null
cd "$P"; for c in 2 1; do put '{"ModelerVersion":"11.18.0","ModelChanges":[{"Status":"Modified"}],"From":"us"}' HEAD~$c; done
git push -q teamserver refs/notes/mx_metadata:refs/notes/mx_metadata 2>/dev/null && bad "diverged notes went up without a merge" || ok "a plain push of diverged notes is refused"
nmd sync teamserver >/dev/null 2>&1; is "sync merges and pushes" "$(git ls-remote teamserver refs/notes/mx_metadata | cut -f1)" "$(git rev-parse refs/notes/mx_metadata)"
from() { note "$1" | "$PY" -c "import json,sys;print(json.load(sys.stdin).get('From'))"; }
is "only there: theirs. Both, theirs empty: theirs. Both, theirs lists changes: theirs" "$(from HEAD~3) $(from HEAD~2) $(from HEAD~1)" "them them them-sp"

note HEAD~2 | grep -q '"Status":"Modified"' && note HEAD~2 | grep -q '"BranchName":"rel"' && note HEAD~2 | grep -q 'ST-1' \
  && ok "theirs without a list: its version, branch and story stay, our list fills the gap" || bad "their empty note" "$(note HEAD~2)"
put '{"ModelerVersion":"11.18.0","ModelChanges":[{"Status":"Modified"}],"From":"us-again"}' HEAD~1; nmd sync teamserver >/dev/null
is "only we changed it since the last sync: ours" "$(from HEAD~1)" "us-again"
git update-ref -d refs/notes/mx_metadata; git update-ref -d refs/notes/x 2>/dev/null; nmd write HEAD~1 >/dev/null
computed="$(note HEAD~1)"; git push -q -f teamserver refs/notes/mx_metadata:refs/notes/mx_metadata; git update-ref -d refs/notes/mx_metadata
put '{"ModelerVersion":"11.18.0","ModelChanges":[{"Status":"Moved"}],"From":"sp-here"}' HEAD~1; nmd sync teamserver >/dev/null
is "both list changes, theirs is what this script computes: the one that is not" "$(from HEAD~1)" "sp-here"

echo "T9 sync --dry-run changes nothing; other options are refused; a commit not pushed keeps its note here"
refs() { git for-each-ref; git -C "$R" for-each-ref; }
echo later >> README.md; save "not pushed"; nmd write >/dev/null; put '{"ModelerVersion":"11.18.0","ModelChanges":[],"From":"dry"}' HEAD~1
before="$(refs)"; out="$(nmd sync teamserver --dry-run)"; rc=$?
[ $rc -eq 0 ] && [ "$(refs)" = "$before" ] && printf '%s' "$out" | grep -q '1 note(s) would be published' && ok "--dry-run: no ref moved here or there, says what it would do" || bad "dry sync (rc $rc)" "$out"
printf '%s' "$out" | grep -q '1 note(s) left out' && ok "and what it would leave out" || bad "left out" "$out"
for o in --force "--mpr App.mpr" "--branch x"; do nmd sync teamserver $o >/dev/null 2>&1; [ $? -eq 2 ] && [ "$(refs)" = "$before" ] && ok "sync $o: exit 2, nothing done" || bad "sync $o"; done
nmd sync teamserver >/dev/null; rnote() { git -C "$R" notes --ref=mx_metadata show "$1" 2>/dev/null; }
rnote "$(git rev-parse HEAD~1)" | grep -q '"From":"dry"' && ! git -C "$R" ls-tree -r --name-only refs/notes/mx_metadata | tr -d / | grep -q "$(git rev-parse HEAD)" && note >/dev/null \
  && ok "the note of the unpushed commit stayed here, the other went up" || bad "unpushed note"
git push -q teamserver main; nmd sync teamserver >/dev/null; rnote "$(git rev-parse HEAD)" >/dev/null && ok "after the push of the branch it goes up" || bad "note after push"
is "nothing left: published 0" "$(nmd sync teamserver | grep -c '^sync: 0 note(s) published')" 1
E="$WORK/empty.git"; bare "$E"; out="$(nmd sync "$E" 2>&1)"; rc=$?; [ $rc -eq 0 ] && [ -z "$(git -C "$E" for-each-ref)" ] && printf '%s' "$out" | grep -q 'left out' && ok "a remote without any commit gets no notes" || bad "empty remote (rc $rc)" "$out"
out="$(nmd sync "https://user:s3cret@localhost:1/x.git" 2>&1)"; printf '%s' "$out" | grep -q '://\*\*\*@' && ! printf '%s' "$out" | grep -q s3cret && ok "a token in the URL is not printed" || bad "token" "$out"
[ -z "$(git for-each-ref refs/mx-metadata-note refs/notes | grep -v 'refs/notes/mx_metadata$')" ] && ok "no temporary ref is left" || bad "temporary refs" "$(git for-each-ref)"

echo "T10 the model file moved, or cannot be compared"
none="0 changed document(s)"; fmt() { "$PY" -c "import sqlite3,sys;d=sqlite3.connect(sys.argv[1]);d.execute('update _MetaData set _FormatVersion=?',(int(sys.argv[2]),));d.commit()" "$1" "$2"; }
V="$WORK/moved"; newrepo "$V"; mkmodel "$V" $MOD $MF; save model
git mv App.mpr New.mpr; save rename; nmd write --mpr New.mpr | grep -qF "$none" && ok ".mpr renamed: nothing is Added" || bad "rename" "$(note)"
mkdir app; git mv New.mpr mprcontents app/; save move; nmd write --mpr app/New.mpr | grep -qF "$none" && ok "model moved to app/: nothing is Added" || bad "move" "$(note)"
mkdir -p "apps/b"; mkmodel "$V/apps/b" $DM; save "second app"; nmd write --mpr apps/b/App.mpr | grep -q '1 changed' && ok "a second app is new, not moved" || bad "second app" "$(note)"
mkdir other; git mv app/New.mpr other/One.mpr; git mv apps/b/App.mpr other/Two.mpr; save "both moved"
out="$(nmd write --mpr other/One.mpr)"; printf '%s' "$out" | grep -q 'not available (the parent has no' && note | grep -q '"ModelChanges":\[\]' && note | grep -q 11.18.0 && ok "two it can come from: version, empty list, and says so" || bad "ambiguous" "$out"
D="$WORK/accent"; newrepo "$D"; mkdir "$D/äpp [1]"; mkmodel "$D/äpp [1]" $MOD $MF; save accent
nmd write --mpr "äpp [1]/App.mpr" >/dev/null; is "a folder with an accent and a bracket: the full list" "$(note | field)" "$two"
G="$WORK/fmt"; newrepo "$G"; mkmodel "$G" $MOD $MF; fmt App.mpr 1; git add App.mpr; git commit -qm v1; git add -A; rm -rf mprcontents; git reset -q
nmd backfill HEAD | grep -q 'not available (storage format 1' && note | grep -q '"MPRFormatVersion":"Version1"' && ok "format 1: the version, and says the list is not available" || bad "format 1" "$(note)"
mkmodel "$G" $MOD $MF; save v2; nmd write | grep -q 'not available (the parent has storage format 1' && note | grep -q '"ModelChanges":\[\]' && ok "format 1 to 2: not everything Added" || bad "1 to 2" "$(note)"

echo "T11 a note over 128 KB (the most one argument may hold on Linux)"
B="$WORK/big"; newrepo "$B"; mkmodel "$B" $MOD $MF
"$PY" - "$B" "$FX/$MF.mxunit" <<'PY'
import os, shutil, sqlite3, sys, uuid
d, src = sys.argv[1:]; db = sqlite3.connect(d + "/App.mpr")
parent = db.execute("select ContainerID, ContainmentName from Unit where ContainmentName != 'Modules'").fetchone()
for n in range(900):
    u = str(uuid.UUID(int=n + (7 << 100))); b = bytes.fromhex(u.replace("-", ""))
    db.execute("insert into Unit (UnitID, ContainerID, ContainmentName) values (?,?,?)", (b[3::-1] + b[5:3:-1] + b[7:5:-1] + b[8:], *parent))
    os.makedirs(f"{d}/mprcontents/{u[:2]}/{u[2:4]}", exist_ok=True); shutil.copy(src, f"{d}/mprcontents/{u[:2]}/{u[2:4]}/{u}.mxunit")
db.commit()
PY
save big; out="$(nmd write 2>&1)"; size=$(note | wc -c)
[ "$size" -gt 131072 ] && printf '%s' "$out" | grep -q '902 changed' && ok "902 documents, $((size / 1024)) KB" || bad "large note ($size bytes)" "$out"

echo "T12 what the screen says"
F="$WORK/feature"; newrepo "$F"; mkmodel "$F" $MOD; save m; echo x >> README.md
out="$(nmd write)"; printf '%s' "$out" | grep -q 'not tried:.*Team Server.*Mendix Cloud.*Studio Pro' && ! printf '%s' "$out" | grep -q hint: && ok "write says what was never tried; no hint on main" || bad "write" "$out"
nmd backfill HEAD | grep -q 'not tried:' && nmd sync "$E" | grep -q 'not tried:' && ok "backfill and sync too" || bad "backfill, sync"
git checkout -qb feature/y; save f; nmd write | grep -q 'hint: .*--branch feature/y$' && ok "on a feature branch without --branch: a hint" || bad "hint"
nmd write --branch feature/y | grep -q hint: && bad "hint although --branch is there" || { note | grep -q '"BranchName":"feature/y"' && ok "and what the hint says works" || bad "--branch --force" "$(note)"; }

echo "T13 what the hint says never touches a person's note"
G="$WORK/hint"; newrepo "$G"; mkmodel "$G" $MOD; save m0; git checkout -qb feat
mkmodel "$G" $MOD $MF; save studio; mkmodel "$G" $MOD $MF $DM; save cli
put '{"BranchName":"","ModelerVersion":"11.18.0","MPRFormatVersion":"Version2","SolutionVersion":"","RelatedStories":["9"],"ModelChanges":[{"Status":"Moved","UnitID":"u","UnitType":"t","UnitName":"n","Module":"M"}]}' HEAD~1
person="$(note HEAD~1)"; hint="$(nmd backfill main..HEAD | sed -n 's/.*again with //p')"; list="$(note | field)"
is "the hint has no --force" "$hint" "--branch feat"
nmd backfill main..HEAD $hint --dry-run >/dev/null; note | grep -q '"BranchName":""' && ok "--dry-run fills nothing" || bad "--dry-run filled the branch"
nmd backfill main..HEAD $hint >/dev/null
is "the note of Studio Pro is unchanged" "$(note HEAD~1)" "$person"
note | grep -q '"BranchName":"feat"' && [ "$(note | field)" = "$list" ] && ok "our own note got the branch name, same list" || bad "own note" "$(note)"
nmd backfill main..HEAD --branch other >/dev/null; note | grep -q '"BranchName":"feat"' && ok "a branch name that is there stays" || bad "branch name replaced"

echo "T14 our list wins, the remote's branch name and stories stay"
bare "$WORK/t14.git"; git push -q "$WORK/t14.git" main feat 2>/dev/null
git update-ref -d refs/notes/mx_metadata; nmd write --branch feat >/dev/null
git notes --ref=mx_metadata add -f -m "$(note | sed 's/"RelatedStories":\[\]/"RelatedStories":["9"]/')" HEAD 2>/dev/null
git push -q "$WORK/t14.git" refs/notes/mx_metadata; git update-ref -d refs/notes/mx_metadata
put '{"BranchName":"","RelatedStories":[],"SolutionVersion":"s","ModelChanges":[{"Status":"Moved","UnitName":"FromStudioPro"}]}' HEAD
nmd sync "$WORK/t14.git" >/dev/null 2>&1; got="$(git -C "$WORK/t14.git" notes --ref=mx_metadata show "$(git rev-parse HEAD)")"
miss=""; for w in FromStudioPro '"BranchName":"feat"' '"RelatedStories":["9"]' '"SolutionVersion":"s"'; do case "$got" in *"$w"*) ;; *) miss="$miss $w" ;; esac; done
is "list ours, branch and story theirs, empty key filled" "$miss" ""
bare "$WORK/t14b.git"; git push -q "$WORK/t14b.git" main feat 2>/dev/null; git update-ref -d refs/notes/mx_metadata
nmd write >/dev/null; git push -q "$WORK/t14b.git" refs/notes/mx_metadata; own="$(note)"; git update-ref -d refs/notes/mx_metadata
put "$(printf '%s' "$own" | sed 's/"BranchName":""/"BranchName":"feat"/;s/"RelatedStories":\[\]/"RelatedStories":["9"]/')" HEAD; mine="$(note)"
nmd sync "$WORK/t14b.git" >/dev/null 2>&1; got="$(git -C "$WORK/t14b.git" notes --ref=mx_metadata show "$(git rev-parse HEAD)")"
case "$mine" in *'"feat"'*'["9"]'*|*'["9"]'*'"feat"'*) same=1 ;; *) same=0 ;; esac
[ "$same" = 1 ] && [ "$(note)" = "$mine" ] && [ "$got" = "$mine" ] && ok "same list, the remote's branch and stories empty: ours reach it" || bad "our branch or stories lost" "here   $(note)
there  $got"

echo; echo "mx-metadata-note: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
