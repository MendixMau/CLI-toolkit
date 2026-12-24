#!/usr/bin/env bash
# apply.sh <row> [dry] : compile scripts/src/<row>.scm to scripts/<row>.scm, apply it through the project's server, save.
cd "$(dirname "$0")/.."; r=$1; set -o pipefail
: > .run/body.scm; first=1
for one in $r; do   # rows that refer to each other go in one apply: tools/apply.sh "07-ui-flows 08-pages"
  python3 tools/flowc.py scripts/src/$one.scm > scripts/$one.scm || exit 1
  if [ $first = 1 ]; then grep -v '^(import' scripts/$one.scm >> .run/body.scm; first=0
  else sed '/^(import/d;/^(define (has?/,/^$/d' scripts/$one.scm >> .run/body.scm; fi
done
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
