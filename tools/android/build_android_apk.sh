#!/usr/bin/env bash
# TEC-001 — compilação do APK Android oficial de teste com o preset
# "Android Debug (Gradle, API 29)" (export_presets.cfg, sem alterações).
#
# Fluxo (rodada 2: correções C01 e C02 da auditoria):
#   1. validação dos caminhos ANTES de qualquer escrita: ANDROID_WORK, saída,
#      GRADLE_USER_HOME e keystore não podem cair no repositório (caminho
#      físico, com symlinks e componentes inexistentes resolvidos); a saída tem
#      de ser NOVA (nunca mistura execuções);
#   2. diagnóstico (android_doctor.sh), que já confere os checksums fixados;
#   3. integridade ANTES de executar qualquer código de terceiros (C01): o
#      binário do Godot, os templates Android e a distribuição do Gradle são
#      COPIADOS para um diretório privado da execução e as CÓPIAS conferidas
#      contra o SHA-256 fixado; o GRADLE_USER_HOME não pode ter init scripts
#      nem gradle.properties globais. Só as cópias conferidas são executadas;
#   4. cópia do projeto e proveniência: commit, árvore suja ou limpa e
#      manifesto SHA-256 de cada arquivo da fonte efetivamente compilada;
#   5. template Gradle instalado pelo script na cópia (não pelo Godot) a partir
#      do android_source.zip conferido; o gradle-wrapper.properties da CÓPIA
#      aponta para a distribuição local conferida, com distributionSha256Sum
#      (o wrapper recusa outra) e extração num diretório novo da execução, de
#      modo que nenhuma distribuição em cache é reutilizada sem conferência;
#      gradle-wrapper.jar conferido; daemon do Gradle desligado;
#   6. importação e --export-debug com configuração isolada do editor;
#   7. verificação do APK (verify_android_apk.sh);
#   8. montagem em staging privado (APK, SHA-256, build-info, manifesto da
#      fonte, logs, SHA256SUMS conferido) e publicação atômica (rename) num
#      diretório de saída novo. Em falha, publica-se somente logs/ e
#      RESULTADO.txt (FALHA) — nunca um APK.
#
# Uso: tools/android/build_android_apk.sh [--out DIR_NOVO] [--no-network-check] [--keep-work]
# Variáveis: GODOT, JAVA_HOME, ANDROID_SDK_ROOT, GODOT_EXPORT_TEMPLATES,
#   ANDROID_WORK (padrão ~/.cache/f1000-android), GRADLE_USER_HOME (padrão
#   $ANDROID_WORK/gradle; guarda só o cache de dependências), F1000_BUILD_TIMEOUT
#   (s, padrão 1800), F1000_DEBUG_KEYSTORE / _USER / _PASS (opcional).
# Saída: 0 = APK gerado, conforme e publicado; 2 = uso ou saída já existente;
#   3 = ambiente incompleto, configuração ou caminho inválido; 4 = falha na
#   compilação; 5 = APK não conforme; 6 = o repositório mudou durante a
#   compilação; 7 = falha de integridade (entrada, cópia, wrapper, hash ou
#   publicação).
set -uo pipefail
# shellcheck source=tools/android/android_common.sh
source "$(dirname "${BASH_SOURCE[0]}")/android_common.sh"

TAG="android-build"
OUT=""
DOCTOR_ARGS=()
KEEP=0
usage() { echo "[$TAG] uso: $0 [--out DIR_NOVO] [--no-network-check] [--keep-work]"; exit 2; }
while [ $# -gt 0 ]; do
	case "$1" in
		--out) [ $# -ge 2 ] && [ -n "$2" ] || usage; OUT="$2"; shift 2 ;;
		--no-network-check) DOCTOR_ARGS+=(--no-network); shift ;;
		--keep-work) KEEP=1; shift ;;
		-h|--help) sed -n '2,42p' "$0"; exit 0 ;;
		*) usage ;;
	esac
done
: "${GRADLE_USER_HOME:=$ANDROID_WORK/gradle}"
export GRADLE_USER_HOME
LIMIT="${F1000_BUILD_TIMEOUT:-1800}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
[ -n "$OUT" ] || OUT="$ANDROID_WORK/out/$STAMP-$$"
APK_NAME="$F1000_APK_NAME"  # TEC-002: segue o perfil (F1000_BUILD_PROFILE)
KS="${F1000_DEBUG_KEYSTORE:-$ANDROID_WORK/keystore/debug.keystore}"
KS_USER="${F1000_DEBUG_KEYSTORE_USER:-androiddebugkey}"
KS_PASS="${F1000_DEBUG_KEYSTORE_PASS:-android}"
STAGE=""
RUN=""
PUBLISHED=0

# ------------------------------------------------------------------ falha e publicação
# Linhas "Picked up JAVA_TOOL_OPTIONS/_JAVA_OPTIONS/JDK_JAVA_OPTIONS" repetem
# variáveis do ambiente (proxy e, em alguns ambientes, credenciais): são
# trocadas por um marcador em todo log antes de exibir ou publicar.
# Falha fechada: código 1 se algum arquivo não puder ser redigido ou se restar
# alguma dessas linhas; nesse caso nenhum log é exibido nem publicado.
JVM_OPTS_RE='^Picked up (JAVA_TOOL_OPTIONS|_JAVA_OPTIONS|JDK_JAVA_OPTIONS):'
redact_logs() {
	[ -n "${L:-}" ] && [ -d "$L" ] || return 0
	local f
	while IFS= read -r -d '' f; do
		sed -i -E 's/^(Picked up (JAVA_TOOL_OPTIONS|_JAVA_OPTIONS|JDK_JAVA_OPTIONS)):.*/\1: [omitido pelo build_android_apk.sh: variável do ambiente]/' "$f" || return 1
	done < <(find "$L" -type f -print0)
	! grep -rqE "$JVM_OPTS_RE -?[^[]" "$L"
}
show_log() {  # arquivo — exibe sem as linhas OK/INFO, só depois de redigir (falha fechada)
	redact_logs || fail 7 "redação dos logs falhou (nenhum log exibido nem publicado)"
	grep -vE "$2" "$1"
}
# Antes de existir staging, nada é escrito. Depois, a falha publica só logs.
REDACT_OK=1
fail() {  # código mensagem [logs...]
	local code="$1" msg="$2"; shift 2
	if [ "$REDACT_OK" = 1 ] && ! redact_logs; then
		REDACT_OK=0
		msg="$msg; redação dos logs falhou: logs descartados"
		[ -n "${L:-}" ] && rm -rf -- "$L"
		set --
	fi
	echo "[$TAG] FALHA: $msg"
	for log in "$@"; do
		[ -f "$log" ] || continue
		echo "----- últimas 60 linhas de $(basename "$log") -----"
		tail -60 "$log"
		echo "----- fim -----"
	done
	if [ -n "$STAGE" ] && [ -d "$STAGE" ] && [ "$PUBLISHED" = 0 ]; then
		find "$STAGE" -maxdepth 1 -type f ! -name RESULTADO.txt -delete 2>/dev/null
		printf 'RESULTADO=FALHA\ncodigo=%s\nmotivo=%s\napk=nenhum (falhas nunca publicam APK)\n' "$code" "$msg" >"$STAGE/RESULTADO.txt" 2>/dev/null
		if [ -e "$OUT" ] || [ -L "$OUT" ]; then
			echo "[$TAG] a saída $OUT passou a existir: nada publicado (logs descartados)"
		elif mv -T "$STAGE" "$OUT" 2>/dev/null; then
			PUBLISHED=1
			echo "[$TAG] logs da execução com falha: $OUT/logs/ (sem APK)"
		else
			echo "[$TAG] não foi possível publicar os logs em $OUT"
		fi
	fi
	echo "[$TAG] RESULTADO: FALHA (código $code)"
	exit "$code"
}
cleanup() {
	[ -n "$STAGE" ] && [ "$PUBLISHED" = 0 ] && rm -rf "$STAGE"
	[ -n "$RUN" ] && [ "$KEEP" = 0 ] && rm -rf "$RUN"
	return 0
}
trap cleanup EXIT

# ------------------------------------------------------------------ 1. caminhos (sem escrita)
for pair in "ANDROID_WORK|$ANDROID_WORK" "saída|$OUT" "GRADLE_USER_HOME|$GRADLE_USER_HOME" "keystore|$KS"; do
	f1000_inside_repo "${pair#*|}" && fail 3 "${pair%%|*} não pode ficar dentro do repositório (caminho físico: $(f1000_phys "${pair#*|}"))"
done
OUT="$(f1000_phys "$OUT")"
[ -n "$OUT" ] || fail 3 "caminho de saída inválido"
[ -e "$OUT" ] || [ -L "$OUT" ] && { echo "[$TAG] a saída já existe: $OUT (use um diretório novo; execuções nunca se misturam)"; echo "[$TAG] RESULTADO: FALHA (código 2)"; exit 2; }
ANDROID_WORK="$(f1000_phys "$ANDROID_WORK")"
case "$ANDROID_WORK" in *[!A-Za-z0-9/._-]*) fail 3 "ANDROID_WORK com caracteres não suportados (use só A-Z a-z 0-9 / . _ -): $ANDROID_WORK" ;; esac

# Snapshot do repositório: estado do Git + conteúdo de todos os arquivos não
# ignorados + presença dos diretórios gerados pelo Gradle/exportação.
repo_snapshot() {
	(
		cd "$F1000_REPO_ROOT" || exit 1
		git status --porcelain=v1 --untracked-files=all 2>/dev/null
		git ls-files -z -co --exclude-standard 2>/dev/null | xargs -0 -r sha256sum -- 2>/dev/null
		for d in android build .godot/exported; do [ -e "$d" ] && echo "existe:$d"; done
	) | sha256sum | cut -d' ' -f1
}
BEFORE="$(repo_snapshot)"

# ------------------------------------------------------------------ staging privado
mkdir -p "$ANDROID_WORK" "$(dirname "$OUT")" || fail 3 "não foi possível criar $ANDROID_WORK ou $(dirname "$OUT")"
umask 077
STAGE="$(mktemp -d "$(dirname "$OUT")/.f1000-staging.XXXXXX")" || fail 7 "staging não criado"
RUN="$(mktemp -d "$ANDROID_WORK/run.XXXXXX")" || fail 7 "diretório de execução não criado"
mkdir -p "$STAGE/logs" || fail 7 "logs não criados"
L="$STAGE/logs"

# ------------------------------------------------------------------ 2. diagnóstico
echo "[$TAG] diagnóstico do ambiente"
"$(dirname "$0")/android_doctor.sh" "${DOCTOR_ARGS[@]}" >"$L/01-doctor.log" 2>&1
dcode=$?
show_log "$L/01-doctor.log" '^\[android-doctor\] (OK|INFO) '
[ "$dcode" -eq 0 ] || fail 3 "ambiente incompleto ou configuração inválida (ver FALTA acima)"

# ------------------------------------------------------------------ 3. integridade antes da execução (C01)
echo "[$TAG] integridade das entradas (cópias privadas conferidas antes de executar)"
TRUST="$RUN/trusted"
mkdir -p "$TRUST/templates" || fail 7 "diretório de entradas conferidas"
(  # subshell: um "exit 1" aqui encerra só a conferência, e o fail abaixo publica a falha
	while IFS='|' read -r label src want; do
		case "$label" in
			godot) dst="$TRUST/godot" ;;
			"template "*) dst="$TRUST/templates/${label#template }" ;;
			gradle*) dst="$TRUST/$F1000_GRADLE_DIST_NAME" ;;
		esac
		cp -- "$src" "$dst" || { echo "ERRO cópia $label"; exit 1; }
		got="$(f1000_sha256 "$dst")"
		[ "$got" = "$want" ] || { echo "ERRO $label: SHA-256 da cópia $got difere do fixado $want"; exit 1; }
		echo "OK $label $got"
	done < <(f1000_integrity_inputs)
	inj="$(f1000_gradle_home_injections "$GRADLE_USER_HOME" | paste -sd, -)"
	[ -z "$inj" ] || { echo "ERRO GRADLE_USER_HOME com configuração global: $inj"; exit 1; }
	echo "OK GRADLE_USER_HOME sem init scripts nem gradle.properties: $GRADLE_USER_HOME"
) >"$L/02-integrity.log" 2>&1 || fail 7 "integridade: $(grep -m1 '^ERRO' "$L/02-integrity.log" | f1000_sanitize)" "$L/02-integrity.log"
chmod 700 "$TRUST/godot" || fail 7 "permissão do binário conferido"
GODOT_BIN="$TRUST/godot"
DIST="$TRUST/$F1000_GRADLE_DIST_NAME"
echo "[$TAG] entradas conferidas: Godot, 4 arquivos do template, $F1000_GRADLE_DIST_NAME"

# ------------------------------------------------------------------ 4. cópia do projeto e proveniência
PROJ="$RUN/project"
mkdir -p "$PROJ" "$RUN/xdg/config/godot" "$RUN/xdg/data/godot/export_templates" "$RUN/xdg/cache" || fail 7 "diretórios da execução"
tar -C "$F1000_REPO_ROOT" --exclude=./.git --exclude=./.godot --exclude=./build --exclude=./android -cf - . \
	| tar -C "$PROJ" -xf - || fail 3 "cópia do projeto"
(cd "$PROJ" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum --) >"$STAGE/source-manifest.sha256" \
	|| fail 7 "manifesto da fonte"
[ -s "$STAGE/source-manifest.sha256" ] || fail 7 "manifesto da fonte vazio"
SRC_DIGEST="$(f1000_sha256 "$STAGE/source-manifest.sha256")"
COMMIT="$(git -C "$F1000_REPO_ROOT" rev-parse HEAD 2>/dev/null || echo desconhecido)"
DIRTY_LIST="$(git -C "$F1000_REPO_ROOT" status --porcelain=v1 --untracked-files=all 2>/dev/null)"
if [ -z "$DIRTY_LIST" ]; then TREE="limpa"; else TREE="suja"; printf '%s\n' "$DIRTY_LIST" >"$L/00-arvore-suja.txt"; fi
echo "[$TAG] fonte: commit $COMMIT, árvore $TREE, manifesto SHA-256 $SRC_DIGEST"
f1000_write_build_meta "$PROJ" "$COMMIT" "$TREE" "$SRC_DIGEST" || fail 7 "metadados da compilação (TEC-002.1)"
ln -s "$TRUST/templates" "$RUN/xdg/data/godot/export_templates/$F1000_GODOT_VERSION" || fail 7 "templates conferidos"

# ------------------------------------------------------------------ keystore e configuração do editor
if [ -z "${F1000_DEBUG_KEYSTORE:-}" ] && [ ! -s "$KS" ]; then
	mkdir -p "$(dirname "$KS")" || fail 3 "diretório do keystore"
	chmod 700 "$(dirname "$KS")" || fail 3 "permissão do diretório do keystore"
	"$JAVA_HOME/bin/keytool" -genkeypair -keystore "$KS" -storepass android -alias androiddebugkey \
		-keypass android -keyalg RSA -keysize 2048 -validity 10000 \
		-dname "CN=Android Debug,O=Android,C=US" >"$L/02-keytool.log" 2>&1 \
		|| fail 3 "geração do keystore de depuração" "$L/02-keytool.log"
	echo "[$TAG] keystore de depuração criado em $KS (fora do repositório)"
fi
[ -s "$KS" ] || fail 3 "keystore de depuração inexistente: $KS"
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
cat >"$RUN/xdg/config/godot/editor_settings-4.7.tres" <<EOF || fail 7 "configuração do editor"
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$(esc "$JAVA_HOME")"
export/android/android_sdk_path = "$(esc "$ANDROID_SDK_ROOT")"
export/android/debug_keystore = "$(esc "$KS")"
export/android/debug_keystore_user = "$(esc "$KS_USER")"
export/android/debug_keystore_pass = "$(esc "$KS_PASS")"
EOF
export XDG_CONFIG_HOME="$RUN/xdg/config" XDG_DATA_HOME="$RUN/xdg/data" XDG_CACHE_HOME="$RUN/xdg/cache"

# ------------------------------------------------------------------ 5. template Gradle instalado na cópia (C01)
AB="$PROJ/android/build"
WP="$AB/gradle/wrapper/gradle-wrapper.properties"
mkdir -p "$AB" "$PROJ/wrapper" || fail 7 "diretório do template na cópia"
unzip -q "$TRUST/templates/android_source.zip" -d "$AB" || fail 7 "extração do template conferido"
printf '%s' "$F1000_GODOT_VERSION" >"$PROJ/android/.build_version" || fail 7 ".build_version"
: >"$AB/.gdignore" || fail 7 ".gdignore do template"
: >"$PROJ/wrapper/.gdignore" || fail 7 ".gdignore do wrapper"
WJ="$(f1000_sha256 "$AB/gradle/wrapper/gradle-wrapper.jar")"
[ "$WJ" = "$F1000_GRADLE_WRAPPER_JAR_SHA256" ] || fail 7 "gradle-wrapper.jar do template com SHA-256 $WJ (esperado $F1000_GRADLE_WRAPPER_JAR_SHA256)"
grep -q "gradle-$F1000_GRADLE_VERSION-bin.zip" "$WP" || fail 7 "gradle-wrapper.properties do template não usa Gradle $F1000_GRADLE_VERSION"
cp "$WP" "$L/02-gradle-wrapper.properties.original" || fail 7 "registro do wrapper original"
cat >"$WP" <<EOF || fail 7 "gradle-wrapper.properties da cópia"
# Reescrito por tools/android/build_android_apk.sh (TEC-001) só na cópia temporária.
distributionBase=PROJECT
distributionPath=wrapper/dists
distributionUrl=file\:$DIST
distributionSha256Sum=$F1000_GRADLE_DIST_SHA256
zipStoreBase=PROJECT
zipStorePath=wrapper/dists
EOF
printf '\n# TEC-001: sem daemon persistente entre execuções isoladas.\norg.gradle.daemon=false\n' >>"$AB/gradle.properties" \
	|| fail 7 "gradle.properties da cópia"
cp "$WP" "$L/02-gradle-wrapper.properties.usado" || fail 7 "registro do wrapper usado"
echo "[$TAG] wrapper do Gradle: distribuição local conferida + distributionSha256Sum; extração nova em $PROJ/wrapper/dists"

# ------------------------------------------------------------------ 6. importação e exportação
godot_run() { timeout --kill-after=15 "$LIMIT" "$GODOT_BIN" "$@"; }
echo "[$TAG] importação headless"
godot_run --headless --path "$PROJ" --editor --import --quit >"$L/03-import.log" 2>&1 \
	|| fail 4 "importação headless (código $?)" "$L/03-import.log"
echo "[$TAG] exportação Gradle: \"$F1000_PRESET_NAME\" (limite ${LIMIT}s)"
START=$(date +%s)
(cd "$PROJ" && godot_run --headless --verbose --path "$PROJ" --export-debug "$F1000_PRESET_NAME" "$RUN/$APK_NAME") \
	>"$L/04-export-gradle.log" 2>&1
ecode=$?
ELAPSED=$(( $(date +%s) - START ))
LOG="$L/04-export-gradle.log"
{ [ "$ecode" -eq 124 ] || [ "$ecode" -eq 137 ]; } && fail 4 "exportação excedeu ${LIMIT}s" "$LOG"
[ "$ecode" -eq 0 ] || fail 4 "Godot terminou com código $ecode" "$LOG"
grep -q "BUILD SUCCESSFUL" "$LOG" || fail 4 "o Gradle não registrou BUILD SUCCESSFUL" "$LOG"
grep -q "BUILD FAILED" "$LOG" && fail 4 "o Gradle registrou BUILD FAILED" "$LOG"
grep -q "Successfully completed Android gradle build" "$LOG" || fail 4 "o Godot não confirmou a conclusão do build Gradle" "$LOG"
grep -qF "Downloading file:$DIST" "$LOG" || fail 7 "o wrapper não usou a distribuição conferida ($DIST)" "$LOG"
grep -qE "Downloading https?://" "$LOG" && fail 7 "o wrapper baixou uma distribuição da rede" "$LOG"
[ -s "$RUN/$APK_NAME" ] || fail 4 "nenhum APK gerado" "$LOG"
echo "[$TAG] Gradle: BUILD SUCCESSFUL em ${ELAPSED}s, distribuição local conferida"

# ------------------------------------------------------------------ 7. verificação
GODOT="$GODOT_BIN" "$(dirname "$0")/verify_android_apk.sh" "$RUN/$APK_NAME" >"$L/05-verify.log" 2>&1
vcode=$?
show_log "$L/05-verify.log" '^\[android-apk\] OK '
[ "$vcode" -eq 0 ] || fail 5 "APK gerado, mas NÃO CONFORME (não publicado)" "$L/05-verify.log"
grep -q "^\[android-apk\] RESULTADO: CONFORME$" "$L/05-verify.log" || fail 5 "verificação sem linha final de conformidade" "$L/05-verify.log"

# ------------------------------------------------------------------ 8. montagem, conferência e publicação (C02)
AFTER="$(repo_snapshot)"
redact_logs || fail 7 "redação dos logs falhou"
[ "$BEFORE" = "$AFTER" ] || fail 6 "o repositório mudou durante a compilação (estado, conteúdo ou diretórios gerados)"
cp -- "$RUN/$APK_NAME" "$STAGE/$APK_NAME" || fail 7 "cópia do APK para o staging"
APK_SHA="$(f1000_sha256 "$STAGE/$APK_NAME")"
[ "$APK_SHA" = "$(f1000_sha256 "$RUN/$APK_NAME")" ] && [ -n "$APK_SHA" ] || fail 7 "SHA-256 do APK no staging difere do verificado"
grep -qF "sha256: $APK_SHA" "$L/05-verify.log" || fail 7 "SHA-256 publicado difere do SHA-256 verificado"
(cd "$STAGE" && sha256sum -- "$APK_NAME" >"$APK_NAME.sha256") || fail 7 "arquivo .sha256"
gv="$("$GODOT_BIN" --headless --version 2>/dev/null | tail -1)"
jv="$("$JAVA_HOME/bin/java" -version 2>&1 | grep -m1 version)"
for v in "$gv" "$jv" "$COMMIT" "$APK_SHA" "$SRC_DIGEST"; do [ -n "$v" ] || fail 7 "build-info com valor vazio"; done
{
	echo "resultado=SUCESSO"
	echo "data_utc=$STAMP"
	echo "commit=$COMMIT"
	echo "arvore=$TREE"
	echo "fonte_manifesto_sha256=$SRC_DIGEST  (source-manifest.sha256: SHA-256 de cada arquivo compilado)"
	echo "godot=$gv sha256=$(f1000_sha256 "$GODOT_BIN")"
	echo "java=$jv"
	echo "android_sdk=$ANDROID_SDK_ROOT"
	echo "build_tools=$F1000_BUILD_TOOLS platform=android-$F1000_COMPILE_SDK ndk=$F1000_NDK agp=$F1000_AGP_VERSION gradle=$F1000_GRADLE_VERSION"
	echo "gradle_dist_sha256=$(f1000_sha256 "$DIST") gradle_wrapper_jar_sha256=$WJ"
	echo "template_android_source_sha256=$(f1000_sha256 "$TRUST/templates/android_source.zip")"
	echo "checksums_sobrescritos=$(f1000_pin_overrides)"
	echo "perfil=$F1000_PROFILE pacote=$F1000_PACKAGE"
	echo "preset=$F1000_PRESET_NAME"
	echo "apk=$APK_NAME bytes=$(stat -c %s "$STAGE/$APK_NAME") sha256=$APK_SHA"
	echo "gradle_segundos=$ELAPSED"
} >"$STAGE/build-info.txt" || fail 7 "build-info.txt"
printf 'RESULTADO=SUCESSO\napk=%s\nsha256=%s\n' "$APK_NAME" "$APK_SHA" >"$STAGE/RESULTADO.txt" || fail 7 "RESULTADO.txt"
(cd "$STAGE" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum --) >"$RUN/SHA256SUMS" \
	|| fail 7 "SHA256SUMS"
mv -- "$RUN/SHA256SUMS" "$STAGE/SHA256SUMS" || fail 7 "SHA256SUMS no staging"
(cd "$STAGE" && sha256sum --quiet -c SHA256SUMS) || fail 7 "SHA256SUMS não confere no staging"
[ -e "$OUT" ] && fail 2 "a saída passou a existir durante a compilação: $OUT"
mv -T "$STAGE" "$OUT" || fail 7 "publicação em $OUT"
PUBLISHED=1
# Conferência depois de publicar: se falhar, a saída (criada por esta execução)
# deixa de ser um sucesso — APK e somas removidos e RESULTADO=FALHA; se nem isso
# for possível, ela é renomeada para *.INVALIDO-*; em último caso, apagada.
if ! (cd "$OUT" && sha256sum --quiet -c SHA256SUMS) >/dev/null 2>&1; then
	echo "[$TAG] FALHA: SHA256SUMS não confere após publicar em $OUT"
	if rm -f -- "$OUT/$APK_NAME" "$OUT/$APK_NAME.sha256" "$OUT/SHA256SUMS" \
		&& printf 'RESULTADO=FALHA\ncodigo=7\nmotivo=SHA256SUMS não conferiu depois da publicação\napk=removido\n' >"$OUT/RESULTADO.txt"; then
		echo "[$TAG] saída invalidada: APK removido e RESULTADO=FALHA em $OUT"
	elif mv -T "$OUT" "$OUT.INVALIDO-$STAMP-$$" 2>/dev/null; then
		echo "[$TAG] saída invalidada: renomeada para $OUT.INVALIDO-$STAMP-$$"
	else
		rm -rf -- "$OUT"; echo "[$TAG] saída invalidada: $OUT apagada"
	fi
	echo "[$TAG] RESULTADO: FALHA (código 7)"; exit 7
fi
echo "[$TAG] APK: $OUT/$APK_NAME"
echo "[$TAG] SHA-256: $APK_SHA"
echo "[$TAG] fonte: commit $COMMIT (árvore $TREE), manifesto $SRC_DIGEST"
echo "[$TAG] conjunto publicado e conferido (SHA256SUMS): $OUT"
echo "[$TAG] RESULTADO: SUCESSO"
