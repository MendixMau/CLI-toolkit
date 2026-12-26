# project-bin/mendix-java.sh — sourced (". bin/mendix-java.sh") by mendix-gate/-serve and init-project.
# Sets JAVA_HOME to the JDK the PROJECT needs and puts its bin first on PATH. Mendix 11.16+ apps need Java 25 (check
# fails CE6208, packaging "System Java 25 is required"); Mendix 11.12 apps need Java 21 (field smoke 2026-12-09, CLI
# 0.0.7-beta, MENDIX_METAMODEL=11.12: check CE6208 "the project is Java 21", build "no JDK of Java 21 was found").
# The major: MXTK_JAVA_MAJOR, else `mendix legacy show-java-version` (0.0.11-beta; `show-java-version` before) on the project's .mpr (./*.mpr, app/*.mpr, apps/*/*.mpr), else 25.
# Order per major N: MENDIX_JAVA_HOME, JAVA_HOME if it is N, JAVA_HOME_N_X64, macOS java_home -v N, /usr/lib/jvm/*N*,
# ~/.local/share/jdkN, java on PATH. Found none: prints one line naming the install route and returns 2.
# Producer: mendix-gate/-serve/init-project source it; init-project.sh copies it to <project>/bin/.
# MXTK_JAVA_HOME_BIN overrides /usr/libexec/java_home (tests); MXTK_JVM_DIR overrides /usr/lib/jvm (tests).
_mxj_is() {  # $1 = a JAVA_HOME, $2 = major; true when its java reports that major version
  [ -x "$1/bin/java" ] || return 1
  "$1/bin/java" -version 2>&1 | grep -E '^(openjdk|java) version' | head -1 | grep -qE "\"$2(\\.|\")"
}
_mxj_is25() { _mxj_is "$1" 25; }
_mxj_major() {  # the Java major the project needs; 25 when it cannot tell
  if [ -n "${MXTK_JAVA_MAJOR:-}" ]; then echo "$MXTK_JAVA_MAJOR"; return; fi
  # The caller's $mpr / $root when it has them (gate, serve run from anywhere), else the current folder.
  _m=; for _f in "${MENDIX_PROJECT:-}" "${mpr:-}" "${root:-.}"/*.mpr "${root:-.}"/app/*.mpr ./*.mpr ./app/*.mpr "${root:-.}"/apps/*/*.mpr ./apps/*/*.mpr; do  # apps/<App>/: the first app (multi-app: set MENDIX_PROJECT)
    [ -n "$_f" ] && [ -f "$_f" ] && { _m=$_f; break; }; done
  [ -n "$_m" ] || { echo 25; return; }
  # show-java-version costs 1.5-2 s, and the gate runs after every row: cache the answer beside the model,
  # refreshed when the .mpr is newer than the cache.
  _c="$(dirname "$_m")/.mendix-serve/java-major"
  if [ -f "$_c" ] && [ "$_c" -nt "$_m" ]; then _v=$(tr -dc '0-9' < "$_c"); [ -n "$_v" ] && { echo "$_v"; return; }; fi
  _bin=${MENDIX:-mendix}
  if command -v "$_bin" >/dev/null 2>&1; then
    # stdout is the bare major ("21"; CR stripped for Git Bash); the rich note on stderr says "A build takes Java 21".
    _v=$("$_bin" show-java-version "$_m" 2>/dev/null | tr -d '\r' | grep -oE '^[0-9]+$' | head -1)
    [ -n "$_v" ] || _v=$("$_bin" legacy show-java-version "$_m" 2>/dev/null | tr -d '\r' | grep -oE '^[0-9]+$' | head -1)
    if [ -n "$_v" ]; then
      mkdir -p "$(dirname "$_c")" 2>/dev/null && echo "$_v" > "$_c" 2>/dev/null
      echo "$_v"; return
    fi
  fi
  echo 25
}
resolve_java() {  # $1 = major (default: _mxj_major)
  # Sourced into the caller's shell: every helper variable is local. A global `d` here was judge-app.sh's run-dir, so
  # a JDK found by the jvm scan got the release package unzipped into it (3 field builds, 2026-12).
  local _n _jx _jbin jh jb d _hops _l
  _n=${1:-$(_mxj_major)}
  case $_n in ''|*[!0-9]*) _n=25 ;; esac
  if [ -n "${MENDIX_JAVA_HOME:-}" ]; then
    # An explicit override, as before: used even when its version string is not "N" (an EA build prints "25-ea").
    _mxj_is "$MENDIX_JAVA_HOME" "$_n" || echo "mendix: MENDIX_JAVA_HOME=$MENDIX_JAVA_HOME does not report Java $_n (this project needs $_n); using it anyway" >&2
    JAVA_HOME=$MENDIX_JAVA_HOME
  elif [ -n "${JAVA_HOME:-}" ] && _mxj_is "$JAVA_HOME" "$_n"; then :
  else
    JAVA_HOME=
    eval "_jx=\${JAVA_HOME_${_n}_X64:-}"
    [ -n "$_jx" ] && _mxj_is "$_jx" "$_n" && JAVA_HOME=$_jx
    if [ -z "$JAVA_HOME" ]; then
      jh=$("${MXTK_JAVA_HOME_BIN:-/usr/libexec/java_home}" -v "$_n" 2>/dev/null) && _mxj_is "$jh" "$_n" && JAVA_HOME=$jh
    fi
    if [ -z "$JAVA_HOME" ]; then
      for d in "${MXTK_JVM_DIR:-/usr/lib/jvm}"/*"$_n"* "$HOME/.local/share/jdk$_n"; do _mxj_is "$d" "$_n" && { JAVA_HOME=$d; break; }; done
    fi
    if [ -z "$JAVA_HOME" ] && command -v java >/dev/null 2>&1; then
      jb=$(command -v java)
      _hops=0  # capped: a symlink cycle on PATH must not hang every gate (review of #56/#57)
      while [ -L "$jb" ] && [ $_hops -lt 40 ]; do _l=$(readlink "$jb"); case $_l in /*) jb=$_l ;; *) jb=$(dirname "$jb")/$_l ;; esac; _hops=$((_hops + 1)); done
      jh=$(dirname "$(dirname "$jb")")
      _mxj_is "$jh" "$_n" && JAVA_HOME=$jh
    fi
  fi
  if [ -z "$JAVA_HOME" ]; then
    echo "mendix: JDK $_n not found (this project needs Java $_n). Install: Debian/Ubuntu 'apt-get install openjdk-$_n-jdk-headless' (no package: unpack https://download.oracle.com/java/$_n/latest/jdk-${_n}_linux-x64_bin.tar.gz to ~/.local/share/jdk$_n) · macOS 'brew install --cask temurin@$_n' · or set MENDIX_JAVA_HOME=<jdk $_n folder>" >&2
    unset JAVA_HOME; return 2
  fi
  # Git Bash: JAVA_HOME is often C:\...; its colon would split the PATH entry in two, and bin/start.bat runs PATH's java.
  _jbin="$JAVA_HOME/bin"
  case $JAVA_HOME in [A-Za-z]:*) command -v cygpath >/dev/null 2>&1 && _jbin="$(cygpath -u "$JAVA_HOME")/bin" ;; esac
  export JAVA_HOME; PATH="$_jbin:$PATH"; export PATH
}
# The old name, kept for callers and installed project copies: resolves the project's major, not always 25.
resolve_java25() { resolve_java "$@"; }
