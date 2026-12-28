#!/usr/bin/env bash
# Usage: bash tests/wave2/test-review-branch.sh [path-to-project-bin/review-branch.sh]
#
# review-branch.sh says in words what a branch changed in the model, and never "nothing" about what it could not compare. Real
# git repositories; the models and the CLI's list are captures (fixtures/review-branch/CAPTURE.md), the stand-in CLI replays the list.
#   W   words, in both layouts and a folder with a space: whose access changed, data loss, rename, move, Marketplace edit
#   P   no password, no constant value, also not in the pack; nothing left behind, the model not touched
#   G   gaps: a document missing from the CLI's list, one without details, an unknown sort of change, an empty list: exit 3, named
#   R   refusals, exit 2 and no report: CLI fails, CLI gives no JSON, another form of it, no CLI, no common commit, no model file
#   S   only other files changed: exit 0, says so, asks no CLI. Uncommitted work, model or Java: said, also when nothing is to review;
#       git's index is not written
#   V   another Mendix version: the copy of the base is converted first, and said; cannot convert: exit 2
#   A   steps made again (`change-step!`): what differs in them, never "another order"; a true new order; a part the documents do not
#       show, or moved on one side only: named, exit 3
#   H   no secret of any sort in the report or the pack (all values invented); a harmless setting is shown
#   L   data loss in an entity or attribute that stays: no longer stored, another type, a shorter text
#   M   the app moved from the root to app/ on the branch: still compared
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; R="$HERE/../.."; SUT="${1:-$R/project-bin/review-branch.sh}"
FX="$HERE/fixtures/review-branch"; AGAIN="$FX/made-again"; FROM="$FX"; HELP="$HERE/fixtures/cli-0.9/help.txt"
W="$(cd "$(mktemp -d)" && pwd -P)"; trap 'rm -rf "${W:?}"' EXIT
. "$R/bin/lib/portable.sh"; require_py
unset MENDIX_PROJECT PROJECT_ROOT
n=0; bad=0
ok() { n=$((n+1)); if [ "$2" = "$3" ]; then echo "ok   $1"; else bad=$((bad+1)); echo "FAIL $1"; echo "     want: $3"; echo "     got:  $2"; fi; }
has() { n=$((n+1)); if printf '%s\n' "$2" | grep -qF -- "$3"; then echo "ok   $1"; else bad=$((bad+1)); echo "FAIL $1: no '$3' in"; printf '%s\n' "$2" | cut -c1-400 | sed 's/^/     /'; fi; }
hasnt() { n=$((n+1)); if printf '%s\n' "$2" | grep -qF -- "$3"; then bad=$((bad+1)); echo "FAIL $1: '$3' is there"; else echo "ok   $1"; fi; }
cat > "$W/mendix" <<STUB
#!/bin/sh
echo "\$*" >> "$W/calls"
case "\$1 \${2:-}" in
  "--help ") cat '$HELP' ;;
  "legacy diff") [ -f "\$3" ] && [ -f "\$4" ] || exit 129; [ -n "\${LIST:-}" ] && cp "\$LIST" "\$5"; exit \${DIFF_RC:-0} ;;
  "app convert") exit \${CONV_RC:-0} ;;
  *) echo "stand-in: \$* not captured" >&2; exit 2 ;;
esac
STUB
chmod +x "$W/mendix"; export MENDIX_BIN="$W/mendix" LIST="$FX/changes.json"
G() { git -C "$P" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false -c core.autocrlf=false "$@"; }
put() { mkdir -p "$P/$2"; rm -rf "${P:?}/$2/mprcontents"; cp -R "$FROM/$1/." "$P/$2/"; }
proj() {  # proj <folder of the model on the base> <on the branch>
  P="$W/my app"; rm -rf "$P"; mkdir -p "$P/bin"; cp "$SUT" "$R/project-bin/_common.sh" "$R/project-bin/mendix-bin.sh" "$R/project-bin/model-impact.py" "$P/bin/"
  printf '.mendix-cache/\n' > "$P/.gitignore"; echo a > "$P/notes.txt"; put base "$1"; git init -q "$P"; G checkout -q -b main; G add -A -f .; G commit -qm base
  G checkout -q -b change/CR-7; [ "$1" = "$2" ] || rm -rf "$P/Shop.mpr" "$P/mprcontents"; put head "$2"; echo b >> "$P/notes.txt"; G add -A -f .; G commit -qm "CR-7 total for clerks"
}
run() { : > "$W/calls"; OUT="$(cd "$P" && bash "bin/$(basename "$SUT")" "$@" 2>"$W/err")"; RC=$?; ERR="$(cat "$W/err")"; }

for d in . app; do
  proj $d $d; run
  ok "[$d] W exit" "$RC" 0
  has "[$d] W whose access, and what of it" "$OUT" '`Orders.Order` for **Clerk**: may delete: no → yes; limit REMOVED, now every object; it was `[Total < 1000]`; Total: read → read and write'
  has "[$d] W a new flow and its role" "$OUT" 'Microflow `Orders.SUB_New` is new and open to `Orders.Clerk`'
  has "[$d] W an opened flow" "$OUT" '`Orders.ACT_Order_Close`, who may use it: added `Orders.Manager`'
  has "[$d] W made again under the same name" "$OUT" 'Attribute `Orders.Order.Note` was removed and made again under the same name: **data loss**'
  has "[$d] W a new attribute with its type" "$OUT" 'NEW attribute `Orders.Order.Paid`, Boolean'
  has "[$d] W a removed flow by name" "$OUT" 'REMOVED Microflow `Orders.SUB_Old`'
  has "[$d] W the rename, once" "$(printf '%s\n' "$OUT" | grep -c 'SUB_Order_Total') $OUT" '1 #'
  has "[$d] W the move" "$OUT" 'moved: Microflow `Orders.SUB_Check`: `Orders` → `Orders/Checks`'
  has "[$d] W a Marketplace module edited here" "$OUT" '`WebActions` **changed here while its version stayed'
  has "[$d] W the other files" "$OUT" 'M `notes.txt`'
  has "[$d] W nothing left out" "$OUT" 'is in the list the CLI gave (10)'
  has "[$d] P a password change is said" "$OUT" 'Password (value not shown)'
  has "[$d] P a constant change is said" "$OUT" 'Default value: changed (value not shown)'
  run --out docs/review/CR-7
  PACK="$(cat "$P"/docs/review/CR-7/*)$OUT$ERR"
  ok "[$d] P the pack" "$RC $(ls "$P/docs/review/CR-7" | tr '\n' ' ')" "0 commits.txt model-changes.md other.diff "
  hasnt "[$d] P no password" "$PACK" "hidden-pass"; hasnt "[$d] P no constant value" "$PACK" "-key-value"
  hasnt "[$d] P no model file in other.diff" "$(cat "$P/docs/review/CR-7/other.diff")" "mprcontents"
  ok "[$d] P no copy left, model untouched" "$(ls "$P/$d/.mendix-cache") $(G status --porcelain -- "$d/Shop.mpr" "$d/mprcontents")" " "
done

edit() { "$PY" - "$FROM/changes.json" "$W/list.json" "$1" <<'P'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8-sig")); u = d["unitDifferences"]
one = lambda t: next(x for x in u if x["type"] == t and x["change"] == "Modified")
exec(sys.argv[3]); json.dump(d, open(sys.argv[2], "w", encoding="utf-8-sig"))
P
LIST="$W/list.json"; run; LIST="$FROM/changes.json"; }
edit 'u.remove(one("Constants$Constant"))'
ok "G a document missing from the list: exit" "$RC" 3
has "G and it is named" "$OUT" "Constant \`Orders.ApiKey\`: its stored content or its place differs, and the CLI's list does not name it"
hasnt "G and not 'nothing was left out'" "$OUT" "nothing was left out"; has "G stderr says it too" "$ERR" "NOT everything was compared"
edit 'one("Constants$Constant")["changeDetails"] = []'; ok "G no details: exit" "$RC" 3; has "G no details: named" "$OUT" 'Constant `Orders.ApiKey`: the CLI says "Modified" and gives no detail'
edit 'one("Constants$Constant")["change"] = "Swapped"'; ok "G an unknown sort of change: exit" "$RC" 3; has "G unknown: named" "$OUT" 'the CLI says "Swapped"'
edit 'u[:] = []'; ok "G an empty list: exit, all ten named" "$RC $(printf '%s\n' "$OUT" | grep -c "list does not name it")" "3 10"

refuse() { ok "R $1: exit, no report" "$RC $OUT" "2 "; has "R $1: why" "$ERR" "$2"; }
DIFF_RC=4 run; refuse "the CLI fails" "COULD NOT COMPARE"
LIST= run; refuse "the CLI gives no list" "This is not 'no changes'"
echo '{"differences": []}' > "$W/list.json"; LIST="$W/list.json" run; refuse "another form of the list" "COULD NOT COMPARE"
MENDIX_BIN="$W/none" run; refuse "no CLI" "no Mendix CLI"
run --base nowhere; refuse "no such base" "no commit 'nowhere'"
run --base change/CR-7; refuse "nothing on the branch" "nothing to review"
mkdir -p "$P/app/javasource/orders"; echo 'class A {}' > "$P/app/javasource/orders/A.java"; echo x >> "$P/app/Shop.mpr"
run --base change/CR-7; refuse "nothing to review, and work not committed" "The app has changes that are not committed"; has "R and the Java too" "$ERR" "that are not committed: 1."
rm -r "$P/app/javasource"; G checkout -q -- app/Shop.mpr
G checkout -q --orphan lone; G commit -qm lone; run; refuse "no common commit" "no common commit"
G checkout -q -f change/CR-7; printf 'version https://git-lfs.github.com/spec/v1\n' > "$P/app/Shop.mpr"; G commit -qam lfs; run; refuse "a git LFS pointer" "not a model file"
G checkout -q -b v1; G rm -rq app/mprcontents; G commit -qm v1; run; refuse "storage format 1" "storage format 1"

proj app app; G checkout -q -b notes; echo c >> "$P/notes.txt"; G commit -qam notes; run --base change/CR-7
ok "S only other files: exit, no comparison asked" "$RC $(grep -c 'legacy diff' "$W/calls")" "0 0"; has "S and it says so" "$OUT" "No file of the model changed."
G checkout -q change/CR-7; echo x >> "$P/app/Shop.mpr"; run; has "S uncommitted work is said" "$OUT" "changes that are not committed"
G checkout -q -- app/Shop.mpr; echo y >> "$P/notes.txt"; touch -t 202001010101 "$P/app/Shop.mpr"; I="$(cksum < "$P/.git/index")"; run
has "S other files not committed are said" "$OUT" "Files beside the model (Java, styling, scripts) that are not committed: 1."; hasnt "S and not as the model" "$OUT" "The app has changes"
ok "S git's index is not written" "$(cksum < "$P/.git/index")" "$I"

proj app app; "$PY" -c 'import sqlite3, sys; c = sqlite3.connect(sys.argv[1]); c.execute("update _MetaData set _ProductVersion = ?", ("11.19.0",)); c.commit(); c.close()' "$P/app/Shop.mpr"; G commit -qam up
run; ok "V exit" "$RC" 0; has "V said" "$OUT" "Mendix version 11.18.0 → 11.19.0."
has "V our copy of the base was converted" "$(grep 'app convert' "$W/calls")" "--target-version 11.19.0"; has "V and not the project" "$(grep 'app convert' "$W/calls")" ".mendix-cache/review."
CONV_RC=1 run; refuse "cannot convert" "could not be converted"

proj . app; run; ok "M moved to app/: exit" "$RC" 0; has "M compared" "$OUT" 'REMOVED Microflow `Orders.SUB_Old`'

FROM="$AGAIN"; LIST="$AGAIN/changes.json"; proj app app; run --out docs/review/CR-8; REP="$(cat "$P/docs/review/CR-8/model-changes.md")"; PACK="$(cat "$P"/docs/review/CR-8/*)$OUT$ERR"
ok "A exit" "$RC" 0
has "A a step made again: what differs" "$REP" 'Change `Vault.Lock.Tick` in Change `Lock`, made again and changed: Value: `$Lock/Tick + 1` → `$Lock/Tick + 2`'
has "A one made again and equal is said to be equal" "$REP" 'made again with the same content, 1: Change `Vault.Lock.Remark`'
has "A an activity in the place of another" "$REP" 'Action in Show message: Log message'
has "A a whole flow written again: the one value" "$REP" "\`'before'\` → \`'after'\`"
has "A and what came in its place" "$REP" 'added: Log message (Action > Level `Warning`'
ok "A only the true new order is called one" "$(printf '%s\n' "$REP" | grep -c 'another order') $(printf '%s\n' "$REP" | grep 'another order' | grep -c 'SUB_Order.*3, 2, 1')" "1 1"
for s in "a constant in a configuration:fakeconfig" "a constant new in a configuration:fakechannel" "MicroflowConstants:fakejson" "an Azure account key:fakeazure" "a REST header:fakebearer" \
  "an X-Api-Key header:fakexapi" "a header of a REST service:fakeresthead" "a key in an address:fakesubkey" "a user in an address:fakeuser" "a password in an address:fakepass" "a variable named Password:fake-" "a token in a log text:fakelogtoken"; do
  ok "H ${s%%:*}: in the model, not in the pack" "$(cat "$AGAIN"/changes.json $(find "$AGAIN/head" "$AGAIN/base" -name '*.mxunit') | grep -caF -- "${s#*:}" | sed 's/^[1-9][0-9]*$/yes/') $(printf '%s\n' "$PACK" | grep -cF -- "${s#*:}")" "yes 0"
done
has "H but that it changed is said" "$REP" 'Http header entry `Authorization` in Rest call `Body`, made again and changed: Value: changed (value not shown)'
has "H the rest of an address stays" "$REP" '`https://(not shown)@shop/x?subscription-key=(not shown)`'
has "H a harmless setting is shown" "$REP" 'Custom setting `SessionTimeout` in Server configuration `Default`, made again and changed: Value: `60000` → `90000`'
has "L no longer stored" "$REP" 'Entity `Vault.Basket`: stored in the database → NOT stored any more: **data loss**'
has "L a shorter text" "$REP" '`Vault.Lock.Code`, type: String (200) → String (50): **data loss**'
has "L another type" "$REP" '`Vault.Lock.Tick`, type: Integer → String (20): **data loss possible**'
has "L a smaller number" "$REP" '`Vault.Lock.Size`, type: Long → Integer: **data loss possible**'
ok "L a longer text is no loss" "$(printf '%s\n' "$REP" | grep -E 'Lock.(Remark|Label)`, type' | grep -c 'data loss') $(printf '%s\n' "$REP" | grep -cE 'Lock.(Remark|Label)`, type')" "0 2"
edit 'x = next(c for v in u for c in v["changeDetails"] for c in c.get("changeDetails", []) if str(c.get("mineValue")).startswith("3. Change")); x["mineValue"] = "+. Change\n+. Change\n+. Change"'
ok "A made again by the CLI, not seen in the documents: exit" "$RC" 3; has "A and named" "$OUT" "made again, the content may differ and the CLI does not show it"
hasnt "A and no new order" "$OUT" "another order"
edit 'x = dict(one("Microflows$Microflow")); x.update(id="0", change="Moved", changeDetails=[]); u.append(x)'
ok "A moved, in neither copy: exit" "$RC" 3
FROM="$FX"; LIST="$FX/changes.json"; proj app app
edit 'next(x for x in u if x["type"] == "Microflows$Microflow" and x["change"] == "Added")["change"] = "Moved"'
ok "A moved, on one side only: exit" "$RC" 3; has "A and named" "$OUT" 'Microflow `Orders.SUB_New`: the CLI says "Moved", and it is on one side only'
echo "test-review-branch: $((n-bad)) of $n ok"; [ $bad = 0 ]
