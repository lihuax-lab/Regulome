#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
cutadapt -j "$threads" -q 20 -m 20 -a "$ADAPTER1" -A "$ADAPTER2" \
    -o "$tmp/R1.fq.gz" -p "$tmp/R2.fq.gz" "$R1" "$R2"
finish
