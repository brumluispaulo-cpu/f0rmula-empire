#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export OPENBLAS_NUM_THREADS=1 PYTHONDONTWRITEBYTECODE=1
export MPLCONFIGDIR="${MPLCONFIGDIR:-/tmp/sim-eco-002-g-mpl}"
python_bin="${PYTHON:-python3.12}"
control="$(realpath "${1:?Informe o gzip recomposto do controle}")"
results="${2:-results}"
mkdir -p "$results/raw"
results="$(realpath "$results")"
if [[ "$control" != "$(realpath -m "$results/raw/controle_indexado.csv.gz")" ]]; then
    ln -sfn "$control" "$results/raw/controle_indexado.csv.gz"
fi
manifest="$PWD/raw.sha256"
(cd "$results" && sha256sum -c <(grep 'raw/controle_indexado.csv.gz$' "$manifest"))
original="$("$python_bin" -c 'from run_g import ORIGINAL; print(ORIGINAL)')"
(cd "$original" && "$python_bin" -m unittest -v test_simulate) > "$results/testes_originais.log" 2>&1
"$python_bin" -m unittest -v test_g > "$results/testes_g.log" 2>&1
pids=()
for arm in G1 G2 G3; do
    "$python_bin" run_g.py "$arm" --output "$results/raw/$arm.csv.gz" > "$results/$arm.log" 2>&1 &
    pids+=("$!")
done
for pid in "${pids[@]}"; do
    wait "$pid"
done
(cd "$results" && sha256sum -c "$manifest")
"$python_bin" verify_g.py --results "$results" > "$results/validacao.log"
"$python_bin" analyze_g.py "$results" > "$results/analise.log"
"$python_bin" replay_g.py "$results/raw" > "$results/replay.log"
