#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
makeTagDirectory "$tmp/tags" "$OUT/03_ends/ends.bed" -format bed -single -fragLength 1 -tbp 0
findcsRNATSS.pl "$tmp/tags" -genome "${HOMER_GENOME:-hg19}" -o "$tmp/calls"
pos2bed.pl "$tmp/calls.tss.txt" > "$tmp/tss.bed"
test -s "$tmp/tss.bed"
finish
