#!/usr/bin/env bash
# Executa os dois braços pareados (mesmas sementes 530001–530128, 100 temporadas).
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1
PY="${PYTHON:-python}"
mkdir -p results/raw results/runs
awk '{print $1, $2, $3}' plan.tsv | xargs -n3 -P "${JOBS:-2}" bash -c '
    "$0" simulate_c.py "$1" --runs "$2" --years "$3" --first-seed 530001 \
        --output "results/raw/$1.csv.gz" > "results/runs/$1.log" 2>&1
' "$PY"
