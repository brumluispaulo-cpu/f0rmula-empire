#!/usr/bin/env bash
# TEC-001 — teste de instalação e abertura do APK num aparelho Android físico
# (ou emulador compatível) conectado por adb. Apoia DEV-001-P01, P05 e P06.
#
# Rodada 2 (correção C03 da auditoria):
#   - toda chamada ao adb tem limite de tempo e código de saída conferido;
#   - o logcat GLOBAL nunca é apagado: a janela começa no horário do aparelho
#     (T0) lido antes da abertura (logcat -d -T T0) e é recortada pelo PID do
#     novo processo do app e pelo nome do pacote; falhas de outros apps não
#     contam, e linhas de execuções anteriores ficam fora da janela;
#   - instalação e abertura são fases separadas, com resultado próprio;
#   - antes de abrir, o app é encerrado (am force-stop) e confirma-se que não
#     há processo antigo; a abertura exige um PID NOVO (espera positiva com
#     prazo) que continue o MESMO durante a janela de estabilidade;
#   - o logcat lido é validado (comando com sucesso e linhas no formato
#     threadtime); logcat indisponível é falha, não sucesso;
#   - registros versionáveis em evidencia/ são anonimizados (serial trocado
#     por um hash curto; só as linhas do app). O logcat completo e a lista de
#     aparelhos ficam em privado/, que não deve ser versionado.
#
# Uso: tools/android/device_smoke_test.sh ARQUIVO.apk [--serial S] [--wait SEG]
#        [--stable SEG] [--out DIR_NOVO] [--uninstall]
#   --wait   prazo máximo para o processo novo aparecer (padrão 30 s)
#   --stable tempo em que o MESMO processo precisa continuar vivo (padrão 10 s)
# Variáveis: ANDROID_SDK_ROOT (adb em platform-tools) ou ADB;
#   F1000_ADB_TIMEOUT (padrão 30 s por comando), F1000_ADB_INSTALL_TIMEOUT (300 s).
# Saída: 0 = instalou, abriu e permaneceu em execução; 1 = falha na instalação
#   ou na abertura, ou aparelho incompatível; 2 = uso; 3 = adb ausente, nenhum
#   aparelho ou aparelho que não responde. Última linha: "[android-device] RESULTADO: ...".
# Este script não substitui o teste físico: só o registra quando executado.
set -uo pipefail
# shellcheck source=tools/android/android_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/android_common.sh"

TAG="android-device"
usage() { echo "[$TAG] uso: $0 ARQUIVO.apk [--serial S] [--wait SEG] [--stable SEG] [--out DIR_NOVO] [--uninstall]"; exit 2; }
[ $# -ge 1 ] || usage
APK="$1"; shift
SERIAL=""; WAIT=30; STABLE=10; OUT=""; UNINSTALL=0
while [ $# -gt 0 ]; do
	case "$1" in
		--serial) [ $# -ge 2 ] && [ -n "$2" ] || usage; SERIAL="$2"; shift 2 ;;
		--wait) [ $# -ge 2 ] || usage; WAIT="$2"; shift 2 ;;
		--stable) [ $# -ge 2 ] || usage; STABLE="$2"; shift 2 ;;
		--out) [ $# -ge 2 ] && [ -n "$2" ] || usage; OUT="$2"; shift 2 ;;
		--uninstall) UNINSTALL=1; shift ;;
		*) usage ;;
	esac
done
TMO="${F1000_ADB_TIMEOUT:-30}"
ITMO="${F1000_ADB_INSTALL_TIMEOUT:-300}"
for n in "$WAIT" "$STABLE" "$TMO" "$ITMO"; do case "$n" in ''|*[!0-9]*) usage ;; esac; done
[ -f "$APK" ] || { echo "[$TAG] APK inexistente: $(printf '%s' "$APK" | f1000_sanitize)"; echo "[$TAG] RESULTADO: FALHA"; exit 1; }
ADB="${ADB:-$ANDROID_SDK_ROOT/platform-tools/adb}"
[ -n "$OUT" ] || OUT="$ANDROID_WORK/device/$(date -u +%Y%m%dT%H%M%SZ)-$$"
f1000_inside_repo "$OUT" && { echo "[$TAG] a saída não pode ficar dentro do repositório: $(f1000_phys "$OUT")"; exit 2; }
{ [ -e "$OUT" ] || [ -L "$OUT" ]; } && { echo "[$TAG] a saída já existe: $OUT (use um diretório novo)"; exit 2; }
umask 077
mkdir -p "$OUT/evidencia" "$OUT/privado" || { echo "[$TAG] não foi possível criar $OUT"; exit 2; }
EV="$OUT/evidencia"
PV="$OUT/privado"
PKG="$F1000_PACKAGE"
APK_SHA="$(f1000_sha256 "$APK")"

FAILS=0
PHASE="preparação"
ok() { f1000_report "$TAG" OK "$1" "$2"; }
warn() { f1000_report "$TAG" AVISO "$1" "$2"; }
bad() { f1000_report "$TAG" FALHA "$1" "$2"; FAILS=$((FAILS + 1)); }
stop() {
	echo "[$TAG] $1"
	printf 'resultado=AMBIENTE INDISPONIVEL\nfase=%s\nmotivo=%s\n' "$PHASE" "$1" >"$EV/resultado.txt"
	echo "[$TAG] RESULTADO: AMBIENTE INDISPONIVEL"; exit 3
}
finish() {
	if [ "$UNINSTALL" = 1 ] && [ -n "${A+x}" ]; then
		adbq "$TMO" uninstall "$PKG" >"$PV/uninstall.txt" 2>&1 || warn "desinstalação" "adb uninstall falhou (código $?)"
	fi
	echo "[$TAG] evidência anonimizada (versionável): $EV"
	echo "[$TAG] registros brutos (NÃO versionar: serial, outros apps): $PV"
	if [ "$FAILS" -eq 0 ]; then
		printf 'resultado=ABERTURA OK\nidentidade_apk_instalado=%s\napk_sha256=%s\n' "${IDENT:-nao_comprovada}" "$APK_SHA" >"$EV/resultado.txt"
		[ "${IDENT:-}" = comprovada ] || echo "[$TAG] identidade do APK instalado NÃO comprovada: a abertura foi aprovada, a verificação do binário não"
		echo "[$TAG] RESULTADO: ABERTURA OK"; exit 0
	fi
	printf 'resultado=FALHA\nfase=%s\nfalhas=%s\napk_sha256=%s\n' "$PHASE" "$FAILS" "$APK_SHA" >"$EV/resultado.txt"
	case "$PHASE" in instalação) up="INSTALACAO" ;; abertura) up="ABERTURA" ;; *) up="PREPARACAO" ;; esac
	echo "[$TAG] RESULTADO: FALHA NA $up ($FAILS)"; exit 1
}

[ -x "$ADB" ] || stop "adb não encontrado em $ADB (instale platform-tools; ver android_setup.sh)"
A=("$ADB")
# adbq LIMITE ARGS... — adb com limite de tempo; devolve o código do adb (124 = tempo esgotado).
adbq() { local t="$1"; shift; timeout --kill-after=5 "$t" "${A[@]}" "$@"; }

# ------------------------------------------------------------------ aparelho alvo
adbq "$TMO" devices >"$PV/adb-devices.txt" 2>&1
rc=$?
[ "$rc" -eq 0 ] || stop "adb devices falhou (código $rc$([ "$rc" -eq 124 ] && echo ', tempo esgotado'))"
grep -q '^List of devices attached' "$PV/adb-devices.txt" || stop "resposta inesperada de adb devices"
mapfile -t DEVICES < <(awk 'NR > 1 && $2 == "device" {print $1}' "$PV/adb-devices.txt")
if [ -z "$SERIAL" ]; then
	[ "${#DEVICES[@]}" -ge 1 ] || stop "nenhum aparelho em estado 'device' (depuração USB autorizada?)"
	[ "${#DEVICES[@]}" -eq 1 ] || stop "${#DEVICES[@]} aparelhos conectados: escolha um com --serial"
	SERIAL="${DEVICES[0]}"
else
	printf '%s\n' "${DEVICES[@]}" | grep -qxF -- "$SERIAL" || stop "o aparelho indicado não está em estado 'device'"
fi
A=("$ADB" -s "$SERIAL")
ANON="aparelho-$(printf '%s' "$SERIAL" | sha256sum | cut -c1-12)"
prop() {  # nome — valor ou falha (aparelho que não responde)
	local v
	v="$(adbq "$TMO" shell getprop "$1" 2>/dev/null)" || return 1
	printf '%s' "$v" | tr -d '\r' | f1000_sanitize
}
SDK="$(prop ro.build.version.sdk)" || stop "o aparelho não respondeu a getprop (adb shell)"
ABIS="$(prop ro.product.cpu.abilist)" || stop "o aparelho não respondeu a getprop (adb shell)"
{
	echo "aparelho=$ANON  (hash do serial; o serial fica só em privado/)"
	echo "fabricante=$(prop ro.product.manufacturer)"
	echo "modelo=$(prop ro.product.model)"
	echo "android=$(prop ro.build.version.release)"
	echo "api=$SDK"
	echo "abis=$ABIS"
	echo "build=$(prop ro.build.display.id)"
	echo "apk_sha256=$APK_SHA"
} >"$EV/aparelho.txt"
printf 'serial=%s\n' "$SERIAL" >"$PV/serial.txt"
sed "s/^/[$TAG] aparelho: /" "$EV/aparelho.txt"
if [ -n "$SDK" ] && [ "$SDK" -ge "$F1000_MIN_SDK" ] 2>/dev/null; then
	ok "api" "$SDK$([ "$SDK" = "$F1000_MIN_SDK" ] && echo ' (Android 10: mínimo aprovado, DEV-001-P06)')"
else
	bad "api" "\"$SDK\" (o APK exige API ≥ $F1000_MIN_SDK)"; finish
fi
if printf '%s' "$ABIS" | tr ',' '\n' | grep -qx "$F1000_ABI"; then ok "abi" "$F1000_ABI suportada"
else bad "abi" "aparelho sem $F1000_ABI"; finish; fi

# ------------------------------------------------------------------ fase 1: instalação
PHASE="instalação"
adbq "$ITMO" install -r "$APK" >"$PV/install.txt" 2>&1
rc=$?
if [ "$rc" -eq 0 ] && grep -q "^Success" "$PV/install.txt"; then ok "instalação" "adb install -r: Success"
else bad "instalação" "código $rc$([ "$rc" -eq 124 ] && echo ' (tempo esgotado)'): $(grep -v '^Performing' "$PV/install.txt" | tail -2 | f1000_sanitize)"; finish; fi
PMP="$(adbq "$TMO" shell pm path "$PKG" 2>/dev/null | tr -d '\r')"
rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$PMP" | grep -q '^package:'; then ok "pacote" "$PKG instalado"
else bad "pacote" "$PKG não encontrado após a instalação (código $rc)"; finish; fi
BASE="$(printf '%s\n' "$PMP" | sed -n 's/^package://p' | grep -m1 'base\.apk$')"
DEV_SHA="$(adbq "$TMO" shell sha256sum "$BASE" 2>/dev/null | tr -d '\r' | cut -d' ' -f1)"
IDENT="nao_comprovada"
if [ -z "$BASE" ] || ! printf '%s' "$DEV_SHA" | grep -qxE '[0-9a-f]{64}'; then warn "apk instalado" "SHA-256 do APK instalado NÃO comprovado (sha256sum ausente ou sem acesso no aparelho): a identidade do binário instalado não foi verificada"
elif [ "$DEV_SHA" = "$APK_SHA" ]; then IDENT="comprovada"; ok "apk instalado" "SHA-256 no aparelho igual ao do arquivo ($APK_SHA)"
else bad "apk instalado" "SHA-256 no aparelho $DEV_SHA difere do arquivo $APK_SHA"; finish; fi

# ------------------------------------------------------------------ fase 2: abertura
PHASE="abertura"
pid_of() {  # PID único do app, vazio se não há processo; código 1 se o adb falhou
	local out
	out="$(adbq "$TMO" shell pidof "$PKG" 2>/dev/null | tr -d '\r')"
	case $? in 0) ;; 1) printf ''; return 0 ;; *) return 1 ;; esac  # pidof sai 1 sem processo
	printf '%s' "$out" | tr -s ' \n' ' ' | sed 's/ $//'
}
OLD="$(pid_of)" || { bad "processo anterior" "adb shell pidof falhou"; finish; }
adbq "$TMO" shell am force-stop "$PKG" >"$PV/force-stop.txt" 2>&1 || { bad "encerramento prévio" "am force-stop falhou (código $?)"; finish; }
left=""
for _ in 1 2 3 4 5; do
	left="$(pid_of)" || { bad "processo anterior" "adb shell pidof falhou"; finish; }
	[ -z "$left" ] && break
	sleep 1
done
[ -z "$left" ] || { bad "processo anterior" "processo antigo ($left) continua após am force-stop"; finish; }
ok "processo anterior" "nenhum processo do app antes da abertura${OLD:+ (antigo $OLD encerrado)}"
T0="$(adbq "$TMO" shell date +%s 2>/dev/null | tr -d '\r')"
printf '%s' "$T0" | grep -qxE '[0-9]{9,11}' || { bad "relógio do aparelho" "date +%s inválido: $(printf '%s' "$T0" | f1000_sanitize)"; finish; }
adbq "$TMO" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >"$PV/launch.txt" 2>&1
rc=$?
if [ "$rc" -eq 0 ] && grep -q "Events injected: 1" "$PV/launch.txt"; then ok "abertura" "intent LAUNCHER enviada"
else bad "abertura" "monkey não abriu o app (código $rc): $(tail -1 "$PV/launch.txt" | f1000_sanitize)"; fi
PID=""
waited=0
while [ "$waited" -le "$WAIT" ]; do
	PID="$(pid_of)" || { bad "processo" "adb shell pidof falhou durante a espera"; break; }
	[ -n "$PID" ] && break
	sleep 1; waited=$((waited + 1))
done
if ! printf '%s' "$PID" | grep -qxE '[0-9]+'; then
	if [ -n "$PID" ]; then bad "processo" "mais de um processo ou PID inválido: $PID"
	else bad "processo" "não apareceu em ${WAIT}s"; fi
	PID=""
elif [ -n "$OLD" ] && printf ' %s ' "$OLD" | grep -qF " $PID "; then
	bad "processo" "PID $PID é o processo antigo"; PID=""
else
	ok "processo" "novo processo (pid $PID) em ${waited}s"
	sleep "$STABLE"
	NOW="$(pid_of)" || NOW="(adb falhou)"
	if [ "$NOW" = "$PID" ]; then ok "estabilidade" "o mesmo processo (pid $PID) continua vivo após ${STABLE}s"
	else bad "estabilidade" "o processo $PID não continuou vivo por ${STABLE}s (agora: ${NOW:-nenhum})"; fi
fi

# ------------------------------------------------------------------ logcat da janela (sem apagar o global)
adbq "$TMO" logcat -d -v threadtime -b main,system,crash -T "$T0.000" >"$PV/logcat-janela.txt" 2>"$PV/logcat-erro.txt"
rc=$?
TS='^[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{3} +[0-9]+ +[0-9]+ [VDIWEFA] '
if [ "$rc" -ne 0 ]; then
	bad "logcat" "adb logcat falhou (código $rc): $(tail -1 "$PV/logcat-erro.txt" | f1000_sanitize)"
elif ! grep -qE "$TS" "$PV/logcat-janela.txt"; then
	bad "logcat" "logcat vazio ou fora do formato threadtime: abertura não comprovada"
else
	# Linhas do app: as do PID novo e as que citam o pacote (ActivityManager, debuggerd).
	awk -v p="${PID:-x}" -v k="$PKG" '$3 == p || index($0, k) > 0' "$PV/logcat-janela.txt" >"$EV/logcat-app.txt"
	FATAL="$(awk -v p="${PID:-x}" -v k="$PKG" '
		($3 == p && /FATAL EXCEPTION|Fatal signal|SIGSEGV|SIGABRT|SIGBUS|SIGILL/) ||
		index($0, "ANR in " k) || index($0, ">>> " k " <<<") || index($0, "Process: " k ",") ||
		(index($0, "Process " k " (pid") && /has died/)' "$PV/logcat-janela.txt")"
	if [ -n "$FATAL" ]; then bad "logcat" "erro fatal do app na janela: $(printf '%s' "$FATAL" | head -1 | f1000_sanitize)"
	else ok "logcat" "nenhum erro fatal do app desde T0 (outros apps não contam)"; fi
	if [ -n "$PID" ] && awk -v p="$PID" '$3 == p' "$PV/logcat-janela.txt" | grep -qF "Godot Engine v$F1000_GODOT_VERSION"; then
		ok "motor" "Godot Engine v$F1000_GODOT_VERSION iniciado pelo processo $PID"
	else
		bad "motor" "linha \"Godot Engine v$F1000_GODOT_VERSION\" do processo novo ausente na janela"
	fi
fi
if adbq "$TMO" exec-out screencap -p >"$EV/tela.png" 2>/dev/null && [ -s "$EV/tela.png" ]; then ok "captura" "$EV/tela.png"
else rm -f "$EV/tela.png"; warn "captura" "screencap indisponível"; fi
finish
