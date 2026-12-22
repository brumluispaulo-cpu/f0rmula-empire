#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p dados
export OPENBLAS_NUM_THREADS=1
for ((i=101+$1;i<=108;i+=2)); do
 for arm in SEL; do
  if test -f "25/dados/SEL/$((530000+i))/diagnostico.csv"; then continue; fi
  echo "RES $i $(date -u)"
  python -B reserve.py "${ENGINE:?}" "$arm" "$i" >dados/RES-$i.log 2>&1 || { tail -20 dados/RES-$i.log; exit 1; }
 done
done
