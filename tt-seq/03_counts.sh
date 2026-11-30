#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
[[ $STRAND =~ ^[012]$ ]] || { echo 'STRAND must be 0, 1 or 2' >&2; exit 1; }
featureCounts -T "$threads" -p --countReadPairs -B -C -s "$STRAND" -t exon -g gene_id \
    -a "$GTF" -o "$tmp/counts.tsv" "$OUT/02_align/Aligned.sortedByCoord.out.bam"
finish
