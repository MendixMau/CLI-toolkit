#!/usr/bin/env bash
# Usage: bash tests/wave2/test-init-blank-resume.sh [path-to-bin/init-project.sh]
#
# Tester run 2026-12-22 F-01 (docs/tester-runs/2026-12-22.md on branch tester-run-2026-12-22): without JDK 25,
# `init-project.sh <dir> --blank App` created app/App.mpr, then stopped on the JDK (exit 2). The re-run after the JDK
# install printed "skip --blank: app/App.mpr exists (left untouched)" over an app with no AppShell and no UI kit.
# Now: the prerequisites are checked before the create (nothing is made without the JDK), a setup that stops later
# leaves .init-blank.pending and the re-run finishes it, and an app with neither that marker nor the UI kit stops init.
#
# The CLI is a stand-in named `mendix` (so init does look for the JDK; mendix-linux would skip it). Its --help is the
# 0.9.0-beta command list (as in test-init-blank-engine.sh); `app create` makes <Name>.mpr and theme/web/main.scss;
# `script run -e` (the blank-app fix) is logged; `script run <mpr> - --value` answers init's blank-fix query (security
# level, demo-user names) with STUB_SEC (default "(CheckEverything ())", as a real fixed app answers; a fresh 0.9 template
# answers '(CheckNothing ("demo_administrator" "demo_user"))', both captured 2026-12-22) and ui-kit's error read with "()", and
# `script run <mpr> -` (ui-kit's model half) answers "(saved saved)", or fails when STUB_UIKIT_FAIL=1.
# JDK: a fake Java 21 is first on PATH (the tester's machine had one); "with JDK" adds a fake JDK 25 under MXTK_JVM_DIR.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT="${1:-$HERE/../../bin/init-project.sh}"
[ -f "$INIT" ] || { echo "SKIP: subject not found at $INIT"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/init-resume.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export MXTK_LEAKGUARD_DENYFILE="$WORK/deny" MXTK_NO_GUIDE=1
P=0; F=0
ok()  { P=$((P+1)); echo "  ok   - $1"; }
bad() { F=$((F+1)); echo "  FAIL - $1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2" | head -8; }

mkdir -p "$WORK/cli" "$WORK/j21/bin" "$WORK/jvm/jdk-25/bin" "$WORK/nojvm" "$WORK/home"
printf '#!/bin/sh\necho "openjdk version \\"21.0.9\\" 2025-10-21" >&2\n' > "$WORK/j21/bin/java"
printf '#!/bin/sh\necho "openjdk version \\"25.0.1\\" 2025-10-21" >&2\n' > "$WORK/jvm/jdk-25/bin/java"
chmod +x "$WORK/j21/bin/java" "$WORK/jvm/jdk-25/bin/java"
cat > "$WORK/cli/mendix" <<STUB
#!/bin/sh
out=\$(printf '%s\n' "\$@" | awk 'p{print;exit} /^--output-dir\$/{p=1}'); name=\$(printf '%s\n' "\$@" | awk 'p{print;exit} /^--app-name\$/{p=1}')
case "\$1 \${2:-}" in
  "--help "*) printf '  app create           Create a new Mendix project\n  script run           Run a Scheme script against an app as one run\n  update               Update Mendix CLI to the latest release on its channel\n' ;;
  "--version "*) echo "mendix stand-in" ;;
  "app create") mkdir -p "\$out/theme/web"; : > "\$out/\$name.mpr"; : > "\$out/theme/web/main.scss"; echo create >> "$WORK/calls" ;;
  "script run")
    case " \$* " in
      *" -e "*) echo fix >> "$WORK/calls"; echo "()" ;;
      *" - --value "*) in=\$(cat); case "\$in" in *demoUsers*) echo "\${STUB_SEC:-(CheckEverything ())}" ;; *) echo "()" ;; esac ;;
      *" - "*) cat >/dev/null; echo uikit >> "$WORK/calls"; [ "\${STUB_UIKIT_FAIL:-0}" = 1 ] && { echo "error: stand-in ui-kit failure"; exit 1; }; echo "(saved saved)" ;;
    esac ;;
  *) echo "error: unknown command \$1" >&2; exit 2 ;;
esac
STUB
chmod +x "$WORK/cli/mendix"

run() {  # run <jvm dir> [env...]: init --blank Kit in $WORK/p (kept between calls)
  jvm="$1"; shift
  env -u MENDIX_ENGINE -u MENDIX_METAMODEL -u JAVA_HOME -u MENDIX_JAVA_HOME -u JAVA_HOME_25_X64 -u JAVA_HOME_21_X64 "$@" \
    HOME="$WORK/home" MXTK_JVM_DIR="$jvm" MXTK_JAVA_HOME_BIN=/nonexistent MXTK_JAVA_MAJOR= PATH="$WORK/j21/bin:$PATH" \
    MENDIX_BIN="$WORK/cli/mendix" bash "$INIT" "$WORK/p" --blank Kit </dev/null 2>&1
}
calls() { _n=$(grep -c "^$1\$" "$WORK/calls" 2>/dev/null); echo "${_n:-0}"; }

# 1. no JDK 25 (only 21): refused before the create, with the fix; nothing made
rm -rf "$WORK/p" "$WORK/calls"; out="$(run "$WORK/nojvm")"; rc=$?
[ "$rc" = 2 ] && ok "no JDK 25: exit 2" || bad "no JDK 25: exit $rc" "$out"
[ ! -e "$WORK/p/app" ] && [ "$(calls create)" = 0 ] && ok "no JDK 25: no app created" || bad "no JDK 25: an app was created" "$(ls -R "$WORK/p/app" 2>/dev/null | head -3)"
case "$out" in *"init: no JDK 25"*"bin/doctor.sh --install"*"~/.local/share/jdk25"*) ok "no JDK 25: names the fix (doctor --install, the jdk25 folder)" ;; *) bad "no JDK 25: fix not named" "$out" ;; esac
case "$out" in *"nothing was created or changed"*) ok "no JDK 25: says nothing was created" ;; *) bad "no JDK 25: no 'nothing was created' line" "$out" ;; esac
[ ! -e "$WORK/p/.init-blank.pending" ] && ok "no JDK 25: no pending marker" || bad "no JDK 25: pending marker left"

# 2. the same command with JDK 25: the full setup
out="$(run "$WORK/jvm")"; rc=$?
[ "$rc" = 0 ] && [ -f "$WORK/p/app/Kit.mpr" ] && ok "with JDK 25: app created, exit 0" || bad "with JDK 25: exit $rc" "$out"
[ -f "$WORK/p/app/theme/web/_ham-ui-kit.scss" ] && [ "$(calls uikit)" = 1 ] && [ "$(calls fix)" = 1 ] && ok "with JDK 25: blank fix and UI kit (model half) ran once each" || bad "with JDK 25: fix=$(calls fix) uikit=$(calls uikit)" "$out"
[ ! -e "$WORK/p/.init-blank.pending" ] && ok "with JDK 25: no pending marker after a full setup" || bad "with JDK 25: pending marker left"

# 3. a re-run of a finished setup: skipped, and says why
out="$(run "$WORK/jvm")"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"skip --blank: app/Kit.mpr exists and is set up (UI kit present"*) true ;; *) false ;; esac \
  && [ "$(calls fix)" = 1 ] && ok "finished app: re-run skips --blank, says it is set up" || bad "finished app re-run" "$out"

# 4. the UI kit fails: pending kept, the message says to re-run; the re-run finishes it without repeating the fix
rm -rf "$WORK/p" "$WORK/calls"; out="$(run "$WORK/jvm" STUB_UIKIT_FAIL=1)"
[ -f "$WORK/p/.init-blank.pending" ] && case "$out" in *"no AppShell / UI kit yet"*"re-run this command"*) true ;; *) false ;; esac \
  && ok "UI kit fails: pending marker kept, says re-run" || bad "UI kit fails" "$out"
out="$(run "$WORK/nojvm")"; rc=$?
[ "$rc" = 2 ] && [ -f "$WORK/p/.init-blank.pending" ] && case "$out" in *"init: no JDK 25"*) true ;; *) false ;; esac \
  && ok "half-made app, JDK gone: the re-run refuses with the JDK fix, marker kept" || bad "half-made, no JDK: exit $rc" "$out"
out="$(run "$WORK/jvm")"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"init: finishing app/Kit.mpr"*) true ;; *) false ;; esac && ok "half-made app: the re-run says it finishes it" || bad "half-made re-run" "$out"
[ ! -e "$WORK/p/.init-blank.pending" ] && [ "$(calls uikit)" = 2 ] && [ "$(calls fix)" = 1 ] && [ "$(calls create)" = 1 ] \
  && ok "half-made app: UI kit run again, fix and create not repeated, marker gone" || bad "half-made: create=$(calls create) fix=$(calls fix) uikit=$(calls uikit)" "$out"

# 5. the tester's exact leftover (an older init stopped on the JDK: an .mpr in app/, no marker, no UI kit, the blank fix
#    never applied): stops with "delete <the app/ folder>", touches nothing
rm -rf "$WORK/p" "$WORK/calls"; mkdir -p "$WORK/p/app/theme/web"; : > "$WORK/p/app/Kit.mpr"
out="$(run "$WORK/jvm" STUB_SEC='(CheckNothing ("demo_administrator" "demo_user"))')"; rc=$?
[ "$rc" = 2 ] && case "$out" in *"blank-app setup was never applied"*"delete $WORK/p/app and re-run this command"*) true ;; *) false ;; esac \
  && [ "$(calls fix)" = 0 ] && [ "$(calls uikit)" = 0 ] && ok "unfixed leftover: exit 2, says delete <project>/app and re-run, model untouched" || bad "unfixed leftover: exit $rc" "$out"
case "$out" in *"skip --blank"*) bad "unfixed leftover: still prints skip --blank" "$out" ;; *) ok "unfixed leftover: no silent skip" ;; esac

# 6. an app from before the UI kit (#72): blank fix applied, no kit: skipped, with the ui-kit.sh note; nothing run
rm -rf "$WORK/p" "$WORK/calls"; mkdir -p "$WORK/p/app/theme/web"; : > "$WORK/p/app/Kit.mpr"
out="$(run "$WORK/jvm")"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"skip --blank: app/Kit.mpr exists (left untouched). It has no UI starter kit; to add it: "*"bin/ui-kit.sh $WORK/p"*) true ;; *) false ;; esac \
  && [ "$(calls fix)" = 0 ] && [ "$(calls uikit)" = 0 ] && ok "pre-kit app: skip + ui-kit.sh note, exit 0, model untouched" || bad "pre-kit app: exit $rc" "$out"

# 6b. a finished app with a demo user of its own (add-demo-user!) and no kit: skipped with the note, never "delete"
rm -rf "$WORK/p" "$WORK/calls"; mkdir -p "$WORK/p/app/theme/web"; : > "$WORK/p/app/Kit.mpr"
out="$(run "$WORK/jvm" STUB_SEC='(CheckEverything ("demo_staff"))')"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"It has no UI starter kit; to add it: "*) true ;; *) false ;; esac && ! printf '%s' "$out" | grep -qi delete \
  && ok "finished app with its own demo user, no kit: skip + note" || bad "own demo user: exit $rc" "$out"
# 6c. a lone template user under CheckEverything, or a level below it with the template users gone: not half-made
for sec in '(CheckEverything ("demo_administrator" "demo_user"))' '(Prototype ("demo_staff"))'; do
  rm -rf "$WORK/p" "$WORK/calls"; mkdir -p "$WORK/p/app/theme/web"; : > "$WORK/p/app/Kit.mpr"
  out="$(run "$WORK/jvm" STUB_SEC="$sec")"; rc=$?
  [ "$rc" = 0 ] && ! printf '%s' "$out" | grep -qi delete && ok "$sec: skip, not half-made" || bad "$sec: exit $rc" "$out"
done

# 7. an app that removed the kit on purpose (theme script and index kept, the scss gone): skipped the same way
rm -rf "$WORK/p" "$WORK/calls"; mkdir -p "$WORK/p/app/theme/web/js"; : > "$WORK/p/app/Kit.mpr"; : > "$WORK/p/app/theme/web/js/ham-phone-nav.js"
out="$(run "$WORK/jvm")"; rc=$?
[ "$rc" = 0 ] && case "$out" in *"skip --blank: app/Kit.mpr exists (left untouched). It has no UI starter kit"*) true ;; *) false ;; esac \
  && [ ! -e "$WORK/p/app/theme/web/_ham-ui-kit.scss" ] && [ "$(calls uikit)" = 0 ] && ok "kit removed: skip, kit not put back" || bad "kit removed: exit $rc" "$out"

# 8. root layout (<project>/Kit.mpr): never "delete the project", fixed or not
for sec in '(CheckNothing ("demo_administrator" "demo_user"))' "(CheckEverything ())"; do
  rm -rf "$WORK/p" "$WORK/calls"; mkdir -p "$WORK/p/theme/web"; : > "$WORK/p/Kit.mpr"
  out="$(run "$WORK/jvm" STUB_SEC="$sec")"; rc=$?
  [ "$rc" = 0 ] && case "$out" in *"skip --blank: Kit.mpr exists"*) true ;; *) false ;; esac && ! printf '%s' "$out" | grep -qi 'delete' \
    && [ "$(calls fix)" = 0 ] && ok "root layout $sec: skip, never says delete" || bad "root layout $sec: exit $rc" "$out"
done

echo "test-init-blank-resume: $P passed, $F failed"
[ "$F" -eq 0 ]
