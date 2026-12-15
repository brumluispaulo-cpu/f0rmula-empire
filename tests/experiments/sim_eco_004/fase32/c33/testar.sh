set -eu
export PYTHONDONTWRITEBYTECODE=1 PYTEST_DISABLE_PLUGIN_AUTOLOAD=1
export PYTHONPATH="$PWD/fase32/src:$PWD/fase32/c33:$PWD:${PYTHONPATH:-}"
python -m pytest -p no:cacheprovider -q fase32/src fase32/c33
pkg=$(mktemp -d)
mkdir "$pkg/model"
cp fase32/src/model.py "$pkg/model/__init__.py"
python -m pytest -p no:cacheprovider -q -rs ../sim_eco_004_contract --model-path "$pkg"
