#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
# iNPS 1.2.2 inflection positions are 1-based starts on a 10-bp grid.
awk -F '\t' 'BEGIN{OFS="\t"} NF==10 && $8=="MainPeak" {
    if ($2<1 || $5 != $3-$2+10) exit 1
    print $1,$2-1,$3+9,$1":"$4,0,".",int(($2+$3)/2)-1
}' "$OUT"/03_nucleosomes/calls/*.like_bed | LC_ALL=C sort -k1,1 -k2,2n > "$tmp/main.tsv"
cut -f1-6 "$tmp/main.tsv" | bedtools window -w 75 -u -a stdin -b "$H3_PEAKS" > "$tmp/supported.bed"
awk 'BEGIN{OFS="\t"} {print $1,$7,$7+1,$4,0,"."}' "$tmp/main.tsv" |
    LC_ALL=C sort -k1,1 -k2,2n > "$tmp/centers.bed"
awk 'BEGIN{FS=OFS="\t"} !/^#/ && NF {if ($3!=$2+1 || ($6!="+" && $6!="-")) exit 1; print $1,$2,$3,$4,$5,$6}' "$PAUSES" |
    LC_ALL=C sort -k1,1 -k2,2n > "$tmp/pauses.bed"
bedtools closest -D a -iu -io -t first -a "$tmp/pauses.bed" -b "$tmp/centers.bed" > "$tmp/nearest.tsv"
awk 'BEGIN{OFS="\t"} FILENAME==ARGV[1]{ok[$4]=1; next} $10 in ok {print $7,$8,$9,$4,0,$6}' \
    "$tmp/supported.bed" "$tmp/nearest.tsv" > "$tmp/dyads.bed"
finish
