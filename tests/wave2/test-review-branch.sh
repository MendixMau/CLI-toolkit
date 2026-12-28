#!/usr/bin/env bash
# Usage: bash tests/wave2/test-review-branch.sh [path-to-project-bin/review-branch.sh]
#
# review-branch.sh says in words what a branch changed in the model, and never "nothing" about what it could not compare. Real
# git repositories; the models and the CLI's list are captures (fixtures/review-branch/CAPTURE.md), the stand-in CLI replays the list.
#   W   words, in both layouts and a folder with a space: whose access changed, data loss, rename, move, Marketplace edit
#   P   no password, no constant value, also not in the pack; nothing left behind, the model not touched
#   G   gaps: a document missing from the CLI's list, one without details, an unknown sort of change, an empty list: exit 3, named
#   R   refusals, exit 2 and no report: CLI fails, CLI gives no JSON, another form of it, no CLI, no common commit, no model file
#   S   only other files changed: exit 0, says so, asks no CLI. Uncommitted work: said
#   V   another Mendix version: the copy of the base is converted first, and said; cannot convert: exit 2
#   M   the app moved from the root to app/ on the branch: still compared
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; R="$HERE/../.."; SUT="${1:-$R/project-bin/review-branch.sh}"
FX="$HERE/fixtures/review-branch"; HELP="$HERE/fixtures/cli-0.9/help.txt"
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
G() { git -C "$P" -c user.name=t -c user.email=t@example.invalid -c commit.gpgsign=false -c core.autocrlf=false "$@"; }
put() { mkdir -p "$P/$2"; rm -rf "${P:?}/$2/mprcontents"; cp -R "$FX/$1/." "$P/$2/"; }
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

edit() { "$PY" - "$FX/changes.json" "$W/list.json" "$1" <<'P'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8-sig")); u = d["unitDifferences"]
one = lambda t: next(x for x in u if x["type"] == t and x["change"] == "Modified")
exec(sys.argv[3]); json.dump(d, open(sys.argv[2], "w", encoding="utf-8-sig"))
P
LIST="$W/list.json"; run; LIST="$FX/changes.json"; }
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
G checkout -q --orphan lone; G commit -qm lone; run; refuse "no common commit" "no common commit"
G checkout -q -f change/CR-7; printf 'version https://git-lfs.github.com/spec/v1\n' > "$P/app/Shop.mpr"; G commit -qam lfs; run; refuse "a git LFS pointer" "not a model file"
G checkout -q -b v1; G rm -rq app/mprcontents; G commit -qm v1; run; refuse "storage format 1" "storage format 1"

proj app app; G checkout -q -b notes; echo c >> "$P/notes.txt"; G commit -qam notes; run --base change/CR-7
ok "S only other files: exit, no comparison asked" "$RC $(grep -c 'legacy diff' "$W/calls")" "0 0"; has "S and it says so" "$OUT" "No file of the model changed."
G checkout -q change/CR-7; echo x >> "$P/app/Shop.mpr"; run; has "S uncommitted work is said" "$OUT" "changes that are not committed"

proj app app; "$PY" -c 'import sqlite3, sys; c = sqlite3.connect(sys.argv[1]); c.execute("update _MetaData set _ProductVersion = ?", ("11.19.0",)); c.commit(); c.close()' "$P/app/Shop.mpr"; G commit -qam up
run; ok "V exit" "$RC" 0; has "V said" "$OUT" "Mendix version 11.18.0 → 11.19.0."
has "V our copy of the base was converted" "$(grep 'app convert' "$W/calls")" "--target-version 11.19.0"; has "V and not the project" "$(grep 'app convert' "$W/calls")" ".mendix-cache/review."
CONV_RC=1 run; refuse "cannot convert" "could not be converted"

proj . app; run; ok "M moved to app/: exit" "$RC" 0; has "M compared" "$OUT" 'REMOVED Microflow `Orders.SUB_Old`'
echo "test-review-branch: $((n-bad)) of $n ok"; [ $bad = 0 ]
