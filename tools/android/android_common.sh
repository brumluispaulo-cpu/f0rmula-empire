# shellcheck shell=bash disable=SC2034
# TEC-001 — biblioteca comum das ferramentas Android (carregada com `source`).
# Versões fixadas a partir do template oficial do Godot 4.7.2-stable
# (android_source.zip → config.gradle e gradle-wrapper.properties). Uma versão
# nova do Godot exige revisar estes valores e registrar em docs/tech/.
# Não executa nada ao ser carregada além de definir variáveis e funções.

# ---------------------------------------------------------------- versões
F1000_GODOT_VERSION="4.7.2.stable"
F1000_GODOT_RELEASE="4.7.2-stable"
F1000_TPZ_NAME="Godot_v4.7.2-stable_export_templates.tpz"
# SHA-512 oficial (SHA512-SUMS.txt da release 4.7.2-stable).
F1000_TPZ_SHA512="ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079"
F1000_JDK_MAJOR="17"
F1000_AGP_VERSION="8.6.1"
F1000_GRADLE_VERSION="8.11.1"
# Checksums oficiais publicados em https://gradle.org/release-checksums/ (conferidos
# em 07/12/2026): distribuição binária 8.11.1 e o gradle-wrapper.jar que o
# template 4.7.2 traz (idêntico ao wrapper oficial das versões 6.8.2–7.0.2).
# Os checksums abaixo são sobrescrevíveis por variável de ambiente SOMENTE para os
# testes das ferramentas (dependências simuladas); o manual não documenta esse
# uso e o build registra em build-info.txt se algum valor difere do fixado.
F1000_GRADLE_DIST_NAME="gradle-8.11.1-bin.zip"
F1000_GRADLE_DIST_URL="https://services.gradle.org/distributions/gradle-8.11.1-bin.zip"
F1000_PIN_GRADLE_DIST="f397b287023acdba1e9f6fc5ea72d22dd63669d59ed4a289a29b1a76eee151c6"
F1000_PIN_GRADLE_WRAPPER_JAR="e996d452d2645e70c01c11143ca2d3742734a28da2bf61f25c82bdc288c9e637"
: "${F1000_GRADLE_DIST_SHA256:=$F1000_PIN_GRADLE_DIST}"
: "${F1000_GRADLE_WRAPPER_JAR_SHA256:=$F1000_PIN_GRADLE_WRAPPER_JAR}"
# Godot 4.7.2-stable Linux x86_64: SHA-256 do binário extraído do zip oficial cujo
# SHA-512 (SHA512-SUMS.txt; o mesmo do CI) foi conferido em 07/12/2026.
F1000_PIN_GODOT_BIN="8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e"
: "${F1000_GODOT_BIN_SHA256:=$F1000_PIN_GODOT_BIN}"
# Arquivos Android do .tpz oficial (SHA-512 conferido): SHA-256 de cada um.
F1000_PIN_TPL_SOURCE="a15416b528efb0a19a7d187e4d9f4e5336d0689144b111329fb4bd12c4447ad3"
F1000_PIN_TPL_DEBUG="59e0073f0fa59f552684a861d8f4266b0b34b488a140d6657eac7dd70d1a0a0d"
F1000_PIN_TPL_RELEASE="6d1bb2cfa126a1b1c87e064a35b3cbd181bef0ec784dec1efd1d64dffa8be6cb"
F1000_PIN_TPL_VERSION="38885c88f75abbc797a1db7559719800279a00cfb9fa8b2e2868a7f6f84bad2e"
: "${F1000_TPL_SOURCE_SHA256:=$F1000_PIN_TPL_SOURCE}"
: "${F1000_TPL_DEBUG_SHA256:=$F1000_PIN_TPL_DEBUG}"
: "${F1000_TPL_RELEASE_SHA256:=$F1000_PIN_TPL_RELEASE}"
: "${F1000_TPL_VERSION_SHA256:=$F1000_PIN_TPL_VERSION}"
F1000_COMPILE_SDK="36"
F1000_TARGET_SDK="36"
F1000_BUILD_TOOLS="36.1.0"
F1000_NDK="29.0.14206865"
# Command-line tools oficiais (Linux). SHA-1 publicado pelo Google em
# repository2-3.xml; SHA-256 calculado e conferido em 07/12/2026 (TEC-001).
F1000_CMDLINE_TOOLS_ZIP="commandlinetools-linux-13114758_latest.zip"
F1000_CMDLINE_TOOLS_SHA1="5fdcc763663eefb86a5b8879697aa6088b041e70"
F1000_CMDLINE_TOOLS_SHA256="7ec965280a073311c339e571cd5de778b9975026cfcbe79f2b1cdcb1e15317ee"
F1000_SDK_PACKAGES=("platform-tools" "build-tools;${F1000_BUILD_TOOLS}" "platforms;android-${F1000_COMPILE_SDK}")
F1000_NDK_PACKAGE="ndk;${F1000_NDK}"

# ---------------------------------------------------------------- requisitos do projeto
F1000_PRESET_NAME="Android Debug (Gradle, API 29)"
F1000_PACKAGE="dev.formula1000.bootstrap"
F1000_MIN_SDK="29"
F1000_ABI="arm64-v8a"
F1000_MAX_APK_BYTES=250000000   # meta de 250 MB do APK de teste
F1000_CATALOG_FILES=(manifest.json categories.json countries.json investor_profiles.json investors.json
	facilities.json facility_levels.json identity_symbols.json livery_templates.json career_defaults.json)
F1000_EXPECTED_RECORDS=92
F1000_APK_NAME="formula1000-dev-debug-gradle.apk"
F1000_PRESET_FEATURES=""   # custom_features exigido no preset (vazio no perfil oficial)
F1000_PREVIEW_SCENE=""     # cena experimental exigida no APK (vazio no perfil oficial)

# ---------------------------------------------------------------- perfil (TEC-002)
# Ajuste ISOLADO da branch experimental tech/002-dev006-preview (nunca integrar
# à main). F1000_BUILD_PROFILE vazio ou "bootstrap" = comportamento TEC-001
# inalterado. "tec002-preview" troca SOMENTE preset, pacote, nome do APK, a
# feature exigida e a cena da prévia exigida; todos os demais requisitos
# (API 29, arm64-v8a, paisagem, Compatibility, nenhuma permissão, catálogos,
# integridade) continuam os mesmos. Qualquer outro valor é recusado.
F1000_PROFILE="${F1000_BUILD_PROFILE:-bootstrap}"
case "$F1000_PROFILE" in
	bootstrap) ;;
	tec002-preview)
		F1000_PRESET_NAME="Android Debug TEC-002 (prévia DEV-006)"
		F1000_PACKAGE="dev.formula1000.tec002preview"
		F1000_APK_NAME="formula1000-tec002-preview-debug.apk"
		F1000_PRESET_FEATURES="tec002_preview"
		F1000_PREVIEW_SCENE="res://preview/tec002_dev006/preview_main.tscn"
		;;
	*)
		printf '[android] FALHA perfil: "%s" desconhecido (use bootstrap ou tec002-preview)\n' "$(printf '%s' "$F1000_PROFILE" | tr -d '\000-\037\177' | head -c 80)"
		exit 2
		;;
esac

# ---------------------------------------------------------------- caminhos (sobrescrevíveis)
F1000_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
: "${ANDROID_WORK:=${HOME}/.cache/f1000-android}"
: "${ANDROID_SDK_ROOT:=${ANDROID_HOME:-${ANDROID_WORK}/sdk}}"
: "${GODOT_EXPORT_TEMPLATES:=${XDG_DATA_HOME:-${HOME}/.local/share}/godot/export_templates/${F1000_GODOT_VERSION}}"
: "${GODOT:=godot}"
: "${JAVA_HOME:=}"
: "${F1000_PRESETS_FILE:=${F1000_REPO_ROOT}/export_presets.cfg}"
: "${F1000_PROJECT_FILE:=${F1000_REPO_ROOT}/project.godot}"

# ---------------------------------------------------------------- saída
# f1000_report TAG ESTADO ITEM DETALHE — linha estável, fácil de filtrar.
f1000_report() { printf '[%s] %-8s %s: %s\n' "$1" "$2" "$3" "$4"; }

# Sem cor e sem caracteres de controle vindos de arquivos externos.
f1000_sanitize() { tr -d '\000-\010\013-\037\177' | head -c 400; }

# ---------------------------------------------------------------- utilitários
# Maior versão do Java a partir de `java -version` (17, 21, 1.8 → 8).
f1000_java_major() {
	local java="$1" line ver
	line="$("$java" -version 2>&1 | grep -m1 -E 'version "' || true)"
	ver="$(printf '%s' "$line" | sed -nE 's/.*version "([^"]*)".*/\1/p')"
	[ -n "$ver" ] || { echo ""; return; }
	case "$ver" in
		1.*) printf '%s\n' "$ver" | cut -d. -f2 ;;
		*) printf '%s\n' "$ver" | cut -d. -f1 | cut -d- -f1 ;;
	esac
}

# Lê KEY de [SECTION] num arquivo INI do Godot; imprime o valor sem aspas.
f1000_cfg_get() {
	local file="$1" section="$2" key="$3"
	awk -v sec="[$section]" -v key="$key" '
		/^\[/ { insec = ($0 == sec); next }
		insec {
			eq = index($0, "=")
			if (eq > 0 && substr($0, 1, eq - 1) == key) {
				v = substr($0, eq + 1); gsub(/^"|"$/, "", v); print v; exit
			}
		}' "$file"
}

# TEC-002.1-C03: metadados da compilação (versão efetiva do APK e fonte)
# gravados SÓ na cópia do projeto, depois do manifesto da fonte, e só no
# perfil tec002-preview. Nunca no repositório. Lidos pelo diagnóstico local.
F1000_BUILD_META_PATH="preview/tec002_dev006/diagnostics/build_meta.json"
f1000_write_build_meta() {  # PROJ COMMIT ARVORE MANIFESTO_SHA256
	[ "$F1000_PROFILE" = "tec002-preview" ] || return 0
	local proj="$1" cfg="$1/export_presets.cfg" sec name code
	sec="$(f1000_find_preset "$cfg" "$F1000_PRESET_NAME")"
	[ -n "$sec" ] || return 1
	name="$(f1000_cfg_get "$cfg" "$sec.options" version/name)"
	code="$(f1000_cfg_get "$cfg" "$sec.options" version/code)"
	[[ "$name" =~ ^[A-Za-z0-9._-]{1,40}$ ]] || return 1
	[[ "$code" =~ ^[0-9]{1,9}$ ]] || return 1
	[[ "$2" =~ ^([0-9a-f]{40}|desconhecido)$ ]] || return 1
	[[ "$3" =~ ^(limpa|suja)$ ]] || return 1
	[[ "$4" =~ ^[0-9a-f]{64}$ ]] || return 1
	mkdir -p "$proj/$(dirname "$F1000_BUILD_META_PATH")" || return 1
	printf '{"perfil":"%s","pacote":"%s","versao_nome":"%s","versao_codigo":%s,"commit":"%s","arvore":"%s","fonte_manifesto_sha256":"%s"}\n' \
		"$F1000_PROFILE" "$F1000_PACKAGE" "$name" "$code" "$2" "$3" "$4" >"$proj/$F1000_BUILD_META_PATH"
}

# Seção [preset.N] cujo name= é o informado; vazio se ausente ou duplicado.
f1000_find_preset() {
	local file="$1" name="$2" found
	found="$(awk -v want="name=\"$name\"" '
		/^\[preset\.[0-9]+\]$/ { sec = substr($0, 2, length($0) - 2); next }
		/^\[/ { sec = ""; next }
		sec != "" && $0 == want { print sec }' "$file")"
	[ "$(printf '%s\n' "$found" | grep -c .)" = "1" ] && printf '%s\n' "$found"
}

# Confere o preset de referência e o projeto. Imprime uma linha por item e
# devolve 0 só se tudo estiver conforme. TAG é o prefixo das linhas.
f1000_check_preset() {
	local tag="$1" file="${F1000_PRESETS_FILE}" proj="${F1000_PROJECT_FILE}" sec opt bad=0
	if [ ! -f "$file" ]; then
		f1000_report "$tag" FALTA "preset" "arquivo inexistente: $file"; return 1
	fi
	sec="$(f1000_find_preset "$file" "$F1000_PRESET_NAME")"
	if [ -z "$sec" ]; then
		f1000_report "$tag" FALTA "preset" "\"$F1000_PRESET_NAME\" ausente ou duplicado em $(basename "$file")"; return 1
	fi
	opt="$sec.options"
	f1000_expect "$tag" "$file" "$sec" platform "Android" "plataforma" || bad=1
	f1000_expect "$tag" "$file" "$opt" gradle_build/use_gradle_build "true" "exportação Gradle" || bad=1
	f1000_expect "$tag" "$file" "$opt" gradle_build/min_sdk "$F1000_MIN_SDK" "API mínima 29 (não reduzir)" || bad=1
	f1000_expect "$tag" "$file" "$opt" architectures/arm64-v8a "true" "arm64-v8a" || bad=1
	local a
	for a in armeabi-v7a x86 x86_64; do
		f1000_expect "$tag" "$file" "$opt" "architectures/$a" "false" "somente arm64-v8a" || bad=1
	done
	f1000_expect "$tag" "$file" "$opt" package/unique_name "$F1000_PACKAGE" "identificador do perfil $F1000_PROFILE" || bad=1
	f1000_expect "$tag" "$file" "$sec" custom_features "$F1000_PRESET_FEATURES" "features do perfil $F1000_PROFILE" || bad=1
	for a in internet access_network_state access_wifi_state; do
		f1000_expect "$tag" "$file" "$opt" "permissions/$a" "false" "offline, nenhuma permissão" || bad=1
	done
	if [ -f "$proj" ]; then
		f1000_expect "$tag" "$proj" rendering renderer/rendering_method "gl_compatibility" "renderizador Compatibility" || bad=1
		f1000_expect "$tag" "$proj" rendering renderer/rendering_method.mobile "gl_compatibility" "Compatibility no Android" || bad=1
		f1000_expect "$tag" "$proj" display window/handheld/orientation "0" "orientação horizontal" || bad=1
		if [ -n "$F1000_PREVIEW_SCENE" ]; then
			f1000_expect "$tag" "$proj" application "run/main_scene.$F1000_PRESET_FEATURES" "$F1000_PREVIEW_SCENE" "cena da prévia só sob a feature" || bad=1
			f1000_expect "$tag" "$proj" application run/main_scene "res://ui/boot/boot.tscn" "cena principal da main preservada" || bad=1
		fi
	else
		f1000_report "$tag" FALTA "project.godot" "arquivo inexistente: $proj"; bad=1
	fi
	return "$bad"
}

# f1000_expect TAG ARQUIVO SEÇÃO CHAVE ESPERADO DESCRIÇÃO
f1000_expect() {
	local v
	v="$(f1000_cfg_get "$2" "$3" "$4" | f1000_sanitize)"
	if [ "$v" = "$5" ]; then
		f1000_report "$1" OK "config $4" "$v"
	else
		f1000_report "$1" FALTA "config $4" "\"$v\" (esperado \"$5\": $6)"
		return 1
	fi
}

# ---------------------------------------------------------------- caminhos físicos
# Caminho físico absoluto, resolvendo symlinks mesmo de componentes inexistentes
# (GNU realpath -m). Não cria nada.
f1000_phys() { realpath -m -- "$1" 2>/dev/null; }

# Verdadeiro se o caminho (existente ou não, com ou sem symlink) cai dentro do
# repositório.
f1000_inside_repo() {
	local p
	p="$(f1000_phys "$1")"
	[ -n "$p" ] || return 0   # caminho irresolúvel: tratado como inseguro
	case "$p/" in "$F1000_REPO_ROOT"/*) return 0 ;; esac
	return 1
}

# ---------------------------------------------------------------- integridade
f1000_sha256() { sha256sum -- "$1" 2>/dev/null | cut -d' ' -f1; }

# Lista "rótulo|caminho|sha256 esperado" das entradas executadas ou lidas pelo
# build, para conferência ANTES de qualquer execução.
f1000_integrity_inputs() {
	local gbin
	gbin="$(command -v "$GODOT" 2>/dev/null || echo "$GODOT")"
	printf '%s\n' \
		"godot|$gbin|$F1000_GODOT_BIN_SHA256" \
		"template android_source.zip|$GODOT_EXPORT_TEMPLATES/android_source.zip|$F1000_TPL_SOURCE_SHA256" \
		"template android_debug.apk|$GODOT_EXPORT_TEMPLATES/android_debug.apk|$F1000_TPL_DEBUG_SHA256" \
		"template android_release.apk|$GODOT_EXPORT_TEMPLATES/android_release.apk|$F1000_TPL_RELEASE_SHA256" \
		"template version.txt|$GODOT_EXPORT_TEMPLATES/version.txt|$F1000_TPL_VERSION_SHA256" \
		"gradle $F1000_GRADLE_DIST_NAME|$ANDROID_WORK/downloads/$F1000_GRADLE_DIST_NAME|$F1000_GRADLE_DIST_SHA256"
}

# Cópia conferida do Godot: copia o binário de $GODOT para DIR/godot, confere o
# SHA-256 da CÓPIA contra o fixado e só então a torna executável. Imprime o
# caminho da cópia; código 1 (sem nada executar) se ausente ou divergente.
f1000_verified_godot() {  # DIR
	local src dst="$1/godot" got
	src="$(command -v "$GODOT" 2>/dev/null)" || return 1
	[ -f "$src" ] || return 1
	cp -- "$src" "$dst" 2>/dev/null || return 1
	chmod 600 "$dst" || return 1
	got="$(f1000_sha256 "$dst")"
	[ -n "$got" ] && [ "$got" = "$F1000_GODOT_BIN_SHA256" ] || { rm -f -- "$dst"; return 1; }
	chmod 700 "$dst" || return 1
	printf '%s' "$dst"
}

# Configuração do GRADLE_USER_HOME que o Gradle executaria ou aplicaria a todo
# build (scripts de inicialização, propriedades globais). Imprime o que achar.
f1000_gradle_home_injections() {
	local g="$1" f
	for f in init.gradle init.gradle.kts init.d gradle.properties; do
		[ -e "$g/$f" ] && printf '%s\n' "$g/$f"
	done
	return 0
}

# Diferença entre um checksum em uso e o valor fixado (só nos testes).
f1000_pin_overrides() {
	local n
	for n in GRADLE_DIST:F1000_GRADLE_DIST_SHA256 GRADLE_WRAPPER_JAR:F1000_GRADLE_WRAPPER_JAR_SHA256 \
			GODOT_BIN:F1000_GODOT_BIN_SHA256 TPL_SOURCE:F1000_TPL_SOURCE_SHA256 TPL_DEBUG:F1000_TPL_DEBUG_SHA256 \
			TPL_RELEASE:F1000_TPL_RELEASE_SHA256 TPL_VERSION:F1000_TPL_VERSION_SHA256; do
		local pin="F1000_PIN_${n%%:*}" cur="${n#*:}"
		[ "${!pin}" = "${!cur}" ] || printf '%s ' "${cur}"
	done
	return 0
}
