#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
python3 "$here/../common/ends.py" "$OUT/02_align/joint.bam" "$SIZES" "$SPIKE_PREFIX" pro "$tmp"
source "$here/../common/tracks.sh"
finish
