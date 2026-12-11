#!/usr/bin/env bash
# Reprodução integral da SIM-ECO-002-D a partir desta pasta.
# Requer Python 3.12, NumPy 2.3.5, pandas 2.2.3, Matplotlib 3.10.8 (../sim_eco_001/requirements.txt).
set -euo pipefail
cd "$(dirname "$0")"
PY="${PYTHON:-python}"
export OPENBLAS_NUM_THREADS=1 MPLCONFIGDIR="${MPLCONFIGDIR:-/tmp/sim-eco-002-d-mpl}"
(cd ../sim_eco_001 && "$PY" -m unittest -v test_simulate)   # 14 testes comuns, inalterados
"$PY" -m unittest -v test_eco002d                             # 28 testes da 002-D (14 próprios + 14 comuns sob o núcleo D)
PYTHON="$PY" ./batch.sh                                       # 2 × 128 mundos × 100 temporadas
(cd results/raw && sha256sum --check ../SHA256SUMS)           # mesmos bytes da execução publicada (controle = 002-B, 002-C e 002-E-R1)
"$PY" verify_d.py                                             # verificador comum + conferências 002-D
"$PY" horizontes_brutos.py                                     # anos-horizonte versionados
"$PY" analyze_d.py                                            # tabelas, pareamento e gráficos
"$PY" write_tables_d.py                                       # TABELAS.md
