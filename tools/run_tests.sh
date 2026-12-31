#!/usr/bin/env bash
# Runner: importação limpa + smoke DEV-001 + testes unitários/integração +
# validação dos catálogos reais e do empacotamento (DEV-004).
# Uso: GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh
# Saída 0 somente se todas as etapas forem aprovadas.
#
# Proteções (DEV-005 / R-DEV004-07, tools/run_stage.sh): cada etapa Godot tem
# timeout configurável; código != 0, marcador de sucesso ausente ou SCRIPT
# ERROR inesperado reprovam; os logs completos são mostrados e guardados.
# Timeouts (segundos), ajustáveis por variável de ambiente:
#   RUN_TIMEOUT_IMPORT (600)  RUN_TIMEOUT_SMOKE (180)  RUN_TIMEOUT_TESTS (3600)
#   RUN_TIMEOUT_CATALOGS (180)  PCK_STEP_TIMEOUT (300, por chamada na etapa 5)
set -uo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
# shellcheck source=tools/run_stage.sh
source tools/run_stage.sh

fail() {
	echo "== tools/run_tests.sh: FALHA ($1)"
	echo "== logs completos em $RUN_LOG_DIR"
	exit 1
}

"$GODOT" --version || fail "Godot indisponível"
echo "== [1/5] importação headless"
run_stage import "${RUN_TIMEOUT_IMPORT:-600}" - scan -- "$GODOT" --headless --path . --editor --import --quit \
	|| fail "importação"
echo "== [2/5] smoke DEV-001"
run_stage smoke "${RUN_TIMEOUT_SMOKE:-180}" "[smoke] RESULTADO: SUCESSO" scan -- \
	"$GODOT" --headless --path . --script res://tests/smoke/bootstrap_test.gd || fail "smoke"
echo "== [3/5] testes (unit + integration)"
run_stage tests "${RUN_TIMEOUT_TESTS:-3600}" "[tests] RESULTADO: SUCESSO" captured -- \
	"$GODOT" --headless --path . --script res://tests/run_tests.gd || fail "testes"
echo "== [4/5] validação dos catálogos reais (DEV-004)"
run_stage catalogs "${RUN_TIMEOUT_CATALOGS:-180}" "[catalogs] RESULTADO: SUCESSO" scan -- \
	"$GODOT" --headless --path . --script res://tools/validate_catalogs.gd || fail "catálogos"
echo "== [5/5] catálogos no PCK exportado (DEV-004 T10)"
GODOT="$GODOT" tools/verify_catalog_pck.sh || fail "PCK"
echo "== tools/run_tests.sh: SUCESSO"
