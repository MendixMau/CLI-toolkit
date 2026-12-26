#!/usr/bin/env bash
# T-22: the run contract, from a copy that holds only what the reviewer gets. Exit 0 PASS, 1 FAIL.
# Stops the project's own warm app for the run and starts it again on its data. COPY=<new folder> (default below $HOME); DEMO_PW is used when set.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd); COPY=${COPY:-$(mktemp -d "$HOME/safeplate-copy.XXXXXX")}
random=$(od -An -N9 -tx1 /dev/urandom | tr -d ' \n')   # a new password each time, with awkward characters around it
export DEMO_PW=${DEMO_PW:-'Aa1 "$x" \ é '$random}
no() { echo "FAIL: $*"; "$COPY/run/stop.sh"; node -e "require('$ROOT/tests/lib.js').record({row:'T-22',scenario:'restart',step:'run contract',result:'FAIL'})"; exit 1; }
app() { (cd "$ROOT" && python3 bin/mcp-call.py apply "$1" --app SafePlate >/dev/null 2>&1); }
if (exec 3<>/dev/tcp/127.0.0.1/8080) 2>/dev/null; then app "(stop-app!)"; trap "app \"(start-app! 'keep-data)\"" EXIT; fi
(cd "$ROOT" && git ls-files -z app bin run RUN.md sources/mock | xargs -0 tar -cf -) | tar -C "$COPY" -xf -
(unset DEMO_PW; "$COPY/run/start.sh" >"$COPY/out" 2>&1) && no "started without DEMO_PW"
grep -q READY "$COPY/out" && no "READY without DEMO_PW"
"$COPY/run/start.sh" >"$COPY/out" 2>"$COPY/err" || no "first start: $(tail -2 "$COPY/err")"
[ "$(grep -c '^READY$' "$COPY/out")" = 1 ] || no "no READY line"
step() { node "$ROOT/tests/restart-step.js" "$1" || no "$1"; }
step change; "$COPY/run/start.sh" --keep-data >"$COPY/out" 2>"$COPY/err" || no "keep-data: $(tail -2 "$COPY/err")"
step kept; "$COPY/run/stop.sh" || no "stop"; "$COPY/run/stop.sh" || no "stop twice"
"$COPY/run/start.sh" >"$COPY/out" 2>"$COPY/err" || no "fresh start"; step fresh
"$COPY/run/stop.sh"; grep -rqF -e "$DEMO_PW" "$COPY/run/.state/app.log" && no "password in the log"
node -e "require('$ROOT/tests/lib.js').record({row:'T-22',scenario:'restart',step:'run contract',result:'PASS'})"
echo "PASS: run contract from $COPY"
