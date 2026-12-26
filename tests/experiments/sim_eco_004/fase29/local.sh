set -eu
export PYTHONPATH="$PWD/fase29/src:$PWD:${PYTHONPATH:-}" PYTHONDONTWRITEBYTECODE=1
for name in tq tests26 check21 checks_base additional testes29; do
 python -c "import run29, floor104, runpy; floor104.enabled=True; runpy.run_path('fase29/src/$name.py',run_name='__main__')"
done
