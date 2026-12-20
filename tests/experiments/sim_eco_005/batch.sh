#!/bin/bash
# Executar em sim_eco_005. Um par por chamada, sem publicar automaticamente.
set -euo pipefail
arm=$1
first=$2
count=$3
mkdir -p parciais logs
if [[ "$first" != 1 ]]; then
    for name in Base Industria Completo; do
        grep -q "PASSOU" "logs/$name.gate"
    done
fi
python3 -B pair.py "$arm" dados "$first" | tee -a "logs/$arm.log"
python3 -B report.py "$arm" "$first" "$count" > "parciais/$count.md"
cat "parciais/$count.md"
