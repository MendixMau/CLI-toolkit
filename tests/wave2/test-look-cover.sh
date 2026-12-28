#!/usr/bin/env bash
# Usage: bash tests/wave2/test-look-cover.sh [path-to-obligation-check.sh]
#
# Whose review is a look report, and is its open P1 seen (review of PR #218)? The look row took the newest ui-review-* file
# that mentions a module as that module's review, and read no totals in shell-review-* and final-look-*.
#   C  a module report that cites a page of another module  U  a report with no module in its name  S  the shell report
#   F  the final look  O  reports from before the rule: verdict unchanged, a NOTE  L  the captured field reports
# Both layouts: the model in the root, and in app/ with scripts/ at the root.
set -uo pipefail
TK="$(cd "$(dirname "$0")/../.." && pwd)"; OB="${1:-$TK/bin/lib/obligation-check.sh}"; FX="$TK/tests/wave2/fixtures/look-cover"
command -v git >/dev/null 2>&1 || { echo "SKIP: no git"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/look-cover.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0; N=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n         got: %s\n' "$1" "${2:-}"; }
export MXTK_NO_FETCH=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
unset MXTK_LOOK_COVER_SINCE
OLD=2026-12-28; NEW=2026-12-29; NEW2=2026-12-30

# mk [nowf]: Alpha with one page, Beta with two, made by a row script; one model commit. nowf = no wireframes.
mk() {
  N=$((N+1)); P="$WORK/p$N"; R="$P/design/ui-reviews"
  mkdir -p "$P/$APP" "$P/scripts" "$P/architecture/modules/Alpha" "$P/architecture/modules/Beta" "$R/shots"
  printf '# PROJECT.md\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"; echo m > "$P/${APP}App.mpr"
  printf "(create-page! 'Alpha 'Home)\n(create-page! 'Beta 'Home)\n(create-page! 'Beta 'Item_Edit)\n" > "$P/scripts/01-pages.scm"
  [ "${1:-}" = nowf ] || { mkdir -p "$P/design/wireframes"; echo '<h1>a</h1>' > "$P/design/wireframes/Alpha_Home.html"; }
  git -C "$P" init -q; git -C "$P" add -A; git -C "$P" commit -qm model; H="$(git -C "$P" rev-parse --short HEAD)"; sleep 1
  for w in 1280 390; do head -c 12000 /dev/zero > "$R/shots/s-$w.png"; done
}
# rep <file> <headline> <P1> <page>...: a report in the stage 5 shape; P1 "-" leaves the totals line out.
rep() {
  local f="$R/$1" h="$2" p1="$3" pg w; shift 3
  { echo "<p>$h</p><pre>VALID AT: $H"; echo "Reviewer: review-agent, built none of these pages"
    for pg in "$@"; do
      for w in 1280 390; do echo "PROOF-OF-LOOK: $pg@$w = shots/s-$w.png"; done
      echo "WIREFRAME-MATCH: $pg = match (sections 2 of 2)"
    done; [ "$p1" = - ] || echo "Open totals P1: $p1 · P2: 0"; echo "</pre>"; } > "$f"
}
clean() { rep "ui-review-$1-Alpha.html" '1 of 1 pages' 0 Alpha.Home; rep "ui-review-$1-Beta.html" '2 of 2 pages' 0 Beta.Home Beta.Item_Edit; }
out()  { bash "$OB" "$P" 2>/dev/null; }
row()  { out | grep "^Obligation $1 " | head -1; }
is()   { local l; l="$(row "$2")"; case "$l" in $3) ok "$1" ;; *) bad "$1" "$l" ;; esac; }
says() { local l; l="$(out | grep '^Obligation ' | tr '\n' '~')"; case "$l" in $2) ok "$1" ;; *) bad "$1" "$(tr '~' '\n' <<<"$l" | grep look)" ;; esac; }

for APP in "" "app/"; do
echo "== layout: ${APP:-root} =="
mk; clean "$NEW"
is "C0 each module has its own clean report: PASS 2 of 2" look '*PASS*2 of 2*'
rep "ui-review-$NEW-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit
rep "ui-review-$NEW2-Alpha.html" '2 of 2 pages' 0 Alpha.Home Beta.Home
is "C1 a newer Alpha report that cites a Beta page does not hide Beta's open P1" look '*FAIL*Beta*OPEN P1 1*'
rm "$R/ui-review-$NEW-Beta.html"
is "C2 without a Beta report, Beta is owed" look '*PENDING*1 of 2*NOT DONE: Beta *'
says "C3 and the reason names the file" "*NOT THIS MODULE'S REVIEW: Beta(ui-review-$NEW2-Alpha.html: it is the report of Alpha)*"

mk; rep "ui-review-$NEW.html" '2 of 2 pages' 0 Alpha.Home Beta.Home
is "U1 a report with no module in its name that skips a Beta page is not Beta's" look '*PENDING*1 of 2*NOT DONE: Beta *'
says "U2 and names the page" '*it does not cover Beta.Item_Edit)*'
rep "ui-review-$NEW.html" '3 of 3 pages' 0 Alpha.Home Beta.Home Beta.Item_Edit
is "U3 one report over all pages counts for both" look '*PASS*2 of 2*'
rep "ui-review-$NEW.html" '2 of 3 pages' 0 Alpha.Home Beta.Home; echo 'NOT DONE: Beta.Item_Edit — opened by a scheduled job only' >> "$R/ui-review-$NEW.html"
is "U4 a page listed as NOT DONE with its reason is covered" look '*PASS*2 of 2*'
rep "ui-review-$NEW.html" '3 of 3 pages' 0 Alpha.Home Beta.Home Beta.Item_Edit
echo "(create-page! 'Beta 'Later)" > "$P/scripts/02-later.scm"; git -C "$P" add scripts; git -C "$P" commit -qm later
is "U5 a page made after VALID AT does not reopen a closed module" look '*PASS*2 of 2*'
echo "(create-page! 'Alpha 'Item_Edit)" > "$P/scripts/03-same-name.scm"; git -C "$P" add scripts; git -C "$P" commit -qm same-name
is "U5b also when another module already had a page of that name" look '*PASS*2 of 2*'
rep "ui-review-$NEW2-shell.html" '2 of 2 shell surfaces' 0 Alpha.Home Beta.Home; rm "$R/ui-review-$NEW.html"
is "U6 a shell report under the old name discharges nothing" look '*PENDING*0 of 2*'

mk; clean "$NEW"; rep "shell-review-$NEW.html" '3 of 3 shell surfaces' 2 Alpha.Home Beta.Home
is "S1 an open P1 in the shell report holds the row" look "*FAIL*shell(shell-review-$NEW.html: OPEN P1 2*"
rep "shell-review-$NEW2.html" '3 of 3 shell surfaces' 0 Alpha.Home Beta.Home
is "S2 a newer clean shell report closes it" look '*PASS*2 of 2*'
rep "shell-review-$NEW2.html" '3 of 3 shell surfaces' - Alpha.Home
is "S3 a shell report without Open totals is not a pass" look '*FAIL*shell(*NO OPEN TOTALS*'
printf 'Waived obligation look/shell: shell judged with the customer\n' >> "$P/PROJECT.md"
is "S4 a register waiver is honoured" look '*PASS*2 of 2*'
mk; mkdir -p "$P/apps/One" "$P/apps/Two"; clean "$NEW"
rep "shell-review-$NEW-One.html" '3 of 3 shell surfaces' 1 Alpha.Home; rep "shell-review-$NEW2-Two.html" '3 of 3 shell surfaces' 0 Beta.Home
is "S5 several apps: the newer clean report of one does not hide the P1 of the other" look "*FAIL*shell-review-$NEW-One.html: OPEN P1 1*"

rep "shell-review-$NEW-One-r2.html" '3 of 3 shell surfaces' 0 Alpha.Home
is "S6 its -r2 of the same day closes it" look '*PASS*2 of 2*'
rm -r "$P/architecture/modules"/* "$P/scripts" "$P/design/ui-reviews/shell-review-$NEW2-Two.html" "$P/design/ui-reviews/shell-review-$NEW-One-r2.html"
is "S7 with no module open for work the shell P1 is still read" look "*FAIL*no module has been opened*shell-review-$NEW-One.html: OPEN P1 1*"

mk; clean "$NEW"; rep "final-look-$NEW.html" '3 of 3 pages, 2 of 2 roles' 2 Alpha.Home Beta.Home Beta.Item_Edit
is "F1 an open P1 in the final look is FAIL" final-look '*FAIL*OPEN P1 2*'
printf '<pre>VALID AT: %s\nPROOF-OF-LOOK: Alpha.Home@1280 = shots/s-1280.png\nOpen totals P1: 0 · P2: 1</pre>\n' "$H" >> "$R/final-look-$NEW.html"
is "F2 an addendum with the new totals closes it" final-look '*PASS*1 of 1*'
rep "final-look-$NEW.html" '3 of 3 pages, 2 of 2 roles' - Alpha.Home Beta.Home Beta.Item_Edit
is "F3 no totals line: not held" final-look '*PASS*1 of 1*'; says "F4 but said" '*final-look-*no *Open totals*'

# R: the round of the same day, in the folder and in a clone where the file times say the opposite.
pair() { # <later VALID AT 0|1>: P1 first, clean second, as final look, shell report and Beta's report
  mk; clean "$NEW"; rep "ui-review-$NEW-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit
  rep "final-look-$NEW.html" '3 of 3 pages, 2 of 2 roles' 1 Alpha.Home Beta.Home Beta.Item_Edit; rep "shell-review-$NEW.html" '3 of 3 shell surfaces' 1 Alpha.Home
  [ "$1" = 0 ] || { echo m2 > "$P/${APP}App.mpr"; git -C "$P" commit -qam fix; sleep 1; H="$(git -C "$P" rev-parse --short HEAD)"; for w in 1280 390; do head -c 12000 /dev/zero > "$R/shots/s-$w.png"; done; }
  rep "ui-review-$NEW-Beta$2.html" '2 of 2 pages' 0 Beta.Home Beta.Item_Edit
  rep "final-look-$NEW$2.html" '3 of 3 pages, 2 of 2 roles' 0 Alpha.Home Beta.Home Beta.Item_Edit; rep "shell-review-$NEW$2.html" '3 of 3 shell surfaces' 0 Alpha.Home
  git -C "$P" add -A; git -C "$P" commit -qm reports
  git clone -q "$P" "$P-clone"; P="$P-clone"; R="$P/design/ui-reviews"; sleep 1
  touch "$R/ui-review-$NEW-Beta.html" "$R/final-look-$NEW.html" "$R/shell-review-$NEW.html"
}
pair 0 -r2
is "R1 clone: -r2 at the same VALID AT wins (look, shell)" look '*PASS*2 of 2*'; is "R2 (final look)" final-look '*PASS*1 of 1*'
pair 1 -b
is "R3 clone: the later VALID AT wins without a -rN (look, shell)" look '*PASS*2 of 2*'; is "R4 (final look)" final-look '*PASS*1 of 1*'
pair 0 -b
is "R5 clone: nothing decides, and the message says so (shell)" look "*FAIL*shell-review-$NEW.html: OPEN P1 1*shell-review-$NEW-b.html has the same day*the one with the open P1 counts*"
is "R6 (final look)" final-look "*FAIL*final-look-$NEW-b.html has the same day*the one with the open P1 counts*"
sleep 1; touch "$R/final-look-$NEW-b.html" "$R/shell-review-$NEW-b.html" "$R/ui-review-$NEW-Beta-b.html"
is "R7 the open P1 wins also when the clean one is the newer file (final look)" final-look "*FAIL*final-look-$NEW.html: OPEN P1 1*"
is "R8 (module, shell)" look "*FAIL*1 of 2*Beta(*OPEN P1 1*ui-review-$NEW-Beta-b.html has the same day*shell-review-$NEW.html: OPEN P1 1*"
sed -i.bak 's/totals P1: 1/totals P1: 0/' "$R/final-look-$NEW.html" "$R/shell-review-$NEW.html" "$R/ui-review-$NEW-Beta.html"
is "R9 both clean: PASS" look '*PASS*2 of 2*'
says "R10 with the NOTE under look" "*Obligation look  *NOTE — Beta(ui-review-$NEW-Beta*was read; ui-review-$NEW-Beta*only the file time decides*shell(shell-review-*was read; shell-review-*only the file time decides*"
says "R11 and under the final look" "*Obligation final-look*NOTE — final-look-*was read; final-look-*only the file time decides*"

# N: a report without a VALID AT of one module (or app) leaves the order of another's alone. Clean at the later commit, P1 at the first.
nostamp() { sed 's/VALID AT: [0-9a-f]*//' "$R/$1" > "$R/x"; mv "$R/x" "$R/$1"; }
later() { echo m2 > "$P/${APP}App.mpr"; git -C "$P" commit -qam fix; H="$(git -C "$P" rev-parse --short HEAD)"; sleep 1; for w in 1280 390; do head -c 12000 /dev/zero > "$R/shots/s-$w.png"; done; }
mk; H1=$H; later; H2=$H; clean "$NEW"; nostamp "ui-review-$NEW-Alpha.html"
rep "ui-review-$NEW-Beta-b.html" '2 of 2 pages' 0 Beta.Home Beta.Item_Edit; H=$H1; rep "ui-review-$NEW-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit
is "N1 Alpha without VALID AT: Beta's clean report at the later commit still wins" look '*PASS*2 of 2*'
rep "ui-review-$NEW-Beta-b.html" '2 of 2 pages' 0 Beta.Home Beta.Item_Edit; H=$H2; rep "ui-review-$NEW-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit; sleep 1; touch "$R/ui-review-$NEW-Beta-b.html"
is "N2 and an older clean Beta report does not" look '*FAIL*1 of 2*Beta(*OPEN P1 1*'
rm "$R"/ui-review-*.html; clean "$NEW"; mkdir -p "$P/apps/One" "$P/apps/Two"
rep "shell-review-$NEW-One.html" '3 of 3 shell surfaces' 0 Alpha.Home; nostamp "shell-review-$NEW-One.html"
rep "shell-review-$NEW-b-Two.html" '3 of 3 shell surfaces' 0 Beta.Home; H=$H1; rep "shell-review-$NEW-Two.html" '3 of 3 shell surfaces' 1 Beta.Home
is "N3 the same per app for the shell" look '*PASS*2 of 2*'

# K: the newer report has an open P1 and cites a shot that is not there; the older one is clean.
gone() { sed 's/s-390\.png/gone-390.png/' "$R/$1" > "$R/x"; mv "$R/x" "$R/$1"; }
mk; clean "$NEW"; rep "ui-review-$NEW2-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit; gone "ui-review-$NEW2-Beta.html"
is "K1 the older clean report does not close Beta; the message names report, P1 and shot" look "*FAIL*1 of 2*Beta(ui-review-$NEW2-Beta.html has OPEN P1 1 and was skipped: *not on disk: Beta.Home@390(shots/gone-390.png)*the older ui-review-$NEW-Beta.html does not close it*"
printf '<pre>VALID AT: %s\nPROOF-OF-LOOK: Beta.Home@1280 = shots/s-1280.png\nOpen totals P1: 0 · P2: 0</pre>\n' "$H" >> "$R/ui-review-$NEW2-Beta.html"
is "K2 once its last totals say P1: 0 nothing is held" look '*PASS*2 of 2*'
mk nowf; clean "$NEW"; rep "ui-review-$NEW-Beta-r2.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit; gone "ui-review-$NEW-Beta-r2.html"
is "K3 the same day with -r2, no wireframes" look "*FAIL*1 of 2*Beta(ui-review-$NEW-Beta-r2.html has OPEN P1 1 and was skipped*gone-390.png*"
mv "$R/ui-review-$NEW-Beta-r2.html" "$R/ui-review-$NEW-Beta-b.html"; touch "$R/ui-review-$NEW-Beta.html"
is "K4 the same day, nothing decides" look "*FAIL*1 of 2*Beta(ui-review-$NEW-Beta-b.html has OPEN P1 1 and was skipped*gone-390.png*"
rep "final-look-$NEW.html" '3 of 3 pages, 2 of 2 roles' 0 Alpha.Home Beta.Home Beta.Item_Edit; rep "final-look-$NEW2.html" '3 of 3 pages, 2 of 2 roles' 1 Alpha.Home Beta.Home Beta.Item_Edit; gone "final-look-$NEW2.html"
is "K5 the final look" final-look "*FAIL*final-look-$NEW2.html has OPEN P1 1 and was skipped*gone-390.png*"
mk; clean 2026-12-26; rep "ui-review-$OLD-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit; gone "ui-review-$OLD-Beta.html"
rep "final-look-2026-12-26.html" '3 of 3 pages, 2 of 2 roles' 0 Alpha.Home Beta.Home Beta.Item_Edit; rep "final-look-$OLD.html" '3 of 3 pages, 2 of 2 roles' 1 Alpha.Home Beta.Home Beta.Item_Edit; gone "final-look-$OLD.html"
is "K6 before the start date: the verdict stays (look)" look '*PASS*2 of 2*'; is "K7 (final look)" final-look '*PASS*1 of 1*'
says "K8 with a NOTE" "*Obligation look  *NOTE — Beta(ui-review-$OLD-Beta.html has OPEN P1 1 and was skipped*gone-390.png*not held*Obligation final-look *NOTE — project(final-look-$OLD.html has OPEN P1 1 and was skipped*not held*"
mk; clean "$NEW"; rep "final-look-$NEW.html" '3 of 3 pages, 2 of 2 roles' 1 Alpha.Home Beta.Home Beta.Item_Edit; later
rep "final-look-$NEW-b.html" '3 of 3 pages, 2 of 2 roles' 0 Alpha.Home Beta.Home Beta.Item_Edit; sed "s/VALID AT: $H/VALID AT: 0badc0de/" "$R/final-look-$NEW-b.html" > "$R/final-look-$NEW-c.html"
is "K9 a final look whose P1 expired does not hold" final-look '*PASS*1 of 1*'
says "K10 and the NOTE says that it was skipped, not that it counts" "*NOTE — final-look-$NEW-*was read; final-look-$NEW.html has the same day and an open P1, but was skipped: the model or theme moved on*"
mk; clean "$NEW"; cp -R "$P" "$WORK/a$N=b"; l="$(cd "$WORK" && { bash "$OB" "a$N=b" 2>/dev/null < <(sleep 20) & w=$!; ( sleep 15; kill $w 2>/dev/null ) >/dev/null 2>&1 & wait $w; } | grep '^Obligation look ' | head -1)"
case "$l" in *PASS*2\ of\ 2*) ok "K11 a relative path with = in it is read, not waited on" ;; *) bad "K11 a relative path with = in it is read, not waited on" "$l" ;; esac

mk; rm "$P/architecture/modules" -r; mkdir -p "$P/architecture/modules/Alpha" "$P/architecture/modules/Beta"
rep "ui-review-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit; rep "ui-review-Alpha.html" '2 of 2 pages' 0 Alpha.Home Beta.Home; git -C "$P" add -A; git -C "$P" commit -qm reports
git clone -q --depth 1 "file://$P" "$P-shallow"; P="$P-shallow"; touch -t 202001010000 "$P/design/ui-reviews/ui-review-Beta.html"
export MXTK_LOOK_COVER_SINCE=2000-01-01 # whatever today is
is "Q1 a shallow clone cannot date an undated report: old, verdict kept" look '*PASS*2 of 2*'; says "Q2 with the NOTE" '*NOTE*Beta(ui-review-Alpha.html: it is the report of Alpha*'; 
mk nowf; rep "ui-review-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit; rep "ui-review-Alpha.html" '1 of 1 pages' 0 Alpha.Home; rep "final-look-all.html" '3 of 3 pages, 2 of 2 roles' 1 Alpha.Home Beta.Home Beta.Item_Edit
git -C "$P" add -A; git -C "$P" commit -qm reports; is "Q3 a full clone holds an undated report's P1" look '*FAIL*Beta(ui-review-Beta.html: OPEN P1 1*'
git clone -q --depth 1 "file://$P" "$P-shallow"; P="$P-shallow"
is "Q4 a shallow one does not" look '*PASS*2 of 2*'; says "Q5 but says so" '*Obligation look  *NOTE — Beta(ui-review-Beta.html has OPEN P1 1) — not held: *shallow clone*'
says "Q6 also for the final look" '*Obligation final-look *NOTE — final-look-all.html has OPEN P1 1 — not held: *shallow clone*'; unset MXTK_LOOK_COVER_SINCE

mk; rep "ui-review-$OLD-Beta.html" '2 of 2 pages' 1 Beta.Home Beta.Item_Edit; sleep 1; rep "ui-review-$OLD-Alpha.html" '2 of 2 pages' 0 Alpha.Home Beta.Home
rep "final-look-$OLD.html" '3 of 3 pages, 2 of 2 roles' 2 Alpha.Home Beta.Home Beta.Item_Edit
is "O1 reports from before the rule keep their verdict (look)" look '*PASS*2 of 2*'
is "O2 (final look)" final-look '*PASS*1 of 1*'
says "O3 with a NOTE that names the open P1 behind it" "*NOTE*Beta(ui-review-$OLD-Alpha.html: it is the report of Alpha; its own ui-review-$OLD-Beta.html has OPEN P1 1)*"
says "O4 and the final look's" "*NOTE — final-look-$OLD.html has OPEN P1 2; not held*"
done

echo "== L: the captured field reports, no wireframes =="
APP=app/; mk nowf; rm -r "$P/architecture/modules"/*; mkdir -p "$P/architecture/modules/Loader" "$P/architecture/modules/Parts" "$R/shots/2026-12-25-look"
printf "(create-page! 'Loader 'Data_Admin)\n(create-page! 'Loader 'Reset_Confirm)\n" > "$P/scripts/01-pages.scm"; git -C "$P" add -A scripts; git -C "$P" commit -qm pages; H="$(git -C "$P" rev-parse --short HEAD)"; sleep 1
cat "$FX"/ui-review-*.html | grep -oE 'shots/2026-12-25-look/[A-Za-z0-9_.-]+' | sort -u | while read -r s; do head -c 12000 /dev/zero > "$R/$s"; done
put() { sed "s/VALID AT: 1d54213/VALID AT: $H/" "$FX/ui-review-2026-12-25-$1.html" > "$R/ui-review-$NEW-$1.html"; }
put Loader; sleep 1; put Parts
is "L1 Loader's open P1 is seen behind the newer Parts report that mentions Loader" look "*FAIL*1 of 2*Loader(ui-review-$NEW-Loader.html: OPEN P1 1 *"
sed -i.bak 's/PROOF-OF-LOOK: Parts (data shown on another module page)/PROOF-OF-LOOK: Loader.Data_Admin/' "$R/ui-review-$NEW-Parts.html"
is "L2 the same when Parts cites the borrowed page by its real name; Parts itself stays closed" look '*FAIL*1 of 2*Loader(*OPEN P1 1 *'
echo "PASS=$PASS FAIL=$FAIL"; [ "$FAIL" = 0 ]
