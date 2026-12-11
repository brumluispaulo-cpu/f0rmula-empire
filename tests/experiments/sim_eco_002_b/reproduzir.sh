#!/usr/bin/env bash
# Reprodução integral da SIM-ECO-002-B a partir desta pasta.
# Requer Python 3.12, NumPy 2.3.5, pandas 2.2.3, Matplotlib 3.10.8 (../sim_eco_001/requirements.txt).
set -euo pipefail
cd "$(dirname "$0")"
PY="${PYTHON:-python}"
export OPENBLAS_NUM_THREADS=1 MPLCONFIGDIR="${MPLCONFIGDIR:-/tmp/sim-eco-002-b-mpl}"
(cd ../sim_eco_001 && "$PY" -m unittest -v test_simulate)   # 14 testes comuns, inalterados
"$PY" -m unittest -v test_eco002b                             # 24 testes da 002-B
PYTHON="$PY" ./batch.sh                                       # 2 × 128 mundos × 100 temporadas
(cd results/raw && sha256sum --check ../SHA256SUMS)           # mesmos bytes da execução publicada
"$PY" verify_b.py                                             # verificador comum + conferências 002-B
"$PY" analyze_b.py                                            # tabelas, pareamento e gráficos
"$PY" write_tables_b.py                                       # TABELAS.md
