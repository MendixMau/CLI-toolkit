#!/usr/bin/env bash
# Usage: bash tests/wave2/test-row-close.sh project-bin/row-close.sh
#
# bin/row-close.sh: one call writes the time log, the metrics line and the plan's State cell and commits them with the named
# paths, and nothing else; again changes nothing; it refuses without a passing gate. On both layouts (.mpr at the root, under
# app/), in a folder with a space, with the real git hooks of the kit.
# Golden input: the plan is CAPTURED (fixtures/row-trailer/build-plan.md, SOURCE.txt) with its built rows opened again; the
# GATE-LOG rows are written by the real bin/mendix-gate.sh over a CAPTURED `mendix app check` output (fixtures/cli-0.9).
set -uo pipefail
SUT="${1:?usage: test-row-close.sh /path/to/project-bin/row-close.sh}"; case "$SUT" in /*) ;; *) SUT="$PWD/$SUT" ;; esac
PB="$(cd "$(dirname "$SUT")" && pwd)"; FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/row-close.XXXXXX")" || exit 2; trap '[ -n "${KEEP:-}" ] || rm -rf "${WORK:?}"' EXIT
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
. "$PB/../bin/lib/mendix-project-files.sh"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -10 | sed 's/^/       /'; }
t() { local n="$1"; shift; if "$@"; then ok "$n"; else bad "$n" "rc=$rc $out"; fi; }
has() { case "$out" in *"$1"*) return 0 ;; esac; return 1; }
PLAN=architecture/build-plan.md; GL=docs/progress/GATE-LOG.tsv
cat > "$WORK/mendix-linux" <<'S'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$RC_FX/help.txt" ;; "--version "*) cat "$RC_FX/version.txt" ;;
  "app check") cat "$RC_FX/check-pass.txt"; exit "$(cat "$RC_RC")" ;;
esac
S
chmod +x "$WORK/mendix-linux"; export RC_FX="$FX/cli-0.9" RC_RC="$WORK/check-rc" MENDIX_BIN="$WORK/mendix-linux"; echo 0 > "$RC_RC"
unset MENDIX_ENGINE MENDIX_METAMODEL 2>/dev/null
mk() {  # mk <name> <dir of the .mpr>: a committed project, rows 03, 05, 04 and 15 open, hooks on
  d="$WORK/$1"; A="$2"; mkdir -p "$d/bin" "$d/architecture" "$d/scripts" "$d/docs/progress" "$d/$A/mprcontents/ab"
  for f in row-close.sh row.sh _claims.sh mendix-bin.sh mendix-java.sh mendix-gate.sh commit-guard.sh check-staged-secrets.sh; do cp "$PB/$f" "$d/bin/"; done
  awk -F'|' 'BEGIN { OFS = "|" } $2 ~ /^ (03|05|04|15) $/ { $(NF-1) = " not built " } { print }' "$FX/row-trailer/build-plan.md" > "$d/$PLAN"
  echo m0 > "$d/$A/App.mpr"; echo u0 > "$d/$A/mprcontents/ab/u.mxunit"; echo note > "$d/other.md"
  (cd "$d" && git init -q && git add -A && git commit -qm base); mxtk_hooks_ensure "$d" >/dev/null 2>&1; echo 0 > "$RC_RC"
  M="${A#.}"; M="${M:+$M/}"; model="${M}App.mpr ${M}mprcontents"
}
replan() { "$@" "$d/$PLAN" > "$WORK/plan.new" && cp "$WORK/plan.new" "$d/$PLAN"; }   # replan <filter...>
work() { echo "; row $1" > "$d/scripts/$1.scm"; echo "$1 $RANDOM" > "$d/$A/App.mpr"; echo "$1" > "$d/$A/mprcontents/ab/u-$1.mxunit"; past; }
past() { find "$d/$A" \( -name '*.mpr' -o -name '*.mxunit' \) -exec touch -t 202612010000 {} +; }   # the log keeps whole seconds; a real save is seconds before its check
gate() { sh "$d/bin/mendix-gate.sh" check "$1" >/dev/null 2>&1; }
rc_() { out="$(cd "$d" && bash bin/row-close.sh "$@" 2>&1)"; rc=$?; }
state() { awk -F'|' -v r=" $1 " '$2 == r { print $(NF-1); exit }' "$d/$PLAN"; }
snap() { (cd "$d" && git rev-parse HEAD && git status --porcelain && cat docs/progress/*.md "$PLAN" 2>/dev/null) | cksum; }
files() { (cd "$d" && git show --name-only --format= HEAD | LC_ALL=C sort | tr '\n' ' '); }
plan_delta() { git -C "$d" show --numstat --format= HEAD -- "$PLAN" | cut -f1,2 | tr '\t' /; }

for A in . app; do
  echo "== .mpr in $A: happy path, dry run, again =="
  mk "p $A" "$A"; work 03-domain; gate 03; echo mine >> "$d/other.md"; echo staged > "$d/peer.md"; git -C "$d" add peer.md
  s="$(snap)"; rc_ 03 --dry-run --note "Domain" scripts/03-domain.scm $model $GL
  t "--dry-run says the log, the plan and the commit, exit 0" eval '[ $rc = 0 ] && has "would add to docs/progress/TIMELOG.md: | 03 |" && has "would add to docs/progress/METRICS.md" && has "would mark row 03" && has "would commit \"Row 03: Domain\""'
  t "and writes nothing" [ "$(snap)" = "$s" ]
  rc_ 03 scripts/03-domain.scm $model $GL -m "Co-Authored-By: A <a@example.com>"
  t "closed, exit 0" eval '[ $rc = 0 ] && has "row 03 closed, commit"'
  want="$(printf '%s\n' $GL $PLAN docs/progress/METRICS.md docs/progress/TIMELOG.md scripts/03-domain.scm "${M}App.mpr" "${M}mprcontents/ab/u-03-domain.mxunit" | LC_ALL=C sort | tr '\n' ' ')"
  t "the commit holds the three files and the named paths" [ "$(files)" = "$want" ]
  t "a peer's staged file and an unnamed change are not in it, and stay as they were" [ "$(git -C "$d" status --porcelain | tr '\n' ';')" = " M other.md;A  peer.md;" ]
  t "State is built, the other rows are untouched" eval '[ "$(state 03)" = " built " ] && [ "$(plan_delta)" = 1/1 ]'
  out="$(git -C "$d" log -1 --format=%B)"
  t "message: Row 03, what the plan says it produces, Row: and Claims: trailers, the -m paragraph" eval 'has "Row 03: enums RequestStatus" && has "
Row: 03
Claims: /" && has "Co-Authored-By: A"'
  t "metrics: start, end, gate and loops from the gate log" grep -qE '^\| 03 \| 20[0-9: -]+ \| 20[0-9: -]+ \| check PASS \| 1 \|$' "$d/docs/progress/METRICS.md"
  s="$(snap)"; rc_ 03 scripts/03-domain.scm $model $GL
  t "again: exit 0, nothing changed" eval '[ $rc = 0 ] && has "already closed; nothing changed" && [ "$(snap)" = "$s" ]'
  rc_ 03-domain; t "the script's name is its row (what row.sh apply prints)" eval '[ $rc = 0 ] && has "row 03 is already closed"'
  work 05-masterdata; rc_ 3; t "again after the next row moved the model, spelled 3: the same" eval '[ $rc = 0 ] && has "row 03 is already closed"'

  echo "== .mpr in $A: refusals write nothing =="
  s="$(snap)"; rc_ 05 scripts/05-masterdata.scm $model; t "no gate run: refused, with the command" eval '[ $rc = 1 ] && has "no gate run of it" && has "mendix-gate.sh check 05" && [ "$(snap)" = "$s" ]'
  echo 1 > "$RC_RC"; gate 05-masterdata; s="$(snap)"; rc_ 05 scripts/05-masterdata.scm $model $GL; t "the gate failed: refused" eval '[ $rc = 1 ] && has "is FAIL" && [ "$(snap)" = "$s" ]'
  echo 0 > "$RC_RC"; gate 05-masterdata; s="$(snap)"; rc_ 05 scripts/05-masterdata.scm; t "the model is not named: refused with the full command" eval '[ $rc = 1 ] && has "bin/row-close.sh 05 scripts/05-masterdata.scm ${M}App.mpr ${M}mprcontents $GL" && [ "$(snap)" = "$s" ]'
  touch -t 209901010000 "$d/$A/mprcontents/ab/u-05-masterdata.mxunit"; rc_ 05 scripts/05-masterdata.scm $model $GL; t "a model still newer than the check it ran: refused" eval '[ $rc = 1 ] && has "changed after the last gate run" && [ "$(snap)" = "$s" ]'
  past; echo 1 > "$RC_RC"; touch "$d/$A/App.mpr"; sleep 1.1; touch "$d/$A/App.mpr"; rc_ 05 scripts/05-masterdata.scm $model $GL; t "the model changed after the gate and the check now fails: refused" eval '[ $rc = 1 ] && has "running bin/mendix-gate.sh check 05" && has "is FAIL" && [ "$(snap)" = "$s" ]'
  echo 0 > "$RC_RC"; past; gate 05-masterdata; gate 05
  cp "$d/.git/hooks/pre-commit" "$WORK/hook"; printf '#!/bin/sh\necho no-thanks; exit 1\n' > "$d/.git/hooks/pre-commit"; s="$(snap)"; rc_ 05 scripts/05-masterdata.scm $model $GL
  t "a hook refuses the commit: log, plan and index are put back" eval '[ $rc = 1 ] && has no-thanks && has "not closed" && [ "$(snap)" = "$s" ]'
  cp "$WORK/hook" "$d/.git/hooks/pre-commit"; rc_ 05 scripts/05-masterdata.scm $model $GL
  t "then the same command closes it; the gate runs are its loops, in one table" eval '[ $rc = 0 ] && grep -q "| check PASS | 6 |$" "$d/docs/progress/METRICS.md" && [ "$(grep -c "^| Row " "$d/docs/progress/METRICS.md")" = 1 ]'
done

echo "== the model changed after its gate (demo users taken out): the check runs here =="
mk scrub app; work 03-domain; gate 03; sleep 1.1; echo scrubbed > "$d/app/App.mpr"; rc_ 03 --dry-run scripts/03-domain.scm $model $GL
t "dry run: says it would, runs nothing" eval '[ $rc = 0 ] && has "would run bin/mendix-gate.sh check 03 first" && [ "$(wc -l < "$d/$GL")" -eq 2 ]'
sleep 1.1; rc_ 03 scripts/03-domain.scm $model $GL
t "one check, then closed in the same call, two loops" eval '[ $rc = 0 ] && has "row 03 closed" && grep -q "| check PASS | 2 |$" "$d/docs/progress/METRICS.md"'
d="$WORK/p app"
echo "== each gate guard on its own, a build before the check, a half-closed row, a note on a closed one =="
mk guards app; work 03-domain; echo 1 > "$RC_RC"; gate 03; echo 0 > "$RC_RC"; gate 05; s="$(snap)"; rc_ 03 scripts/03-domain.scm $model $GL
t "this row's check failed, another row's PASS is newer: refused" eval '[ $rc = 1 ] && has "its newest check (log id 03) is FAIL" && [ "$(snap)" = "$s" ]'
gate 03; echo 1 > "$RC_RC"; gate 05; echo 0 > "$RC_RC"; rc_ 03 scripts/03-domain.scm $model $GL
t "this row passed, another row's FAIL is newer: refused" eval '[ $rc = 1 ] && has "(check of row 05) is FAIL" && [ "$(snap)" = "$s" ]'
awk -F'\t' 'BEGIN { OFS = "\t" } NR == 1 { print; next } NR == 2 { $1 = "2026-12-01 10:00:00"; $3 = "build"; $4 = "PASS"; print }' "$d/$GL" > "$WORK/gl2"; cp "$WORK/gl2" "$d/$GL"; gate 03
rc_ 03 scripts/03-domain.scm $model $GL; t "a check after an older build: the metrics name the newest, check" eval '[ $rc = 0 ] && grep -q "| check PASS | 2 |$" "$d/docs/progress/METRICS.md"'
git -C "$d" reset -q --soft HEAD~1; rc_ 03 scripts/03-domain.scm $model $GL
t "logged and marked but never committed: this run commits it" eval '[ $rc = 0 ] && has "row 03 closed, commit" && [ "$(grep -c "^| 03 " "$d/docs/progress/TIMELOG.md")" = 1 ] && [ -z "$(git -C "$d" status --porcelain)" ]'
work 05-masterdata; rc_ 03 --note "Module done: 3 of 3 pages" scripts/05-masterdata.scm
t "a new --note on a closed row: one more TIMELOG line, committed alone, next row's work left out" eval '[ $rc = 0 ] && has "note on row 03 added, commit" && ! has "row 03 closed" && grep -q "Module done: 3 of 3 pages |$" "$d/docs/progress/TIMELOG.md" && [ "$(files)" = "docs/progress/TIMELOG.md " ] && [ "$(grep -c "^| 03 " "$d/docs/progress/METRICS.md")" = 1 ]'
s="$(snap)"; rc_ 03 --note "Module done: 3 of 3 pages"; t "the same note again: nothing changed" eval '[ $rc = 0 ] && has "nothing changed" && [ "$(snap)" = "$s" ]'
mk shared app; replan awk '{ print } /^\| 03 / { sub(/^\| 03 /, "| 03b "); print }'; git -C "$d" commit -qam plan; work 03-domain; gate 03-domain; s="$(snap)"
rc_ 03-domain scripts/03-domain.scm $model $GL; t "a script two open rows list: refused by its name, both rows named, neither marked" eval '[ $rc = 1 ] && has "more than one row: 03, 03b" && has "by its row id" && [ "$(state 03)$(state 03b)" = " not built  not built " ] && [ "$(snap)" = "$s" ]'
rc_ 03b scripts/03-domain.scm $model $GL; t "by its row id: that row closes, the other stays open" eval '[ $rc = 0 ] && [ "$(state 03)$(state 03b)" = " not built  built " ]'
s="$(snap)"; rc_ 03-domain --note late; t "one of them closed: still refused, no note lands anywhere" eval '[ $rc = 1 ] && has "more than one row" && [ "$(snap)" = "$s" ]'
echo "== rows without a gate, unknown rows, paths =="
rc_ 04; t "a PROVE row without a result: refused" eval '[ $rc = 1 ] && has "a PROVE row has no gate run" && has "--note"'
rc_ 04 --note "5 of 5 roles | matrix"; t "with it: closed; a | in the note stays one cell" eval '[ $rc = 0 ] && [ "$(state 04)" = " built " ] && grep -qF "| PROVE | 5 of 5 roles \\| matrix |" "$d/docs/progress/TIMELOG.md"'
mv "$d/$GL" "$WORK/gl"; rc_ 15 --note x $GL --dry-run; r2=$rc; replan sed 's/^| 15 | HARNESS/| 15 | BUILD/'; rc_ 15 $GL; t "no gate log at all: refused as not gated, not as a wrong path" eval '[ $r2 = 0 ] && [ $rc = 1 ] && has "no gate run of it"'; mv "$WORK/gl" "$d/$GL"; replan sed 's/^| 15 | BUILD/| 15 | HARNESS/'
rc_ 99; t "not in the plan: refused" eval '[ $rc = 1 ] && has "not a row of"'
for p in . "$d" -A ../x nope.md; do rc_ 15 --note x "$p"; t "path '${p#"$WORK"/}': usage, exit 2" [ $rc = 2 ]; done
replan awk -F'|' 'BEGIN { OFS = "|" } $2 == " 15 " { $(NF-1) = " blocked: waits for the owner " } { print }'
rc_ 15 --note x; t "a State somebody holds: refused" eval '[ $rc = 1 ] && has "blocked: waits"'

echo "== reopened, multi-script row, CRLF plan, own METRICS.md, no plan =="
mk re app; work 03-domain; gate 03; rc_ 03 scripts/03-domain.scm $model $GL; replan sed '/^| 03 /s/| built |/| partial |/'
sleep 1; work 03b; gate 03; rc_ 03 scripts/03b.scm $model $GL; t "reopened row: closed again with a second line" eval '[ $rc = 0 ] && [ "$(grep -c "^| 03 " "$d/docs/progress/TIMELOG.md")" = 2 ]'
replan sed '/^| 05 /s#`scripts/05-masterdata.scm`#`scripts/050-a.scm`, `scripts/051-b.scm`#'; work 050-a; work 051-b; gate 050-a
rc_ 05 scripts/050-a.scm scripts/051-b.scm $model $GL; t "a row of two scripts, one gated: refused, naming the other" eval '[ $rc = 1 ] && has "051-b.scm has no gate run"'
gate 051-b; rc_ 05 scripts/050-a.scm scripts/051-b.scm $model $GL; t "both gated: closed" [ $rc = 0 ]
mk crlf app; replan awk '{ printf "%s\r\n", $0 }'; printf '# Metrics\n\n| row | start | end | gate | loops |\n|---|---|---|---|---|\n| 02 | 10:00 | 10:20 | PASS | 1 |' > "$d/docs/progress/METRICS.md"
git -C "$d" add -A; git -C "$d" commit -qm crlf; work 03-domain; gate 03; rc_ 03 scripts/03-domain.scm $model $GL
t "CRLF plan: one line changed, its line end kept" eval '[ $rc = 0 ] && [ "$(plan_delta)" = 1/1 ] && [ "$(state 03)" = " built " ]'
t "an own METRICS.md keeps its lines; ours start a new table" eval 'grep -q "^| 02 | 10:00 | 10:20 | PASS | 1 |$" "$d/docs/progress/METRICS.md" && [ "$(grep -c "^| Row | Start " "$d/docs/progress/METRICS.md")" = 1 ]'
mk noplan app; git -C "$d" rm -q "$PLAN"; git -C "$d" commit -qm noplan; work 7; gate 7; rc_ 7 --note "Inbox" scripts/7.scm $model $GL
t "no plan: logged and committed, and said" eval '[ $rc = 0 ] && has "no architecture/build-plan.md" && [ "$(git -C "$d" log -1 --format=%s)" = "Row 7: Inbox" ]'
s="$(snap)"; rc_ 7 scripts/7.scm; t "and again: nothing changed" eval '[ $rc = 0 ] && has "already closed" && [ "$(snap)" = "$s" ]'
mk ign app; echo docs/progress/ > "$d/.gitignore"; git -C "$d" add .gitignore; git -C "$d" commit -qm i; work 03-domain; gate 03; rc_ 03 scripts/03-domain.scm $model
t "an ignored log folder: written, said, not in the commit" eval '[ $rc = 0 ] && has "git ignores docs/progress/TIMELOG.md" && [ -s "$d/docs/progress/TIMELOG.md" ]'

echo "row-close: $PASS passed, $FAIL failed"; [ "$FAIL" = 0 ]
