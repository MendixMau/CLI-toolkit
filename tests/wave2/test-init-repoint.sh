#!/usr/bin/env bash
# test-init-repoint.sh: init-project.sh --repoint, and the OUTDATED label of sync-project.sh.
# Port of upstream PR #1005, items 1 and 2 (their #996), on this fork's init: it writes the clone's path into more files
# (agent stubs, RESUME.md, the PROJECT.md Toolkit line, the permission rules), so the project is a real scaffold with the
# running clone's path swapped for an old one in every file, single-tree and with the app under app/.
#
# Usage: bash tests/wave2/test-init-repoint.sh [path-to-init-project.sh]
set -uo pipefail
INIT="${1:-$(cd "$(dirname "$0")/../.." && pwd)/bin/init-project.sh}"
NEW="$(cd "$(dirname "$INIT")/.." && pwd)"; INIT="$NEW/bin/init-project.sh"
. "$NEW/bin/lib/portable.sh"; require_py
WORK="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/repoint.XXXXXX")" && pwd -P)" || exit 2; trap 'rm -rf "$WORK"' EXIT
export MXTK_NO_FETCH=1 MXTK_NO_GUIDE=1 MXTK_LEAKGUARD_DENYFILE="$WORK/deny"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n%s\n' "$1" "${2:-}"; }
yes() { if "${@:2}"; then ok "$1"; else bad "$1"; fi; }
no()  { if "${@:2}"; then bad "$1"; else ok "$1"; fi; }
OLD=/fixture/old-clone/toolkit
init() { OUT="$(bash "$INIT" "$P" --no-toolchain "$@" </dev/null 2>&1)"; }
files() { (cd "$P" && grep -rlF "$1" . --exclude-dir=.git --exclude='*.bak-*' | LC_ALL=C sort | tr '\n' ' '); }

for layout in single two; do
  echo "== $layout"
  P="$WORK/$layout"; mkdir -p "$P"; [ "$layout" = two ] && mkdir "$P/app"
  init; HAS="$(files "$NEW")"
  no "init runs without a shell error" grep -q "syntax error\|command not found" <<<"$OUT"
  yes "and CLAUDE.local.md keeps its upstream/<path> sentence whole" grep -qF 'A path written `upstream/<path>` is not in this kit' "$P/CLAUDE.local.md"
  for f in ./CLAUDE.local.md ./PROJECT.md ./docs/progress/RESUME.md ./.claude/settings.json ./.claude/settings.local.json; do
    case " $HAS" in *" $f "*) ;; *) echo "FIXTURE ERROR: init wrote no clone path into $f"; exit 2 ;; esac; done
  (cd "$P" && for f in $HAS; do sed "s#$NEW#$OLD#g" "$f" > "$f.t" && cat "$f.t" > "$f"; rm "$f.t"; done)
  printf 'Paths: %s-2/bin/x.sh /mnt%s/bin/y.sh and %s.\n' "$OLD" "$OLD" "$OLD" >> "$P/CLAUDE.local.md"
  printf '\nDecision of 2026-11-02: moved off %s\n' "$OLD" >> "$P/PROJECT.md"
  cp "$P/CLAUDE.local.md" "$WORK/before"
  # single: init first (it only says so, and adds this clone's own rules beside the old ones), then --repoint.
  # two: --repoint at once.
  LOCAL=".claude/settings.local.json"
  if [ "$layout" = single ]; then
  LOCAL=""; init
  [ "$(grep -c "NOTE: this project points at another toolkit clone ($OLD), not at $NEW" <<<"$OUT")" = 1 ] && ok "without the flag: one line names the other clone" || bad "no note" "$OUT"
  yes "without the flag: CLAUDE.local.md is untouched" cmp -s "$WORK/before" "$P/CLAUDE.local.md"
  fi
  init --repoint
  for f in CLAUDE.local.md PROJECT.md docs/progress/RESUME.md .claude/settings.json $LOCAL .claude/agents/ba-agent.md; do
    grep -qF "Repointed: $f (" <<<"$OUT" && ok "reported: $f" || bad "not reported: $f" "$OUT"; done
  [ "$(files "$OLD/")" = "./CLAUDE.local.md " ] && ok "no file still uses the old clone (only the planted look-alike line holds it)" || bad "old clone left in: $(files "$OLD/")"
  yes "a path that only starts with the old one is left alone" grep -qF "Paths: $OLD-2/bin/x.sh /mnt$OLD/bin/y.sh and $NEW." "$P/CLAUDE.local.md"
  yes "PROJECT.md: the Toolkit line moved" grep -q "^Toolkit: $NEW " "$P/PROJECT.md"
  yes "PROJECT.md: a decision that names the old clone is history, kept" grep -qF "moved off $OLD" "$P/PROJECT.md"
  "$PY" - "$P/.claude/settings.json" "$P/.claude/settings.local.json" <<'PY' && ok "settings are valid JSON and hold no rule twice" || bad "settings broken or doubled"
import json, sys
for f in sys.argv[1:]:
    for k, v in json.load(open(f)).get("permissions", {}).items():
        if isinstance(v, list): assert len(v) == len(set(map(str, v))), (f, k)
PY
  init --repoint
  no "a second --repoint changes nothing" grep -q "Repointed:\|points at another" <<<"$OUT"
  yes "and says so" grep -q -- "--repoint: nothing to do" <<<"$OUT"
done
ln -s "$NEW" "$WORK/link"; P="$WORK/single"; sed "s#^\(| Toolkit root | \`\)[^\`]*#\1$WORK/link#" "$P/CLAUDE.local.md" > "$WORK/l" && cat "$WORK/l" > "$P/CLAUDE.local.md"; init
no "the same clone behind a symlink is not another clone" grep -q "points at another" <<<"$OUT"

echo "== sync: an older unedited script is OUTDATED, an edited one is LOCALLY MODIFIED"
TK="$WORK/tk"; mkdir "$TK"; (cd "$NEW" && tar cf - agents bin project-bin project-tests skills templates README.md ROUTING.md ROUTING-MENDIXCLI.md 2>/dev/null) | (cd "$TK" && tar xf -)
G() { git -C "$TK" -c user.email=t@t -c user.name=t "$@"; }; G init -q; G add -A; G commit -qm v1
S="$TK/bin/sync-project.sh"; P="$WORK/s"; mkdir -p "$P/bin"; printf '# PROJECT.md\n' > "$P/PROJECT.md"; cp "$TK"/project-bin/*.sh "$P/bin/"
echo '# v2' >> "$TK/project-bin/row.sh"; echo '# v2' >> "$TK/project-bin/mendix-gate.sh"; G commit -qam v2
echo '# local hardening' >> "$P/bin/mendix-gate.sh"; cp "$P/bin/row.sh" "$WORK/row"
OUT="$(bash "$S" "$P" --no-refresh 2>&1)"
yes "--no-refresh keeps the older copy" cmp -s "$P/bin/row.sh" "$WORK/row"
grep -q "OUTDATED (unedited): bin/row.sh is an older toolkit copy of 20" <<<"$OUT" && ok "labelled OUTDATED, with its date" || bad "no OUTDATED label" "$(grep row.sh <<<"$OUT")"
CMD="$(sed -n 's/.*Upgrade it (nothing local to lose): \(.*--upgrade-bin row.sh\).*/\1/p' <<<"$OUT" | head -1)"
no "an edited script is never called OUTDATED" grep -q "OUTDATED.*mendix-gate.sh" <<<"$OUT"
yes "it is called LOCALLY MODIFIED" grep -q "bin/mendix-gate.sh is LOCALLY MODIFIED" <<<"$OUT"
OUT="$(bash "$S" "$P" --no-refresh --only-bin row.sh 2>&1)"
yes "--only-bin prints the label and its command too" grep -q "OUTDATED (unedited): bin/row.sh" <<<"$OUT"
[ -n "$CMD" ] && bash -c "$CMD" >/dev/null 2>&1; yes "the printed command, run as printed, upgrades it" cmp -s "$P/bin/row.sh" "$TK/project-bin/row.sh"
yes "and leaves the edited script alone" grep -q 'local hardening' "$P/bin/mendix-gate.sh"
echo "passed $PASS, failed $FAIL"; [ "$FAIL" = 0 ]
