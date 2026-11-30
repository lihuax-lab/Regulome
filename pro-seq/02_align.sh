#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
bowtie2 --very-sensitive -p "$threads" -x "$INDEX" -U "$OUT/01_clean/reads.fq.gz" |
    samtools sort -o "$tmp/joint.bam"
finish
