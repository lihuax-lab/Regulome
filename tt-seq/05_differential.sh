#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
Rscript "$here/../common/differential.R" "$OUT/04_matrix/counts.tsv" "$OUT/04_matrix/samples.tsv" "$BASELINE" "$TREATED" "$tmp/deseq2.tsv"
finish
