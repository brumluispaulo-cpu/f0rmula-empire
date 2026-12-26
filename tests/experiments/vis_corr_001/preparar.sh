#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
lab=tests/experiments/vis_corr_001
sources=$(mktemp -d)
trap 'rm -rf "$sources"' EXIT
git archive d7f0d55a69fa6c6290b1bf27bf2bbe55ae905999 tests/experiments/vis_car_models | tar -x -C "$sources"
git archive 6eccee6 artwork/prod_003_team_symbols/png_256 artwork/prod_003_team_symbols/manifest.json | tar -x -C "$sources"
git archive 0c3c14b artwork/prod_004_liveries/png_1024 artwork/prod_004_liveries/manifest.json | tar -x -C "$sources"
git archive 8dc5eee docs/auditorias/AUD-VIS-002/inspecionar_glb.py | tar -x -C "$sources"
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$sources/docs/auditorias/AUD-VIS-002" \
    python3 "$lab/experimento.py" "$sources" "$lab"
