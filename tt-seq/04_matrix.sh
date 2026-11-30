#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
python3 "$here/merge_counts.py" "$MANIFEST" "$SPIKE_GENE_PREFIX" "$tmp"
finish
