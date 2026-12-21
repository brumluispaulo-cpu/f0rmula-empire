#!/usr/bin/env bash
set -eu
export OPENBLAS_NUM_THREADS=1
cd "$(dirname "$0")"
for arm in "$@"; do
    test -d "dados/$arm/530001"
    python3 -B launch.py "${ENGINE:?}" "$arm" 1 --replay >"dados/replay-$arm.log" 2>&1
    grep 'BYTE OK' "dados/replay-$arm.log"
done
