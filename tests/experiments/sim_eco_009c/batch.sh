#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1
mkdir -p dados
for arm in A2 A3 A4 FIX; do
 for ((i=$1;i<=8;i+=2)); do
  test ! -d "dados/$arm/$((530000+i))" || continue
  python -B experiment.py "${ENGINE:?}" "$arm" "$i" >dados/$arm-$i.log 2>&1
 done
done
