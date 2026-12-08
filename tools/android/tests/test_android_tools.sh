#!/usr/bin/env bash
# TEC-001 — testes das ferramentas Android (tools/android/*.sh).
#
# Parte 1 (sempre): dependências SIMULADAS num diretório temporário, sem rede e
#   sem SDK real — dependências ausentes, versões erradas, configuração
#   inválida (preset e projeto), falhas de compilação, tempo esgotado, APK
#   inexistente/inválido, downloads corrompidos, uso incorreto. Rodada 2:
#   integridade antes da execução (C01), caminhos, staging, publicação e
#   proveniência (C02, num repositório Git de teste com verificador simulado)
#   e adb simulado com logcat indisponível, falhas de comando, tempo esgotado,
#   processo antigo, outro app com erro fatal e processo que morre (C03).
# Parte 2 (F1000_ANDROID_INTEGRATION=1): SDK, JDK e Godot reais —
#   APK real conforme (F1000_TEST_APK), template oficial (minSdk 24, quatro
#   ABIs) recusado, APK com catálogo adulterado e APK com ABI extra recusados,
#   wrapper real do Gradle recusando distributionSha256Sum errado.
#
# Uso: tools/android/tests/test_android_tools.sh
# Saída: 0 = todos aprovados; 1 = alguma falha. Não altera o repositório.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOLS="$(cd "$HERE/.." && pwd)"
REPO="$(cd "$TOOLS/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PASS=0
FAIL=0
CASES=0

# ------------------------------------------------------------------ asserções
check() {  # descrição condição...
	local desc="$1"; shift
	if "$@"; then PASS=$((PASS + 1)); else FAIL=$((FAIL + 1)); echo "[android-tests]   FALHOU: $desc"; fi
}
# shellcheck disable=SC2329  # invocadas indiretamente por check
has() { grep -qF -- "$2" "$1"; }
# shellcheck disable=SC2329
hasnt() { ! grep -qF -- "$2" "$1"; }
# shellcheck disable=SC2329
eq() { [ "$1" = "$2" ]; }
begin() { CASES=$((CASES + 1)); echo "[android-tests] caso: $1"; }

# run SAÍDA COMANDO... — executa isolado do ambiente real; código em $RC.
# Os checksums fixados são trocados pelos das entradas simuladas (calculados em
# fake_pins), de modo que adulterar uma entrada depois é detectado.
run() {
	local out="$1"; shift
	env -i HOME="$FAKE_HOME" PATH="$FAKEBIN:$PATH" LANG=C.UTF-8 \
		GODOT="${T_GODOT:-$FAKE/godot}" JAVA_HOME="${T_JAVA_HOME-$FAKE/jdk}" \
		ANDROID_SDK_ROOT="${T_SDK:-$FAKE/sdk}" GODOT_EXPORT_TEMPLATES="${T_TPL:-$FAKE/templates}" \
		ANDROID_WORK="${T_WORK:-$FAKE/work}" F1000_PRESETS_FILE="${T_PRESETS:-$REPO/export_presets.cfg}" \
		F1000_PROJECT_FILE="${T_PROJECT:-$REPO/project.godot}" F1000_BUILD_TIMEOUT="${T_TIMEOUT:-60}" \
		FAKE_LOG="$FAKE/calls.log" FAKE_GODOT_MODE="${T_MODE:-ok}" FAKE_GODOT_VERSION="${T_GV:-4.7.2.stable.fake}" \
		FAKE_JAVA_VERSION="${T_JV-17.0.9}" ADB="${T_ADB:-}" FAKE_ADB_MODE="${T_ADB_MODE:-ok}" \
		F1000_GRADLE_WRAPPER_JAR_SHA256="${T_JAR_SHA-$FAKE_JAR_SHA}" F1000_GRADLE_DIST_SHA256="$FAKE_DIST_SHA" \
		F1000_GODOT_BIN_SHA256="$PIN_GODOT" F1000_TPL_SOURCE_SHA256="$PIN_SRC" F1000_TPL_DEBUG_SHA256="$PIN_DBG" \
		F1000_TPL_RELEASE_SHA256="$PIN_REL" F1000_TPL_VERSION_SHA256="$PIN_VER" \
		GRADLE_USER_HOME="${T_GUH:-${T_WORK:-$FAKE/work}/gradle}" F1000_ADB_TIMEOUT="${T_ADBT:-10}" F1000_ADB_INSTALL_TIMEOUT="${T_ADBIT:-20}" \
		FAKE_CP_FAIL="${T_CP_FAIL:-}" FAKE_CP_CORRUPT="${T_CP_CORRUPT:-}" FAKE_SHA_FAIL="${T_SHA_FAIL:-}" \
		FAKE_TOUCH="${T_TOUCH:-}" FAKE_VERIFY_MODE="${T_VERIFY:-ok}" FAKE_ADB_STATE="$FAKE/adbstate" \
		FAKE_DEV_APK="$TMP/dev.apk" FAKE_SED_FAIL="${T_SED_FAIL:-}" FAKE_SHA_CWD_FAIL="${T_SHA_CWD_FAIL:-}" \
		FAKE_DOCTOR_SECRET="${T_DOCTOR_SECRET:-}" F1000_BUILD_PROFILE="${T_PROFILE:-}" \
		"$@" >"$out" 2>&1
	RC=$?
}
fake_pins() {  # checksums "fixados" = os das entradas simuladas neste momento
	PIN_GODOT="$(sha256sum "$FAKE/godot" | cut -d' ' -f1)"
	PIN_SRC="$(sha256sum "$FAKE/templates/android_source.zip" | cut -d' ' -f1)"
	PIN_DBG="$(sha256sum "$FAKE/templates/android_debug.apk" | cut -d' ' -f1)"
	PIN_REL="$(sha256sum "$FAKE/templates/android_release.apk" | cut -d' ' -f1)"
	PIN_VER="$(sha256sum "$FAKE/templates/version.txt" | cut -d' ' -f1)"
}

# ------------------------------------------------------------------ ambiente simulado
make_fake() {  # cria $FAKE com Godot, JDK, SDK e templates simulados
	FAKE="$TMP/fake"
	FAKE_HOME="$TMP/home"
	rm -rf "$FAKE" "$FAKE_HOME"
	mkdir -p "$FAKE/jdk/bin" "$FAKE/templates" "$FAKE/work" "$FAKE_HOME"
	# Godot simulado: na exportação lê o gradle-wrapper.properties da cópia e
	# imita o wrapper (baixa da distributionUrl e confere distributionSha256Sum).
	cat >"$FAKE/godot" <<'EOF'
#!/usr/bin/env bash
echo "godot $*" >>"$FAKE_LOG"
case " $* " in *" --version "*) echo "$FAKE_GODOT_VERSION"; exit 0 ;; esac
case " $* " in *" --import "*) exit 0 ;; esac
case " $* " in *" --export-debug "*)
	out="${*: -1}"; p=""; prev=""
	for a in "$@"; do [ "$prev" = --path ] && p="$a"; prev="$a"; done
	echo "tpl .build_version=$(cat "$p/android/.build_version" 2>/dev/null) gdignore=$([ -e "$p/android/build/.gdignore" ] && echo sim)" >>"$FAKE_LOG"
	echo "meta=$(cat "$p/preview/tec002_dev006/diagnostics/build_meta.json" 2>/dev/null)" >>"$FAKE_LOG"
	wp="$p/android/build/gradle/wrapper/gradle-wrapper.properties"
	url="$(sed -n 's/^distributionUrl=//p' "$wp" | sed 's/\\:/:/g')"
	want="$(sed -n 's/^distributionSha256Sum=//p' "$wp")"
	case "$FAKE_GODOT_MODE" in
		netdist) echo "Downloading https://services.gradle.org/distributions/gradle-8.11.1-bin.zip" ;;
		nodl) ;;
		*)	f="${url#file:}"
			[ "$FAKE_GODOT_MODE" = tamper ] && printf 'x' >>"$f"
			echo "Downloading $url"
			[ "$(sha256sum "$f" | cut -d' ' -f1)" = "$want" ] || { echo "Exception: Verification of Gradle distribution failed!"; echo "BUILD FAILED in 1s"; exit 1; } ;;
	esac
	[ -n "${FAKE_TOUCH:-}" ] && echo alterado >>"$FAKE_TOUCH"
	echo "Picked up JAVA_TOOL_OPTIONS: -Dhttps.proxyHost=127.0.0.1 -Dhttps.proxyPassword=segredo-simulado"
	case "$FAKE_GODOT_MODE" in
		ok|netdist|nodl) echo "BUILD SUCCESSFUL in 1s"; echo "Successfully completed Android gradle build."; printf 'apk-simulado' >"$out" ;;
		fail) echo "BUILD FAILED in 1s"; echo "ERROR: Project export failed."; exit 1 ;;
		nobuild) echo "export terminou sem Gradle" ;;
		noapk) echo "BUILD SUCCESSFUL in 1s"; echo "Successfully completed Android gradle build." ;;
		sleep) sleep 30 ;;
	esac
	exit 0 ;;
esac
exit 0
EOF
	cat >"$FAKE/jdk/bin/java" <<'EOF'
#!/usr/bin/env bash
echo "openjdk version \"$FAKE_JAVA_VERSION\" 2026-01-01" >&2
EOF
	cat >"$FAKE/jdk/bin/keytool" <<'EOF'
#!/usr/bin/env bash
echo "keytool $*" >>"$FAKE_LOG"
while [ $# -gt 0 ]; do [ "$1" = "-keystore" ] && printf 'ks' >"$2"; shift; done
EOF
	local S="$FAKE/sdk"
	mkdir -p "$S/cmdline-tools/latest/bin" "$S/platform-tools" "$S/build-tools/36.1.0" "$S/platforms/android-36" "$S/licenses"
	for b in cmdline-tools/latest/bin/sdkmanager platform-tools/adb build-tools/36.1.0/aapt2 \
			build-tools/36.1.0/apksigner build-tools/36.1.0/zipalign; do
		# shellcheck disable=SC2016  # o script simulado expande $* e $FAKE_LOG ao rodar
		printf '#!/usr/bin/env bash\necho "%s $*" >>"$FAKE_LOG"\nexit 1\n' "$(basename "$b")" >"$S/$b"
	done
	printf 'jar' >"$S/platforms/android-36/android.jar"
	printf 'lic' >"$S/licenses/android-sdk-license"
	chmod +x "$FAKE/godot" "$FAKE/jdk/bin/"* "$S"/cmdline-tools/latest/bin/* "$S"/platform-tools/* "$S"/build-tools/36.1.0/*
	make_templates "$FAKE/templates" "36.1.0"
	mkdir -p "$FAKE/work/downloads"
	printf 'dist' >"$FAKE/work/downloads/gradle-8.11.1-bin.zip"
	fake_pins
	: >"$FAKE/calls.log"
}

# Utilitários simulados à frente do PATH: curl nunca acessa a rede (grava um
# arquivo corrompido); cp e sha256sum falham ou adulteram sob demanda
# (FAKE_CP_FAIL, FAKE_CP_CORRUPT, FAKE_SHA_FAIL: trecho do caminho de destino).
make_fakebin() {
	FAKEBIN="$TMP/fakebin"
	mkdir -p "$FAKEBIN"
	cat >"$FAKEBIN/curl" <<'EOF'
#!/usr/bin/env bash
echo "curl $*" >>"$FAKE_LOG"
while [ $# -gt 0 ]; do [ "$1" = -o ] && printf 'corrompido' >"$2"; shift; done
exit 0
EOF
	cat >"$FAKEBIN/cp" <<EOF
#!/usr/bin/env bash
dst="\${*: -1}"
if [ -n "\${FAKE_CP_FAIL:-}" ]; then case "\$dst" in *"\$FAKE_CP_FAIL"*) echo "cp simulado: falha em \$dst" >&2; exit 1 ;; esac; fi
"$(command -v cp)" "\$@" || exit \$?
if [ -n "\${FAKE_CP_CORRUPT:-}" ]; then case "\$dst" in *"\$FAKE_CP_CORRUPT"*) printf 'x' >>"\$dst" ;; esac; fi
exit 0
EOF
	cat >"$FAKEBIN/sha256sum" <<EOF
#!/usr/bin/env bash
if [ -n "\${FAKE_SHA_FAIL:-}" ]; then
	for a in "\$@"; do case "\$a" in *"\$FAKE_SHA_FAIL"*) echo "0000000000000000000000000000000000000000000000000000000000000000  \$a"; exit 0 ;; esac; done
fi
if [ -n "\${FAKE_SHA_CWD_FAIL:-}" ] && [ "\$PWD" = "\$FAKE_SHA_CWD_FAIL" ]; then
	for a in "\$@"; do [ "\$a" = -c ] && { echo "sha256sum simulado: FAILED"; exit 1; }; done
fi
exec "$(command -v sha256sum)" "\$@"
EOF
	cat >"$FAKEBIN/sed" <<EOF
#!/usr/bin/env bash
if [ -n "\${FAKE_SED_FAIL:-}" ]; then for a in "\$@"; do [ "\$a" = -i ] && { echo "sed simulado: falha" >&2; exit 1; }; done; fi
exec "$(command -v sed)" "\$@"
EOF
	chmod +x "$FAKEBIN"/*
}

make_templates() {  # DIR BUILD_TOOLS
	local d="$1" src="$TMP/tplsrc"
	rm -rf "$src"; mkdir -p "$src/gradle/wrapper"
	cat >"$src/config.gradle" <<EOF
ext.versions = [
    androidGradlePlugin: '8.6.1',
    compileSdk         : 36,
    targetSdk          : 36,
    buildTools         : '$2',
    javaVersion        : JavaVersion.VERSION_17,
    ndkVersion         : '29.0.14206865',
]
EOF
	echo 'distributionUrl=https\://services.gradle.org/distributions/gradle-8.11.1-bin.zip' >"$src/gradle/wrapper/gradle-wrapper.properties"
	printf 'jar-simulado' >"$src/gradle/wrapper/gradle-wrapper.jar"
	rm -f "$d/android_source.zip"
	(cd "$src" && zip -qr "$d/android_source.zip" .)
	printf '4.7.2.stable\n' >"$d/version.txt"
	printf 'apk' >"$d/android_debug.apk"
	printf 'apk' >"$d/android_release.apk"
}

# Cópia de export_presets.cfg/project.godot com uma substituição.
mutate() {  # ORIGEM DESTINO ANTIGO NOVO
	python3 -c 'import sys; s=open(sys.argv[1],encoding="utf-8").read(); assert sys.argv[3] in s, sys.argv[3]; open(sys.argv[2],"w",encoding="utf-8").write(s.replace(sys.argv[3],sys.argv[4],1))' "$1" "$2" "$3" "$4"
}

# ================================================================== PARTE 1
FAKE_JAR_SHA="$(printf 'jar-simulado' | sha256sum | cut -d' ' -f1)"
FAKE_DIST_SHA="$(printf 'dist' | sha256sum | cut -d' ' -f1)"
make_fakebin
make_fake
D="$TOOLS/android_doctor.sh"
B="$TOOLS/build_android_apk.sh"
V="$TOOLS/verify_android_apk.sh"
SU="$TOOLS/android_setup.sh"

begin "doctor: ambiente simulado completo"
run "$TMP/o" "$D" --no-network
check "saída 0" eq "$RC" 0
check "PRONTO" has "$TMP/o" "RESULTADO: PRONTO"
check "AVISO do NDK ausente" has "$TMP/o" "AVISO    sdk ndk"
check "rede não verificada" has "$TMP/o" "não verificada (--no-network)"

begin "doctor: dependências ausentes"
T_GODOT="$TMP/nao/godot" T_JAVA_HOME="" T_SDK="$TMP/nao/sdk" T_TPL="$TMP/nao/tpl" run "$TMP/o" "$D" --no-network
check "saída 1" eq "$RC" 1
for item in "FALTA    godot" "FALTA    templates version.txt" "FALTA    template android_source.zip" \
		"FALTA    jdk: JAVA_HOME não definido" "FALTA    android sdk" "FALTA    sdk build-tools 36.1.0 aapt2" \
		"FALTA    sdk platform android-36" "FALTA    sdk licença" "FALTA    sdk platform-tools adb"; do
	check "relata '$item'" has "$TMP/o" "$item"
done
check "INCOMPLETO" has "$TMP/o" "RESULTADO: INCOMPLETO"

begin "doctor: versões erradas (Godot 4.6, JDK 11, template com build-tools 35)"
make_templates "$FAKE/templates" "35.0.1"
T_GV="4.6.1.stable" T_JV="11.0.2" run "$TMP/o" "$D" --no-network
check "saída 1" eq "$RC" 1
check "godot versão" has "$TMP/o" 'FALTA    godot: versão "4.6.1.stable"'
check "jdk 11" has "$TMP/o" 'FALTA    jdk versão: "11"'
check "template divergente" has "$TMP/o" "FALTA    template config.gradle: não contém \"buildTools         : '36.1.0'\""
make_templates "$FAKE/templates" "36.1.0"
fake_pins

begin "doctor: gradle-wrapper.jar do template diferente do oficial"
T_JAR_SHA="$(printf 'outro' | sha256sum | cut -d' ' -f1)" run "$TMP/o" "$D" --no-network
check "saída 1" eq "$RC" 1
check "wrapper relatado" has "$TMP/o" "FALTA    template gradle-wrapper.jar"

begin "doctor: JDK 21 é aviso, não falta"
T_JV="21.0.1" run "$TMP/o" "$D" --no-network
check "saída 0" eq "$RC" 0
check "AVISO jdk" has "$TMP/o" "AVISO    jdk versão: 21"

begin "doctor: JDK com versão ilegível e binário não executável"
chmod -x "$FAKE/sdk/build-tools/36.1.0/apksigner"
T_JV="" run "$TMP/o" "$D" --no-network
check "saída 1" eq "$RC" 1
check "apksigner não executável" has "$TMP/o" "FALTA    sdk build-tools 36.1.0 apksigner"
check "versão vazia" has "$TMP/o" 'FALTA    jdk versão: ""'
chmod +x "$FAKE/sdk/build-tools/36.1.0/apksigner"

begin "doctor: configuração inválida do preset e do projeto"
P="$REPO/export_presets.cfg"
J="$REPO/project.godot"
while IFS='|' read -r old new item; do
	mutate "$P" "$TMP/presets.cfg" "$old" "$new"
	T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$D" --no-network --quiet
	check "preset ($item): saída 1" eq "$RC" 1
	check "preset ($item): relatado" has "$TMP/o" "FALTA    config $item"
done <<'EOF'
gradle_build/min_sdk="29"|gradle_build/min_sdk="24"|gradle_build/min_sdk
gradle_build/use_gradle_build=true|gradle_build/use_gradle_build=false|gradle_build/use_gradle_build
architectures/x86_64=false|architectures/x86_64=true|architectures/x86_64
package/unique_name="dev.formula1000.bootstrap"|package/unique_name="com.example.outro"|package/unique_name
permissions/internet=false|permissions/internet=true|permissions/internet
EOF
mutate "$P" "$TMP/presets.cfg" 'name="Android Debug (Gradle, API 29)"' 'name="Android Release"'
T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$D" --no-network --quiet
check "preset ausente" has "$TMP/o" "ausente ou duplicado"
mutate "$P" "$TMP/presets.cfg" 'name="Android Debug (template, teste rapido)"' 'name="Android Debug (Gradle, API 29)"'
T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$D" --no-network --quiet
check "preset duplicado" has "$TMP/o" "ausente ou duplicado"
T_PRESETS="$TMP/nao.cfg" run "$TMP/o" "$D" --no-network --quiet
check "presets inexistente" has "$TMP/o" "arquivo inexistente"
mutate "$J" "$TMP/project.godot" 'renderer/rendering_method.mobile="gl_compatibility"' 'renderer/rendering_method.mobile="mobile"'
T_PROJECT="$TMP/project.godot" run "$TMP/o" "$D" --no-network --quiet
check "renderizador mobile recusado" has "$TMP/o" "FALTA    config renderer/rendering_method.mobile"
mutate "$J" "$TMP/project.godot" 'window/handheld/orientation=0' 'window/handheld/orientation=1'
T_PROJECT="$TMP/project.godot" run "$TMP/o" "$D" --no-network --quiet
check "orientação retrato recusada" has "$TMP/o" "FALTA    config window/handheld/orientation"

# ------------------------------------------------------------------ perfil experimental (TEC-002)
begin "perfil tec002-preview: preset e projeto reais conformes"
T_PROFILE=tec002-preview run "$TMP/o" "$D" --no-network
check "saída 0" eq "$RC" 0
check "PRONTO" has "$TMP/o" "RESULTADO: PRONTO"
check "pacote distinto" has "$TMP/o" "OK       config package/unique_name: dev.formula1000.tec002preview"
check "feature exigida" has "$TMP/o" "OK       config custom_features: tec002_preview"
check "cena da prévia só sob a feature" has "$TMP/o" "OK       config run/main_scene.tec002_preview: res://preview/tec002_dev006/preview_main.tscn"
check "cena principal da main preservada" has "$TMP/o" "OK       config run/main_scene: res://ui/boot/boot.tscn"

begin "perfil: valor desconhecido é recusado antes de qualquer verificação"
for prof in tec002 TEC002-PREVIEW "tec002-preview " release; do
	T_PROFILE="$prof" run "$TMP/o" "$D" --no-network
	check "\"$prof\": saída 2" eq "$RC" 2
	check "\"$prof\": relatado" has "$TMP/o" "FALHA perfil"
	check "\"$prof\": nenhum diagnóstico executado" hasnt "$TMP/o" "RESULTADO:"
done
T_PROFILE=xyz run "$TMP/o" "$V" "$TMP/inexistente.apk"
check "verificador: perfil desconhecido, saída 2" eq "$RC" 2

begin "perfil tec002-preview: preset e projeto adulterados são recusados"
# Substituição a partir de [preset.2] (preset experimental) ou no projeto.
mutate_p2() {  # DESTINO ANTIGO NOVO
	python3 -c 'import sys; s=open(sys.argv[1],encoding="utf-8").read(); i=s.index("[preset.2]"); h,t=s[:i],s[i:]; assert sys.argv[3] in t, sys.argv[3]; open(sys.argv[2],"w",encoding="utf-8").write(h+t.replace(sys.argv[3],sys.argv[4],1))' "$P" "$1" "$2" "$3"
}
while IFS='|' read -r file old new item; do
	if [ "$file" = P ]; then
		mutate_p2 "$TMP/presets.cfg" "$old" "$new"
		T_PROFILE=tec002-preview T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$D" --no-network --quiet
	else
		mutate "$J" "$TMP/project.godot" "$old" "$new"
		T_PROFILE=tec002-preview T_PROJECT="$TMP/project.godot" run "$TMP/o" "$D" --no-network --quiet
	fi
	check "$item: saída 1" eq "$RC" 1
	check "$item: relatado" has "$TMP/o" "FALTA    config ${item%% *}"
done <<'EOF2'
P|custom_features="tec002_preview"|custom_features=""|custom_features (sem feature)
P|package/unique_name="dev.formula1000.tec002preview"|package/unique_name="dev.formula1000.bootstrap"|package/unique_name (pacote do bootstrap)
P|permissions/internet=false|permissions/internet=true|permissions/internet (permissão)
P|gradle_build/min_sdk="29"|gradle_build/min_sdk="24"|gradle_build/min_sdk (API reduzida)
P|architectures/x86_64=false|architectures/x86_64=true|architectures/x86_64 (ABI extra)
J|run/main_scene.tec002_preview="res://preview/tec002_dev006/preview_main.tscn"|run/main_scene.tec002_previewx="res://preview/tec002_dev006/preview_main.tscn"|run/main_scene.tec002_preview (override ausente)
J|run/main_scene="res://ui/boot/boot.tscn"|run/main_scene="res://preview/tec002_dev006/preview_main.tscn"|run/main_scene (prévia como cena incondicional)
EOF2
mutate "$P" "$TMP/presets.cfg" 'name="Android Debug TEC-002 (prévia DEV-006)"' 'name="Android Debug TEC-002"'
T_PROFILE=tec002-preview T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$D" --no-network --quiet
check "preset experimental ausente" has "$TMP/o" "ausente ou duplicado"

begin "perfil bootstrap (padrão): feature experimental no preset oficial é recusada"
mutate "$P" "$TMP/presets.cfg" 'custom_features=""' 'custom_features="tec002_preview"'
T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$D" --no-network --quiet
check "saída 1" eq "$RC" 1
check "relatado" has "$TMP/o" "FALTA    config custom_features"
T_PROFILE=bootstrap run "$TMP/o" "$D" --no-network --quiet
check "bootstrap explícito: real conforme" eq "$RC" 0

begin "doctor: argumento inválido"
run "$TMP/o" "$D" --xyz
check "saída 2" eq "$RC" 2

# ------------------------------------------------------------------ build (C01, C02)
# Repositório Git de teste: cópia das ferramentas com verify_android_apk.sh
# simulado (FAKE_VERIFY_MODE), para exercitar staging, publicação e proveniência
# sem SDK. O repositório real nunca é usado como saída.
RB_ROOT="$TMP/repo"
mkdir -p "$RB_ROOT/tools"
cp -r "$TOOLS" "$RB_ROOT/tools/android"
rm -rf "$RB_ROOT/tools/android/tests"
cp "$REPO/export_presets.cfg" "$REPO/project.godot" "$RB_ROOT/"
printf 'fonte de teste\n' >"$RB_ROOT/LEIAME.txt"
cat >"$RB_ROOT/tools/android/verify_android_apk.sh" <<'EOV'
#!/usr/bin/env bash
echo "verify $*" >>"$FAKE_LOG"
s="$(sha256sum "$1" | cut -d' ' -f1)"
echo "Picked up _JAVA_OPTIONS: -Dhttps.proxyPassword=segredo-verificador"
case "${FAKE_VERIFY_MODE:-ok}" in
	ok) echo "[android-apk] OK       sha256: $s"; echo "[android-apk] RESULTADO: CONFORME" ;;
	fail) echo "[android-apk] FALHA    minSdk: \"24\""; echo "[android-apk] RESULTADO: NAO CONFORME (1 falha(s))"; exit 1 ;;
	noline) echo "[android-apk] OK       sha256: $s" ;;
	wrongsha) echo "[android-apk] OK       sha256: 1111"; echo "[android-apk] RESULTADO: CONFORME" ;;
esac
exit 0
EOV
chmod +x "$RB_ROOT/tools/android/verify_android_apk.sh"
# Diagnóstico com uma linha de opções da JVM (segredo simulado) antes do real.
mv "$RB_ROOT/tools/android/android_doctor.sh" "$RB_ROOT/tools/android/android_doctor.real.sh"
cat >"$RB_ROOT/tools/android/android_doctor.sh" <<'EOD'
#!/usr/bin/env bash
[ -n "${FAKE_DOCTOR_SECRET:-}" ] && echo "Picked up JAVA_TOOL_OPTIONS: -Dhttps.proxyPassword=$FAKE_DOCTOR_SECRET"
exec "$(dirname "$0")/android_doctor.real.sh" "$@"
EOD
chmod +x "$RB_ROOT/tools/android/android_doctor.sh"
git -C "$RB_ROOT" init -q
git -C "$RB_ROOT" add -A
git -C "$RB_ROOT" -c user.name=teste -c user.email=teste@exemplo.invalid commit -qm "fonte de teste"
RB_HEAD="$(git -C "$RB_ROOT" rev-parse HEAD)"
RB="$RB_ROOT/tools/android/build_android_apk.sh"
OUTS="$TMP/outs"
mkdir -p "$OUTS"
# Nada de staging, diretório de execução ou APK fora do lugar depois de cada caso.
# shellcheck disable=SC2329
noleft() { ! compgen -G "$OUTS/.f1000-staging.*" >/dev/null && ! compgen -G "$FAKE/work/run.*" >/dev/null; }
# shellcheck disable=SC2329
noapk() { [ -z "$(find "$1" -name '*.apk' 2>/dev/null)" ]; }
# shellcheck disable=SC2329
noimport() { hasnt "$FAKE/calls.log" "--import"; }
failcase() {  # código pasta — falha publicada só com logs e RESULTADO FALHA
	check "saída $1" eq "$RC" "$1" || [ -z "${F1000_TEST_DEBUG:-}" ] || cat "$TMP/o"
	check "RESULTADO FALHA publicado" has "$OUTS/$2/RESULTADO.txt" "RESULTADO=FALHA"
	check "nenhum APK publicado" noapk "$OUTS/$2"
	check "sem restos de staging/execução" noleft
}

begin "build: sucesso simulado — staging, conjunto conferido, proveniência e wrapper local (C01, C02)"
: >"$FAKE/calls.log"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/ok"
check "saída 0" eq "$RC" 0
check "SUCESSO" has "$TMP/o" "RESULTADO: SUCESSO"
check "perfil bootstrap sem metadados da prévia (C03)" grep -qx "meta=" "$FAKE/calls.log"
for f in formula1000-dev-debug-gradle.apk formula1000-dev-debug-gradle.apk.sha256 build-info.txt SHA256SUMS RESULTADO.txt \
		source-manifest.sha256 logs/02-integrity.log logs/04-export-gradle.log logs/05-verify.log; do
	check "publicado: $f" test -s "$OUTS/ok/$f"
done
# shellcheck disable=SC2329
sumsok() { (cd "$1" && sha256sum --quiet -c "$2"); }
check "SHA256SUMS confere" sumsok "$OUTS/ok" SHA256SUMS
check ".sha256 confere" sumsok "$OUTS/ok" formula1000-dev-debug-gradle.apk.sha256
check "build-info: commit da fonte" has "$OUTS/ok/build-info.txt" "commit=$RB_HEAD"
check "build-info: árvore limpa" has "$OUTS/ok/build-info.txt" "arvore=limpa"
check "build-info: checksums sobrescritos declarados" has "$OUTS/ok/build-info.txt" "checksums_sobrescritos=F1000_GRADLE_DIST_SHA256"
check "manifesto cobre a fonte" has "$OUTS/ok/source-manifest.sha256" "./LEIAME.txt"
check "Godot sem --install-android-build-template" hasnt "$FAKE/calls.log" "--install-android-build-template"
check "template instalado pelo script (.build_version, .gdignore)" has "$FAKE/calls.log" "tpl .build_version=4.7.2.stable gdignore=sim"
check "wrapper usado: sha fixado" has "$OUTS/ok/logs/02-gradle-wrapper.properties.usado" "distributionSha256Sum=$FAKE_DIST_SHA"
check "wrapper usado: extração na cópia" has "$OUTS/ok/logs/02-gradle-wrapper.properties.usado" "distributionBase=PROJECT"
check "Gradle baixou a cópia conferida" has "$OUTS/ok/logs/04-export-gradle.log" "Downloading file:$FAKE/work/run."
check "integridade antes da execução" has "$OUTS/ok/logs/02-integrity.log" "OK gradle gradle-8.11.1-bin.zip $FAKE_DIST_SHA"
check "editor settings isolados (global intocado)" test ! -e "$FAKE_HOME/.config/godot"
check "opções da JVM redigidas no log publicado" hasnt "$OUTS/ok/logs/04-export-gradle.log" "segredo-simulado"
check "marcador de redação" has "$OUTS/ok/logs/04-export-gradle.log" "Picked up JAVA_TOOL_OPTIONS: [omitido"
check "keystore criado fora do repositório" test -s "$FAKE/work/keystore/debug.keystore"
check "sem restos de staging/execução" noleft

begin "build: perfil tec002-preview — preset, pacote e nome do APK do perfil (TEC-002)"
: >"$FAKE/calls.log"
T_PROFILE=tec002-preview run "$TMP/o" "$RB" --no-network-check --out "$OUTS/prev"
check "saída 0" eq "$RC" 0
check "APK da prévia publicado" test -s "$OUTS/prev/formula1000-tec002-preview-debug.apk"
check "nenhum APK com o nome do bootstrap" test ! -e "$OUTS/prev/formula1000-dev-debug-gradle.apk"
check "SHA256SUMS confere" sumsok "$OUTS/prev" SHA256SUMS
check "build-info: perfil e pacote" has "$OUTS/prev/build-info.txt" "perfil=tec002-preview pacote=dev.formula1000.tec002preview"
check "build-info: preset experimental" has "$OUTS/prev/build-info.txt" "preset=Android Debug TEC-002 (prévia DEV-006)"
check "exportação com o preset experimental" has "$FAKE/calls.log" "--export-debug Android Debug TEC-002 (prévia DEV-006)"
check "metadados da compilação na cópia exportada (C03)" has "$FAKE/calls.log" '"perfil":"tec002-preview","pacote":"dev.formula1000.tec002preview","versao_nome":"0.0.1-tec002.2","versao_codigo":2,"commit":"'
check "metadados com o manifesto da fonte publicado" has "$FAKE/calls.log" "\"fonte_manifesto_sha256\":\"$(sha256sum "$OUTS/prev/source-manifest.sha256" | cut -d' ' -f1)\""
check "metadados fora do repositório" test ! -e "$RB_ROOT/preview/tec002_dev006/diagnostics/build_meta.json"
check "sem restos de staging/execução" noleft
T_PROFILE=tec002 run "$TMP/o" "$RB" --no-network-check --out "$OUTS/prev-x"
check "perfil desconhecido: saída 2" eq "$RC" 2
check "perfil desconhecido: nada criado" test ! -e "$OUTS/prev-x"

begin "build: árvore suja registrada (C02)"
printf 'alteração local\n' >>"$RB_ROOT/LEIAME.txt"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/suja"
check "saída 0" eq "$RC" 0
check "build-info: árvore suja" has "$OUTS/suja/build-info.txt" "arvore=suja"
check "lista de alterações" has "$OUTS/suja/logs/00-arvore-suja.txt" "LEIAME.txt"
git -C "$RB_ROOT" checkout -q -- LEIAME.txt

begin "build: saída já existente é recusada sem tocar nela (C02)"
mkdir -p "$OUTS/existe"; printf 'anterior' >"$OUTS/existe/marca.txt"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/existe"
check "saída 2" eq "$RC" 2
check "conteúdo anterior intacto" eq "$(ls "$OUTS/existe")" "marca.txt"
ln -s "$OUTS/existe" "$OUTS/link-existe"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/link-existe"
check "symlink existente: saída 2" eq "$RC" 2

begin "build: caminhos dentro do repositório recusados antes de qualquer escrita (C02)"
ln -s "$RB_ROOT" "$TMP/atalho-repo"
run "$TMP/o" "$RB" --no-network-check --out "$TMP/atalho-repo/saida-nova"
check "saída por symlink: 3" eq "$RC" 3
check "saída por symlink: nada criado" test ! -e "$RB_ROOT/saida-nova"
run "$TMP/o" "$RB" --no-network-check --out "$RB_ROOT/a/b/inexistente"
check "saída inexistente no repositório: 3" eq "$RC" 3
check "nada criado" test ! -e "$RB_ROOT/a"
T_GUH="$RB_ROOT/nao/existe/gradle" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/guh"
check "GRADLE_USER_HOME inexistente no repositório: 3" eq "$RC" 3
check "GRADLE_USER_HOME não criado" test ! -e "$RB_ROOT/nao"
check "saída não criada" test ! -e "$OUTS/guh"
T_WORK="$TMP/atalho-repo/work" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/w"
check "ANDROID_WORK por symlink: 3" eq "$RC" 3
check "ANDROID_WORK não criado" test ! -e "$RB_ROOT/work"
check "repositório de teste intacto" eq "$(git -C "$RB_ROOT" status --porcelain)" ""
run "$TMP/o" "$B" --out "$REPO/build/tec001-teste"
check "repositório real: saída 3" eq "$RC" 3
check "repositório real: nada criado" test ! -e "$REPO/build/tec001-teste"

begin "build: entradas adulteradas param antes de executar o Godot (C01)"
cp "$FAKE/work/downloads/gradle-8.11.1-bin.zip" "$TMP/dist.bak"
printf 'adulterada' >"$FAKE/work/downloads/gradle-8.11.1-bin.zip"
: >"$FAKE/calls.log"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/dist"
check "distribuição: saída 3" eq "$RC" 3
check "distribuição relatada" has "$TMP/o" "FALTA    integridade gradle gradle-8.11.1-bin.zip"
check "distribuição: Godot não executou o projeto" noimport
cp "$TMP/dist.bak" "$FAKE/work/downloads/gradle-8.11.1-bin.zip"
cp "$FAKE/templates/android_debug.apk" "$TMP/tpl.bak"; printf 'x' >>"$FAKE/templates/android_debug.apk"
: >"$FAKE/calls.log"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/tpl"
check "template: saída 3" eq "$RC" 3
check "template relatado" has "$TMP/o" "FALTA    integridade template android_debug.apk"
check "template: Godot não executou o projeto" noimport
cp "$TMP/tpl.bak" "$FAKE/templates/android_debug.apk"
cp "$FAKE/godot" "$TMP/godot.bak"; printf '# adulterado\n' >>"$FAKE/godot"
: >"$FAKE/calls.log"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/gbin"
check "binário do Godot: saída 3" eq "$RC" 3
check "binário relatado" has "$TMP/o" "FALTA    integridade godot"
check "binário: Godot não executou o projeto" noimport
cp "$TMP/godot.bak" "$FAKE/godot"
mkdir -p "$FAKE/work/gradle/init.d"; printf '// injetado\n' >"$FAKE/work/gradle/init.d/x.gradle"
: >"$FAKE/calls.log"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/init"
check "init.d no GRADLE_USER_HOME: saída 3" eq "$RC" 3
check "init.d relatado" has "$TMP/o" "init.d"
check "init.d: Godot não executou o projeto" noimport
rm -rf "$FAKE/work/gradle/init.d"
printf 'org.gradle.jvmargs=-Dx=1\n' >"$FAKE/work/gradle/gradle.properties"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/gprops"
check "gradle.properties global: saída 3" eq "$RC" 3
rm -f "$FAKE/work/gradle/gradle.properties"
check "sem restos de staging/execução" noleft

begin "build: cópia privada adulterada ou com falha (TOCTOU) para com código 7 antes do Godot (C01)"
for what in "trusted/gradle-8.11.1-bin.zip" "trusted/godot" "trusted/templates/android_source.zip"; do
	: >"$FAKE/calls.log"
	T_CP_CORRUPT="$what" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/toctou-${what##*/}"
	failcase 7 "toctou-${what##*/}"
	check "$what: SHA-256 da cópia relatado" has "$TMP/o" "SHA-256 da cópia"
	check "$what: Godot não executou o projeto" noimport
done
T_CP_FAIL="trusted/templates/version.txt" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/cpfail"
failcase 7 cpfail
check "falha de cópia relatada" has "$TMP/o" "ERRO cópia template version.txt"

begin "build: wrapper do Gradle — rede, distribuição não usada, adulteração na hora (C01)"
T_MODE=netdist run "$TMP/o" "$RB" --no-network-check --out "$OUTS/net"
failcase 7 net
check "download da rede recusado" has "$TMP/o" "não usou a distribuição conferida"
T_MODE=nodl run "$TMP/o" "$RB" --no-network-check --out "$OUTS/nodl"
failcase 7 nodl
T_MODE=tamper run "$TMP/o" "$RB" --no-network-check --out "$OUTS/tamper"
failcase 4 tamper
check "wrapper recusou a distribuição" has "$OUTS/tamper/logs/04-export-gradle.log" "Verification of Gradle distribution failed"

begin "build: falhas de compilação publicam só logs (C02)"
T_MODE=fail run "$TMP/o" "$RB" --no-network-check --out "$OUTS/fail"
failcase 4 fail
check "código do Godot" has "$TMP/o" "Godot terminou com código 1"
check "log completo publicado" has "$OUTS/fail/logs/04-export-gradle.log" "BUILD FAILED"
T_MODE=fail T_TOUCH="" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/fail-redigido"
check "falha: opções da JVM redigidas no console" hasnt "$TMP/o" "segredo-simulado"
T_MODE=nobuild run "$TMP/o" "$RB" --no-network-check --out "$OUTS/nobuild"
failcase 4 nobuild
check "sem BUILD SUCCESSFUL" has "$TMP/o" "não registrou BUILD SUCCESSFUL"
T_MODE=noapk run "$TMP/o" "$RB" --no-network-check --out "$OUTS/noapkout"
failcase 4 noapkout
check "nenhum APK gerado" has "$TMP/o" "nenhum APK gerado"
T_MODE=sleep T_TIMEOUT=2 run "$TMP/o" "$RB" --no-network-check --out "$OUTS/sleep"
failcase 4 sleep
check "limite relatado" has "$TMP/o" "excedeu 2s"

begin "build: verificador, hash e logs com falha nunca publicam APK (C02)"
T_VERIFY=fail run "$TMP/o" "$RB" --no-network-check --out "$OUTS/vfail"
failcase 5 vfail
check "NÃO CONFORME" has "$TMP/o" "NÃO CONFORME"
check "verificação publicada" has "$OUTS/vfail/logs/05-verify.log" "NAO CONFORME"
T_VERIFY=noline run "$TMP/o" "$RB" --no-network-check --out "$OUTS/vnoline"
failcase 5 vnoline
T_VERIFY=wrongsha run "$TMP/o" "$RB" --no-network-check --out "$OUTS/vsha"
failcase 7 vsha
check "SHA verificado ≠ publicado" has "$TMP/o" "difere do SHA-256 verificado"
T_SHA_FAIL=".f1000-staging" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/hash"
failcase 7 hash
check "hash do staging relatado" has "$TMP/o" "staging difere do verificado"
T_CP_FAIL="02-gradle-wrapper.properties.original" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/log"
failcase 7 log
check "falha de log relatada" has "$TMP/o" "registro do wrapper original"
T_TOUCH="$RB_ROOT/LEIAME.txt" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/touch"
failcase 6 touch
check "mudança no repositório relatada" has "$TMP/o" "o repositório mudou durante a compilação"
git -C "$RB_ROOT" checkout -q -- LEIAME.txt

begin "build: ambiente incompleto e preset inválido interrompem antes do Godot"
: >"$FAKE/calls.log"
T_SDK="$TMP/nao/sdk" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/semsdk"
failcase 3 semsdk
check "mensagem" has "$TMP/o" "ambiente incompleto"
check "Godot não exportou" hasnt "$FAKE/calls.log" "--export-debug"
mutate "$REPO/export_presets.cfg" "$TMP/presets.cfg" 'gradle_build/min_sdk="29"' 'gradle_build/min_sdk="24"'
T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/preset"
failcase 3 preset
check "min_sdk relatado" has "$TMP/o" "FALTA    config gradle_build/min_sdk"

begin "rodada 3 — C01: Godot adulterado nunca é executado, nem para diagnóstico"
cp "$FAKE/godot" "$TMP/godot.bak"
printf '#!/usr/bin/env bash\ntouch "%s"\nexec "%s" "$@"\n' "$TMP/EXECUTADO" "$TMP/godot.bak" >"$FAKE/godot"
rm -f "$TMP/EXECUTADO"
run "$TMP/o" "$D" --no-network
check "diagnóstico: saída 1" eq "$RC" 1
check "diagnóstico: binário não executado" test ! -e "$TMP/EXECUTADO"
check "diagnóstico: relatado" has "$TMP/o" "binário NÃO executado"
run "$TMP/o" "$RB" --no-network-check --out "$OUTS/r3-godot"
check "build: saída 3" eq "$RC" 3
check "build: binário não executado" test ! -e "$TMP/EXECUTADO"
cp "$TMP/godot.bak" "$FAKE/godot"
run "$TMP/o" "$D" --no-network
check "Godot conferido: cópia executada, saída 0" eq "$RC" 0
check "Godot conferido: versão lida da cópia" has "$TMP/o" "cópia conferida executada"

begin "rodada 3 — C02: opções da JVM do diagnóstico e do verificador redigidas antes de exibir"
T_DOCTOR_SECRET=segredo-diagnostico T_VERIFY=fail run "$TMP/o" "$RB" --no-network-check --out "$OUTS/r3-seg"
check "saída 5" eq "$RC" 5
check "console sem segredo do diagnóstico" hasnt "$TMP/o" "segredo-diagnostico"
check "console sem segredo do verificador" hasnt "$TMP/o" "segredo-verificador"
check "logs publicados sem segredos" test -z "$(grep -rl 'segredo-' "$OUTS/r3-seg")"
check "marcador no diagnóstico publicado" has "$OUTS/r3-seg/logs/01-doctor.log" "[omitido"
T_DOCTOR_SECRET=segredo-diagnostico run "$TMP/o" "$RB" --no-network-check --out "$OUTS/r3-seg-ok"
check "sucesso: saída 0" eq "$RC" 0
check "sucesso: console sem segredos" hasnt "$TMP/o" "segredo-"
check "sucesso: logs sem segredos" test -z "$(grep -rl 'segredo-' "$OUTS/r3-seg-ok")"

begin "rodada 3 — C02: redação impossível falha fechada (nada exibido nem publicado)"
T_SED_FAIL=1 T_DOCTOR_SECRET=segredo-diagnostico run "$TMP/o" "$RB" --no-network-check --out "$OUTS/r3-sed"
failcase 7 r3-sed
check "console sem segredo" hasnt "$TMP/o" "segredo-"
check "motivo registrado" has "$OUTS/r3-sed/RESULTADO.txt" "redação dos logs falhou"
check "logs descartados" test ! -e "$OUTS/r3-sed/logs"

begin "rodada 3 — C02: SHA256SUMS divergente depois de publicar invalida a saída"
T_SHA_CWD_FAIL="$OUTS/r3-pos" run "$TMP/o" "$RB" --no-network-check --out "$OUTS/r3-pos"
check "saída 7" eq "$RC" 7
check "sem APK" noapk "$OUTS/r3-pos"
check "RESULTADO=FALHA" has "$OUTS/r3-pos/RESULTADO.txt" "RESULTADO=FALHA"
check "nada de SUCESSO" hasnt "$OUTS/r3-pos/RESULTADO.txt" "SUCESSO"
check "sem restos" noleft

begin "build: argumentos"
run "$TMP/o" "$RB" --zzz
check "argumento inválido: saída 2" eq "$RC" 2
run "$TMP/o" "$RB" --out
check "--out sem valor: saída 2" eq "$RC" 2

begin "verify: uso e arquivos inválidos"
run "$TMP/o" "$V"
check "sem argumento: saída 2" eq "$RC" 2
run "$TMP/o" "$V" "$TMP/nao-existe.apk"
check "inexistente: saída 1" eq "$RC" 1
check "inexistente relatado" has "$TMP/o" "FALHA    arquivo: inexistente"
printf 'isto nao e um zip' >"$TMP/falso.apk"
T_SDK="$TMP/nao/sdk" run "$TMP/o" "$V" "$TMP/falso.apk"
check "sem aapt2: saída 1" eq "$RC" 1
check "ferramenta ausente" has "$TMP/o" "FALHA    ferramenta aapt2"
run "$TMP/o" "$V" "$TMP/falso.apk"
check "não-zip: saída 1" eq "$RC" 1
check "não-zip relatado" has "$TMP/o" "FALHA    zip"
run "$TMP/o" "$V" "$TMP/falso.apk" --expect-sha256
check "--expect-sha256 sem valor: saída 2" eq "$RC" 2

begin "setup: licenças não aceitas não instalam nada no SDK"
rm -rf "$TMP/sdk2"; mkdir -p "$TMP/sdk2/cmdline-tools"
cp -r "$FAKE/sdk/cmdline-tools/latest" "$TMP/sdk2/cmdline-tools/"
: >"$FAKE/calls.log"
T_SDK="$TMP/sdk2" run "$TMP/o" "$SU"
check "saída 1" eq "$RC" 1
check "pede aceite explícito" has "$TMP/o" "--accept-android-sdk-licenses"
check "sdkmanager não chamado" hasnt "$FAKE/calls.log" "sdkmanager"
run "$TMP/o" "$SU" --xyz
check "argumento inválido: saída 2" eq "$RC" 2

begin "setup: JDK ausente ou errado"
T_JAVA_HOME="" run "$TMP/o" "$SU" --accept-android-sdk-licenses
check "sem JDK: saída 1" eq "$RC" 1
check "sem JDK relatado" has "$TMP/o" "JAVA_HOME não aponta"
T_JV="11.0.1" run "$TMP/o" "$SU" --accept-android-sdk-licenses
check "JDK 11: saída 1" eq "$RC" 1

begin "setup: download corrompido é recusado e removido"
mkdir -p "$TMP/w2/downloads"
printf 'corrompido' >"$TMP/w2/downloads/Godot_v4.7.2-stable_export_templates.tpz"
T_WORK="$TMP/w2" T_TPL="$TMP/tpl-vazio" run "$TMP/o" "$SU" --templates-only
check "tpz: saída 1" eq "$RC" 1
check "tpz: SHA-512 divergente" has "$TMP/o" "SHA-512 divergente"
check "tpz: arquivo removido" test ! -e "$TMP/w2/downloads/Godot_v4.7.2-stable_export_templates.tpz"
printf 'dist' >"$TMP/w2/downloads/gradle-8.11.1-bin.zip"
printf 'corrompido' >"$TMP/w2/downloads/commandlinetools-linux-13114758_latest.zip"
T_WORK="$TMP/w2" T_SDK="$TMP/sdk-vazio" run "$TMP/o" "$SU" --accept-android-sdk-licenses
check "cmdline-tools: saída 1" eq "$RC" 1
check "cmdline-tools: SHA-256 divergente" has "$TMP/o" "SHA-256 divergente"
check "cmdline-tools: arquivo removido" test ! -e "$TMP/w2/downloads/commandlinetools-linux-13114758_latest.zip"
T_WORK="$REPO/.tec001-work" run "$TMP/o" "$SU" --templates-only
check "ANDROID_WORK no repositório: saída 1" eq "$RC" 1
check "ANDROID_WORK no repositório: nada criado" test ! -e "$REPO/.tec001-work"

begin "setup: distribuição do Gradle baixada corrompida é recusada e removida (C01)"
mkdir -p "$TMP/w3/downloads"
: >"$FAKE/calls.log"
T_WORK="$TMP/w3" run "$TMP/o" "$SU" --accept-android-sdk-licenses
check "saída 1" eq "$RC" 1
check "baixou da URL oficial" has "$FAKE/calls.log" "https://services.gradle.org/distributions/gradle-8.11.1-bin.zip"
check "SHA-256 divergente" has "$TMP/o" "SHA-256 divergente em gradle-8.11.1-bin.zip"
check "arquivo removido" test ! -e "$TMP/w3/downloads/gradle-8.11.1-bin.zip"

begin "setup: template instalado e adulterado não é reinstalado em silêncio (C01)"
cp -r "$FAKE/templates" "$TMP/tpl-adult"; printf 'x' >>"$TMP/tpl-adult/android_release.apk"
T_TPL="$TMP/tpl-adult" run "$TMP/o" "$SU" --templates-only
check "saída 1" eq "$RC" 1
check "nada baixado" hasnt "$FAKE/calls.log" "Godot_v4.7.2-stable_export_templates.tpz"

begin "device: adb ausente, nenhum aparelho, vários aparelhos, adb com falha ou travado (C03)"
DS="$TOOLS/device_smoke_test.sh"
# adb simulado com estado (processo antigo, abertura, contagem de pidof) e
# logcat no formato threadtime. Modos em FAKE_ADB_MODE.
cat >"$FAKE/adb" <<'EOF2'
#!/usr/bin/env bash
m="${FAKE_ADB_MODE:-ok}"; st="$FAKE_ADB_STATE"
echo "adb $*" >>"$FAKE_LOG"
if [ "$1" = devices ]; then
	[ "$m" = adbfail ] && { echo "error: cannot connect to daemon" >&2; exit 1; }
	[ "$m" = hang ] && sleep 20
	echo "List of devices attached"
	[ "$m" = nodevice ] || printf 'SER1\tdevice\n'
	[ "$m" = two ] && printf 'SER2\tdevice\n'
	printf 'SER3\tunauthorized\n'; exit 0
fi
[ "$1" = -s ] && shift 2
L="12-07 10:00:01.000"
case "$*" in
	"shell getprop "*) [ "$m" = noshell ] && { echo "error: device offline" >&2; exit 1; }
		case "$*" in
			*ro.build.version.sdk) [ "$m" = api28 ] && echo 28 || echo 29 ;;
			*ro.product.cpu.abilist) [ "$m" = noarm ] && echo x86_64,x86 || echo arm64-v8a,armeabi-v7a,armeabi ;;
			*ro.build.version.release) echo 10 ;;
			*) echo "simulado" ;;
		esac ;;
	"install -r "*) case "$m" in
			installfail) echo "Failure [INSTALL_FAILED_NO_MATCHING_ABIS]"; exit 1 ;;
			installhang) sleep 20 ;;
			installrc) echo "Performing Streamed Install"; echo "Success"; exit 1 ;;
		esac; echo "Performing Streamed Install"; echo "Success" ;;
	"shell pm path "*) echo "package:/data/app/x/base.apk" ;;
	"shell sha256sum "*) case "$m" in
			nosha) echo "/system/bin/sh: sha256sum: not found"; exit 127 ;;
			shamismatch) echo "0000000000000000000000000000000000000000000000000000000000000000  /data/app/x/base.apk" ;;
			*) echo "$(sha256sum "$FAKE_DEV_APK" | cut -d' ' -f1)  /data/app/x/base.apk" ;;
		esac ;;
	"shell am force-stop "*) [ "$m" = stale ] || rm -f "$st/old" ;;
	"shell date +%s") if [ "$m" = baddate ]; then echo "date: invalid"; else echo 1765101601; fi ;;
	"shell monkey "*) touch "$st/launched"; echo "Events injected: 1" ;;
	"shell pidof "*)
		if [ ! -e "$st/launched" ]; then [ -e "$st/old" ] && { echo 1111; exit 0; }; exit 1; fi
		n=$(( $(cat "$st/n" 2>/dev/null || echo 0) + 1 )); echo "$n" >"$st/n"
		case "$m" in
			crash) exit 1 ;;
			delayed) [ "$n" -le 2 ] && exit 1; echo 4321 ;;
			dies) [ "$n" -le 1 ] && { echo 4321; exit 0; }; exit 1 ;;
			samepid) echo 1111 ;;
			twopids) echo "4321 4400" ;;
			pidfail) [ "$n" -ge 2 ] && { echo "error: closed" >&2; exit 255; }; echo 4321 ;;
			*) echo 4321 ;;
		esac ;;
	"logcat -d -v threadtime -b main,system,crash -T 1765101601.000")
		case "$m" in
			nolog) echo "logcat: Unable to open log device '/dev/log/main'" >&2; exit 1 ;;
			emptylog) exit 0 ;;
			garbage) echo "isto não é logcat"; exit 0 ;;
		esac
		echo "--------- beginning of main"
		echo "12-07 10:00:00.500   800   810 I ActivityManager: Start proc 4321:dev.formula1000.bootstrap/u0a90 for activity"
		if [ "$m" = oldengine ]; then echo "$L  1111  1111 I godot   : Godot Engine v4.7.2.stable.official - https://godotengine.org"
		else echo "$L  4321  4330 I godot   : Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org"; fi
		case "$m" in
			othercrash) echo "$L   999   999 E AndroidRuntime: FATAL EXCEPTION: main"
				echo "$L   999   999 E AndroidRuntime: Process: com.outro.app, PID: 999"
				echo "$L   998   998 F libc    : Fatal signal 11 (SIGSEGV), code 1 in tid 998 (com.outro.jogo)"
				echo "$L   800   900 E ActivityManager: ANR in com.outro.app" ;;
			crash|dies) echo "$L  4321  4321 F libc    : Fatal signal 11 (SIGSEGV), code 1 in tid 4321 (dev.formula1000.bootstrap)"
				echo "$L   800   900 I ActivityManager: Process dev.formula1000.bootstrap (pid 4321) has died: fg TOP" ;;
			anr) echo "$L   800   900 E ActivityManager: ANR in dev.formula1000.bootstrap (dev.formula1000.bootstrap/com.godot.game.GodotApp)" ;;
			javacrash) echo "$L  4321  4321 E AndroidRuntime: FATAL EXCEPTION: main"
				echo "$L  4321  4321 E AndroidRuntime: Process: dev.formula1000.bootstrap, PID: 4321" ;;
		esac ;;
	"exec-out screencap -p") printf 'PNG' ;;
	"uninstall "*) echo Success ;;
	*) echo "adb simulado: comando inesperado: $*" >&2; exit 1 ;;
esac
exit 0
EOF2
chmod +x "$FAKE/adb"
printf 'apk' >"$TMP/dev.apk"
DEVN=0
devrun() {  # modo [args...] — estado limpo; "prerun/stale/samepid" começam com processo antigo
	local mode="$1"; shift
	rm -rf "$FAKE/adbstate"; mkdir -p "$FAKE/adbstate"
	case "$mode" in prerun|stale|samepid) : >"$FAKE/adbstate/old" ;; esac
	: >"$FAKE/calls.log"
	DEVN=$((DEVN + 1))
	DEVOUT="$TMP/dev-$mode-$DEVN"
	T_ADB_MODE="$mode" T_ADB="$FAKE/adb" run "$TMP/o" "$DS" "$TMP/dev.apk" --wait 2 --stable 1 --out "$DEVOUT" "$@"
}

T_ADB="$TMP/nao/adb" run "$TMP/o" "$DS" "$TMP/dev.apk" --out "$TMP/dev-x"
check "adb ausente: saída 3" eq "$RC" 3
devrun nodevice
check "nenhum aparelho: saída 3" eq "$RC" 3
check "aparelho não autorizado ignorado" has "$TMP/o" "nenhum aparelho em estado 'device'"
devrun two
check "dois aparelhos sem --serial: saída 3" eq "$RC" 3
devrun two --serial SER3
check "serial não autorizado: saída 3" eq "$RC" 3
devrun adbfail
check "adb devices com falha: saída 3" eq "$RC" 3
check "código relatado" has "$TMP/o" "adb devices falhou (código 1"
T_ADBT=2 devrun hang
check "adb travado: saída 3" eq "$RC" 3
check "tempo esgotado relatado" has "$TMP/o" "tempo esgotado"
devrun noshell
check "aparelho que não responde: saída 3" eq "$RC" 3
check "getprop relatado" has "$TMP/o" "não respondeu a getprop"
run "$TMP/o" "$DS" "$TMP/dev.apk" --wait abc
check "--wait inválido: saída 2" eq "$RC" 2
run "$TMP/o" "$DS" "$TMP/dev.apk" --stable -1
check "--stable inválido: saída 2" eq "$RC" 2
run "$TMP/o" "$DS" "$TMP/nao.apk"
check "APK inexistente: saída 1" eq "$RC" 1
mkdir -p "$TMP/dev-existe"
T_ADB="$FAKE/adb" run "$TMP/o" "$DS" "$TMP/dev.apk" --out "$TMP/dev-existe"
check "saída já existente: 2" eq "$RC" 2
T_ADB="$FAKE/adb" run "$TMP/o" "$DS" "$TMP/dev.apk" --out "$REPO/build/tec001-aparelho"
check "saída no repositório: 2" eq "$RC" 2
check "nada criado no repositório" test ! -e "$REPO/build/tec001-aparelho"

begin "device: aparelho incompatível e falhas de instalação (fase separada) (C03)"
devrun api28
check "API 28: saída 1" eq "$RC" 1
check "API relatada" has "$TMP/o" 'FALHA    api: "28"'
devrun noarm
check "sem arm64: saída 1" eq "$RC" 1
check "ABI relatada" has "$TMP/o" "FALHA    abi"
devrun installfail
check "instalação recusada: saída 1" eq "$RC" 1
check "motivo da instalação" has "$TMP/o" "INSTALL_FAILED_NO_MATCHING_ABIS"
check "fase de instalação" has "$TMP/o" "RESULTADO: FALHA NA INSTALACAO"
check "não tentou abrir" hasnt "$FAKE/calls.log" "monkey"
devrun installrc
check "adb install com código ≠ 0 apesar de Success: saída 1" eq "$RC" 1
check "código relatado" has "$TMP/o" "FALHA    instalação: código 1"
T_ADBIT=2 devrun installhang
check "instalação travada: saída 1" eq "$RC" 1
check "tempo esgotado na instalação" has "$TMP/o" "código 124 (tempo esgotado)"
devrun shamismatch
check "APK instalado diferente: saída 1" eq "$RC" 1
check "SHA no aparelho relatado" has "$TMP/o" "FALHA    apk instalado"
devrun nosha
check "sha256sum ausente no aparelho: saída 0 com aviso" eq "$RC" 0
check "aviso do SHA" has "$TMP/o" "AVISO    apk instalado: SHA-256 do APK instalado NÃO comprovado"
check "identidade não comprovada separada da abertura" has "$TMP/o" "identidade do APK instalado NÃO comprovada"
check "resultado: identidade não comprovada" has "$DEVOUT/evidencia/resultado.txt" "identidade_apk_instalado=nao_comprovada"

begin "device: abertura — processo novo, antigo, tardio, que morre, logcat inválido (C03)"
devrun crash
check "app não iniciou: saída 1" eq "$RC" 1
check "processo ausente" has "$TMP/o" "FALHA    processo: não apareceu"
check "erro fatal do app" has "$TMP/o" "FALHA    logcat: erro fatal do app"
check "fase de abertura" has "$TMP/o" "RESULTADO: FALHA NA ABERTURA"
devrun dies
check "processo que morre: saída 1" eq "$RC" 1
check "estabilidade relatada" has "$TMP/o" "FALHA    estabilidade"
devrun javacrash
check "FATAL EXCEPTION do app: saída 1" eq "$RC" 1
devrun anr
check "ANR do app: saída 1" eq "$RC" 1
devrun delayed
check "início tardio dentro do prazo: saída 0" eq "$RC" 0
check "espera positiva" has "$TMP/o" "novo processo (pid 4321) em 2s"
devrun stale
check "processo antigo que não encerra: saída 1" eq "$RC" 1
check "processo antigo relatado" has "$TMP/o" "processo antigo (1111) continua"
devrun samepid
check "PID antigo não conta como novo: saída 1" eq "$RC" 1
check "PID antigo relatado" has "$TMP/o" "é o processo antigo"
devrun twopids
check "PID ambíguo: saída 1" eq "$RC" 1
devrun pidfail
check "pidof com falha na estabilidade: saída 1" eq "$RC" 1
devrun oldengine
check "linha do motor de outro processo: saída 1" eq "$RC" 1
check "motor relatado" has "$TMP/o" "FALHA    motor"
devrun nolog
check "logcat indisponível: saída 1" eq "$RC" 1
check "logcat relatado" has "$TMP/o" "adb logcat falhou (código 1)"
devrun emptylog
check "logcat vazio: saída 1" eq "$RC" 1
devrun garbage
check "logcat fora do formato: saída 1" eq "$RC" 1
check "abertura não comprovada" has "$TMP/o" "abertura não comprovada"
devrun baddate
check "relógio inválido: saída 1" eq "$RC" 1

begin "device: outro app com erro fatal não reprova; evidência anonimizada (C03)"
devrun othercrash --serial SER1 --uninstall
check "saída 0" eq "$RC" 0
check "ABERTURA OK" has "$TMP/o" "RESULTADO: ABERTURA OK"
check "logcat-app sem outros apps" hasnt "$DEVOUT/evidencia/logcat-app.txt" "com.outro"
check "logcat-app com o motor" has "$DEVOUT/evidencia/logcat-app.txt" "Godot Engine v4.7.2"
check "global nunca apagado" hasnt "$FAKE/calls.log" "logcat -c"
check "janela por horário do aparelho" has "$FAKE/calls.log" "-T 1765101601.000"
check "app encerrado antes de abrir" has "$FAKE/calls.log" "am force-stop dev.formula1000.bootstrap"
check "desinstalado" has "$FAKE/calls.log" "uninstall dev.formula1000.bootstrap"
check "evidência sem serial" test -z "$(grep -rl SER1 "$DEVOUT/evidencia")"
check "serial só em privado/" has "$DEVOUT/privado/serial.txt" "SER1"

begin "device: abertura simulada bem-sucedida em Android 10, processo anterior encerrado (C03)"
devrun prerun
check "saída 0" eq "$RC" 0
check "Android 10 identificado" has "$TMP/o" "Android 10: mínimo aprovado"
check "processo anterior encerrado" has "$TMP/o" "antigo 1111 encerrado"
check "processo novo" has "$TMP/o" "novo processo (pid 4321)"
check "estabilidade" has "$TMP/o" "OK       estabilidade"
check "motor do processo novo" has "$TMP/o" "iniciado pelo processo 4321"
check "SHA do APK instalado" has "$TMP/o" "OK       apk instalado"
check "registro do aparelho" has "$DEVOUT/evidencia/aparelho.txt" "api=29"
check "aparelho anonimizado" has "$DEVOUT/evidencia/aparelho.txt" "aparelho=aparelho-"
check "resultado registrado" has "$DEVOUT/evidencia/resultado.txt" "resultado=ABERTURA OK"
check "identidade comprovada" has "$DEVOUT/evidencia/resultado.txt" "identidade_apk_instalado=comprovada"
check "captura" test -s "$DEVOUT/evidencia/tela.png"

begin "ferramentas: shellcheck (se disponível) e modo de execução"
for f in "$TOOLS"/*.sh "$HERE"/*.sh; do
	case "$(basename "$f")" in android_common.sh) continue ;; esac
	check "$(basename "$f") executável" test -x "$f"
done
if command -v shellcheck >/dev/null 2>&1; then
	check "shellcheck sem avisos" shellcheck -x "$TOOLS"/*.sh "$HERE"/*.sh
else
	echo "[android-tests]   shellcheck não instalado: verificação estática PULADA"
fi

# ================================================================== PARTE 2
if [ "${F1000_ANDROID_INTEGRATION:-0}" = 1 ]; then
	: "${ANDROID_SDK_ROOT:?defina ANDROID_SDK_ROOT}" "${GODOT:?defina GODOT}"
	BT="$ANDROID_SDK_ROOT/build-tools/36.1.0"
	ireal() { local out="$1"; shift; "$@" >"$out" 2>&1; RC=$?; }

	begin "integração: template oficial android_debug.apk é recusado"
	TPL_APK="${GODOT_EXPORT_TEMPLATES:-$HOME/.local/share/godot/export_templates/4.7.2.stable}/android_debug.apk"
	ireal "$TMP/o" "$V" "$TPL_APK"
	check "saída 1" eq "$RC" 1
	check "minSdk 24" has "$TMP/o" 'FALHA    minSdk: "24"'
	check "quatro ABIs" has "$TMP/o" "FALHA    arquitetura"
	check "pacote genérico" has "$TMP/o" 'FALHA    pacote: "com.godot.game"'
	check "libs 32 bits/x86 sem alinhamento 16 KB (aviso)" has "$TMP/o" "AVISO    páginas 16 KB"

	begin "integração: APK mínimo com permissão INTERNET, retrato e minSdk 24 (aapt2 link)"
	mkdir -p "$TMP/mini"
	cat >"$TMP/mini/AndroidManifest.xml" <<'EOF2'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="dev.formula1000.bootstrap">
  <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="36"/>
  <uses-permission android:name="android.permission.INTERNET"/>
  <application android:label="t"><activity android:name=".A" android:exported="true" android:screenOrientation="portrait"/></application>
</manifest>
EOF2
	"$BT/aapt2" link -I "$ANDROID_SDK_ROOT/platforms/android-36/android.jar" --manifest "$TMP/mini/AndroidManifest.xml" \
		-o "$TMP/mini.apk" >"$TMP/mini/link.log" 2>&1
	check "aapt2 link gerou o APK de teste" test -s "$TMP/mini.apk"
	ireal "$TMP/o" "$V" "$TMP/mini.apk"
	check "saída 1" eq "$RC" 1
	check "permissão INTERNET recusada" has "$TMP/o" "FALHA    permissões: declaradas: android.permission.INTERNET"
	check "retrato recusado" has "$TMP/o" "FALHA    orientação"
	check "minSdk 24 recusado" has "$TMP/o" 'FALHA    minSdk: "24"'
	check "sem assinatura recusado" has "$TMP/o" "FALHA    assinatura"
	check "sem GLES 3 recusado" has "$TMP/o" "FALHA    opengl es"

	DIST_REAL="${ANDROID_WORK:-$HOME/.cache/f1000-android}/downloads/gradle-8.11.1-bin.zip"
	SRC_REAL="${GODOT_EXPORT_TEMPLATES:-$HOME/.local/share/godot/export_templates/4.7.2.stable}/android_source.zip"
	if [ -s "$DIST_REAL" ] && [ -s "$SRC_REAL" ] && [ -x "${JAVA_HOME:-/nao}/bin/java" ]; then
		begin "integração: wrapper real do Gradle aceita só a distribuição com o SHA-256 fixado (C01)"
		# shellcheck source=tools/android/android_common.sh
		( source "$TOOLS/android_common.sh"
		  for caso in errado certo; do
			w="$TMP/wrapper-$caso"; mkdir -p "$w"; unzip -q "$SRC_REAL" -d "$w"
			sum="$F1000_GRADLE_DIST_SHA256"; [ "$caso" = errado ] && sum="$(printf '0%.0s' $(seq 64))"
			printf 'distributionBase=PROJECT\ndistributionPath=wrapper/dists\ndistributionUrl=file\\:%s\ndistributionSha256Sum=%s\nzipStoreBase=PROJECT\nzipStorePath=wrapper/dists\n' \
				"$DIST_REAL" "$sum" >"$w/gradle/wrapper/gradle-wrapper.properties"
			(cd "$w" && GRADLE_USER_HOME="$w/guh" timeout 300 ./gradlew --no-daemon --version) >"$TMP/wrapper-$caso.log" 2>&1
			echo "$?" >"$TMP/wrapper-$caso.rc"
		  done )
		check "SHA-256 errado: wrapper falha" test "$(cat "$TMP/wrapper-errado.rc")" != 0
		check "SHA-256 errado: verificação recusada" has "$TMP/wrapper-errado.log" "Verification of Gradle distribution failed"
		check "SHA-256 errado: nada extraído" test -z "$(find "$TMP/wrapper-errado/wrapper/dists" -name 'gradle-8.11.1' -type d 2>/dev/null)"
		check "SHA-256 fixado: wrapper executa" eq "$(cat "$TMP/wrapper-certo.rc")" 0
		check "SHA-256 fixado: Gradle 8.11.1" has "$TMP/wrapper-certo.log" "Gradle 8.11.1"
		check "SHA-256 fixado: distribuição local" has "$TMP/wrapper-certo.log" "Downloading file:$DIST_REAL"
	else
		echo "[android-tests] distribuição do Gradle, template ou JDK reais ausentes: caso do wrapper real PULADO"
	fi

	if [ -n "${F1000_TEST_APK:-}" ]; then
		begin "integração: APK real conforme"
		ireal "$TMP/o" "$V" "$F1000_TEST_APK" --expect-sha256 "$(sha256sum "$F1000_TEST_APK" | cut -d' ' -f1)"
		check "saída 0" eq "$RC" 0
		check "92 registros" has "$TMP/o" "92 registros"
		check "páginas 16 KB" has "$TMP/o" "OK       páginas 16 KB"
		check "alinhamento zip" has "$TMP/o" "OK       alinhamento zip"
		check "sem permissões" has "$TMP/o" "OK       permissões: nenhuma uses-permission"
		check "paisagem" has "$TMP/o" "OK       orientação"
		check "CONFORME" has "$TMP/o" "RESULTADO: CONFORME"
		ireal "$TMP/o" "$V" "$F1000_TEST_APK" --expect-sha256 0000
		check "SHA-256 esperado divergente: saída 1" eq "$RC" 1

		begin "integração: verificador nunca executa um Godot adulterado (C01, rodada 3)"
		# shellcheck disable=SC2031  # GODOT do ambiente (o subshell anterior não o altera)
		printf '#!/usr/bin/env bash\ntouch "%s"\nexec "%s" "$@"\n' "$TMP/EXEC-VERIFY" "$(command -v "$GODOT")" >"$TMP/godot-adulterado"
		chmod +x "$TMP/godot-adulterado"
		GODOT="$TMP/godot-adulterado" ireal "$TMP/o" "$V" "$F1000_TEST_APK"
		check "saída 1" eq "$RC" 1
		check "leitor recusado" has "$TMP/o" "binário NÃO executado"
		check "binário adulterado não executado" test ! -e "$TMP/EXEC-VERIFY"

		begin "integração: APK com catálogo adulterado"
		mkdir -p "$TMP/mut/assets/data/catalogs/v1"
		cp "$F1000_TEST_APK" "$TMP/mut.apk"
		sed 's/"annualCostCapCents": "2500000000"/"annualCostCapCents": "2500000001"/' \
			"$REPO/data/catalogs/v1/categories.json" >"$TMP/mut/assets/data/catalogs/v1/categories.json"
		(cd "$TMP/mut" && zip -q "$TMP/mut.apk" assets/data/catalogs/v1/categories.json)
		ireal "$TMP/o" "$V" "$TMP/mut.apk"
		check "saída 1" eq "$RC" 1
		check "catálogo diferente" has "$TMP/o" "FALHA    catálogo categories.json"
		check "assinatura quebrada" has "$TMP/o" "FALHA    assinatura"

		begin "integração: APK com ABI extra (x86_64)"
		mkdir -p "$TMP/abi/lib/x86_64"
		cp "$F1000_TEST_APK" "$TMP/abi.apk"
		printf 'x' >"$TMP/abi/lib/x86_64/libextra.so"
		(cd "$TMP/abi" && zip -q "$TMP/abi.apk" lib/x86_64/libextra.so)
		ireal "$TMP/o" "$V" "$TMP/abi.apk"
		check "saída 1" eq "$RC" 1
		check "arquitetura recusada" has "$TMP/o" "FALHA    arquitetura"
	else
		echo "[android-tests] F1000_TEST_APK não definido: casos com APK real PULADOS"
	fi
	# TEC-002: APK real da prévia (F1000_TEST_PREVIEW_APK) e verificações cruzadas.
	if [ -n "${F1000_TEST_PREVIEW_APK:-}" ]; then
		begin "integração TEC-002: APK real da prévia conforme no perfil tec002-preview"
		F1000_BUILD_PROFILE=tec002-preview ireal "$TMP/o" "$V" "$F1000_TEST_PREVIEW_APK"
		check "saída 0" eq "$RC" 0
		check "CONFORME" has "$TMP/o" "RESULTADO: CONFORME"
		check "pacote da prévia" has "$TMP/o" "OK       pacote: dev.formula1000.tec002preview"
		check "prévia presente" has "$TMP/o" "OK       prévia: res://preview/tec002_dev006/preview_main.tscn presente"
		check "feature no project.binary" has "$TMP/o" "OK       feature: tec002_preview"

		begin "integração TEC-002: APK da prévia recusado no perfil oficial (bootstrap)"
		F1000_BUILD_PROFILE='' ireal "$TMP/o" "$V" "$F1000_TEST_PREVIEW_APK"
		check "saída 1" eq "$RC" 1
		check "pacote recusado" has "$TMP/o" 'FALHA    pacote: "dev.formula1000.tec002preview"'

		begin "integração TEC-002: APK do bootstrap recusado no perfil tec002-preview"
		if [ -n "${F1000_TEST_APK:-}" ]; then
			F1000_BUILD_PROFILE=tec002-preview ireal "$TMP/o" "$V" "$F1000_TEST_APK"
			check "saída 1" eq "$RC" 1
			check "pacote recusado" has "$TMP/o" 'FALHA    pacote: "dev.formula1000.bootstrap"'
			check "prévia ausente" has "$TMP/o" "FALHA    prévia: res://preview/tec002_dev006/preview_main.tscn ausente"
			check "feature ausente" has "$TMP/o" "FALHA    feature: tec002_preview ausente"
		fi

		begin "integração TEC-002: APK da prévia com os testes da prévia injetados é recusado"
		mkdir -p "$TMP/pt/assets/preview/tec002_dev006/tests"
		cp "$F1000_TEST_PREVIEW_APK" "$TMP/pt.apk"
		printf 'x' >"$TMP/pt/assets/preview/tec002_dev006/tests/injetado.gd"
		(cd "$TMP/pt" && zip -q "$TMP/pt.apk" assets/preview/tec002_dev006/tests/injetado.gd)
		F1000_BUILD_PROFILE=tec002-preview ireal "$TMP/o" "$V" "$TMP/pt.apk"
		check "saída 1" eq "$RC" 1
		check "testes da prévia recusados" has "$TMP/o" "FALHA    prévia: testes da prévia dentro do APK"
	else
		echo "[android-tests] F1000_TEST_PREVIEW_APK não definido: casos TEC-002 com APK real PULADOS"
	fi
	[ -x "$BT/apksigner" ] || echo "[android-tests] build-tools reais ausentes"
else
	echo "[android-tests] parte 2 (integração com SDK real) PULADA: defina F1000_ANDROID_INTEGRATION=1"
fi

echo "[android-tests] RESUMO: $CASES casos, $((PASS + FAIL)) verificações, $PASS aprovadas, $FAIL falhas"
if [ "$FAIL" -eq 0 ]; then echo "[android-tests] RESULTADO: SUCESSO"; exit 0; fi
echo "[android-tests] RESULTADO: FALHA"; exit 1
