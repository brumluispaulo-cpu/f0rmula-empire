#!/usr/bin/env bash
# TEC-001 — diagnóstico do ambiente de exportação Android (Gradle, API mínima 33, D04-R).
# Somente leitura: não instala, não baixa, não altera o repositório nem o SDK.
#
# Uso: tools/android/android_doctor.sh [--no-network] [--quiet]
#   --no-network  não testa o acesso aos repositórios (ambiente com cache).
#   --quiet       mostra só FALTA/AVISO e o resultado.
# Variáveis: GODOT, JAVA_HOME, ANDROID_SDK_ROOT (ou ANDROID_HOME),
#   GODOT_EXPORT_TEMPLATES, ANDROID_WORK, F1000_PRESETS_FILE, F1000_PROJECT_FILE.
# Saída: 0 = pronto para compilar; 1 = há FALTA; 2 = uso incorreto.
# Cada linha: "[android-doctor] ESTADO item: detalhe"; a última é sempre
# "[android-doctor] RESULTADO: PRONTO|INCOMPLETO".
set -uo pipefail
# shellcheck source=tools/android/android_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/android_common.sh"

TAG="android-doctor"
NETWORK=1
QUIET=0
for arg in "$@"; do
	case "$arg" in
		--no-network) NETWORK=0 ;;
		--quiet) QUIET=1 ;;
		-h|--help) sed -n '2,12p' "$0"; exit 0 ;;
		*) echo "[$TAG] uso: $0 [--no-network] [--quiet] (argumento inválido: $(printf '%s' "$arg" | f1000_sanitize))"; exit 2 ;;
	esac
done

MISSING=0
TD18_MUTACAO=sem_uso
ok() { [ "$QUIET" = 1 ] || f1000_report "$TAG" OK "$1" "$2"; }
missing() { f1000_report "$TAG" FALTA "$1" "$2"; MISSING=$((MISSING + 1)); }
warn() { f1000_report "$TAG" AVISO "$1" "$2"; }
info() { [ "$QUIET" = 1 ] || f1000_report "$TAG" INFO "$1" "$2"; }

check_exec() {  # item caminho
	if [ -x "$2" ] && [ -f "$2" ]; then ok "$1" "$2"; else missing "$1" "ausente ou não executável: $2"; fi
}

check_file() {  # item caminho
	if [ -s "$2" ]; then ok "$1" "$2"; else missing "$1" "ausente: $2"; fi
}

# 1. Ferramentas básicas do sistema.
for t in bash tar unzip zip sha256sum timeout awk sed grep realpath; do
	if command -v "$t" >/dev/null 2>&1; then ok "comando $t" "$(command -v "$t")"; else missing "comando $t" "não encontrado no PATH"; fi
done

# 2. Godot 4.7.2-stable. Nunca executa o binário externo: copia para um
# diretório temporário (fora do repositório), confere o SHA-256 da cópia e só
# então executa a cópia para ler a versão.
GODOT_SRC="$(command -v "$GODOT" 2>/dev/null || true)"
DTMP="$(mktemp -d "${TMPDIR:-/tmp}/f1000-doctor.XXXXXX")" || { echo "[$TAG] não foi possível criar diretório temporário"; exit 1; }
trap 'rm -rf "$DTMP"' EXIT
if [ -z "$GODOT_SRC" ]; then
	missing "godot" "binário não encontrado (GODOT=$(printf '%s' "$GODOT" | f1000_sanitize))"
elif ! GODOT_BIN="$(f1000_verified_godot "$DTMP")"; then
	missing "godot" "SHA-256 de $GODOT_SRC difere do fixado ou cópia impossível: binário NÃO executado"
else
	gv="$(timeout 60 "$GODOT_BIN" --headless --version 2>/dev/null | tail -1 | f1000_sanitize)"
	case "$gv" in
		"$F1000_GODOT_VERSION".*) ok "godot" "$gv ($GODOT_SRC, cópia conferida executada)" ;;
		*) missing "godot" "versão \"$gv\" (esperado $F1000_GODOT_VERSION.*)" ;;
	esac
fi

# 3. Templates oficiais de exportação Android.
T="$GODOT_EXPORT_TEMPLATES"
if [ -f "$T/version.txt" ] && [ "$(tr -d '\r\n' <"$T/version.txt")" = "$F1000_GODOT_VERSION" ]; then
	ok "templates version.txt" "$F1000_GODOT_VERSION ($T)"
else
	missing "templates version.txt" "ausente ou diferente de $F1000_GODOT_VERSION em $T"
fi
check_file "template android_source.zip" "$T/android_source.zip"
check_file "template android_debug.apk" "$T/android_debug.apk"
if [ -s "$T/android_source.zip" ] && command -v unzip >/dev/null 2>&1; then
	cg="$(unzip -p "$T/android_source.zip" config.gradle 2>/dev/null)"
	wp="$(unzip -p "$T/android_source.zip" gradle/wrapper/gradle-wrapper.properties 2>/dev/null)"
	pin_ok=1
	for pair in "androidGradlePlugin: '$F1000_AGP_VERSION'" "compileSdk         : $F1000_COMPILE_SDK" \
			"targetSdk          : $F1000_TARGET_SDK" "buildTools         : '$F1000_BUILD_TOOLS'" \
			"ndkVersion         : '$F1000_NDK'" "javaVersion        : JavaVersion.VERSION_$F1000_JDK_MAJOR"; do
		printf '%s' "$cg" | grep -qF "$pair" || { missing "template config.gradle" "não contém \"$pair\" (versões fixadas divergem do template)"; pin_ok=0; }
	done
	printf '%s' "$wp" | grep -qF "gradle-$F1000_GRADLE_VERSION-bin.zip" \
		|| { missing "template gradle-wrapper" "não usa gradle-$F1000_GRADLE_VERSION"; pin_ok=0; }
	wj="$(unzip -p "$T/android_source.zip" gradle/wrapper/gradle-wrapper.jar 2>/dev/null | sha256sum | cut -d' ' -f1)"
	if [ "$wj" = "$F1000_GRADLE_WRAPPER_JAR_SHA256" ]; then ok "template gradle-wrapper.jar" "SHA-256 oficial ($wj)"
	else missing "template gradle-wrapper.jar" "SHA-256 $wj difere do oficial fixado"; pin_ok=0; fi
	[ "$pin_ok" = 1 ] && ok "template versões" "AGP $F1000_AGP_VERSION, Gradle $F1000_GRADLE_VERSION, compileSdk $F1000_COMPILE_SDK, build-tools $F1000_BUILD_TOOLS, NDK $F1000_NDK, Java $F1000_JDK_MAJOR"
fi

# 3b. Integridade das entradas executadas/lidas pelo build (antes de qualquer execução).
while IFS='|' read -r label path want; do
	if [ ! -f "$path" ]; then
		missing "integridade $label" "ausente: $path$([ "${label#gradle}" != "$label" ] && echo ' (rode tools/android/android_setup.sh)')"
		continue
	fi
	got="$(f1000_sha256 "$path")"
	if [ "$got" = "$want" ]; then ok "integridade $label" "SHA-256 $got"
	else missing "integridade $label" "SHA-256 $got difere do fixado $want"; fi
done < <(f1000_integrity_inputs)
: "${GRADLE_USER_HOME:=$ANDROID_WORK/gradle}"
inj="$(f1000_gradle_home_injections "$GRADLE_USER_HOME" | paste -sd, -)"
if [ -z "$inj" ]; then ok "gradle user home" "$GRADLE_USER_HOME sem init scripts nem gradle.properties globais"
else missing "gradle user home" "configuração que o Gradle aplicaria a todo build: $inj"; fi
ov="$(f1000_pin_overrides)"
[ -z "$ov" ] || warn "checksums" "valores fixados sobrescritos por variável (uso exclusivo dos testes): $ov"

# 4. OpenJDK 17.
if [ -z "$JAVA_HOME" ]; then
	missing "jdk" "JAVA_HOME não definido (OpenJDK $F1000_JDK_MAJOR)"
else
	check_exec "jdk java" "$JAVA_HOME/bin/java"
	check_exec "jdk keytool" "$JAVA_HOME/bin/keytool"
	if [ -x "$JAVA_HOME/bin/java" ]; then
		jm="$(f1000_java_major "$JAVA_HOME/bin/java")"
		if [ "$jm" = "$F1000_JDK_MAJOR" ]; then
			ok "jdk versão" "$jm"
		elif [ -n "$jm" ] && [ "$jm" -gt "$F1000_JDK_MAJOR" ] 2>/dev/null; then
			warn "jdk versão" "$jm (suportado, mas o Godot recomenda $F1000_JDK_MAJOR; a referência do TEC-001 é $F1000_JDK_MAJOR)"
		else
			missing "jdk versão" "\"$jm\" (exigido $F1000_JDK_MAJOR)"
		fi
	fi
fi

# 5. Android SDK oficial.
S="$ANDROID_SDK_ROOT"
if [ -d "$S" ]; then ok "android sdk" "$S"; else missing "android sdk" "diretório inexistente: $S"; fi
check_exec "sdk cmdline-tools sdkmanager" "$S/cmdline-tools/latest/bin/sdkmanager"
check_exec "sdk platform-tools adb" "$S/platform-tools/adb"
for b in aapt2 apksigner zipalign; do
	check_exec "sdk build-tools $F1000_BUILD_TOOLS $b" "$S/build-tools/$F1000_BUILD_TOOLS/$b"
done
check_file "sdk platform android-$F1000_COMPILE_SDK" "$S/platforms/android-$F1000_COMPILE_SDK/android.jar"
check_file "sdk licença" "$S/licenses/android-sdk-license"
if [ -f "$S/ndk/$F1000_NDK/source.properties" ]; then
	ok "sdk ndk" "$F1000_NDK"
else
	warn "sdk ndk" "NDK $F1000_NDK ausente: o APK é gerado, mas o Gradle não remove símbolos das bibliotecas nativas"
fi

# 6. Preset de referência e requisitos do projeto (somente leitura).
while IFS= read -r line; do
	case "$line" in
		*" FALTA "*) printf '%s\n' "$line"; MISSING=$((MISSING + 1)) ;;
		*) [ "$QUIET" = 1 ] || printf '%s\n' "$line" ;;
	esac
done < <(f1000_check_preset "$TAG")

# 7. Espaço em disco no diretório de trabalho.
mkdir -p "$ANDROID_WORK" 2>/dev/null || true
if [ -d "$ANDROID_WORK" ]; then
	free_kb="$(df -Pk "$ANDROID_WORK" | awk 'NR==2 {print $4}')"
	if [ "${free_kb:-0}" -ge 5242880 ]; then ok "disco" "$((free_kb / 1048576)) GiB livres em $ANDROID_WORK"
	else warn "disco" "$((${free_kb:-0} / 1048576)) GiB livres em $ANDROID_WORK (recomendado ≥ 5 GiB)"; fi
else
	missing "diretório de trabalho" "não foi possível criar $ANDROID_WORK"
fi

# 8. Rede (o Gradle baixa a distribuição e as dependências na primeira compilação).
if [ "$NETWORK" = 1 ]; then
	for url in "https://services.gradle.org/distributions/gradle-$F1000_GRADLE_VERSION-bin.zip" \
			"https://github.com/gradle/gradle-distributions/releases/download/v$F1000_GRADLE_VERSION/gradle-$F1000_GRADLE_VERSION-bin.zip" \
			"https://dl.google.com/android/repository/repository2-3.xml" \
			"https://maven.google.com/web/index.html" \
			"https://repo.maven.apache.org/maven2/" \
			"https://plugins.gradle.org/m2/"; do
		host="$(printf '%s' "$url" | cut -d/ -f3)"
		code="$(curl -s -o /dev/null -I -m 20 -w '%{http_code}' "$url" 2>/dev/null)"
		case "$code" in
			2??|3??) ok "rede $host" "HTTP $code" ;;
			*) warn "rede $host" "inacessível (HTTP ${code:-000}); sem cache do Gradle/SDK a compilação falha" ;;
		esac
	done
else
	info "rede" "não verificada (--no-network)"
fi

# 9. Emulador (informativo).
if [ -e /dev/kvm ]; then info "kvm" "/dev/kvm presente"; else info "kvm" "/dev/kvm ausente: emulador Android x86_64 indisponível neste host"; fi

if [ "$MISSING" -eq 0 ]; then
	echo "[$TAG] RESULTADO: PRONTO"
	exit 0
fi
echo "[$TAG] RESULTADO: INCOMPLETO ($MISSING item(ns) em FALTA; ver docs/tech/ANDROID-BUILD-MANUAL.md)"
exit 1
