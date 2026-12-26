#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p dados
export OPENBLAS_NUM_THREADS=1
for ((i=101+$1;i<=108;i+=2)); do
 for arm in A0 FIX SEL; do
  if test -f "dados/$arm/$((530000+i))/diagnostico.csv"; then continue; fi
  echo "$arm $i $(date -u)"
  python -B experiment.py "${ENGINE:?}" "$arm" "$i" >dados/$arm-$i.log 2>&1 || { tail -20 dados/$arm-$i.log; exit 1; }
 done
done
