#!/usr/bin/env bash
# TEC-001 — preparação reproduzível das dependências da exportação Android
# (Linux x86_64). Instala, FORA do repositório:
#   - templates oficiais do Godot 4.7.2-stable (somente os arquivos Android),
#     com SHA-512 conferido contra o valor oficial fixado;
#   - distribuição do Gradle 8.11.1 exigida pelo template, com SHA-256 oficial
#     conferido (o build a usa a partir daqui, nunca baixada pelo wrapper);
#   - Android command-line tools oficiais, com SHA-256 e SHA-1 conferidos;
#   - pacotes do SDK exigidos pelo template 4.7.2 (platform-tools,
#     build-tools 36.1.0, platforms;android-36 e NDK 29.0.14206865), pelo
#     sdkmanager oficial (que confere os checksums do repositório do Google).
# Não instala o JDK nem o Godot (pacotes do sistema): apenas confere e informa.
# Idempotente: etapas já satisfeitas são puladas.
#
# Uso: tools/android/android_setup.sh --accept-android-sdk-licenses [--without-ndk]
#   --accept-android-sdk-licenses  aceita as licenças do Android SDK (decisão do
#                                  usuário; sem esta opção nada é instalado no SDK).
#   --without-ndk                  não instala o NDK (APK sai sem strip de símbolos).
#   --templates-only               instala só os templates do Godot.
# Variáveis: JAVA_HOME (OpenJDK 17), ANDROID_SDK_ROOT, GODOT_EXPORT_TEMPLATES,
#   ANDROID_WORK (cache de downloads).
# Saída: 0 = concluído; 1 = falha de download/verificação/instalação; 2 = uso.
set -uo pipefail
# shellcheck source=tools/android/android_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/android_common.sh"

TAG="android-setup"
ACCEPT=0
NDK=1
TEMPLATES_ONLY=0
for arg in "$@"; do
	case "$arg" in
		--accept-android-sdk-licenses) ACCEPT=1 ;;
		--without-ndk) NDK=0 ;;
		--templates-only) TEMPLATES_ONLY=1 ;;
		-h|--help) sed -n '2,22p' "$0"; exit 0 ;;
		*) echo "[$TAG] uso: $0 --accept-android-sdk-licenses [--without-ndk] [--templates-only]"; exit 2 ;;
	esac
done

die() { echo "[$TAG] FALHA: $1"; echo "[$TAG] RESULTADO: FALHA"; exit 1; }
step() { echo "[$TAG] $1"; }

DL="$ANDROID_WORK/downloads"
# Validação antes de qualquer escrita (inclui symlinks e diretórios inexistentes).
for d in "$ANDROID_WORK" "$ANDROID_SDK_ROOT" "$GODOT_EXPORT_TEMPLATES"; do
	f1000_inside_repo "$d" && die "$d não pode ficar dentro do repositório"
done
mkdir -p "$DL" || die "não foi possível criar $DL"

# download URL DESTINO — baixa para .part e só renomeia após sucesso.
download() {
	step "baixando $1"
	curl -fL --retry 3 --retry-delay 5 -sS -o "$2.part" "$1" || { rm -f "$2.part"; die "download falhou: $1"; }
	mv "$2.part" "$2"
}

# 1. Templates oficiais (somente Android) ----------------------------------
# Confere cada arquivo instalado contra o SHA-256 fixado (derivado do .tpz oficial).
templates_ok() {
	local T="$1"
	[ "$(f1000_sha256 "$T/android_source.zip")" = "$F1000_TPL_SOURCE_SHA256" ] \
		&& [ "$(f1000_sha256 "$T/android_debug.apk")" = "$F1000_TPL_DEBUG_SHA256" ] \
		&& [ "$(f1000_sha256 "$T/android_release.apk")" = "$F1000_TPL_RELEASE_SHA256" ] \
		&& [ "$(f1000_sha256 "$T/version.txt")" = "$F1000_TPL_VERSION_SHA256" ]
}
install_templates() {
	local T="$GODOT_EXPORT_TEMPLATES" tpz="$DL/$F1000_TPZ_NAME" f
	if templates_ok "$T"; then
		step "templates $F1000_GODOT_VERSION já instalados e conferidos (SHA-256) em $T"
		return
	fi
	for f in android_source.zip android_debug.apk android_release.apk version.txt; do
		[ -e "$T/$f" ] && die "$T/$f existe e difere do SHA-256 fixado; remova os arquivos Android de $T e execute de novo"
	done
	[ -s "$tpz" ] || download "https://github.com/godotengine/godot/releases/download/$F1000_GODOT_RELEASE/$F1000_TPZ_NAME" "$tpz"
	step "conferindo SHA-512 de $F1000_TPZ_NAME"
	echo "$F1000_TPZ_SHA512  $tpz" | sha512sum -c --status - || { rm -f "$tpz"; die "SHA-512 divergente em $F1000_TPZ_NAME (arquivo removido)"; }
	mkdir -p "$T" || die "não foi possível criar $T"
	unzip -o -j -q "$tpz" templates/android_debug.apk templates/android_release.apk \
		templates/android_source.zip templates/version.txt -d "$T" || die "extração dos templates Android"
	templates_ok "$T" || die "templates extraídos não conferem com o SHA-256 fixado em $T"
	step "templates Android instalados e conferidos em $T"
}

# 1b. Distribuição do Gradle usada pelo build (verificada ANTES de qualquer execução)
install_gradle_dist() {
	local z="$DL/$F1000_GRADLE_DIST_NAME"
	if [ -s "$z" ] && [ "$(f1000_sha256 "$z")" = "$F1000_GRADLE_DIST_SHA256" ]; then
		step "distribuição $F1000_GRADLE_DIST_NAME já presente e conferida"
		return
	fi
	rm -f "$z"
	download "$F1000_GRADLE_DIST_URL" "$z"
	if [ "$(f1000_sha256 "$z")" != "$F1000_GRADLE_DIST_SHA256" ]; then
		rm -f "$z"; die "SHA-256 divergente em $F1000_GRADLE_DIST_NAME (arquivo removido)"
	fi
	step "distribuição $F1000_GRADLE_DIST_NAME conferida (SHA-256 oficial)"
}

# 2. OpenJDK 17 (somente verificação) ----------------------------------------
check_jdk() {
	[ -n "$JAVA_HOME" ] && [ -x "$JAVA_HOME/bin/java" ] \
		|| die "JAVA_HOME não aponta para um JDK. Instale o OpenJDK $F1000_JDK_MAJOR (Ubuntu: apt-get install openjdk-17-jdk-headless) e exporte JAVA_HOME"
	local jm
	jm="$(f1000_java_major "$JAVA_HOME/bin/java")"
	[ "$jm" = "$F1000_JDK_MAJOR" ] || die "JDK $jm em JAVA_HOME; a referência do TEC-001 é OpenJDK $F1000_JDK_MAJOR"
	step "OpenJDK $jm em $JAVA_HOME"
}

# 3. Command-line tools oficiais ----------------------------------------------
install_cmdline_tools() {
	local S="$ANDROID_SDK_ROOT" zip="$DL/$F1000_CMDLINE_TOOLS_ZIP" tmp
	if [ -x "$S/cmdline-tools/latest/bin/sdkmanager" ]; then
		step "cmdline-tools já instalados em $S"
		return
	fi
	[ -s "$zip" ] || download "https://dl.google.com/android/repository/$F1000_CMDLINE_TOOLS_ZIP" "$zip"
	echo "$F1000_CMDLINE_TOOLS_SHA256  $zip" | sha256sum -c --status - || { rm -f "$zip"; die "SHA-256 divergente em $F1000_CMDLINE_TOOLS_ZIP (arquivo removido)"; }
	echo "$F1000_CMDLINE_TOOLS_SHA1  $zip" | sha1sum -c --status - || { rm -f "$zip"; die "SHA-1 divergente em $F1000_CMDLINE_TOOLS_ZIP (arquivo removido)"; }
	mkdir -p "$S/cmdline-tools" || die "não foi possível criar $S"
	tmp="$(mktemp -d "$S/cmdline-tools/.tmp.XXXXXX")"
	unzip -q "$zip" -d "$tmp" || die "extração dos cmdline-tools"
	mv "$tmp/cmdline-tools" "$S/cmdline-tools/latest" || die "instalação dos cmdline-tools"
	rmdir "$tmp"
	step "cmdline-tools instalados em $S/cmdline-tools/latest"
}

# 4. Pacotes do SDK ------------------------------------------------------------
install_sdk_packages() {
	local S="$ANDROID_SDK_ROOT" sm pkgs log
	sm="$S/cmdline-tools/latest/bin/sdkmanager"
	pkgs=("${F1000_SDK_PACKAGES[@]}")
	[ "$NDK" = 1 ] && pkgs+=("$F1000_NDK_PACKAGE")
	log="$ANDROID_WORK/sdkmanager-install.log"
	if [ "$ACCEPT" != 1 ]; then
		echo "[$TAG] As licenças do Android SDK precisam ser aceitas pelo usuário."
		echo "[$TAG] Leia-as com: \"$sm\" --sdk_root=\"$S\" --licenses"
		echo "[$TAG] e execute novamente com --accept-android-sdk-licenses."
		die "licenças do Android SDK não aceitas; nenhum pacote do SDK instalado"
	fi
	step "aceitando licenças do Android SDK (--accept-android-sdk-licenses)"
	# `yes` termina por SIGPIPE quando o sdkmanager fecha a entrada; com pipefail isso
	# não pode ser lido como falha do aceite.
	{ yes 2>/dev/null || true; } | "$sm" --sdk_root="$S" --licenses >"$ANDROID_WORK/sdkmanager-licenses.log" 2>&1 \
		|| die "sdkmanager --licenses (log: $ANDROID_WORK/sdkmanager-licenses.log)"
	step "instalando ${pkgs[*]} (log: $log)"
	"$sm" --sdk_root="$S" "${pkgs[@]}" >"$log" 2>&1 || { tail -20 "$log"; die "sdkmanager falhou (log completo: $log)"; }
	step "pacotes do SDK instalados"
}

install_templates
if [ "$TEMPLATES_ONLY" = 0 ]; then
	install_gradle_dist
	check_jdk
	install_cmdline_tools
	install_sdk_packages
fi
echo "[$TAG] Próximo passo: tools/android/android_doctor.sh"
echo "[$TAG] RESULTADO: SUCESSO"
