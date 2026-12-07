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
# Sobrescrevíveis apenas para os testes das ferramentas (dependências simuladas).
: "${F1000_GRADLE_DIST_SHA256:=f397b287023acdba1e9f6fc5ea72d22dd63669d59ed4a289a29b1a76eee151c6}"
: "${F1000_GRADLE_WRAPPER_JAR_SHA256:=e996d452d2645e70c01c11143ca2d3742734a28da2bf61f25c82bdc288c9e637}"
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

# ---------------------------------------------------------------- caminhos (sobrescrevíveis)
F1000_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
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
	f1000_expect "$tag" "$file" "$opt" package/unique_name "$F1000_PACKAGE" "identificador provisório preservado" || bad=1
	for a in internet access_network_state access_wifi_state; do
		f1000_expect "$tag" "$file" "$opt" "permissions/$a" "false" "offline, nenhuma permissão" || bad=1
	done
	if [ -f "$proj" ]; then
		f1000_expect "$tag" "$proj" rendering renderer/rendering_method "gl_compatibility" "renderizador Compatibility" || bad=1
		f1000_expect "$tag" "$proj" rendering renderer/rendering_method.mobile "gl_compatibility" "Compatibility no Android" || bad=1
		f1000_expect "$tag" "$proj" display window/handheld/orientation "0" "orientação horizontal" || bad=1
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
