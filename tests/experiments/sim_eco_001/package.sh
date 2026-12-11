#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
dest="${1:-/workspace/shared/downloads}"
mkdir -p "$dest"
{
    sed 's@(METODOLOGIA.md)@(METODOLOGIA.html)@' RELATORIO.md
    printf '\n[Baixar o pacote de entrega](SIM-ECO-001-entrega.zip) · [Baixar todos os dados brutos](SIM-ECO-001-dados-brutos.zip)\n'
} | pandoc --standalone --embed-resources --metadata pagetitle="SIM-ECO-001 — Fórmula Empire" \
    --metadata lang=pt-BR --css report.css -o "$dest/SIM-ECO-001.html"
pandoc --standalone --embed-resources --metadata pagetitle="SIM-ECO-001 — Metodologia" \
    --metadata lang=pt-BR --css report.css -o "$dest/METODOLOGIA.html" METODOLOGIA.md
zip -q "$dest/SIM-ECO-001-entrega.zip" RELATORIO.md METODOLOGIA.md requirements.txt plan.tsv \
    *.py *.sh export_labs.gd lab_data.json report.css results/*.log results/runs/*.log \
    results/tables/*.csv results/charts/*.png
zip -q -0 "$dest/SIM-ECO-001-dados-brutos.zip" results/raw/*.csv.gz results/validacao.log
zip -T "$dest/SIM-ECO-001-entrega.zip"
zip -T "$dest/SIM-ECO-001-dados-brutos.zip"
