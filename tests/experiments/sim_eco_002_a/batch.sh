#!/usr/bin/env bash
# Executa o controle (protocolo comum) e a estratégia SIM-ECO-002-A, 128 mundos x 100 temporadas.
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1
mkdir -p results/raw results/runs
printf '%s\n' protocolo eco_002_a | xargs -P "${JOBS:-2}" -I{} bash -c \
  'python eco002.py {} --runs 128 --years 100 --first-seed 530001 --output results/raw/{}.csv.gz > results/runs/{}.log 2>&1'
