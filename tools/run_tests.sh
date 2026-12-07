#!/usr/bin/env bash
# Runner: importação limpa + smoke DEV-001 + testes unitários/integração +
# validação dos catálogos reais e do empacotamento (DEV-004).
# Uso: GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh
# Saída 0 somente se todas as etapas forem aprovadas.
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
"$GODOT" --version
echo "== [1/5] importação headless"
"$GODOT" --headless --path . --editor --import --quit
echo "== [2/5] smoke DEV-001"
"$GODOT" --headless --path . --script res://tests/smoke/bootstrap_test.gd
echo "== [3/5] testes (unit + integration)"
"$GODOT" --headless --path . --script res://tests/run_tests.gd
echo "== [4/5] validação dos catálogos reais (DEV-004)"
"$GODOT" --headless --path . --script res://tools/validate_catalogs.gd
echo "== [5/5] catálogos no PCK exportado (DEV-004 T10)"
GODOT="$GODOT" tools/verify_catalog_pck.sh
echo "== tools/run_tests.sh: SUCESSO"
