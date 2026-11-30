#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
n=$(cat "$OUT/02_align/spike_reads.txt")
(( n > 0 )) || { echo 'Missing spike-in reads' >&2; exit 1; }
bamCoverage -b "$OUT/02_align/host.bam" --extendReads 150 --binSize 10 \
    --scaleFactor "$(awk -v n="$n" 'BEGIN{print 1e6/n}')" -p "$threads" -o "$tmp/chip.bw"
finish
