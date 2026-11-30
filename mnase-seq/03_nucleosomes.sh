#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
source "$here/../common/stage.sh"
mkdir "$tmp/calls" "$tmp/tags"
# BAM-derived BED is chromosome-grouped. Split once instead of rereading it for each contig.
awk -v dir="$tmp/tags" 'NR==FNR {wanted[$1]=1; next}
    $1 in wanted {
        if ($1 != previous) {if (previous != "") close(file); previous=$1; file=dir "/" $1 ".bed"}
        print > file
    }' "$SIZES" "$OUT/02_align/reads.bed"
while read -r chrom length; do
    if [[ -s "$tmp/tags/$chrom.bed" ]]; then
        python3 "$INPS" -i "$tmp/tags/$chrom.bed" -o "$tmp/calls/MNase" -c "$chrom" -l "$length" --s_p s
        test -s "$tmp/calls/MNase_${chrom}.like_bed"
        rm "$tmp/tags/$chrom.bed"
    fi
done < "$SIZES"
compgen -G "$tmp/calls/*.like_bed" >/dev/null
rmdir "$tmp/tags"
finish
