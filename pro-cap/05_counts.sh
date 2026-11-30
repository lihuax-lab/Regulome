#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
# Manifest header: sample<TAB>condition<TAB>out
tags=()
beds=()
printf 'sample\tcondition\tdepth\n' > "$tmp/samples.tsv"
while IFS=$'\t' read -r sample condition dir; do
    [[ $sample != sample ]] || continue
    tags+=("$dir/04_tss/tags")
    beds+=("$dir/04_tss/tss.bed")
    printf '%s\t%s\t%s\n' "$sample" "$condition" "$(cat "$dir/03_ends/spike_reads.txt")" >> "$tmp/samples.tsv"
done < "$MANIFEST"
(( ${#tags[@]} >= 2 ))
cat "${beds[@]}" | LC_ALL=C sort -k1,1 -k2,2n |
    bedtools merge -s -d -1 -i stdin -c 6 -o distinct |
    awk 'BEGIN{OFS="\t"} {print $1,$2,$3,"tss_"NR,0,$4}' > "$tmp/regions.bed"
annotatePeaks.pl "$tmp/regions.bed" "${HOMER_GENOME:-hg19}" -size given -noann -nogene -noadj -len 0 -strand + -d "${tags[@]}" > "$tmp/raw.tsv"
python3 "$here/homer_matrix.py" "$tmp" "${tags[@]}"
finish
