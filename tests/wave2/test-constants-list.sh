#!/usr/bin/env bash
# Usage: bash tests/wave2/test-constants-list.sh [toolkit-root]
# project-bin/mendix-constants.sh list on every layout, against captured CLI output (fixtures/constants-list/CAPTURE.md).
# A stand-in CLI prints the captures and refuses a run without --dry-run (exit 7: it would take the write lock). Offline, ~3 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"; TK="$(cd "$TK" && pwd)"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/constants list.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT  # a space in the path on purpose
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -12 | sed 's/^/         /'; }
cat > "$WORK/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX/cli-0.9/help.txt" ;;
  "script run")
    [ -f "$3" ] && [ -f "$4" ] || exit 3
    case " $* " in *" --dry-run "*) ;; *) exit 7 ;; esac
    case "$CL_MODE" in
      ok) cat "$CL_FX/constants-list/run.txt" ;;
      crlf) sed "s/\$/$(printf '\r')/" "$CL_FX/constants-list/run.txt" ;;
      renamed|noconfig|credential) cat "$CL_FX/constants-list/run-$CL_MODE.txt" ;;
      cut) head -5 "$CL_FX/constants-list/run.txt" ;;
      fuel) cat "$CL_FX/constants-list/run-fuel.err" >&2; exit 64 ;;
    esac ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$WORK/mendix-linux"
L() { env -u MENDIX_ENGINE -u MENDIX_METAMODEL -u MENDIX_PROJECT MENDIX_BIN="$WORK/mendix-linux" CL_FX="$FX" CL_MODE="$1" sh "$P/bin/mendix-constants.sh" list 2>&1; }
for lay in . app apps/Hub; do
  P="$WORK/p"; rm -rf "$P"; mkdir -p "$P/bin" "$P/docs" "$P/$lay"; echo m > "$P/$lay/App.mpr"
  for f in mendix-constants.sh handover-facts.scm mendix-bin.sh mendix-java.sh; do cp "$TK/project-bin/$f" "$P/bin/"; done
  out="$(L ok)"; rc=$?
  [ $rc = 0 ] && grep -qx 'constants: 11 in App.mpr (Mendix 11.18.0), 1 CLIENT-SECRET, 2 EMPTY, 1 LOCAL-URL, 2 MODEL-SECRET, 1 SENTINEL, 4 SET' <<<"$out" \
    && ok "L1[$lay] the total and one count per verdict, findings are exit 0" || bad "L1[$lay] (rc $rc)" "$out"
done
[ "$(grep -c '^| [A-Za-z]*\.[A-Za-z]* |' <<<"$out")" = 11 ] && ok "L2 one row per constant" || bad "L2" "$out"
miss=""; while IFS= read -r l; do grep -qxF -- "$l" <<<"$out" || miss="$miss$l
"; done <<'ROWS'
| MyFirstModule.WidgetApiKey | CLIENT-SECRET | String | yes | no | ? |
| MyFirstModule.EncryptionKey | EMPTY | String | no | yes, in git | ? |
| MyFirstModule.PartnerUser | EMPTY | String | no | yes, this machine only | ? |
| MyFirstModule.PartnerUrl | LOCAL-URL | String | no | no | ? |
| MyFirstModule.PartnerPassword | MODEL-SECRET | String | no | no | ? |
| MyFirstModule.PartnerFeed | MODEL-SECRET | String | no | no | ? |
| MyFirstModule.PartnerToken | SENTINEL | String | no | no | ? |
| MyFirstModule.MailFrom | SET | String | no | yes, in git | ? |
| MyFirstModule.PageSize | SET | Integer | no | no | the model default |
| FeedbackModule.LocalStorageKey | SET | String | yes | no | the model default |
| demo_administrator | Administrator |
demo users in the model: 2 (the feature is on); security level CheckNothing; administrator MxAdmin
start-up flow: MyFirstModule.ASU_Start; scheduled events: 1: MyFirstModule.SCE_Nightly (off)
ROWS
[ -z "$miss" ] && ok "L3 each verdict as sample.scm made it, the demo users, the start-up flow and the event" || bad "L3 missing rows" "$miss"
grep -qE 'Sample-value|example\.com|localhost' "$FX/constants-list/run.txt" "$FX/constants-list/run-renamed.txt" && bad "L4 a value in the real CLI output" || ok "L4 no value in what the script printed (captured from the real CLI)"
[ -e "$P/docs/progress" ] && bad "L5 it wrote a file" || ok "L5 a list, not a gate: no file, no GATE-LOG row"
printf 'Waived constant MyFirstModule.PartnerPassword: demo account, burned | see README\r\nWaived constant MyFirstModule.EncryptionKey:\n' > "$P/docs/constants-register.md"
out="$(L ok)"
grep -qxF '| MyFirstModule.PartnerPassword | WAIVED (MODEL-SECRET) | String | no | no | demo account, burned / see README |' <<<"$out" \
  && grep -q ', 2 EMPTY, .*, 1 WAIVED$' <<<"$out" && ok "L6 a register line waives with its reason; without a reason it does not" || bad "L6" "$out"
rm "$P/docs/constants-register.md"
[ "$(L crlf)" = "$(L ok)" ] && ok "L7 CR LF from mendix.exe is read" || bad "L7" "$(L crlf)"
[ "$(L renamed)" = "$(L ok)" ] && ! grep -q "(locate " "$P/bin/handover-facts.scm" && ok "L13 no configuration named Default: the same list (locate raised there: BLIND)" || bad "L13" "$(L renamed)"
out="$(L noconfig)"; rc=$?; [ $rc = 0 ] && grep -q '^constants: 11 ' <<<"$out" && ! grep -q '| yes, ' <<<"$out" && ok "L14 no configuration at all: the list, nothing set locally" || bad "L14 (rc $rc)" "$out"
out="$(L credential | sed -n 's/^| MyFirstModule.Case\([0-9]*\) | \([A-Z-]*\) .*/\1 \2/p' | sort -n | tr '\n' ' ')"; want="$(for i in 1 2 3 4 5 6 7; do printf '%s MODEL-SECRET ' $i; done; for i in 8 9 10 11 12 13 14 15; do printf '%s SET ' $i; done)"
[ "$out" = "$want" ] && ! grep -q 'Sample-v' "$FX/constants-list/run-credential.txt" && ok "L15 seven values that hold a credential under a plain name, eight that do not; none printed" || bad "L15" "$out"
for c in "cut:no complete result" "fuel:exit 64"; do
  out="$(L "${c%%:*}")"; rc=$?
  [ $rc = 2 ] && grep -q "BLIND .*${c#*:}" <<<"$out" && ! grep -q '^constants:' <<<"$out" && ok "L8 ${c%%:*}: BLIND, exit 2, no list" || bad "L8 ${c%%:*} (rc $rc)" "$out"
done
mkdir "$P/apps/Two"; echo m > "$P/apps/Two/Two.mpr"; out="$(L ok)"; rc=$?
[ $rc = 2 ] && grep -q 'MENDIX_PROJECT' <<<"$out" && ok "L9 two apps: BLIND, names MENDIX_PROJECT" || bad "L9 (rc $rc)" "$out"
rm "$P/bin/handover-facts.scm"; out="$(L ok)"; rc=$?; [ $rc = 2 ] && grep -q 'sync-project.sh' <<<"$out" && ok "L10 without its script: BLIND, names the sync" || bad "L10 (rc $rc)" "$out"
grep -q ' handover-facts.scm ' "$TK/bin/lib/install-manifest.sh" && ok "L11 in the install manifest" || bad "L11"
cp "$TK/project-bin/run-settings.scm" "$P/bin/"; sh "$P/bin/mendix-constants.sh" body | grep -q rs-names && [ "$(sh "$P/bin/mendix-constants.sh")" = "$(sh "$P/bin/mendix-constants.sh" body)" ] && ok "L12 body, also as the default, is as before" || bad "L12"
echo "constants-list: $PASS passed, $FAIL failed"; [ "$FAIL" -eq 0 ]
