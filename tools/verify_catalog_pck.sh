#!/usr/bin/env bash
# Verificação de empacotamento DEV-004 (T10; DEV-004-C04). Numa cópia temporária
# do projeto, exporta SOMENTE o PCK (--export-pack, sem APK) com cada um dos dois
# presets Android e abre os catálogos a partir de cada PCK num projeto vazio
# (tools/pck_catalog_check.gd). Depois roda controles negativos: cada um altera
# uma cópia (teto de category:f3000, filtro da v1 removido dos presets, arquivo
# ausente, arquivo extra, versão e total do conjunto), exporta de novo e exige
# que a checagem do pacote FALHE pelo motivo esperado (DEV-012 T13, T16).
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
	local mount="$1.mount"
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

# Controle negativo: $1 nome, $2 preset, $3 mensagem esperada, $4... edição (na cópia).
negative() {
	local name="$1" preset="$2" expected="$3" dir="$WORK/neg-$1"
	shift 3
	cp -r "$WORK/project" "$dir" || fail "controle negativo $name: cópia"
	(cd "$dir" && "$@") || fail "controle negativo $name: edição não aplicada"
	godot_run --headless --path "$dir" --editor --import --quit >"$dir.import.log" 2>&1 \
		|| fail "controle negativo $name: reimportação" "$dir.import.log"
	export_pack "$dir" "$preset" "$dir.pck"
	if check_pack "$dir.pck" "$dir.log" >"$dir.summary.log"; then
		fail "controle negativo $name: a checagem aprovou o pacote alterado" "$dir.log"
	fi
	grep -qF "[pck] FALHA: $expected" "$dir.log" || fail "controle negativo $name: falha por motivo inesperado" "$dir.log"
	echo "[pck] controle negativo $name: falha detectada pelo motivo esperado"
}
V2=data/catalogs/v2
# replace ARQUIVO TRECHO NOVO N — texto literal; exige exatamente N linhas com o trecho.
replace() {
	[ "$(grep -cF -- "$2" "$1")" = "$4" ] || return 1
	sed -i "s|$(printf '%s' "$2" | sed 's/[][\\.*^$|]/\\&/g')|$3|" "$1"
}
# Remove um registro inteiro (que não seja o último) do catálogo de países. As
# sedes de patrocinadores e de rivais nele mudam antes, e a biblioteca de nomes dele sai junto,
# para só a contagem ficar errada.
drop_country() {
	sed -i 's/"country:ar"/"country:br"/' "$V2/sponsors.json" && ! grep -q '"country:ar"' "$V2/sponsors.json" || return 1
	sed -i 's/"country:ar"/"country:br"/' "$V2/rival_teams.json" && ! grep -q '"country:ar"' "$V2/rival_teams.json" || return 1
	sed -i '/^      {$/{N;/"person_names:ar"/{:a;N;/\n      },$/!ba;d}}' "$V2/person_names.json" && ! grep -q '"country:ar"' "$V2/person_names.json" || return 1
	sed -i '/^      {$/{N;/"country:ar"/{:a;N;/\n      },$/!ba;d}}' "$V2/countries.json" && ! grep -q '"country:ar"' "$V2/countries.json"
}
FILTER=', data/catalogs/v1/*'
UNOPENED='leitor não abre a partir do PCK: { "reason":'
# Os controles não dependem um do outro: rodam em lotes de PCK_JOBS (padrão 3).
JOBS="${PCK_JOBS:-3}"
PIDS=(); OUTS=()
collect() {
	local n code=0
	for n in "${!PIDS[@]}"; do
		wait "${PIDS[$n]}" || code=1
		cat "${OUTS[$n]}"
	done
	PIDS=(); OUTS=()
	[ "$code" -eq 0 ] || exit 1
}
launch() {
	negative "$@" >"$WORK/out-$1.txt" 2>&1 &
	PIDS+=($!); OUTS+=("$WORK/out-$1.txt")
	[ "${#PIDS[@]}" -lt "$JOBS" ] || collect
}
launch teto "${PRESETS[1]}" "annualCostCapCents de category:f3000 = 2500000001" \
	replace "$V2/categories.json" '"annualCostCapCents": "2500000000"' '"annualCostCapCents": "2500000001"' 1
launch filtro-v1-gradle "${PRESETS[0]}" "catálogo não aprovado no PCK: v1/categories.json" replace export_presets.cfg "$FILTER" '' 2
launch filtro-v1-template "${PRESETS[1]}" "catálogo não aprovado no PCK: v1/categories.json" replace export_presets.cfg "$FILTER" '' 2
launch arquivo-ausente "${PRESETS[1]}" "catálogo ausente no PCK: v2/credit.json" rm "$V2/credit.json"
launch arquivo-extra "${PRESETS[1]}" "catálogo não aprovado no PCK: v2/extra.json" cp "$V2/credit.json" "$V2/extra.json"
launch versao "${PRESETS[1]}" "$UNOPENED \"unsupported_catalog_version\"" \
	replace "$V2/manifest.json" '"catalogVersion": "2.8.0"' '"catalogVersion": "2.8.1"' 1
launch total "${PRESETS[1]}" "$UNOPENED \"content_count_mismatch\"" drop_country
collect
echo "[pck] verify_catalog_pck.sh: SUCESSO"
