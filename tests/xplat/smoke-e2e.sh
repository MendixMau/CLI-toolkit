#!/usr/bin/env bash
# tests/xplat/smoke-e2e.sh [<log-dir>] — the end-to-end smoke of the cross-platform workflow, runnable by hand on any
# machine with Mendix CLI, a JDK 25, Python 3 and the 11.18.0 toolchain (ham/CI-CROSS-PLATFORM.md). Modelled on
# ham/INSTALL-CLI.md (the 11.18 blank-app smoke) and skills/mendixcli-build-loop.md, but without the MCP server: one row
# goes through `bin/row.sh apply` (mendix script run), the no-server route of the build loop. Command words come from
# mendix_cmds (project-bin/mendix-bin.sh), as in the gate; the row's Scheme is written for the pinned CLI (0.9.0-beta).
#
#   1 cli      bin/mendix-bin.sh resolves `mendix` and it is $MENDIX_CLI_VERSION (default 0.9.0-beta, MXTK_CLI_PIN)
#   2 init     MXTK_NO_GUIDE=1 bin/init-project.sh <scratch> --blank Smoke   (app create --target-version 11.18 + blank-app fix)
#   3 row      scripts/smoke-01.scm (a module, an entity with one attribute, a page) through <scratch>/bin/row.sh apply
#   4 check    `mendix app check <mpr> --gnu --fail-on error` reports 0 errors (the CLI direct, then bin/mendix-gate.sh check)
#   4b secret  bin/run-settings.scm on a copy of the app with a credential-named and a private constant: it runs, names both,
#              and neither its output nor the setting it writes holds the secret
#   5 release  <scratch>/bin/mendix-gate.sh build release: GATE build PASS and GATE package start PASS
#   6 stop     no package runtime left (package.pid), the toolchain's Gradle daemon stopped
#
# Every step prints `SMOKE <n> <step> PASS|FAIL (<s>s)` and writes its output to <log-dir>/<n>-<step>.log; the
# summary goes to <log-dir>/summary.txt. Steps 2-5 depend on the one before: after a FAIL the rest print SKIP, and
# step 6 always runs. Exit 0 only when every step passed, or step 5 is NOT RUN because this Mac has no MxBuild (the CDN
# has none for macOS and no Studio Pro is installed): that prints NOT RUN with the reason, in the result line too, never
# PASS. On Linux and Windows a missing MxBuild is a FAIL. Default <log-dir>: a new mktemp dir.
# The scratch project is a mktemp dir; MXTK_SMOKE_KEEP=1 keeps it.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOG="${1:-$(mktemp -d "${TMPDIR:-/tmp}/mxtk-smoke-log.XXXXXX")}"; mkdir -p "$LOG"; LOG="$(cd "$LOG" && pwd)"
P="$(mktemp -d "${TMPDIR:-/tmp}/mxtk-smoke.XXXXXX")/Smoke"
export MXTK_NO_GUIDE=1 MXTK_NO_REPORT_OPEN=1
export MXTK_LEAKGUARD_DENYFILE="$LOG/leakguard-deny.scratch"
: > "$LOG/summary.txt"
STAMP="$LOG/.smoke-start"; : > "$STAMP"   # gate temp dirs newer than this are this run's
export MENDIX_CLI_VERSION="${MENDIX_CLI_VERSION:-0.9.0-beta}"
export DENO_NO_UPDATE_CHECK=1   # MxBuild 11.18's Deno otherwise asks dl.deno.land on every build
failed=0; skip=0; notrun=""

# step <n> <name> <command...>: runs it unless an earlier step failed; output to the log; one SMOKE line.
step() {
  n=$1; name=$2; shift 2
  if [ "$skip" = 1 ]; then echo "SMOKE $n $name SKIP (an earlier step failed)" | tee -a "$LOG/summary.txt"; return 0; fi
  t0=$(date +%s); "$@" > "$LOG/$n-$name.log" 2>&1; rc=$?; dt=$(( $(date +%s) - t0 ))
  if [ $rc -eq 0 ]; then
    echo "SMOKE $n $name PASS (${dt}s)" | tee -a "$LOG/summary.txt"
    grep -E '^(GATE |PASS |FAIL |package start |release strip|SMOKE-NOTE)' "$LOG/$n-$name.log" | sed 's/^/    /'  # what the PASS stands on
  elif [ $rc -eq 3 ]; then  # a step returns 3 only for a rung this machine cannot run
    notrun="${notrun:+$notrun, }$n $name"
    echo "SMOKE $n $name NOT RUN (${dt}s): $(sed -n 's/^NOT RUN: //p' "$LOG/$n-$name.log" | tail -1)" | tee -a "$LOG/summary.txt"
  else
    echo "SMOKE $n $name FAIL (exit $rc, ${dt}s) — log: $LOG/$n-$name.log" | tee -a "$LOG/summary.txt"
    grep -v '^Picked up' "$LOG/$n-$name.log" | tail -30 | sed 's/^/    /'
    failed=$((failed+1)); skip=1
  fi
}

s_cli() {
  . "$ROOT/project-bin/mendix-bin.sh"
  resolve_mendix_bin_report || return 1
  v=$(mendix_version); echo "version: ${v:-unreadable}"
  [ "$v" = "$MENDIX_CLI_VERSION" ] || { echo "expected Mendix CLI $MENDIX_CLI_VERSION, found ${v:-none}"; return 1; }
  "$MENDIX" toolchain list
}

s_init() {
  bash "$ROOT/bin/init-project.sh" "$P" --blank Smoke || return 1
  echo "Waived stage 4: smoke test, one row and no plan" >> "$P/PROJECT.md"   # row.sh refuses a first script without a plan
  ls "$P"/app/*.mpr && [ -x "$P/bin/row.sh" ] && [ -x "$P/bin/mendix-gate.sh" ]
}

s_row() {
  mkdir -p "$P/scripts"
  # 0.9.0-beta: create-page! takes (module page-datum), the `(page Name (layout L) ...)` form `page-view` prints
  # (`mendix skills show mendix-pages references/constructors.md`); 0.0.7's 5-argument form is MML2003 there.
  cat > "$P/scripts/smoke-01.scm" <<'SCM'
(import (scheme base) (mendix))
(create-module! 'SmokeMod)
(add-entity! (unit 'DomainModel 'SmokeMod) 'Item)
(add-attributes! 'SmokeMod.Item '((Title String)))
(create-page! 'SmokeMod
  '(page SmokeMod.Item_Overview
     (layout Atlas_Core.Atlas_Default)
     (title "Items")
     (placeholder Main (dynamic-text hello "Smoke test" h3))))
SCM
  ( cd "$P" && sh bin/row.sh apply smoke-01 )   # lint, dry run, run with (save!) last, then the check gate
}

s_check() {
  . "$ROOT/project-bin/mendix-bin.sh"; resolve_mendix_bin || return 1; mendix_cmds   # MX_CHECK: app check | check
  mpr=$(ls "$P"/app/*.mpr | head -1)
  # The gate resolves the project's JDK itself; the direct call needs it too (the check runs Java for CE6208).
  # shellcheck disable=SC2034  # root is read by mendix-java.sh (_mxj_major finds the .mpr under it)
  root="$P"; . "$ROOT/project-bin/mendix-java.sh"; resolve_java || return 1
  # shellcheck disable=SC2086  # MX_CHECK is two words on 0.9 ("app check")
  out=$("$MENDIX" $MX_CHECK "$mpr" --gnu --fail-on error 2>&1); rc=$?; printf '%s\n' "$out"
  [ $rc -eq 0 ] || { echo "mendix $MX_CHECK exit $rc"; return 1; }
  printf '%s\n' "$out" | grep -E 'diagnostics: 0 errors' || { echo "no '0 errors' summary line"; return 1; }
  g=$(cd "$P" && sh bin/mendix-gate.sh check smoke-01 2>&1); printf '%s\n' "$g"
  grep -q '^GATE check PASS' <<<"$g"
}

s_secret() {
  . "$ROOT/project-bin/mendix-bin.sh"; resolve_mendix_bin || return 1; mendix_cmds   # MX_RUN: script run
  c="$(dirname "$P")/secret-copy"; rm -rf "$c"; cp -R "$P/app" "$c" || return 1; m=$(ls "$c"/*.mpr | head -1)
  cat > "$c/make.scm" <<'SCM'
(import (scheme base) (mendix))
(create-module! 'Sec)
(create-constant! 'Sec 'ClientSecret 'String "smoke-s3cr3t")
(create-constant! 'Sec 'OnlyHere 'String "")
(create-constant! 'Sec 'Plain 'String "plain-value")
(transform! (locate (ref (settings-part 'ConfigurationSettings)) (selector ConfigurationSettings (part configurations) (where (= name 'Default))))
  (lambda (root) (with root 'constantValues (append (part root 'constantValues)
    (list '(Settings$ConstantValue (constant Sec.OnlyHere) (sharedOrPrivateValue (PrivateValue))))))))
(save!)
SCM
  { cat "$P/bin/run-settings.scm"; echo '(save!)'; } > "$c/run.scm"
  cat > "$c/read.scm" <<'SCM'
(import (scheme base) (mendix))
(map (lambda (e) (list (property e 'name) (property e 'value)))
     (part (locate (ref (settings-part 'ConfigurationSettings)) (selector ConfigurationSettings (part configurations) (where (= name 'Default)))) 'customSettings))
SCM
  # shellcheck disable=SC2086  # MX_RUN is two words on 0.9 ("script run")
  "$MENDIX" $MX_RUN "$m" "$c/make.scm" >/dev/null || { echo "could not make the constants"; return 1; }
  # shellcheck disable=SC2086
  out=$("$MENDIX" $MX_RUN "$m" "$P/bin/run-settings.scm" 2>&1); rc=$?; printf '%s\n' "$out"
  [ $rc -eq 0 ] || { echo "run-settings.scm exit $rc on an app with a secret constant"; return 1; }
  # shellcheck disable=SC2086
  "$MENDIX" $MX_RUN "$m" "$c/run.scm" >/dev/null || return 1
  # shellcheck disable=SC2086
  set=$("$MENDIX" $MX_RUN "$m" "$c/read.scm" 2>&1)
  # The CLI lists the constants in no fixed order.
  grep -qE 'secrets-left-empty \((Sec\.ClientSecret Sec\.OnlyHere|Sec\.OnlyHere Sec\.ClientSecret)\)' <<<"$out" || { echo "the two secret constants are not named"; return 1; }
  grep -qF 'plain-value' <<<"$set" || { echo "the plain constant's value is not in MicroflowConstants"; return 1; }
  case "$out$set" in *smoke-s3cr3t*) echo "the secret's value was copied or printed"; return 1 ;; esac
  echo "PASS run-settings.scm: 2 secret constants named and left empty, 1 plain value written"
}

s_release() {
  ( cd "$P" && sh bin/mendix-gate.sh build release ) > "$LOG/5-release.gate" 2>&1; rc=$?
  cat "$LOG/5-release.gate"
  # Only this Mac shape: the gate's build stopped with exit 12 because there is no MxBuild to run.
  if [ "$(uname -s)" = Darwin ] && grep -q '^GATE build FAIL (exit 12' "$LOG/5-release.gate" && grep -q 'No MxBuild toolchain is configured' "$LOG/5-release.gate"; then
    echo "NOT RUN: release build and package start; the Mendix CDN has no MxBuild for macOS and this Mac has no Studio Pro for the app's version"; return 3
  fi
  grep -q '^GATE build PASS' "$LOG/5-release.gate" || { echo "no GATE build PASS (exit $rc)"; return 1; }
  grep -q '^GATE package start PASS' "$LOG/5-release.gate" || { echo "no GATE package start PASS (exit $rc)"; return 1; }
  # Any WARN here is a runtime or file the gate could not clean up: a user would be left with it.
  if grep -E 'WARN (could not delete|the runtime still answers)|package start WARN' "$LOG/5-release.gate"; then echo "the gate left something behind"; return 1; fi
  [ $rc -eq 0 ] || return 1
}

s_stop() {
  rc=0
  # The gate stops its package runtime and deletes its temp dir; a pid file still there means it did not.
  for f in "${TMPDIR:-/tmp}"/mendix-gate.*/package.pid; do
    [ -f "$f" ] && [ "$f" -nt "$STAMP" ] || continue   # this run's gates only, never another session's
    p=$(cat "$f"); if kill -0 "$p" 2>/dev/null; then echo "LEFT RUNNING: package runtime pid $p ($f)"; kill "$p" 2>/dev/null; rc=1; fi
  done
  # MxBuild starts a Gradle daemon from the toolchain and leaves it (seen on Linux, 2026-12-15). On CI stop it, so the
  # runner (or a Windows file lock on the toolchain) is not held by it. By hand only with MXTK_SMOKE_STOP_GRADLE=1:
  # `gradle --stop` stops every daemon of that Gradle for this user, another session's build included.
  [ -n "${CI:-}" ] || [ "${MXTK_SMOKE_STOP_GRADLE:-0}" = 1 ] || { echo "gradle daemon left as it is (not CI)"; home=/nonexistent; }
  [ "${home:-}" = /nonexistent ] || home="${MENDIX_HOME:-}"
  if [ -z "$home" ]; then
    case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) home="${LOCALAPPDATA:-}/mendix-cli" ;; *) home="$HOME/.local/share/mendix-cli" ;; esac
  fi
  for g in "$home"/toolchain/*/modeler/tools/gradle/bin/gradle; do
    [ -f "$g" ] || continue
    case "$(uname -s)" in
      MINGW*|MSYS*|CYGWIN*) [ -f "$g.bat" ] && cmd.exe //c "$(cygpath -w "$g.bat")" --stop ;;
      *) sh "$g" --stop ;;
    esac
  done
  [ "${MXTK_SMOKE_KEEP:-0}" = 1 ] && echo "kept: $P" || rm -rf "$(dirname "$P")"
  return $rc
}

echo "SMOKE on $(uname -s) $(uname -m), bash $BASH_VERSION, logs in $LOG" | tee -a "$LOG/summary.txt"
step 1 cli s_cli
step 2 init s_init
step 3 row s_row
step 4 check s_check
step 4b secret s_secret
step 5 release s_release
skip=0; step 6 stop s_stop
echo "SMOKE result: $failed step(s) failed${notrun:+; NOT RUN on this machine: $notrun}" | tee -a "$LOG/summary.txt"
[ "$failed" -eq 0 ]
