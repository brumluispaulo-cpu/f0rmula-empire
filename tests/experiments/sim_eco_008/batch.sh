set -eu
export OPENBLAS_NUM_THREADS=1
python3 -B world.py "$1" "$2" ${3:-} >logs/"$1-$2${3:-}" 2>&1 &
p=$!
python3 -B world.py "$1" "$(($2+1))" ${3:-} >logs/"$1-$(($2+1))${3:-}" 2>&1 &
q=$!
wait "$p"
wait "$q"
