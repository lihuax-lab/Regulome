#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
for group in up down; do
    awk -F '\t' -v g="$group" 'NR==FNR {if ($NF==g) ids[$1]=1; next} $4 in ids' \
        "$OUT/06_differential/deseq2.tsv" "$OUT/05_counts/regions.bed" |
        LC_ALL=C sort -k1,1 -k2,2n | bedtools merge -s -d 600 -i stdin -c 4,6 -o collapse,distinct |
        awk 'BEGIN{OFS="\t"} {print $1,$2,$3,$4,0,$5}' > "$tmp/$group.bed"
done
finish
