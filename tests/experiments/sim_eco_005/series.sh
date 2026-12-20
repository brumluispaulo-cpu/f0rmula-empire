#!/bin/bash
# Retomar sem enviar duas vezes o mesmo relatório já registrado.
set -euo pipefail
: "${SUITE:?}" "${PR:?}"
publish() {
    local n=$1
    if [[ ! -s logs/"$n".url ]]; then
        gh pr comment "$PR" --body-file "parciais/$n.md" > "logs/$n.url"
        cat "logs/$n.url"
    fi
}
for arm in Base Industria Completo; do
    case "$arm" in Base) n=2;; Industria) n=4;; Completo) n=6;; esac
    if [[ ! -s parciais/$n.md ]]; then bash batch.sh "$arm" 1 "$n"; fi
    publish "$n"
    if [[ ! -f logs/$arm.gate ]]; then bash gate.sh "$arm"; fi
done
for first in 3 5 7; do
    for arm in Base Industria Completo; do
        n=$((n+2))
        if [[ ! -s parciais/$n.md ]]; then bash batch.sh "$arm" "$first" "$n"; fi
        publish "$n"
    done
done
