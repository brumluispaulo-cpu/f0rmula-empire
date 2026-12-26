set -eu
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PWD/fase32/src:$PWD:/tmp/pytest21:${PYTHONPATH:-}" PYTEST_DISABLE_PLUGIN_AUTOLOAD=1
python -m pytest -p no:cacheprovider -q fase32/src
python fase32/verificar.py
bash fase32/testar_controle.sh
