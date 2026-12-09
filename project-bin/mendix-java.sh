# project-bin/mendix-java.sh — sourced (". bin/mendix-java.sh") by mendix-gate/-serve/app-run and init-project.
# Sets JAVA_HOME to the JDK the PROJECT needs and puts its bin first on PATH. Mendix 11.16+ apps need Java 25 (check
# fails CE6208, packaging "System Java 25 is required"); Mendix 11.12 apps need Java 21 (field smoke 2026-12-09, CLI
# 0.0.7-beta, MENDIX_METAMODEL=11.12: check CE6208 "the project is Java 21", build "no JDK of Java 21 was found").
# The major: MXTK_JAVA_MAJOR, else `mendix show-java-version` on the project's .mpr (./*.mpr or app/*.mpr), else 25.
# Order per major N: MENDIX_JAVA_HOME, JAVA_HOME if it is N, JAVA_HOME_N_X64, macOS java_home -v N, /usr/lib/jvm/*N*,
# ~/.local/share/jdkN, java on PATH. Found none: prints one line naming the install route and returns 2.
# Producer: mendix-gate/-serve/app-run/init-project source it; init-project.sh copies it to <project>/bin/.
# MXTK_JAVA_HOME_BIN overrides /usr/libexec/java_home (tests); MXTK_JVM_DIR overrides /usr/lib/jvm (tests).
_mxj_is() {  # $1 = a JAVA_HOME, $2 = major; true when its java reports that major version
  [ -x "$1/bin/java" ] || return 1
  "$1/bin/java" -version 2>&1 | grep -E '^(openjdk|java) version' | head -1 | grep -qE "\"$2(\\.|\")"
}
_mxj_is25() { _mxj_is "$1" 25; }
_mxj_major() {  # the Java major the project in the current folder needs; 25 when it cannot tell
  if [ -n "${MXTK_JAVA_MAJOR:-}" ]; then echo "$MXTK_JAVA_MAJOR"; return; fi
  # The caller's $mpr / $root when it has them (gate, serve, app-run run from anywhere), else the current folder.
  _m=; for _f in "${MENDIX_PROJECT:-}" "${mpr:-}" "${root:-.}"/*.mpr "${root:-.}"/app/*.mpr ./*.mpr ./app/*.mpr; do
    [ -n "$_f" ] && [ -f "$_f" ] && { _m=$_f; break; }; done
  _bin=${MENDIX:-mendix}
  if [ -n "$_m" ] && command -v "$_bin" >/dev/null 2>&1; then
    # stdout is the bare major ("21"); the rich note on stderr says "A build takes Java 21".
    _v=$("$_bin" show-java-version "$_m" 2>/dev/null | grep -oE '^[0-9]+$' | head -1)
    [ -n "$_v" ] && { echo "$_v"; return; }
  fi
  echo 25
}
resolve_java() {  # $1 = major (default: _mxj_major)
  _n=${1:-$(_mxj_major)}
  if [ -n "${MENDIX_JAVA_HOME:-}" ] && _mxj_is "$MENDIX_JAVA_HOME" "$_n"; then JAVA_HOME=$MENDIX_JAVA_HOME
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
      jb=$(command -v java); jb=$(readlink -f "$jb" 2>/dev/null || echo "$jb"); jh=$(dirname "$(dirname "$jb")")  # portability-ok: falls back to the unresolved path on the same line when readlink -f is absent
      _mxj_is "$jh" "$_n" && JAVA_HOME=$jh
    fi
  fi
  if [ -z "$JAVA_HOME" ]; then
    echo "mendix: JDK $_n not found (this project needs Java $_n). Install: Debian/Ubuntu 'apt-get install openjdk-$_n-jdk-headless' (no package: unpack https://download.oracle.com/java/$_n/latest/jdk-${_n}_linux-x64_bin.tar.gz to ~/.local/share/jdk$_n) · macOS 'brew install --cask temurin@$_n' · or set MENDIX_JAVA_HOME=<jdk $_n folder>" >&2
    unset JAVA_HOME; return 2
  fi
  export JAVA_HOME; PATH="$JAVA_HOME/bin:$PATH"; export PATH
}
# The old name, kept for callers and installed project copies: resolves the project's major, not always 25.
resolve_java25() { resolve_java "$@"; }
