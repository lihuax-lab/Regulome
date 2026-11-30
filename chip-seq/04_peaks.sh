#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
macs2 callpeak -t "$OUT/02_align/host.bam" -c "$INPUT_BAM" -f BAM -g "${GENOME_SIZE:-hs}" -q 0.05 -n chip --outdir "$tmp"
finish
