# project-bin/mendix-java.sh — sourced (". bin/mendix-java.sh") by mendix-gate/-serve/app-run and init-project.
# Sets JAVA_HOME to a JDK 25 (Mendix CLI 11.16.1 needs it: check fails CE6208, packaging "System Java 25 is required")
# and puts its bin first on PATH. Order: MENDIX_JAVA_HOME, JAVA_HOME if it is 25, macOS java_home, /usr/lib/jvm/*25*,
# java on PATH. Found none: prints one line naming the install command and returns 2 (callers `|| exit 2`).
# Producer: mendix-gate/-serve/app-run/init-project source it; init-project.sh copies it to <project>/bin/.
# MXTK_JAVA_HOME_BIN overrides /usr/libexec/java_home (tests); MXTK_JVM_DIR overrides /usr/lib/jvm (tests).
_mxj_is25() {  # $1 = a JAVA_HOME; true when its java reports major version 25
  [ -x "$1/bin/java" ] || return 1
  "$1/bin/java" -version 2>&1 | grep -E '^(openjdk|java) version' | head -1 | grep -qE '"25(\.|")'
}
resolve_java25() {
  if [ -n "${MENDIX_JAVA_HOME:-}" ]; then JAVA_HOME=$MENDIX_JAVA_HOME
  elif [ -n "${JAVA_HOME:-}" ] && _mxj_is25 "$JAVA_HOME"; then :
  else
    JAVA_HOME=
    jh=$("${MXTK_JAVA_HOME_BIN:-/usr/libexec/java_home}" -v 25 2>/dev/null) && _mxj_is25 "$jh" && JAVA_HOME=$jh
    if [ -z "$JAVA_HOME" ]; then
      for d in "${MXTK_JVM_DIR:-/usr/lib/jvm}"/*25*; do _mxj_is25 "$d" && { JAVA_HOME=$d; break; }; done
    fi
    if [ -z "$JAVA_HOME" ] && command -v java >/dev/null 2>&1; then
      jb=$(command -v java); jb=$(readlink -f "$jb" 2>/dev/null || echo "$jb"); jh=$(dirname "$(dirname "$jb")")  # portability-ok: falls back to the unresolved path on the same line when readlink -f is absent
      _mxj_is25 "$jh" && JAVA_HOME=$jh
    fi
  fi
  if [ -z "$JAVA_HOME" ]; then
    echo "mendix: JDK 25 not found. Install: Debian/Ubuntu 'apt-get install openjdk-25-jdk-headless' · macOS 'brew install --cask temurin@25' · or set MENDIX_JAVA_HOME=<jdk 25 folder>" >&2
    unset JAVA_HOME; return 2
  fi
  export JAVA_HOME; PATH="$JAVA_HOME/bin:$PATH"; export PATH
}
