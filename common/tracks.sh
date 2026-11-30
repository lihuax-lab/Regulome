# Expects ends.bed, spike_reads.txt in tmp; output both strands as nonnegative RPM.
scale=$(awk '{print 1000000/$1}' "$tmp/spike_reads.txt")
for side in plus minus; do
    strand=+
    if [[ $side == minus ]]; then strand=-; fi
    awk -v s="$strand" '$6==s' "$tmp/ends.bed" |
        LC_ALL=C sort -k1,1 -k2,2n |
        bedtools genomecov -i stdin -g "$SIZES" -bg -scale "$scale" |
        LC_ALL=C sort -k1,1 -k2,2n > "$tmp/$side.bg"
    bedGraphToBigWig "$tmp/$side.bg" "$SIZES" "$tmp/$side.bw"
    rm "$tmp/$side.bg"
done
