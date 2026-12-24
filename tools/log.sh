#!/usr/bin/env bash
# log.sh t <start|-> <step> <note>  |  log.sh c <step> <fault> <severity> [commit]
cd "$(dirname "$0")/.."; now=$(date -u +%FT%TZ)
if [ "$1" = t ]; then s=$2; [ "$s" = - ] && s=$(tail -1 exp-log/TIMELINE.tsv | cut -f2); printf '%s\t%s\t%s\t%s\n' "$s" "$now" "$3" "$4" >> exp-log/TIMELINE.tsv
else printf '%s\t%s\t%s\t%s\t%s\n' "$now" "$2" "$3" "$4" "${5:-pending}" >> exp-log/CATCHES.tsv; fi
