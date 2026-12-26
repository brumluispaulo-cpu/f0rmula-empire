#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1
mkdir -p results/raw results/runs
awk '{print $1, $2, $3}' plan.tsv | xargs -n3 -P "${JOBS:-2}" bash -c '
    python simulate.py "$1" --runs "$2" --years "$3" --first-seed 530001         --output "results/raw/$1.csv.gz" > "results/runs/$1.log" 2>&1
' _
