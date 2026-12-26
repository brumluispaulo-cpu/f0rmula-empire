#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p dados
export OPENBLAS_NUM_THREADS=1
for ((i=101+$1;i<=108;i+=2)); do
 for arm in SEL; do
  if test -f "125/dados/SEL/$((530000+i))/diagnostico.csv"; then continue; fi
  echo "HALF $i $(date -u)"
  python -B half_run.py "${ENGINE:?}" "$arm" "$i" >dados/HALF-$i.log 2>&1 || { tail -20 dados/HALF-$i.log; exit 1; }
 done
done
