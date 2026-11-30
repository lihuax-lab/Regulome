#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
bowtie2 --sensitive -p "$threads" -x "$INDEX" -U "$OUT/01_trim/reads.fq.gz" |
    samtools view -u -q 30 -F 2820 | samtools sort -o "$tmp/joint.bam"
samtools index "$tmp/joint.bam"
awk 'BEGIN{OFS="\t"} {print $1,0,$2}' "$SIZES" > "$tmp/host.bed"
samtools view -b -L "$tmp/host.bed" "$tmp/joint.bam" > "$tmp/host.bam"
samtools index "$tmp/host.bam"
samtools idxstats "$tmp/joint.bam" | awk -v p="${SPIKE_PREFIX:?}" 'index($1,p)==1 {n+=$3} END{print n+0}' > "$tmp/spike_reads.txt"
finish
