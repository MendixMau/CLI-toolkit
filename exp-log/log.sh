#!/bin/bash
# log.sh t <start> <step> <note>  |  log.sh c <step> <fault> <severity> <commit>
D="$(dirname "$0")"; N=$(date -u +%FT%TZ)
case $1 in t) printf '%s\t%s\t%s\t%s\n' "$2" "$N" "$3" "$4" >> $D/TIMELINE.tsv;; c) printf '%s\t%s\t%s\t%s\t%s\n' "$N" "$2" "$3" "$4" "${5:-pending}" >> $D/CATCHES.tsv;; esac
