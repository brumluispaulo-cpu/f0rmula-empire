#!/bin/bash
# Executar em tests/experiments/sim_eco_004. SUITE aponta para a extração do #99.
set -eu
: "${SUITE:?}"
work=$(mktemp -d)
mkdir -p "$work/model"
cp fase17/src/model.py "$work/model/__init__.py"
cp model/*.json "$work/model/"
for arm in R4 F1 F2 F3 F123; do
  mkdir -p "$work/$arm" "$work/$arm-direto"
  python -B - "$work" "$arm" <<'PY'
import sys, csv,os
from pathlib import Path
import pandas as pd
from fase13_run import export,project
work,arm=Path(sys.argv[1]),sys.argv[2]
a,b=work/arm,work/(arm+'-direto')
with (b/'registros_financeiros.csv').open('w',newline='') as f:
    writer=None
    for n in ['530001','530002']:
        d=Path('fase17/dados')/arm/n
        (a/n).symlink_to(d.resolve(),target_is_directory=True)
        for row in pd.read_csv(d/'anual.csv.zst',dtype=str,low_memory=False).to_dict('records'):
            item=project(row)
            if not writer:
                writer=csv.DictWriter(f,item.keys(),lineterminator='\n')
                writer.writeheader()
            writer.writerow(item)
export(a)
for n in ['530001','530002']:
    (a/n).unlink()
PY
  "$SUITE/venv/bin/python" -B -m pytest -p no:cacheprovider "$SUITE/tests/experiments/sim_eco_004_contract" --model-path "$work" --data-path "$work/$arm" --data-path-rerun "$work/$arm-direto" > "fase17/contrato-$arm.log"
  grep '957 passed' "fase17/contrato-$arm.log"
  cp "$work/$arm/registros_financeiros.csv" "fase17/financeiro-$arm.csv"
done
