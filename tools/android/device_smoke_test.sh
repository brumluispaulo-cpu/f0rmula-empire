#!/usr/bin/env bash
# TEC-001 — teste de instalação e abertura do APK num aparelho Android físico
# (ou emulador compatível) conectado por adb. Apoia DEV-001-P01, P05 e P06.
#
# Passos: identifica o aparelho (modelo, Android, API, ABIs, build); exige
# API ≥ 29 e arm64-v8a; instala o APK (adb install -r); confirma o pacote;
# limpa o logcat; abre o app pelo LAUNCHER; aguarda; exige o processo vivo e
# nenhum erro fatal do pacote no logcat; captura tela e logcat.
#
# Uso: tools/android/device_smoke_test.sh ARQUIVO.apk [--serial S] [--wait SEG]
#        [--out DIR] [--uninstall]
# Variáveis: ANDROID_SDK_ROOT (adb em platform-tools) ou ADB.
# Saída: 0 = abriu e permaneceu em execução; 1 = falha de instalação/abertura
#   ou aparelho incompatível; 2 = uso; 3 = adb ausente ou nenhum aparelho
#   identificável. Última linha: "[android-device] RESULTADO: ...".
set -uo pipefail
# shellcheck source=tools/android/android_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/android_common.sh"

TAG="android-device"
usage() { echo "[$TAG] uso: $0 ARQUIVO.apk [--serial S] [--wait SEG] [--out DIR] [--uninstall]"; exit 2; }
[ $# -ge 1 ] || usage
APK="$1"; shift
SERIAL=""; WAIT=15; OUT=""; UNINSTALL=0
while [ $# -gt 0 ]; do
	case "$1" in
		--serial) [ $# -ge 2 ] || usage; SERIAL="$2"; shift 2 ;;
		--wait) [ $# -ge 2 ] || usage; WAIT="$2"; shift 2 ;;
		--out) [ $# -ge 2 ] || usage; OUT="$2"; shift 2 ;;
		--uninstall) UNINSTALL=1; shift ;;
		*) usage ;;
	esac
done
case "$WAIT" in ''|*[!0-9]*) usage ;; esac
[ -f "$APK" ] || { echo "[$TAG] APK inexistente: $(printf '%s' "$APK" | f1000_sanitize)"; echo "[$TAG] RESULTADO: FALHA"; exit 1; }
ADB="${ADB:-$ANDROID_SDK_ROOT/platform-tools/adb}"
[ -n "$OUT" ] || OUT="$ANDROID_WORK/device/$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT" || { echo "[$TAG] não foi possível criar $OUT"; exit 2; }

FAILS=0
ok() { f1000_report "$TAG" OK "$1" "$2"; }
bad() { f1000_report "$TAG" FALHA "$1" "$2"; FAILS=$((FAILS + 1)); }
stop() { echo "[$TAG] $1"; echo "[$TAG] RESULTADO: AMBIENTE INDISPONIVEL"; exit 3; }
finish() {
	echo "[$TAG] registros: $OUT"
	if [ "$FAILS" -eq 0 ]; then echo "[$TAG] RESULTADO: ABERTURA OK"; exit 0; fi
	echo "[$TAG] RESULTADO: FALHA ($FAILS)"; exit 1
}

[ -x "$ADB" ] || stop "adb não encontrado em $ADB (instale platform-tools; ver android_setup.sh)"

# Aparelho alvo ------------------------------------------------------------------
"$ADB" devices >"$OUT/adb-devices.txt" 2>&1 || stop "adb devices falhou"
mapfile -t DEVICES < <(awk 'NR > 1 && $2 == "device" {print $1}' "$OUT/adb-devices.txt")
if [ -z "$SERIAL" ]; then
	[ "${#DEVICES[@]}" -ge 1 ] || stop "nenhum aparelho em estado 'device' (depuração USB autorizada?)"
	[ "${#DEVICES[@]}" -eq 1 ] || stop "${#DEVICES[@]} aparelhos conectados: escolha um com --serial"
	SERIAL="${DEVICES[0]}"
else
	printf '%s\n' "${DEVICES[@]}" | grep -qxF "$SERIAL" || stop "aparelho $SERIAL não está em estado 'device'"
fi
A=("$ADB" -s "$SERIAL")
prop() { "${A[@]}" shell getprop "$1" 2>/dev/null | tr -d '\r' | f1000_sanitize; }
SDK="$(prop ro.build.version.sdk)"
{
	echo "serial=$SERIAL"
	echo "fabricante=$(prop ro.product.manufacturer)"
	echo "modelo=$(prop ro.product.model)"
	echo "android=$(prop ro.build.version.release)"
	echo "api=$SDK"
	echo "abis=$(prop ro.product.cpu.abilist)"
	echo "build=$(prop ro.build.fingerprint)"
	echo "apk_sha256=$(sha256sum "$APK" | cut -d' ' -f1)"
} >"$OUT/aparelho.txt"
sed "s/^/[$TAG] aparelho: /" "$OUT/aparelho.txt"
if [ -n "$SDK" ] && [ "$SDK" -ge "$F1000_MIN_SDK" ] 2>/dev/null; then
	ok "api" "$SDK$([ "$SDK" = "$F1000_MIN_SDK" ] && echo ' (Android 10: mínimo aprovado, DEV-001-P06)')"
else
	bad "api" "\"$SDK\" (o APK exige API ≥ $F1000_MIN_SDK)"; finish
fi
if prop ro.product.cpu.abilist | tr ',' '\n' | grep -qx "$F1000_ABI"; then ok "abi" "$F1000_ABI suportada"
else bad "abi" "aparelho sem $F1000_ABI"; finish; fi

# Instalação ---------------------------------------------------------------------
"${A[@]}" install -r "$APK" >"$OUT/install.txt" 2>&1
if grep -q "^Success" "$OUT/install.txt"; then ok "instalação" "adb install -r: Success"
else bad "instalação" "$(grep -v '^Performing' "$OUT/install.txt" | tail -2 | f1000_sanitize)"; finish; fi
if "${A[@]}" shell pm path "$F1000_PACKAGE" 2>/dev/null | grep -q '^package:'; then ok "pacote" "$F1000_PACKAGE instalado"
else bad "pacote" "$F1000_PACKAGE não encontrado após a instalação"; finish; fi

# Abertura -----------------------------------------------------------------------
"${A[@]}" logcat -c >/dev/null 2>&1
"${A[@]}" shell monkey -p "$F1000_PACKAGE" -c android.intent.category.LAUNCHER 1 >"$OUT/launch.txt" 2>&1
if grep -q "Events injected: 1" "$OUT/launch.txt"; then ok "abertura" "intent LAUNCHER enviada"
else bad "abertura" "monkey não abriu o app: $(tail -1 "$OUT/launch.txt" | f1000_sanitize)"; fi
sleep "$WAIT"
PID="$("${A[@]}" shell pidof "$F1000_PACKAGE" 2>/dev/null | tr -d '\r')"
if [ -n "$PID" ]; then ok "processo" "em execução após ${WAIT}s (pid $PID)"
else bad "processo" "não está em execução após ${WAIT}s"; fi
"${A[@]}" logcat -d >"$OUT/logcat.txt" 2>&1
if grep -E "FATAL EXCEPTION|Fatal signal|SIGSEGV|SIGABRT|ANR in $F1000_PACKAGE" "$OUT/logcat.txt" | grep -q .; then
	bad "logcat" "erro fatal registrado (ver $OUT/logcat.txt)"
else
	ok "logcat" "sem erro fatal"
fi
if grep -q "Godot Engine v$F1000_GODOT_VERSION" "$OUT/logcat.txt"; then ok "motor" "Godot Engine v$F1000_GODOT_VERSION iniciado"
else bad "motor" "linha de inicialização do Godot $F1000_GODOT_VERSION ausente no logcat"; fi
if "${A[@]}" exec-out screencap -p >"$OUT/tela.png" 2>/dev/null && [ -s "$OUT/tela.png" ]; then ok "captura" "$OUT/tela.png"
else f1000_report "$TAG" AVISO "captura" "screencap indisponível"; fi
if [ "$UNINSTALL" = 1 ]; then "${A[@]}" uninstall "$F1000_PACKAGE" >"$OUT/uninstall.txt" 2>&1; fi
finish
