#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
manifest="$PWD/raw.sha256"
export OPENBLAS_NUM_THREADS=1 PYTHONDONTWRITEBYTECODE=1 MPLCONFIGDIR="${MPLCONFIGDIR:-/tmp/sim-eco-002-f-mpl}"
python_bin="${PYTHON:-python3}"
results="${1:-results}"
mkdir -p "$results/raw"
results="$(realpath "$results")"
original="$(realpath "${SIM_ECO_ORIGINAL:-../sim_eco_001}")"
export SIM_ECO_ORIGINAL="$original"
(
  cd "$original"
  "$python_bin" -m unittest -v test_simulate
) > "$results/original-tests.log" 2>&1
"$python_bin" -m unittest -v test_f > "$results/testes_f.log" 2>&1
for arm in controle_indexado estrategia_f; do
    "$python_bin" run.py "$arm" --runs 128 --years 100 --first-seed 530001 \
        --output "$results/raw/$arm.csv.gz" > "$results/$arm.log" 2>&1 &
    if [[ "$arm" == controle_indexado ]]; then
        control_pid=$!
    else
        strategy_pid=$!
    fi
done
wait "$control_pid"
wait "$strategy_pid"
(cd "$results" && sha256sum -c "$manifest")
for arm in controle_indexado estrategia_f; do
    "$python_bin" verify.py --results "$results" --scenario "$arm"
done > "$results/validacao.log"
"$python_bin" analyze.py "$results" > "$results/analise.log" 2>&1
"$python_bin" replay.py "$results/raw" > "$results/replay.log" 2>&1
