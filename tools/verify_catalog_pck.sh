#!/usr/bin/env bash
# Verificação de empacotamento DEV-004 (T10; DEV-004-C04). Numa cópia temporária
# do projeto, exporta SOMENTE o PCK (--export-pack, sem APK) com cada um dos dois
# presets Android e abre os catálogos a partir de cada PCK num projeto vazio
# (tools/pck_catalog_check.gd). Depois roda um controle negativo: altera o teto
# de custo de category:f3000 na cópia, exporta de novo e exige que a checagem
# do pacote FALHE pelo motivo esperado.
# Sucesso exige, em cada etapa, código de saída 0 E a linha final de sucesso; a
# ausência dessa linha (erro inesperado, script não carregado) é falha.
# Logs completos são mostrados em qualquer falha. Não altera o repositório.
# Uso: GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64 tools/verify_catalog_pck.sh
set -uo pipefail
GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
PRESETS=("Android Debug (Gradle, API 29)" "Android Debug (template, teste rapido)")
# Um erro de execução dentro de _initialize() deixa o Godot sem chamar quit():
# cada chamada tem limite de tempo, e estourá-lo é falha (código 124/137).
LIMIT_S="${PCK_STEP_TIMEOUT:-300}"
godot_run() { timeout --kill-after=10 "$LIMIT_S" "$GODOT" "$@"; }

fail() {
	echo "[pck] FALHA: $1"
	shift
	for log in "$@"; do
		[ -f "$log" ] && { echo "----- log completo: $(basename "$log") -----"; cat "$log"; echo "----- fim -----"; }
	done
	echo "[pck] verify_catalog_pck.sh: FALHA"
	exit 1
}

# Cópia do projeto e importação.
prepare() {  # $1 = diretório da cópia
	mkdir -p "$1"
	tar -C "$ROOT" --exclude=./.git --exclude=./.godot --exclude=./build -cf - . | tar -C "$1" -xf - \
		|| fail "cópia do projeto"
	godot_run --headless --path "$1" --editor --import --quit >"$1.import.log" 2>&1 \
		|| fail "importação headless (código $?)" "$1.import.log"
}

# Exporta o PCK de um preset; $1 projeto, $2 preset, $3 saída.
export_pack() {
	local log="$3.export.log"
	godot_run --headless --path "$1" --export-pack "$2" "$3" >"$log" 2>&1 || fail "export-pack '$2' (código $?)" "$log"
	[ -s "$3" ] || fail "export-pack '$2' não gerou PCK" "$log"
	grep -q "savepack" "$log" || fail "export-pack '$2' sem registro de gravação do pacote" "$log"
}

# Roda a checagem sobre um PCK; devolve 0 só com saída 0 e linha de sucesso.
check_pack() {  # $1 pck, $2 log
	local mount="$WORK/mount"
	rm -rf "$mount"; mkdir -p "$mount"
	printf '[gd_project]\nconfig_version=5\n' > "$mount/project.godot"
	cp "$ROOT/tools/pck_catalog_check.gd" "$mount/check.gd"
	godot_run --headless --path "$mount" --script res://check.gd -- "$1" >"$2" 2>&1
	local code=$?
	grep '^\[pck\]' "$2"
	[ "$code" -eq 124 ] || [ "$code" -eq 137 ] && echo "[pck] checagem excedeu ${LIMIT_S}s (travada)"
	[ "$code" -eq 0 ] && [ "$(grep '^\[pck\] RESULTADO:' "$2" | tail -1)" = "[pck] RESULTADO: SUCESSO" ] \
		&& ! grep -q "SCRIPT ERROR" "$2"
}

prepare "$WORK/project"
i=0
for preset in "${PRESETS[@]}"; do
	i=$((i + 1))
	echo "[pck] preset: $preset (somente PCK, sem APK)"
	export_pack "$WORK/project" "$preset" "$WORK/catalogs-$i.pck"
	check_pack "$WORK/catalogs-$i.pck" "$WORK/check-$i.log" \
		|| fail "checagem do PCK do preset '$preset'" "$WORK/catalogs-$i.pck.export.log" "$WORK/check-$i.log"
done

echo "[pck] controle negativo: teto de category:f3000 alterado na cópia"
prepare "$WORK/negative"
CATS="$WORK/negative/data/catalogs/v1/categories.json"
grep -c '"annualCostCapCents": "2500000000"' "$CATS" | grep -qx 1 || fail "controle negativo: trecho não encontrado"
sed -i 's/"annualCostCapCents": "2500000000"/"annualCostCapCents": "2500000001"/' "$CATS"
godot_run --headless --path "$WORK/negative" --editor --import --quit >"$WORK/negative.reimport.log" 2>&1 \
	|| fail "controle negativo: reimportação" "$WORK/negative.reimport.log"
export_pack "$WORK/negative" "${PRESETS[1]}" "$WORK/negative.pck"
if check_pack "$WORK/negative.pck" "$WORK/negative-check.log"; then
	fail "controle negativo: a checagem aprovou um pacote com valor alterado" "$WORK/negative-check.log"
fi
grep -q "annualCostCapCents de category:f3000 = 2500000001" "$WORK/negative-check.log" \
	|| fail "controle negativo: a checagem falhou por motivo inesperado" "$WORK/negative-check.log"
echo "[pck] controle negativo: falha detectada pelo motivo esperado"
echo "[pck] verify_catalog_pck.sh: SUCESSO"
