#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
bowtie2 --very-sensitive -X 1000 --no-mixed --no-discordant -p "$threads" -x "$INDEX" \
    -1 "$OUT/01_clean/R1.fq.gz" -2 "$OUT/01_clean/R2.fq.gz" | samtools sort -o "$tmp/joint.bam"
finish
