#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1
mkdir -p dados
for i in {1..8}; do
  test ! -d "dados/A0/$((530000+i))" || continue
  python -B experiment.py "${ENGINE:?}" A0 "$i" >dados/A0-$i.log 2>&1
done
