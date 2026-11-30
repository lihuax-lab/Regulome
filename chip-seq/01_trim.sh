#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
trimmomatic SE -threads "$threads" -phred33 "$R1" "$tmp/reads.fq.gz" "ILLUMINACLIP:$ADAPTER_FASTA:2:30:10" TRAILING:20 MINLEN:20
finish
