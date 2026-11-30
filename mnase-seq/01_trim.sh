#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
trimmomatic SE -phred33 -threads "$threads" "$R1" "$tmp/reads.fq.gz" TRAILING:20 CROP:36 MINLEN:16
finish
