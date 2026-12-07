#!/usr/bin/env bash
# Runner do DEV-002: importação limpa + smoke DEV-001 + testes unitários/integração.
# Uso: GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh
# Saída 0 somente se todas as etapas forem aprovadas.
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
"$GODOT" --version
echo "== [1/3] importação headless"
"$GODOT" --headless --path . --editor --import --quit
echo "== [2/3] smoke DEV-001"
"$GODOT" --headless --path . --script res://tests/smoke/bootstrap_test.gd
echo "== [3/3] testes DEV-002 (unit + integration)"
"$GODOT" --headless --path . --script res://tests/run_tests.gd
echo "== tools/run_tests.sh: SUCESSO"
