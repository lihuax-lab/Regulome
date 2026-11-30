#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
gzip -cd "$OUT/01_trim/reads.fq.gz" | bowtie -q -p "$threads" -m 1 -v 2 -S "$INDEX" - |
    samtools view -u -F 2820 | samtools sort -o "$tmp/reads.bam"
bedtools bamtobed -i "$tmp/reads.bam" > "$tmp/reads.bed"
finish
