#!/usr/bin/env bash
# Reprodução completa de SIM-ECO-002-E (~7 min de simulação com 2 núcleos, ~3 min de análise).
# Uso: ./reproduzir.sh [caminho do eco_002_a.csv.gz do PR #88] [caminho do reducao_despesas.csv.gz do PR #89]
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1 MPLCONFIGDIR="${MPLCONFIGDIR:-/tmp/sim-eco-mpl}"
PY="${PYTHON:-python}"
"$PY" -m unittest -v test_eco002e
(cd ../sim_eco_001 && "$PY" -m unittest -v test_simulate)
PYTHON="$PY" ./batch.sh
(cd results && sha256sum --check SHA256SUMS) || echo "AVISO: SHA-256 divergente; ver RELATORIO §3 (cap_pct pode variar no último bit entre ambientes)"
"$PY" verify.py
EXTRA=()
[ $# -ge 1 ] && EXTRA+=(--a-raw "$1")
[ $# -ge 2 ] && EXTRA+=(--b-raw "$2")
"$PY" analyze_e.py "${EXTRA[@]}"
