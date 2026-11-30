# Source this file in Bash. Inputs must share chromosome names and lengths.
_write_bw() (
    set -eu
    dest=$1
    shift
    mkdir -p "$(dirname "$dest")"
    tmp=$(mktemp -d "$(dirname "$dest")/.bw.XXXXXXXX")
    trap 'rm -f -- "$tmp/result.bw"; rmdir -- "$tmp"' EXIT
    bigwigCompare "$@" --binSize 1 --fixedStep --skipZeroOverZero \
        --numberOfProcessors "${THREADS:-4}" -o "$tmp/result.bw"
    mv -- "$tmp/result.bw" "$dest"
)

# pool_bw rep1.bw rep2.bw rep1_fraction {1|-1} output.bw
pool_bw() {
    local factors
    [[ $# == 5 ]] || return 2
    factors=$(python3 -c '
import sys
w, sign = map(float,sys.argv[1:])
if not (0 < w < 1 and sign in (-1,1)):
    sys.exit("Expected 0 < rep1_fraction < 1 and sign 1 or -1")
print(f"{2*sign*w}:{2*sign*(1-w)}")
' "$3" "$4") || return 2
    _write_bw "$5" -b1 "$1" -b2 "$2" --operation mean "--scaleFactors=$factors"
}

# ratio_bw treatment.bw control.bw pseudocount output.bw (both inputs nonnegative)
ratio_bw() {
    [[ $# == 4 ]] || return 2
    _write_bw "$4" -b1 "$1" -b2 "$2" --operation log2 --pseudocount "$3"
}
