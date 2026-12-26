set -eu
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PWD/fase29/src:${PYTHONPATH:-}"
mkdir -p fase29/evidencias
cmp model/catalogo-atributos.json fase29/model/catalogo-atributos.json
cmp model/catalogo-pistas.json fase29/model/catalogo-pistas.json
sha256sum -c --quiet fase29/t4.sha256
for d in fase27/dados/T3/53000{1,2} fase28/dados/T4/53*; do (cd "$d"; sha256sum -c --quiet SHA256SUMS);done
bash fase29/local.sh >fase29/evidencias/local.txt 2>&1
python -u fase29/src/run29.py T3
bash fase29/contrato.sh T3 >fase29/evidencias/portao.txt 2>&1
tail -1 fase29/evidencias/portao.txt
echo PASS >fase29/PORTAO
python -u fase29/src/run29.py EXP-A EXP-B EXP-AB
bash fase29/contrato.sh EXP-A EXP-B EXP-AB >fase29/evidencias/integral.txt 2>&1
tail -1 fase29/evidencias/integral.txt
sha256sum -c --quiet fase29/t4.sha256
