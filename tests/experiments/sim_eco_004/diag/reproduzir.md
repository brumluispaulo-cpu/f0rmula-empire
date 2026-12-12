# Reprodução de A0

Trabalhar na pasta do experimento com Python 3.12.14 e dependências do piloto. O diretório inicial de cada execução deve estar vazio. Usar uma cópia separada de 491d08d para a primeira chamada e daea2ac para as duas seguintes. A última chamada de análise usa a revisão de entrega.

```bash
python -B trace_a0.py /tmp/antes5
python -B trace_a0.py /tmp/depois5
PYTHONHASHSEED=567 python -B trace_a0.py /tmp/repet5
python -B -m unittest -v test_diag test_regression test_contract test_evidence
python -B summarize_a0.py /tmp/antes5 /tmp/depois5
```

A linha de comparação impressa por trace_a0 compara cada CSV com o piloto original. Para o código corrigido espera-se diferença perante o original. Verificar o determinismo entre as duas execuções corrigidas. A projeção abaixo usa apenas os dois arquivos A0 de cada pasta.

```bash
here=$PWD
python -B - <<'PY'
import csv
from pathlib import Path
from financial import project
for folder in ['/tmp/depois5','/tmp/repet5']:
 p=Path(folder)
 with (p/'registros_financeiros.csv').open('w') as f:
    n=0
    for path in sorted(p.glob("A0*.csv")):
        for r in csv.DictReader(path.open()):
            row=project(r)
            if n==0:
                w=csv.DictWriter(f,row,lineterminator='\n')
                w.writeheader()
            w.writerow(row)
            n+=1
    assert n==8400
PY
diff -qr /tmp/depois5 /tmp/repet5
mkdir -p /tmp/suite5
(cd ../../..;git archive a2f28f5 tests/experiments/sim_eco_004_contract|tar -x -C /tmp/suite5)
cd /tmp/suite5
python -B -m pytest tests/experiments/sim_eco_004_contract --model-path "$here" --rootdir=. --data-path /tmp/depois5 --data-path-rerun /tmp/repet5 >"$here/diag/aceite99.log" 2>&1
```

Antes da linha de pytest, ativar o ambiente da suíte #99 (Python 3.12.14, NumPy 2.5.5 e pytest 9.2.0). A análise usa NumPy 2.3.5 e pandas 2.2.3. Os diretórios antes e depois publicados contêm a união compactada dos CSVs por tipo. O manifesto de execução se refere aos CSVs brutos temporários. Os hashes da entrega incluem os arquivos compactados.
