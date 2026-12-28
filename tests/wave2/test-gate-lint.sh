#!/usr/bin/env bash
# Usage: bash tests/wave2/test-gate-lint.sh [toolkit-root]
# project-bin/mendix-gate.sh lint, on both layouts, against a captured 0.9.0-beta output (fixtures/cli-0.9/check-lint.txt)
# and captured 0.0.7-beta output in both of its forms, its own report and mx's lines (fixtures/cli-0.0.7/CAPTURE.md).
# The stand-in drops the best-practice block when it is given --gnu, as the real CLI does. Offline, ~3 s.
set -uo pipefail
TK="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
FX="$(cd "$(dirname "$0")" && pwd)/fixtures/cli-0.9"; FX7="${FX%/*}/cli-0.0.7"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/lint.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/         /'; }
cat > "$WORK/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX/help.txt" ;;
  "--version "*) cat "$CL_FX/version.txt" ;;
  "app check")
    case " $* " in *" --help "*) [ "${CL_OLD:-0}" = 1 ] || printf "  -b, --best-practice\n  --enable-security-recommendations\n"; exit 0 ;; esac
    [ -z "${CL_ARGS:-}" ] || echo "$*" > "$CL_ARGS"
    case "${CL_MODE:-ok}" in
      unknown) cat "$CL_FX/check-lint-unknown.txt"; exit 0 ;;
      nosum) echo "some other report"; exit 0 ;;
      locked) echo "error: The app could not be opened" >&2; exit 7 ;;
      error) sed 's/^warning CW7665/error CE7665/' "$CL_FX/check-lint.txt"; exit 1 ;;
    esac
    case " $* " in *" --gnu "*) grep -v MXP "$CL_FX/check-lint.txt" ;; *) cat "$CL_FX/check-lint.txt" ;; esac ;;
  *) exit 2 ;;
esac
STUB
mkdir "$WORK/7"; cat > "$WORK/7/mendix-linux" <<'STUB'
#!/bin/sh
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX7/help.txt" ;;
  "--version "*) cat "$CL_FX7/version.txt" ;;
  "check --help") cat "$CL_FX7/check-help.txt" ;;
  "check "*) cat "$CL_FX7/$CL_OUT" ;;
  *) exit 2 ;;
esac
STUB
chmod +x "$WORK/mendix-linux" "$WORK/7/mendix-linux"
# mxcli is a stand-in: it answers with MX_OUT, or per module with MX_DIR/<-m value>.txt (nothing there: no answer, as for a name it does not know).
cat > "$WORK/mxcli" <<'STUB'
#!/bin/sh
echo "$*" >> "$MX_ARGS"; echo "${MX_ERR:-}" >&2; m=""; p=""; prev=""
for a in "$@"; do case "$prev" in -m) m=$a ;; -p) p=$a ;; esac; prev=$a; done
[ -z "${MX_COPY:-}" ] || { echo "$p" > "$MX_COPY"; sleep 20; }
if [ -n "${MX_DIR:-}" ]; then cat "$MX_DIR/$m.txt" 2>/dev/null; else cat "$MX_OUT"; fi; exit 1
STUB
chmod +x "$WORK/mxcli"
PY="$(command -v python3 || command -v python)"  # portability-ok: test host probe
export MXCLI=/none MX_ARGS="$WORK/mxargs"
G() { env -u MENDIX_ENGINE -u MENDIX_METAMODEL MENDIX_BIN="$WORK/mendix-linux" CL_FX="$FX" "${E[@]}" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }
G7() { o=$1; shift; env -u MENDIX_ENGINE -u MENDIX_METAMODEL MENDIX_BIN="$WORK/7/mendix-linux" CL_FX7="$FX7" CL_OUT="$o" sh "$WORK/p/bin/mendix-gate.sh" "$@" 2>&1; }
for lay in . app; do
  rm -rf "$WORK/p"; mkdir -p "$WORK/p/bin" "$WORK/p/$lay/mprcontents"
  for f in mendix-gate.sh mendix-bin.sh mendix-java.sh; do cp "$TK/project-bin/$f" "$WORK/p/bin/"; done
  : > "$WORK/p/$lay/App.mpr"; printf 'Orders\0Catalog\0' > "$WORK/p/$lay/mprcontents/a.mxunit"
  E=(A=1); out="$(G lint Orders Catalog)"; rc=$?
  [ $rc = 0 ] && grep -qE '^ *3 info MXP006' <<<"$out" && grep -qE '^ *8 warning CW0094' <<<"$out" \
    && ok "L1[$lay] findings: exit 0, counted per code, best practices included" || bad "L1[$lay] (rc $rc)" "$out"
  [ "$(grep -c MXP006 "$WORK/p/docs/progress/lint-Orders+Catalog.txt")" -ge 3 ] && ok "L2[$lay] every finding is in the report file" || bad "L2[$lay]"
  [ "$(grep -c . "$WORK/p/docs/progress/GATE-LOG.tsv")" = 1 ] && ok "L3[$lay] no GATE-LOG row (header only)" || bad "L3[$lay]" "$(cat "$WORK/p/docs/progress/GATE-LOG.tsv")"
  out="$(G lint Nope)"; rc=$?; [ $rc = 2 ] && grep -q 'no module named Nope' <<<"$out" && ok "L4[$lay] unknown module: exit 2, not clean" || bad "L4[$lay] (rc $rc)" "$out"
  out="$(G lint)"; rc=$?; [ $rc = 2 ] && ok "L5[$lay] no module: usage" || bad "L5[$lay] (rc $rc)" "$out"
  E=(CL_MODE=error); out="$(G lint Orders)"; rc=$?; [ $rc = 1 ] && grep -q 'error CE7665' <<<"$out" && ok "L6[$lay] an error: exit 1" || bad "L6[$lay] (rc $rc)" "$out"
  E=(CL_MODE=locked); out="$(G lint Orders)"; rc=$?; [ $rc = 2 ] && grep -q 'COULD NOT RUN' <<<"$out" && ok "L7[$lay] the CLI fails: COULD NOT RUN" || bad "L7[$lay] (rc $rc)" "$out"
  E=(CL_OLD=1); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q 'SKIP' <<<"$out" && ok "L8[$lay] a CLI without --best-practice: SKIP" || bad "L8[$lay] (rc $rc)" "$out"
  for f in check-lint.txt check-lint-legacy.txt; do
    out="$(G7 $f lint Orders)"; rc=$?
    [ $rc = 0 ] && grep -q '2 warnings.*5 recommendations' <<<"$out" && grep -qE '^ *2 warning CW0094' <<<"$out" && grep -qE '^ *3 info MXS001' <<<"$out" \
      && ok "L9[$lay] 0.0.7 $f: exit 0, counted per code" || bad "L9[$lay] 0.0.7 $f (rc $rc)" "$out"
  done
  out="$(G7 check-lint-legacy-clean.txt lint Catalog)"; rc=$?; [ $rc = 0 ] && grep -q 'GATE lint Catalog: .*0 errors, 0 warnings' <<<"$out" && ok "L10[$lay] 0.0.7 mx lines, a clean module: exit 0" || bad "L10[$lay] (rc $rc)" "$out"
  E=(A=1); out="$(G lint Order)"; rc=$?; [ $rc = 2 ] && grep -q 'no module named Order ' <<<"$out" && ok "L11[$lay] Order when only Orders exists: exit 2" || bad "L11[$lay] (rc $rc)" "$out"
  printf 'Order\0' > "$WORK/p/$lay/mprcontents/b.mxunit"  # an entity or variable named Order
  E=(CL_MODE=unknown); out="$(G lint Order)"; rc=$?; [ $rc = 2 ] && grep -q 'no module of that name' <<<"$out" && ok "L12[$lay] a name that is no module: the CLI's warning is exit 2" || bad "L12[$lay] (rc $rc)" "$out"
  E=(CL_MODE=nosum); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q 'some other report' <<<"$out" && grep -q SKIP <<<"$out" && ok "L13[$lay] no known summary: the report and SKIP, exit 0" || bad "L13[$lay] (rc $rc)" "$out"
  E=(A=1); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q '^extra rules: SKIP (optional: mxcli' <<<"$out" && ok "L15[$lay] no mxcli: SKIP, exit 0" || bad "L15[$lay] (rc $rc)" "$out"
  E=(MXCLI="$WORK/mxcli" MX_OUT="$FX/mxcli-extra-rules.txt"); cp "$TK"/project-bin/lint-*.star "$WORK/p/bin/" 2>/dev/null; : > "$MX_ARGS"; out="$(G lint Orders)"; rc=$?
  [ $rc = 0 ] && grep -q '^extra rules (mxcli): 7 issues: 1 errors' <<<"$out" && [ "$(grep -cE '^   [12] (CONV020|ERR001|MPR018|SEC008|SEC011)$' <<<"$out")" = 5 ] && grep -q 'SUB_Lost' "$WORK/p/docs/progress/lint-Orders.txt" \
    && ok "L16[$lay] five rules counted, in the report, lint's exit code unchanged" || bad "L16[$lay] (rc $rc)" "$out"
  grep -qE -- '-m Orders' "$WORK/mxargs" && ! grep -qF -- "$WORK/p/" "$WORK/mxargs" && ok "L17[$lay] mxcli gets a copy, never the project" || bad "L17[$lay]" "$(cat "$WORK/mxargs")"
  E=(MXCLI="$WORK/mxcli" MX_OUT=/dev/null MX_ERR="Error: unknown rule id(s): MPR018"); out="$(G lint Orders)"; rc=$?; [ $rc = 0 ] && grep -q 'COULD NOT RUN for Orders, nothing was checked' <<<"$out" && grep -q 'unknown rule' <<<"$out" && ok "L18[$lay] an older mxcli: COULD NOT RUN, not clean" || bad "L18[$lay] (rc $rc)" "$out"
  # two modules: Orders with the captured 7, Catalog with 2 of its own
  mkdir -p "$WORK/mx"; cp "$FX/mxcli-extra-rules.txt" "$WORK/mx/Orders.txt"
  printf '  ! Catalog.SUB_A creates $C without committing it [CONV020]\n\n1 issue: 0 errors, 1 warnings, 0 info\n' > "$WORK/mx/Catalog.txt"
  E=(MXCLI="$WORK/mxcli" MX_DIR="$WORK/mx"); : > "$MX_ARGS"; out="$(G lint Orders Catalog)"; rc=$?
  [ $rc = 0 ] && [ "$(grep -c -- '-m Orders ' "$MX_ARGS")" = 1 ] && [ "$(grep -c -- '-m Catalog ' "$MX_ARGS")" = 1 ] && ! grep -q 'Orders,Catalog' "$MX_ARGS" \
    && grep -q '^extra rules (mxcli): 8 issues: 1 errors, 7 warnings, 0 info in Orders Catalog' <<<"$out" && grep -qE '^   2 CONV020$' <<<"$out" \
    && ok "L19[$lay] two modules: one mxcli run each, the findings added" || bad "L19[$lay] (rc $rc)" "$out"
  grep -q 'GRANT READ' "$WORK/p/docs/progress/lint-Orders+Catalog.txt" && bad "L20[$lay] the report still gives a GRANT statement" \
    || { grep -q "module role those user roles hold, or filter" "$WORK/p/docs/progress/lint-Orders+Catalog.txt" && ok "L20[$lay] the hint stays, without mxcli's GRANT statement" || bad "L20[$lay] hint lost"; }
  rm "$WORK/mx/Catalog.txt"; out="$(G lint Orders Catalog)"; rc=$?
  [ $rc = 0 ] && grep -q '^extra rules: COULD NOT RUN for Catalog' <<<"$out" && grep -q '7 issues: 1 errors, 6 warnings, 0 info in Orders (' <<<"$out" && grep -q '^COULD NOT RUN for: Catalog' "$WORK/p/docs/progress/lint-Orders+Catalog.txt" \
    && ok "L21[$lay] one module without an answer is named, not counted as clean" || bad "L21[$lay] (rc $rc)" "$out"
  echo "No issues found" > "$WORK/mx/Catalog.txt"; out="$(G lint Catalog)"; rc=$?
  [ $rc = 0 ] && grep -q '^extra rules (mxcli): 0 issues.* in Catalog (' <<<"$out" && ok "L22[$lay] a clean module reads 0 issues" || bad "L22[$lay] (rc $rc)" "$out"
  printf '  ! ERR001 inspected NOTHING in Catalog: 9 flows and not one activity in mxcli'"'"'s catalog. [ERR001]\n\n1 issue: 0 errors, 1 warnings, 0 info\n' > "$WORK/mx/Catalog.txt"; out="$(G lint Catalog)"; rc=$?
  [ $rc = 0 ] && grep -q '^extra rules: BLIND, not clean: ERR001 inspected NOTHING in Catalog' <<<"$out" && ! grep -qE '^ +1 ERR001$' <<<"$out" && ok "L23[$lay] a rule that saw nothing is printed as BLIND, not as a finding" || bad "L23[$lay] (rc $rc)" "$out"
  # stopped in the middle (TERM to the whole group, as a tool's time limit or Ctrl-C does): the copy of the model goes too
  if [ -n "$PY" ]; then
    rm -f "$WORK/copy"; mkdir -p "$WORK/tmp"
    env -u MENDIX_ENGINE MENDIX_BIN="$WORK/mendix-linux" CL_FX="$FX" MXCLI="$WORK/mxcli" MX_OUT=/dev/null MX_COPY="$WORK/copy" TMPDIR="$WORK/tmp" "$PY" - "$WORK/p/bin/mendix-gate.sh" "$WORK/copy" <<'PYEOF'
import os, signal, subprocess, sys, time
p = subprocess.Popen(["sh", sys.argv[1], "lint", "Orders"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
for _ in range(150):
    if os.path.exists(sys.argv[2]) and os.path.getsize(sys.argv[2]): break
    time.sleep(0.1)
os.killpg(p.pid, signal.SIGTERM); p.wait(); time.sleep(1)
PYEOF
    c="$(cat "$WORK/copy" 2>/dev/null)"; [ -n "$c" ] && [ ! -e "$(dirname "$c")" ] && ok "L24[$lay] stopped half-way: the copy of the model is removed" || bad "L24[$lay]" "copy: ${c:-never made}"
  else echo "  NOT RUN L24[$lay]: no Python 3"; fi
  rm -f "$WORK/p/bin/"lint-*.star
  E=(CL_ARGS="$WORK/args"); G lint Orders >/dev/null; grep -q -- '--enable-security-recommendations' "$WORK/args" && ok "L14[$lay] the MXS findings are switched on" || bad "L14[$lay]" "$(cat "$WORK/args")"
done
# The two .star files run here as Python: they keep to the part both languages share. Real mxcli reads them as Starlark
# (Go), so this proves the rules' logic, not that mxcli loads them; that needs one run with mxcli (CAPTURE.md has the command).
if [ -n "$PY" ]; then
  cat > "$WORK/rules.py" <<'PYEOF'
import re, sys
class O:
    def __init__(self, **k): self.__dict__.update(k)
def load(f, **api):
    g = dict(matches=lambda s, p: re.search(p, s) is not None, violation=lambda **k: O(**k), location=lambda **k: O(**k), **api)
    exec(compile(open(sys.argv[1] + "/" + f, encoding="utf-8").read(), f, "exec"), g); return g
def pii(name, t="String(200)", cons=False):
    return bool(load("lint-sec008.star",
        entities=lambda: [O(entity_type="Persistent", is_external=False, qualified_name="M.E", module_name="M")],
        attributes_for=lambda q: [O(name=name, data_type=t)],
        permissions_for=lambda q: [O(access_type="READ", member_name="", is_constrained=cons, module_role_name="M.User")])["check"]())
yes = "SSN Ssn ssn CustomerSsn ssn_nr SSNNumber SSN_Nr BSN BSNnummer CustomerBSN bsn_nr Email EmailAddress UserEmail User_Email CustomerEmail IBAN PassportNumber Canadian_Passport DateOfBirth".split()
no = "BusinessName ProcessName ClassName WebsNr DBSNapshot IsEmailConfirmed EmailConfirmed EmailVerified HasEmail email_confirmed is_email_sent PasswordRequired Name Status".split()
for n in yes: print("ok" if pii(n) else "BAD", "SEC008 reports", n)
for n in no: print("BAD" if pii(n) else "ok", "SEC008 leaves", n)
print("ok" if not pii("Email", "Boolean") else "BAD", "SEC008 leaves a Boolean named Email")
print("ok" if not pii("Email", cons=True) else "BAD", "SEC008 leaves a constrained read")
def err(acts, mods=("Orders", "Catalog")):
    fl = [O(module_name=m, microflow_type="MICROFLOW", qualified_name=m + ".SUB_%d" % i) for m in mods for i in (1, 2)]
    return load("lint-err001.star", microflows=lambda: fl, activities_for=lambda q, nested=False: acts, refs_from=lambda q: [])["check"]()
act = dict(caption="Get", name="a", activity_type="ActionActivity", action_type="RetrieveAction", log_level="")
for what, acts in (("an old mxcli", [O(**act)]), ("no activities", []), ("an empty column", [O(error_handling_type="", **act)] * 20)):
    v = err(acts); m = sorted(x.location.module for x in v)
    print("ok" if m == ["Catalog", "Orders"] and all("inspected NOTHING in " + x.location.module in x.message for x in v) else "BAD", "ERR001 says it saw nothing in each module:", what, m)
v = err([O(error_handling_type="Continue", **act)], ("Orders",))
print("ok" if len(v) == 2 and "swallowed" in v[0].message else "BAD", "ERR001 still reports a swallowed error")
PYEOF
  out="$("$PY" "$WORK/rules.py" "$TK/project-bin")"; rc=$?
  n=$(grep -c '^ok' <<<"$out"); [ $rc = 0 ] && [ "$n" = 40 ] && ! grep -q '^BAD' <<<"$out" && ok "L25 the two rules' own logic: $n of 40 cases" || bad "L25 $n of 40 (rc $rc)" "$(grep -v '^ok' <<<"$out")"
else echo "  NOT RUN L25: no Python 3"; fi
hits="$(grep -nE 'REFRESH CATALOG|sqlite3|lint-config|_rule"' "$TK"/project-bin/lint-*.star)"; [ -z "$(grep -v 'not in a module "_rule"' <<<"$hits")" ] && ok "L26 no hint names a command this route lacks" || bad "L26" "$hits"
echo "test-gate-lint: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
