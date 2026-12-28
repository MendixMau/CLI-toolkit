#!/bin/sh
# Stand-in for the Mendix CLI: prints the captures beside it ($CL_FX is tests/wave2/fixtures). It refuses a run without --dry-run,
# and answers by what the gate filled in for the outside roles, as the real script does.
R="$CL_FX/risk-checks"
case "$1 ${2:-}" in
  "--help "*) cat "$CL_FX/cli-0.9/help.txt" ;;
  "--version "*) cat "$CL_FX/cli-0.9/version.txt" ;;
  "app check") case " $* " in *" --help "*) echo "  -b, --best-practice" ;; *) cat "$CL_FX/cli-0.9/check-lint.txt" ;; esac ;;
  "script run")
    [ -f "$4" ] || exit 3
    case "$4" in */docs/progress/risk-checks*|*/bin/model-checks.scm) ;; *) echo "outside the project: a container would not see $4" >&2; exit 3 ;; esac
    case " $* " in *" --dry-run "*) ;; *) cat "$CL_FX/model-checks/run-locked.err" >&2; exit 7 ;; esac
    case "$4" in *model-checks.scm) cat "$CL_FX/model-checks/run.txt"; exit 0 ;; esac
    case "${CL_MODE:-ok}" in
      ok) case "$(grep '^(define rk-said ' "$4")" in
            '(define rk-said "")'*) cat "$R/run.txt" ;;
            '(define rk-said "Partner, Nobody")'*) cat "$R/run-named.txt" ;;
            *) echo "the stand-in has no capture for: $(grep '^(define rk-said ' "$4")" >&2; exit 64 ;;
          esac ;;
      crlf) sed "s/\$/$(printf '\r')/" "$R/run.txt" ;;
      inside) case "$(grep '^(define rk-said ' "$4")" in *'"none"'*) cat "$R/run-none.txt" ;; *) cat "$R/run-not-judged.txt" ;; esac ;;
      noown) cat "$R/run-no-own-module.txt" ;;
      late) cat "$R/run-fuel-late.txt"; cat "$R/run-fuel-late.err" >&2; exit 64 ;;
      early) cat "$R/run-fuel-early.err" >&2; exit 64 ;;
      cut) sed -n 1,5p "$R/run.txt" ;;
    esac ;;
  *) exit 2 ;;
esac
