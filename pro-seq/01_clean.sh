#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
cutadapt -j "$threads" -a "$ADAPTER" -q 20 -m 16 -M 36 -o "$tmp/trim.fq.gz" "$R1"
bowtie2 --very-sensitive -p "$threads" -x "$RRNA_INDEX" -U "$tmp/trim.fq.gz" --un-gz "$tmp/reads.fq.gz" -S /dev/null
rm "$tmp/trim.fq.gz"
finish
