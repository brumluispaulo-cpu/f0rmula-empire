#!/usr/bin/env bash
# SIM-ECO-002-E: controle (protocolo comum), controle de SIM-ECO-002-B e estratégia E.
# 128 mundos x 100 temporadas, sementes 530001-530128.
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1
PY="${PYTHON:-python}"
mkdir -p results/raw results/runs
awk '{print $1}' plan.tsv | xargs -P "${JOBS:-2}" -I{} bash -c \
  '"$0" eco002e.py {} --runs 128 --years 100 --first-seed 530001 --output results/raw/{}.csv.gz > results/runs/{}.log 2>&1' "$PY"
