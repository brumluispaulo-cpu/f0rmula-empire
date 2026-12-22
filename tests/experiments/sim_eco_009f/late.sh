#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p dados
export OPENBLAS_NUM_THREADS=1
for ((i=101+$1;i<=108;i+=2)); do
 for arm in SEL; do
  if test -f "181/dados/SEL/$((530000+i))/diagnostico.csv"; then continue; fi
  echo "LATE $i $(date -u)"
  python -B late_run.py "${ENGINE:?}" "$arm" "$i" >dados/LATE-$i.log 2>&1 || { tail -20 dados/LATE-$i.log; exit 1; }
 done
done
