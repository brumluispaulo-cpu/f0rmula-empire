#!/bin/bash
set -euo pipefail
mkdir -p logs parciais
for first in 1 3 5 7; do
    for arm in 87 88; do
        tag=$arm-$first
        log=logs/$tag.log
        if [[ ! -f $log ]] || [[ $(grep "^OK $arm dados " "$log" | sort -u | wc -l) != 2 ]]; then
            python3 -B pair.py "$arm" dados "$first" >"$log" 2>&1
        fi
        partial=parciais/$tag
        python3 -B results.py "$arm" "$first" > "$partial.md"
        if [[ -n ${PR:-} && ! -s $partial.url ]]; then
            gh pr comment "$PR" --body-file "$partial.md" | tee "$partial.url"
        fi
        if [[ $tag == 88-1 && ! -f logs/PORTAO ]]; then
            PYTHONHASHSEED=567 python3 -B pair.py 88 replay 1 >logs/replay.log 2>&1
            test "$(grep -c '^OK 88 replay ' logs/replay.log)" = 2
            echo 'PASSOU · 530001 e 530002 · todos os arquivos iguais' >logs/PORTAO
        fi
    done
done
