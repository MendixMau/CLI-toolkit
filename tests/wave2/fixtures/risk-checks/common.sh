# Sourced by the two risk-checks tests: a project per layout with the gate and the stand-in CLI (cli-stub.sh). Needs $TK and $FX.
WORK="$(mktemp -d "${TMPDIR:-/tmp}/risk checks.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT  # a space in the path on purpose
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | head -8 | sed 's/^/         /'; }
cp "$FX/risk-checks/cli-stub.sh" "$WORK/mendix-linux"; chmod +x "$WORK/mendix-linux"
G() { m=$1; r=$2; shift 2; env -u MENDIX_ENGINE -u MENDIX_METAMODEL -u MENDIX_PROJECT -u MXCLI MENDIX_BIN="$WORK/mendix-linux" CL_FX="$FX" CL_MODE="$m" sh "$r/bin/mendix-gate.sh" "$@" 2>&1; }
new_project() {  # new_project <layout>: $P and $f, the result file
  P="$WORK/p"; rm -rf "$P"; mkdir -p "$P/bin" "$P/$1/mprcontents/a b"; echo m > "$P/$1/App.mpr"; printf 'Orders\0' > "$P/$1/mprcontents/a b/a.mxunit"
  for x in mendix-gate.sh mendix-bin.sh mendix-java.sh model-checks.scm risk-checks.scm; do cp "$TK/project-bin/$x" "$P/bin/"; done
  f="$P/docs/progress/risk-checks.txt"; [ "$1" != apps/Hub ] || f="$P/docs/progress/risk-checks-Hub.txt"
}
