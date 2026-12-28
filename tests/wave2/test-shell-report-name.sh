#!/usr/bin/env bash
# Usage: bash tests/wave2/test-shell-report-name.sh [toolkit-root]
#
# The shell reviewer's report (skills/fast-look.md "Several reviewers at once", step 3) cites one page of every module. The
# look obligation takes the newest ui-review-* file that mentions a module as that module's review (_ob_find), so under
# that name a shell report discharged modules nobody reviewed and hid an open P1 (review of PR #125).
#   A  control, the old name in reports dated before 2026-12-29: false green (from that date the check refuses it: test-look-cover.sh)
#   B  the names the skill gives (read from the skill, not kept here): modules stay owed, an open P1 stays FAIL,
#      and the sign-in file discharges theme.login and nothing else
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"; OB="$TK/bin/lib/obligation-check.sh"; SK="$TK/skills/fast-look.md"
command -v git >/dev/null 2>&1 || { echo "SKIP: no git"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/shell-report.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n         got: %s\n' "$1" "${2:-}"; }
export MXTK_NO_FETCH=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
SHELL_NAME="$(grep -oE 'design/ui-reviews/[a-z-]+-<date>\.html' "$SK" | head -1 | sed 's#.*/##; s/<date>/2026-12-23/')"
SIGN_NAME="$(grep -oE 'ui-review-<date>-signin\.html' "$SK" | head -1 | sed 's/<date>/2026-12-23/')"
[ -n "$SHELL_NAME" ] && [ -n "$SIGN_NAME" ] && ok "N1 the skill names both files: $SHELL_NAME, $SIGN_NAME" || { bad "N1 file names not found in fast-look.md" "$SHELL_NAME|$SIGN_NAME"; echo "PASS=$PASS FAIL=$FAIL"; exit 1; }

# mk <name>: two modules with a wireframe each, a branded sign-in page when $2 = login, one model commit.
mk() {
  P="$WORK/$1"; R="$P/design/ui-reviews"; mkdir -p "$P/architecture/modules/Alpha" "$P/architecture/modules/Beta" "$P/design/wireframes" "$R/shots"
  printf '# PROJECT.md\n\nEntry mode: requirements-driven\n' > "$P/PROJECT.md"; echo m > "$P/App.mpr"
  echo '<h1>a</h1>' > "$P/design/wireframes/Alpha_Home.html"; echo '<h1>b</h1>' > "$P/design/wireframes/Beta_Home.html"
  [ "${2:-}" = login ] && { mkdir -p "$P/theme/web"; echo '<h1>Our app</h1>' > "$P/theme/web/login.html"; }
  git -C "$P" init -q; git -C "$P" add -A; git -C "$P" commit -qm model; H="$(git -C "$P" rev-parse --short HEAD)"; sleep 1
  for f in Alpha Beta login; do for w in 1280 390; do head -c 12000 /dev/urandom > "$R/shots/$f-$w.png"; done; done
}
# rep <file> <headline> <P1> <page>...: a report in the stage 5 shape.
rep() {
  local f="$R/$1" h="$2" p1="$3" pg w n; shift 3
  { echo "<p>$h</p><pre>VALID AT: $H"; echo "Reviewer: review-agent, built none of these pages"
    for pg in "$@"; do
      n="${pg%%.*}"; [ "$pg" = theme.login ] && n=login
      for w in 1280 390; do echo "PROOF-OF-LOOK: $pg@$w = shots/$n-$w.png"; done
      [ "$pg" = theme.login ] || echo "WIREFRAME-MATCH: $pg = match"
    done; echo "Open totals P1: $p1 · P2: 0</pre>"; } > "$f"
}
look() { bash "$OB" "$P" 2>/dev/null | grep '^Obligation look ' | head -1; }

echo "== A: control, the shell report under a ui-review name =="
mk a; rep ui-review-2026-12-23-shell.html '2 of 2 shell surfaces' 0 Alpha.Home Beta.Home; l="$(look)"
case "$l" in *PASS*"2 of 2"*) ok "A1 the hole: no module was reviewed and look reads PASS 2 of 2" ;;
  '') bad "A1 no look line at all" ;; *) ok "A1 the check itself no longer accepts it ($(printf '%s' "$l" | cut -c1-60))" ;; esac
mk a2; rep ui-review-2026-12-22-Alpha.html '1 of 1 pages' 1 Alpha.Home; rep ui-review-2026-12-22-Beta.html '1 of 1 pages' 0 Beta.Home; l="$(look)"
case "$l" in *FAIL*"OPEN P1 1"*) ok "A2 a module report with an open P1 is FAIL" ;; *) bad "A2" "$l" ;; esac
rep ui-review-2026-12-23-shell.html '2 of 2 shell surfaces' 0 Alpha.Home Beta.Home; l="$(look)"
case "$l" in *PASS*) ok "A3 the hole: a newer shell report hides the open P1" ;; '') bad "A3 no look line at all" ;; *) ok "A3 the check itself no longer accepts it" ;; esac

echo "== B: the names the skill gives =="
mk b login; rep "$SHELL_NAME" '3 of 3 shell surfaces' 0 theme.login Alpha.Home Beta.Home; l="$(look)"
case "$l" in *PASS*) bad "B1 the shell report discharged something" "$l" ;; *"0 of 3"*Alpha*Beta*theme.login*) ok "B1 a shell report alone discharges nothing (0 of 3)" ;; *) bad "B1" "$l" ;; esac
rep "$SIGN_NAME" '1 of 1 pages' 0 theme.login; l="$(look)"
case "$l" in *"1 of 3"*"NOT DONE: Alpha Beta"*) ok "B2 the sign-in file discharges theme.login, and only that" ;; *) bad "B2" "$l" ;; esac
rep ui-review-2026-12-22-Alpha.html '1 of 1 pages' 1 Alpha.Home; rep ui-review-2026-12-22-Beta.html '1 of 1 pages' 0 Beta.Home; l="$(look)"
case "$l" in *FAIL*"2 of 3"*Alpha*"OPEN P1 1"*) ok "B3 an open P1 stays FAIL beside a newer shell report" ;; *) bad "B3" "$l" ;; esac
rep ui-review-2026-12-23-Alpha.html '1 of 1 pages' 0 Alpha.Home; l="$(look)"
case "$l" in *PASS*"3 of 3"*) ok "B4 the module's own clean report closes it: PASS 3 of 3" ;; *) bad "B4" "$l" ;; esac
echo "PASS=$PASS FAIL=$FAIL"; [ "$FAIL" = 0 ]
