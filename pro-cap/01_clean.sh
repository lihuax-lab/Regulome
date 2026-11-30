#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
cutadapt -j "$threads" -a "$ADAPTER1" -A "$ADAPTER2" -q 20 -m 18 -M 36 \
    -o "$tmp/r1.gz" -p "$tmp/r2.gz" "$R1" "$R2"
# Remove a pair if either mate maps to rRNA. Keep names together before fastq export.
bowtie2 --very-sensitive --no-discordant -p "$threads" -x "$RRNA_INDEX" -1 "$tmp/r1.gz" -2 "$tmp/r2.gz" |
    samtools view -u -f 12 -F 2304 | samtools sort -n -O BAM |
    samtools fastq -n -1 "$tmp/R1.fq.gz" -2 "$tmp/R2.fq.gz" -s /dev/null -0 /dev/null -
rm "$tmp/r1.gz" "$tmp/r2.gz"
finish
