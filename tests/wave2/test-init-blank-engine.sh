#!/usr/bin/env bash
# Usage: bash tests/wave2/test-init-blank-engine.sh [path-to-bin/init-project.sh]
#
# init-project.sh --blank picks the engine of the blank app: the kit's pin, 11.18. On Mendix CLI 0.9.0-beta (its --help
# lists `update`; --engine and MENDIX_ENGINE are gone) it passes `app create --target-version 11.18`, or the
# MENDIX_ENGINE/MENDIX_METAMODEL value the person set (one line says so). On 0.0.11 (commands in groups) with neither
# variable set it exports MENDIX_ENGINE=11.18 and prints why (until MxBuild 11.18.0 was downloadable, 2026-12-21, it
# exported 11.17); a value the person set (11.17 included) is kept. A 0.0.7 CLI (flat commands) gets no engine from init.
# The CLI is a stand-in named mendix-linux (so init skips the JDK lookup). Its --help lines are copied from the real
# 0.9.0-beta, 0.0.11-beta and 0.0.7-beta `mendix --help`; `app create`/`create-project` make an empty <Name>.mpr and
# record the engine variables and arguments the CLI was started with; every script run answers "()" so the fix passes.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT="${1:-$HERE/../../bin/init-project.sh}"
[ -f "$INIT" ] || { echo "SKIP: subject not found at $INIT"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/init-engine.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -6; }

mkstub() {  # mkstub <dir> groups|groups09|flat
  mkdir -p "$1"
  if [ "$2" = groups ]; then help='  app create          Create a new Mendix project\n  script run          Run a Scheme script against an app as one run'
  elif [ "$2" = groups09 ]; then help='  app create           Create a new Mendix project\n  script run           Run a Scheme script against an app as one run\n  update               Update Mendix CLI to the latest release on its channel'
  else help='  create-project                  Create a new Mendix project\n  run-scheme                      Run a Scheme script against a project as one run'; fi
  cat > "$1/mendix-linux" <<STUB
#!/bin/sh
out=\$(printf '%s\n' "\$@" | awk 'p{print;exit} /^--output-dir\$/{p=1}'); name=\$(printf '%s\n' "\$@" | awk 'p{print;exit} /^--app-name\$/{p=1}')
case "\$1 \${2:-}" in
  "--help "*) printf '$help\n' ;;
  "--version "*) echo "mendix stand-in" ;;
  "app create"|"create-project "*) mkdir -p "\$out"; : > "\$out/\$name.mpr"; echo "E=\${MENDIX_ENGINE:-} M=\${MENDIX_METAMODEL:-}" > "$1/engine"; echo "\$*" > "$1/args" ;;
  "script run"|"run-scheme "*) case " \$* " in *" - "*) cat >/dev/null ;; esac; echo "()" ;;
  *) echo "error: unknown command \$1" >&2; exit 2 ;;
esac
STUB
  chmod +x "$1/mendix-linux"
}
run() {  # run <stub dir> [env...]: init --blank Kit in a fresh project
  d="$1"; shift; rm -rf "$WORK/p"; mkdir -p "$WORK/p"
  env -u MENDIX_ENGINE -u MENDIX_METAMODEL "$@" MENDIX_BIN="$d/mendix-linux" bash "$INIT" "$WORK/p" --blank Kit </dev/null 2>&1  # stdin closed: the stand-in reads stdin when a form contains " - "
}

mkstub "$WORK/g" groups; mkstub "$WORK/f" flat; mkstub "$WORK/n" groups09
out="$(run "$WORK/g")"
[ -f "$WORK/p/app/Kit.mpr" ] && [ "$(cat "$WORK/g/engine")" = "E=11.18 M=" ] && ok "0.0.11, no engine set: the app is created with MENDIX_ENGINE=11.18" || bad "0.0.11 default" "$(cat "$WORK/g/engine" 2>/dev/null) $out"
case "$out" in *"init: MENDIX_ENGINE=11.18 for the blank app: the version the kit is checked on (MxBuild: mendix toolchain download 11.18.0"*) ok "0.0.11: one line says why" ;; *) bad "0.0.11: no reason line" "$out" ;; esac
[ "$(printf '%s\n' "$out" | grep -c 'MENDIX_ENGINE=11.18')" = 1 ] && ok "the line is printed once" || bad "reason line count"
out="$(run "$WORK/n")"
[ -f "$WORK/p/app/Kit.mpr" ] && [ "$(cat "$WORK/n/engine")" = "E= M=" ] && case "$(cat "$WORK/n/args")" in *"--target-version 11.18") true ;; *) false ;; esac \
  && ! printf '%s\n' "$out" | grep -q 'target-version' && ok "0.9, no engine set: app create --target-version 11.18 (the pin), no line" || bad "0.9 default" "$(cat "$WORK/n/args" 2>/dev/null) $out"
out="$(run "$WORK/n" MENDIX_ENGINE=11.17)"
case "$(cat "$WORK/n/args")" in *"--target-version 11.17") true ;; *) false ;; esac && case "$out" in *"init: app create --target-version 11.17 (from MENDIX_ENGINE/MENDIX_METAMODEL, which this CLI does not read)"*) true ;; *) false ;; esac \
  && ok "0.9, MENDIX_ENGINE=11.17: turned into --target-version 11.17, one line says so" || bad "0.9 MENDIX_ENGINE" "$(cat "$WORK/n/args" 2>/dev/null) $out"
out="$(run "$WORK/g" MENDIX_ENGINE=11.12)"
[ "$(cat "$WORK/g/engine")" = "E=11.12 M=" ] && ! printf '%s\n' "$out" | grep -q 'MENDIX_ENGINE=11.18' && ok "0.0.11, MENDIX_ENGINE=11.12 set: kept, no line" || bad "MENDIX_ENGINE kept" "$(cat "$WORK/g/engine") $out"
out="$(run "$WORK/g" MENDIX_ENGINE=11.17)"
[ "$(cat "$WORK/g/engine")" = "E=11.17 M=" ] && ! printf '%s\n' "$out" | grep -q 'MENDIX_ENGINE=11.18' && ok "0.0.11, MENDIX_ENGINE=11.17 set: kept (11.17 stays supported), no line" || bad "MENDIX_ENGINE=11.17 kept" "$(cat "$WORK/g/engine") $out"
out="$(run "$WORK/g" MENDIX_METAMODEL=11.16)"
[ "$(cat "$WORK/g/engine")" = "E=11.16 M=11.16" ] && ! printf '%s\n' "$out" | grep -q 'MENDIX_ENGINE=11.18' && ok "0.0.11, MENDIX_METAMODEL=11.16 set: passed on as MENDIX_ENGINE, no default" || bad "METAMODEL mapped" "$(cat "$WORK/g/engine") $out"
out="$(run "$WORK/f")"
[ -f "$WORK/p/app/Kit.mpr" ] && [ "$(cat "$WORK/f/engine")" = "E= M=" ] && ! printf '%s\n' "$out" | grep -q 'MENDIX_ENGINE=11.18' && ok "0.0.7 (flat commands): no engine from init" || bad "0.0.7" "$(cat "$WORK/f/engine" 2>/dev/null) $out"

echo "test-init-blank-engine: $P passed, $F failed"
[ "$F" -eq 0 ]
