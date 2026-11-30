#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
Rscript "$here/../common/differential.R" "$OUT/05_counts/counts.tsv" "$OUT/05_counts/samples.tsv" "$BASELINE" "$TREATED" "$tmp/deseq2.tsv"
finish
