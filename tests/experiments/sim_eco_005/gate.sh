#!/bin/bash
set -euo pipefail
arm=$1
mkdir -p logs
PYTHONHASHSEED=567 python3 -B pair.py "$arm" replay 1 | tee "logs/$arm.replay"
test "$(grep -c '^replay ' "logs/$arm.replay")" = 2
name=$arm
if [[ "$arm" == Base ]]; then name=F123; fi
(cd ../sim_eco_004; bash ../sim_eco_005/contrato.sh "$name")
echo 'PASSOU · 530001 e 530002 · bytes e contrato' > "logs/$arm.gate"
