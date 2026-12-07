#!/usr/bin/env bash
# TEC-001 — compilação do APK Android oficial de teste com o preset
# "Android Debug (Gradle, API 29)" (export_presets.cfg, sem alterações).
#
# Fluxo:
#   1. diagnóstico (android_doctor.sh); qualquer FALTA interrompe (saída 3);
#   2. cópia do projeto para um diretório temporário FORA do repositório
#      (o build Gradle cria android/ e build/ apenas na cópia);
#   3. configuração isolada do editor (XDG_* próprios): caminhos do JDK e do
#      SDK e keystore de depuração. As configurações globais do usuário não
#      são lidas nem alteradas;
#   4. importação headless, instalação do template Gradle e --export-debug;
#   5. verificação do APK (verify_android_apk.sh) e cópia de APK, SHA-256 e
#      logs completos para o diretório de saída.
#
# Uso: tools/android/build_android_apk.sh [--out DIR] [--no-network-check] [--keep-work]
# Variáveis: GODOT, JAVA_HOME, ANDROID_SDK_ROOT, GODOT_EXPORT_TEMPLATES,
#   ANDROID_WORK (padrão ~/.cache/f1000-android), GRADLE_USER_HOME (padrão
#   $ANDROID_WORK/gradle), F1000_BUILD_TIMEOUT (s, padrão 1800),
#   F1000_DEBUG_KEYSTORE / F1000_DEBUG_KEYSTORE_USER / F1000_DEBUG_KEYSTORE_PASS
#   (opcional; sem elas, um keystore de depuração é criado uma vez em
#   $ANDROID_WORK/keystore e reutilizado, o que torna o APK reproduzível).
# Saída: 0 = APK gerado e conforme; 2 = uso; 3 = ambiente incompleto ou
#   configuração inválida; 4 = falha na compilação; 5 = APK não conforme;
#   6 = o repositório foi alterado durante a compilação; 7 = a distribuição do
#   Gradle baixada não confere com o checksum oficial fixado.
set -uo pipefail
# shellcheck source=tools/android/android_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/android_common.sh"

TAG="android-build"
OUT=""
DOCTOR_ARGS=()
KEEP=0
while [ $# -gt 0 ]; do
	case "$1" in
		--out) [ $# -ge 2 ] || { echo "[$TAG] --out exige um diretório"; exit 2; }; OUT="$2"; shift 2 ;;
		--no-network-check) DOCTOR_ARGS+=(--no-network); shift ;;
		--keep-work) KEEP=1; shift ;;
		-h|--help) sed -n '2,27p' "$0"; exit 0 ;;
		*) echo "[$TAG] uso: $0 [--out DIR] [--no-network-check] [--keep-work]"; exit 2 ;;
	esac
done
: "${GRADLE_USER_HOME:=$ANDROID_WORK/gradle}"
export GRADLE_USER_HOME
LIMIT="${F1000_BUILD_TIMEOUT:-1800}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
[ -n "$OUT" ] || OUT="$ANDROID_WORK/out/$STAMP"
APK_NAME="formula1000-dev-debug-gradle.apk"

fail() {  # código mensagem [logs...]
	local code="$1" msg="$2"; shift 2
	echo "[$TAG] FALHA: $msg"
	for log in "$@"; do
		[ -f "$log" ] || continue
		echo "----- últimas 60 linhas de $(basename "$log") (completo em $OUT/logs/) -----"
		tail -60 "$log"
		echo "----- fim -----"
	done
	echo "[$TAG] RESULTADO: FALHA (código $code)"
	exit "$code"
}

inside_repo() { case "$(cd "$1" 2>/dev/null && pwd)/" in "$F1000_REPO_ROOT"/*) return 0 ;; esac; return 1; }

mkdir -p "$ANDROID_WORK" "$OUT/logs" || fail 3 "não foi possível criar $ANDROID_WORK ou $OUT"
inside_repo "$ANDROID_WORK" && fail 3 "ANDROID_WORK não pode ficar dentro do repositório"
inside_repo "$OUT" && fail 3 "o diretório de saída não pode ficar dentro do repositório (APK não é versionado)"
inside_repo "$GRADLE_USER_HOME" && fail 3 "GRADLE_USER_HOME não pode ficar dentro do repositório"

repo_state() { git -C "$F1000_REPO_ROOT" status --porcelain --untracked-files=all 2>/dev/null | sha256sum | cut -d' ' -f1; }
BEFORE="$(repo_state)"

# 1. Diagnóstico -----------------------------------------------------------------
echo "[$TAG] diagnóstico do ambiente"
"$(dirname "$0")/android_doctor.sh" "${DOCTOR_ARGS[@]}" >"$OUT/logs/01-doctor.log" 2>&1
dcode=$?
grep -vE '^\[android-doctor\] (OK|INFO) ' "$OUT/logs/01-doctor.log"   # log completo em 01-doctor.log
[ "$dcode" -eq 0 ] || fail 3 "ambiente incompleto ou configuração inválida (ver FALTA acima)"
GODOT_BIN="$(command -v "$GODOT")"

# 2. Cópia do projeto ---------------------------------------------------------------
RUN="$(mktemp -d "$ANDROID_WORK/run.XXXXXX")"
[ "$KEEP" = 1 ] || trap 'rm -rf "$RUN"' EXIT
PROJ="$RUN/project"
mkdir -p "$PROJ" "$RUN/xdg/config/godot" "$RUN/xdg/data/godot/export_templates" "$RUN/xdg/cache"
tar -C "$F1000_REPO_ROOT" --exclude=./.git --exclude=./.godot --exclude=./build --exclude=./android -cf - . \
	| tar -C "$PROJ" -xf - || fail 3 "cópia do projeto"
ln -s "$GODOT_EXPORT_TEMPLATES" "$RUN/xdg/data/godot/export_templates/$F1000_GODOT_VERSION"

# 3. Keystore de depuração e configuração isolada do editor ------------------------
KS="${F1000_DEBUG_KEYSTORE:-}"
KS_USER="${F1000_DEBUG_KEYSTORE_USER:-androiddebugkey}"
KS_PASS="${F1000_DEBUG_KEYSTORE_PASS:-android}"
if [ -z "$KS" ]; then
	KS="$ANDROID_WORK/keystore/debug.keystore"
	if [ ! -s "$KS" ]; then
		mkdir -p "$(dirname "$KS")" && chmod 700 "$(dirname "$KS")"
		"$JAVA_HOME/bin/keytool" -genkeypair -keystore "$KS" -storepass android -alias androiddebugkey \
			-keypass android -keyalg RSA -keysize 2048 -validity 10000 \
			-dname "CN=Android Debug,O=Android,C=US" >"$OUT/logs/02-keytool.log" 2>&1 \
			|| fail 3 "geração do keystore de depuração" "$OUT/logs/02-keytool.log"
		echo "[$TAG] keystore de depuração criado em $KS (fora do repositório)"
	fi
fi
[ -s "$KS" ] || fail 3 "keystore de depuração inexistente: $KS"
inside_repo "$(dirname "$KS")" && fail 3 "o keystore não pode ficar dentro do repositório"
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
cat >"$RUN/xdg/config/godot/editor_settings-4.7.tres" <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$(esc "$JAVA_HOME")"
export/android/android_sdk_path = "$(esc "$ANDROID_SDK_ROOT")"
export/android/debug_keystore = "$(esc "$KS")"
export/android/debug_keystore_user = "$(esc "$KS_USER")"
export/android/debug_keystore_pass = "$(esc "$KS_PASS")"
EOF
chmod 600 "$RUN/xdg/config/godot/editor_settings-4.7.tres"
export XDG_CONFIG_HOME="$RUN/xdg/config" XDG_DATA_HOME="$RUN/xdg/data" XDG_CACHE_HOME="$RUN/xdg/cache"

# 4. Importação e exportação ------------------------------------------------------------
godot_run() { timeout --kill-after=15 "$LIMIT" "$GODOT_BIN" "$@"; }
echo "[$TAG] importação headless"
godot_run --headless --path "$PROJ" --editor --import --quit >"$OUT/logs/03-import.log" 2>&1 \
	|| fail 4 "importação headless (código $?)" "$OUT/logs/03-import.log"
echo "[$TAG] exportação Gradle: \"$F1000_PRESET_NAME\" (limite ${LIMIT}s)"
mkdir -p "$PROJ/build/android"
START=$(date +%s)
godot_run --headless --verbose --path "$PROJ" --install-android-build-template \
	--export-debug "$F1000_PRESET_NAME" "$RUN/$APK_NAME" >"$OUT/logs/04-export-gradle.log" 2>&1
ecode=$?
ELAPSED=$(( $(date +%s) - START ))
LOG="$OUT/logs/04-export-gradle.log"
[ "$ecode" -eq 124 ] || [ "$ecode" -eq 137 ] && fail 4 "exportação excedeu ${LIMIT}s" "$LOG"
[ "$ecode" -eq 0 ] || fail 4 "Godot terminou com código $ecode" "$LOG"
grep -q "BUILD SUCCESSFUL" "$LOG" || fail 4 "o Gradle não registrou BUILD SUCCESSFUL" "$LOG"
grep -q "BUILD FAILED" "$LOG" && fail 4 "o Gradle registrou BUILD FAILED" "$LOG"
grep -q "Successfully completed Android gradle build" "$LOG" || fail 4 "o Godot não confirmou a conclusão do build Gradle" "$LOG"
[ -s "$RUN/$APK_NAME" ] || fail 4 "nenhum APK gerado" "$LOG"
echo "[$TAG] Gradle: BUILD SUCCESSFUL em ${ELAPSED}s"
# Integridade da distribuição do Gradle baixada pelo wrapper (o template não fixa
# distributionSha256Sum): confere contra o checksum oficial fixado.
DIST_ZIPS="$(find "$GRADLE_USER_HOME/wrapper/dists/gradle-$F1000_GRADLE_VERSION-bin" -name "gradle-$F1000_GRADLE_VERSION-bin.zip" 2>/dev/null)"
[ -n "$DIST_ZIPS" ] || fail 7 "distribuição do Gradle $F1000_GRADLE_VERSION não encontrada em $GRADLE_USER_HOME para conferência"
while IFS= read -r z; do
	echo "$F1000_GRADLE_DIST_SHA256  $z" | sha256sum -c --status - \
		|| fail 7 "SHA-256 da distribuição do Gradle difere do oficial: $z"
done <<<"$DIST_ZIPS"
echo "[$TAG] distribuição Gradle $F1000_GRADLE_VERSION: SHA-256 oficial conferido"
cp "$RUN/$APK_NAME" "$OUT/$APK_NAME" || fail 4 "cópia do APK para $OUT"

# 5. Verificação ------------------------------------------------------------------------
"$(dirname "$0")/verify_android_apk.sh" "$OUT/$APK_NAME" >"$OUT/logs/05-verify.log" 2>&1
vcode=$?
cat "$OUT/logs/05-verify.log"
(cd "$OUT" && sha256sum "$APK_NAME" >"$APK_NAME.sha256")
{
	echo "data_utc=$STAMP"
	echo "godot=$("$GODOT_BIN" --headless --version 2>/dev/null | tail -1)"
	echo "java=$("$JAVA_HOME/bin/java" -version 2>&1 | grep -m1 version)"
	echo "android_sdk=$ANDROID_SDK_ROOT"
	echo "build_tools=$F1000_BUILD_TOOLS platform=android-$F1000_COMPILE_SDK ndk=$F1000_NDK agp=$F1000_AGP_VERSION gradle=$F1000_GRADLE_VERSION"
	echo "preset=$F1000_PRESET_NAME"
	echo "commit=$(git -C "$F1000_REPO_ROOT" rev-parse HEAD 2>/dev/null)"
	echo "apk=$APK_NAME bytes=$(stat -c %s "$OUT/$APK_NAME") sha256=$(cut -d' ' -f1 "$OUT/$APK_NAME.sha256")"
	echo "gradle_seconds=$ELAPSED"
} >"$OUT/build-info.txt"
[ "$vcode" -eq 0 ] || fail 5 "APK gerado, mas NÃO CONFORME" "$OUT/logs/05-verify.log"

AFTER="$(repo_state)"
[ "$BEFORE" = "$AFTER" ] || fail 6 "o estado do repositório mudou durante a compilação"
echo "[$TAG] APK: $OUT/$APK_NAME"
echo "[$TAG] SHA-256: $(cut -d' ' -f1 "$OUT/$APK_NAME.sha256")"
echo "[$TAG] logs: $OUT/logs/  informações: $OUT/build-info.txt"
echo "[$TAG] RESULTADO: SUCESSO"
