set -eu
export PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PWD/fase30/src:$PWD:${PYTHONPATH:-}"
sha256sum --quiet -c fase30/versao.sha256
(cd fase30; sha256sum --quiet -c DOCUMENTOS.sha256)
for d in fase27/dados/T3/53000{1,2} fase29/dados/EXP-AB/53000{1,2}; do (cd "$d";sha256sum -c --quiet SHA256SUMS); done
python -m unittest discover -s fase30/src -p 'test*30.py' -v >fase30/testes.txt 2>&1
for mode in curto123 curto123_reg curto curto_replay; do python -u fase30/src/run30.py "$mode"; done
for s in 530001 530002;do diff -qr "fase30/curto/IND30/$s" "fase30/curto_replay/IND30/$s";diff -qr "fase30/curto123/IND30/$s" "fase30/curto123_reg/IND30/$s";done
for s in 530001 530002;do if test -d "fase30/curto_antes_util/IND30/$s";then diff -qr "fase30/curto_antes_util/IND30/$s" "fase30/curto/IND30/$s";fi;done
echo 'REGRESSAO OK'
python -u fase30/src/run30.py IND30
for s in 530001 530002;do diff -qr "fase30/dados/IND30/$s" "fase30/replay/IND30/$s";done
bash fase30/contrato.sh IND30 >fase30/contrato.txt 2>&1
tail -1 fase30/contrato.txt
sha256sum -c --quiet fase30/versao.sha256
echo 'PASSOU'
