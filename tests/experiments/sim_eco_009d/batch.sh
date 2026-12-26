#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p dados
export OPENBLAS_NUM_THREADS=1
for i in {1..8}; do
  echo "$1 $i $(date -u)"
  python -B experiment.py "${ENGINE:?}" "$1" "$i" >dados/$1-$i.log 2>&1 || { tail dados/$1-$i.log; exit 1; }
done
