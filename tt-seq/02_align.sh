#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
STAR --runThreadN "$threads" --genomeDir "$STAR_INDEX" --readFilesCommand zcat \
    --readFilesIn "$OUT/01_trim/R1.fq.gz" "$OUT/01_trim/R2.fq.gz" \
    --outFilterMultimapNmax 1 --outSAMtype BAM SortedByCoordinate --outFileNamePrefix "$tmp/"
samtools index "$tmp/Aligned.sortedByCoord.out.bam"
finish
