#!/bin/bash
# Em sim_eco_005, definir SUITE. PR opcional para publicação.
set -euo pipefail
: "${SUITE:?}"
mkdir -p rodada86 logs
for n in 2 4 6 8; do
    if [[ $n != 2 ]]; then grep -q PASSOU logs/Completo86.gate; fi
    partial=rodada86/$n.md
    if [[ ! -s "$partial" ]]; then
        python3 -B pair.py Completo86 dados "$((n-1))" | tee -a logs/Completo86.log
        python3 -B parcial86.py "$n" > "$partial.tmp"
        mv "$partial.tmp" "$partial"
    fi
    if [[ -n ${PR:-} && ! -s rodada86/$n.url ]]; then
        gh pr comment "$PR" --body-file "$partial" | tee "rodada86/$n.url"
    fi
    if [[ $n == 2 && ! -f logs/Completo86.gate ]]; then bash gate.sh Completo86; fi
done
