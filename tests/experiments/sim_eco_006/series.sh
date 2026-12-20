#!/bin/bash
set -euo pipefail
mkdir -p logs parciais
for first in 1 3 5 7; do
    for arm in 86 87; do
        tag=$arm-$first
        log=logs/$tag.log
        if [[ ! -f $log ]] || [[ $(grep -c "^OK $arm dados " "$log") != 2 ]]; then
            python3 -B run.py "$arm" dados "$first" >"$log" 2>&1
        fi
        partial=parciais/$tag
        python3 -B summary.py "$arm" "$first" > "$partial.md"
        if [[ -n ${PR:-} && ! -s $partial.url ]]; then
            gh pr comment "$PR" --body-file "$partial.md" | tee "$partial.url"
        fi
        if [[ $tag == 87-1 && ! -f logs/PORTAO ]]; then
            PYTHONHASHSEED=567 python3 -B run.py 87 replay 1 >logs/replay.log 2>&1
            test "$(grep -c '^OK 87 replay ' logs/replay.log)" = 2
            echo 'PASSOU · 530001 e 530002 · CSVs, presença, diagnóstico, insumos e manifesto' >logs/PORTAO
        fi
    done
done
