#!/bin/bash
# tests/look.sh : page captures for the independent LOOK, on the demo data plus one Draft penalty (P-0004), so that every page has a record
cd "$(dirname "$0")/.."; python3 bin/mcp-call.py apply '(restore-app-data! "seed2")' --app SafePlate >/dev/null 2>&1 || exit 2; rm -rf .mendix-serve/fast-look
node -e "const H=require('./tests/h.js');(async()=>{await H.L.start();const p=await H.as('fenna');await H.openInsp(p,'I-0004');await H.click(p,'Create penalty');console.log(await H.numberOf(p));await H.byeAll();await H.L.stop();})().catch(e=>{console.log(e.message);process.exit(1)})" | grep -v note
bin/fast-look.sh --all --roles tomas,celia,fenna,petra,selma,wanda --widths 1280,390 2>&1 | grep -E 'visits|failed|notdone": [1-9]' | cut -c1-220
R=$(ls -d design/ui-reviews/fast-look/all-* | tail -1); echo "$R"; grep '"fail"' "$R/results.jsonl" | cut -c1-200; true
