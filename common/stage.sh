# Source from a step script. All configured paths are relative to the caller's cwd.
[[ $# == 1 ]] || { echo "Usage: bash $0 sample.env" >&2; exit 2; }
source "$(realpath "$1")"
: "${OUT:?Set OUT to a unique sample or experiment directory}"
threads=${THREADS:-8}
step=$(basename "$0" .sh)
mkdir -p "$OUT"
exec 9>"$OUT/.$step.lock"
flock -n 9 || { echo "Already running: $step" >&2; exit 1; }
dest="$OUT/$step"
[[ ! -e $dest ]] || { echo "Existing result: $dest (use a new OUT for changed inputs)" >&2; exit 1; }
tmp=$(mktemp -d "$OUT/.$step.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
finish() { mv -T -- "$tmp" "$dest"; echo "Created: $dest"; }
