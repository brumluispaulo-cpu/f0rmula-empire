set -eu
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PWD/fase32/src:$PWD:/tmp/pytest21:${PYTHONPATH:-}" PYTEST_DISABLE_PLUGIN_AUTOLOAD=1
pkg=$(mktemp -d)
mkdir "$pkg/model"
cp fase32/src/model.py "$pkg/model/__init__.py"
python -m pytest -p no:cacheprovider -q ../sim_eco_004_contract --model-path "$pkg" --data-path fase30/financeiro/dados --data-path-rerun fase30/financeiro/replay
