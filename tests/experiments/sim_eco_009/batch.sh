#!/usr/bin/env bash
set -eu
export OPENBLAS_NUM_THREADS=1
cd "$(dirname "$0")"
mkdir -p dados
shift_count=$1
shift
for arm in "$@"; do
  for ((i=$shift_count;i<=8;i+=2)); do
    test ! -d "dados/$arm/$((530000+i))" || continue
    python3 -B launch.py "${ENGINE:?}" "$arm" "$i" >"dados/$arm-$i.log" 2>&1
  done
done
