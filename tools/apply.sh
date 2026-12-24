#!/usr/bin/env bash
# apply.sh <row> [dry] : compile scripts/src/<row>.scm to scripts/<row>.scm, apply it through the project's server, save.
cd "$(dirname "$0")/.."; r=$1; set -o pipefail
python3 tools/flowc.py scripts/src/$r.scm > scripts/$r.scm || exit 1
grep -v '^(import' scripts/$r.scm > .run/body.scm
v=apply; [ "$2" = dry ] && v=read
out=$(python3 bin/mcp-call.py $v --file .run/body.scm --app SafePlate 2>&1); rc=$?
printf '%s\n' "$out" | python3 -c '
import sys,re
s=sys.stdin.read()
i=s.find("(difference"); v=s[:i] if i>0 else s
print(re.sub(r"\(advice \"(?:\\\\.|[^\"\\\\])*\"\)","",v)[:6000])
'
[ $rc = 0 ] || exit $rc
[ "$v" = read ] || python3 bin/mcp-call.py apply '(save!)' --app SafePlate 2>&1 | cut -c1-600
