set -eu
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PWD/fase30/src:${PYTHONPATH:-}" PYTEST_DISABLE_PLUGIN_AUTOLOAD=1
python fase30/src/contrato.py "$@"
pkg=$(mktemp -d)
mkdir "$pkg/model"
cp fase30/src/model.py "$pkg/model/__init__.py"
python -m pytest -p no:cacheprovider -q ../sim_eco_004_contract --model-path "$pkg" --data-path fase30/financeiro/dados --data-path-rerun fase30/financeiro/replay
