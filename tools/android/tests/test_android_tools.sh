#!/usr/bin/env bash
# TEC-001 — testes das ferramentas Android (tools/android/*.sh).
#
# Parte 1 (sempre): dependências SIMULADAS num diretório temporário, sem rede e
#   sem SDK real — dependências ausentes, versões erradas, configuração
#   inválida (preset e projeto), falhas de compilação, tempo esgotado, APK
#   inexistente/inválido, downloads corrompidos, uso incorreto.
# Parte 2 (F1000_ANDROID_INTEGRATION=1): SDK, JDK e Godot reais —
#   APK real conforme (F1000_TEST_APK), template oficial (minSdk 24, quatro
#   ABIs) recusado, APK com catálogo adulterado e APK com ABI extra recusados.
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
run() {
	local out="$1"; shift
	env -i HOME="$FAKE_HOME" PATH="$PATH" LANG=C.UTF-8 \
		GODOT="${T_GODOT:-$FAKE/godot}" JAVA_HOME="${T_JAVA_HOME-$FAKE/jdk}" \
		ANDROID_SDK_ROOT="${T_SDK:-$FAKE/sdk}" GODOT_EXPORT_TEMPLATES="${T_TPL:-$FAKE/templates}" \
		ANDROID_WORK="${T_WORK:-$FAKE/work}" F1000_PRESETS_FILE="${T_PRESETS:-$REPO/export_presets.cfg}" \
		F1000_PROJECT_FILE="${T_PROJECT:-$REPO/project.godot}" F1000_BUILD_TIMEOUT="${T_TIMEOUT:-60}" \
		FAKE_LOG="$FAKE/calls.log" FAKE_GODOT_MODE="${T_MODE:-ok}" FAKE_GODOT_VERSION="${T_GV:-4.7.2.stable.fake}" \
		FAKE_JAVA_VERSION="${T_JV-17.0.9}" ADB="${T_ADB:-}" FAKE_ADB_MODE="${T_ADB_MODE:-ok}" \
		F1000_GRADLE_WRAPPER_JAR_SHA256="${T_JAR_SHA-$FAKE_JAR_SHA}" F1000_GRADLE_DIST_SHA256="$FAKE_DIST_SHA" \
		"$@" >"$out" 2>&1
	RC=$?
}

# ------------------------------------------------------------------ ambiente simulado
make_fake() {  # cria $FAKE com Godot, JDK, SDK e templates simulados
	FAKE="$TMP/fake"
	FAKE_HOME="$TMP/home"
	rm -rf "$FAKE" "$FAKE_HOME"
	mkdir -p "$FAKE/jdk/bin" "$FAKE/templates" "$FAKE/work" "$FAKE_HOME"
	cat >"$FAKE/godot" <<'EOF'
#!/usr/bin/env bash
echo "godot $*" >>"$FAKE_LOG"
case " $* " in *" --version "*) echo "$FAKE_GODOT_VERSION"; exit 0 ;; esac
case " $* " in *" --import "*) exit 0 ;; esac
case " $* " in *" --export-debug "*)
	out="${*: -1}"
	case "$FAKE_GODOT_MODE" in
		ok|baddist)
			d="$GRADLE_USER_HOME/wrapper/dists/gradle-8.11.1-bin/abc"; mkdir -p "$d"
			if [ "$FAKE_GODOT_MODE" = ok ]; then printf 'dist' >"$d/gradle-8.11.1-bin.zip"; else printf 'adulterada' >"$d/gradle-8.11.1-bin.zip"; fi
			echo "BUILD SUCCESSFUL in 1s"; echo "Successfully completed Android gradle build."; printf 'nao-e-apk' >"$out" ;;
		fail) echo "BUILD FAILED in 1s"; echo "ERROR: Project export failed."; exit 1 ;;
		nobuild) echo "export terminou sem Gradle" ;;
		noapk) echo "BUILD SUCCESSFUL in 1s"; echo "Successfully completed Android gradle build." ;;
		nodist) echo "BUILD SUCCESSFUL in 1s"; echo "Successfully completed Android gradle build."; printf 'nao-e-apk' >"$out" ;;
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
	: >"$FAKE/calls.log"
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

begin "doctor: argumento inválido"
run "$TMP/o" "$D" --xyz
check "saída 2" eq "$RC" 2

begin "build: ambiente incompleto interrompe antes do Godot"
: >"$FAKE/calls.log"
T_SDK="$TMP/nao/sdk" run "$TMP/o" "$B" --no-network-check --out "$TMP/out1"
check "saída 3" eq "$RC" 3
check "mensagem" has "$TMP/o" "ambiente incompleto"
check "Godot não exportou" hasnt "$FAKE/calls.log" "--export-debug"

begin "build: preset inválido interrompe antes do Godot"
mutate "$REPO/export_presets.cfg" "$TMP/presets.cfg" 'gradle_build/min_sdk="29"' 'gradle_build/min_sdk="24"'
: >"$FAKE/calls.log"
T_PRESETS="$TMP/presets.cfg" run "$TMP/o" "$B" --no-network-check --out "$TMP/out1"
check "saída 3" eq "$RC" 3
check "min_sdk relatado" has "$TMP/o" "FALTA    config gradle_build/min_sdk"
check "Godot não exportou" hasnt "$FAKE/calls.log" "--export-debug"

begin "build: falha de compilação (Godot/Gradle com erro)"
T_MODE=fail run "$TMP/o" "$B" --no-network-check --out "$TMP/out2"
check "saída 4" eq "$RC" 4
check "código do Godot" has "$TMP/o" "Godot terminou com código 1"
check "log exibido" has "$TMP/o" "BUILD FAILED"
check "log completo salvo" has "$TMP/out2/logs/04-export-gradle.log" "BUILD FAILED"
check "keystore criado fora do repositório" test -s "$FAKE/work/keystore/debug.keystore"

begin "build: exportação sem Gradle"
T_MODE=nobuild run "$TMP/o" "$B" --no-network-check --out "$TMP/out3"
check "saída 4" eq "$RC" 4
check "sem BUILD SUCCESSFUL" has "$TMP/o" "não registrou BUILD SUCCESSFUL"

begin "build: Gradle sem APK"
T_MODE=noapk run "$TMP/o" "$B" --no-network-check --out "$TMP/out4"
check "saída 4" eq "$RC" 4
check "nenhum APK" has "$TMP/o" "nenhum APK gerado"

begin "build: tempo esgotado"
T_MODE=sleep T_TIMEOUT=2 run "$TMP/o" "$B" --no-network-check --out "$TMP/out5"
check "saída 4" eq "$RC" 4
check "limite relatado" has "$TMP/o" "excedeu 2s"

begin "build: distribuição do Gradle adulterada"
T_MODE=baddist run "$TMP/o" "$B" --no-network-check --out "$TMP/out8"
check "saída 7" eq "$RC" 7
check "SHA-256 da distribuição" has "$TMP/o" "SHA-256 da distribuição do Gradle difere do oficial"

begin "build: distribuição do Gradle ausente para conferência"
rm -rf "$FAKE/work/gradle"
T_MODE=nodist run "$TMP/o" "$B" --no-network-check --out "$TMP/out9"
check "saída 7" eq "$RC" 7
check "distribuição não encontrada" has "$TMP/o" "não encontrada"

begin "build: APK gerado mas inválido"
T_MODE=ok run "$TMP/o" "$B" --no-network-check --out "$TMP/out6"
check "saída 5" eq "$RC" 5
check "NÃO CONFORME" has "$TMP/o" "NÃO CONFORME"
check "verificação registrada" has "$TMP/out6/logs/05-verify.log" "RESULTADO: NAO CONFORME"
check "distribuição conferida" has "$TMP/o" "SHA-256 oficial conferido"
check "build-info gerado" has "$TMP/out6/build-info.txt" "preset=Android Debug (Gradle, API 29)"
check "editor settings isolados (global intocado)" test ! -e "$FAKE_HOME/.config/godot"

begin "build: diretórios dentro do repositório e argumentos"
run "$TMP/o" "$B" --out "$REPO/build/tec001-teste"
check "--out no repositório: saída 3" eq "$RC" 3
check "nada criado no repositório" test ! -e "$REPO/build/tec001-teste/formula1000-dev-debug-gradle.apk"
rm -rf "$REPO/build/tec001-teste"
T_WORK="$REPO/.tec001-work" run "$TMP/o" "$B" --out "$TMP/out7"
check "ANDROID_WORK no repositório: saída 3" eq "$RC" 3
rm -rf "$REPO/.tec001-work"
run "$TMP/o" "$B" --zzz
check "argumento inválido: saída 2" eq "$RC" 2
run "$TMP/o" "$B" --out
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
printf 'corrompido' >"$TMP/w2/downloads/commandlinetools-linux-13114758_latest.zip"
T_WORK="$TMP/w2" T_SDK="$TMP/sdk-vazio" run "$TMP/o" "$SU" --accept-android-sdk-licenses
check "cmdline-tools: saída 1" eq "$RC" 1
check "cmdline-tools: SHA-256 divergente" has "$TMP/o" "SHA-256 divergente"
check "cmdline-tools: arquivo removido" test ! -e "$TMP/w2/downloads/commandlinetools-linux-13114758_latest.zip"
T_WORK="$REPO/.tec001-work" run "$TMP/o" "$SU" --templates-only
check "ANDROID_WORK no repositório: saída 1" eq "$RC" 1
rm -rf "$REPO/.tec001-work"

begin "device: adb ausente, nenhum aparelho, vários aparelhos"
DS="$TOOLS/device_smoke_test.sh"
cat >"$FAKE/adb" <<'EOF2'
#!/usr/bin/env bash
m="${FAKE_ADB_MODE:-ok}"
if [ "$1" = devices ]; then
	echo "List of devices attached"
	[ "$m" = nodevice ] || printf 'SER1\tdevice\n'
	[ "$m" = two ] && printf 'SER2\tdevice\n'
	printf 'SER3\tunauthorized\n'; exit 0
fi
[ "$1" = -s ] && shift 2
case "$*" in
	"shell getprop ro.build.version.sdk") [ "$m" = api28 ] && echo 28 || echo 29 ;;
	"shell getprop ro.product.cpu.abilist") [ "$m" = noarm ] && echo x86_64,x86 || echo arm64-v8a,armeabi-v7a,armeabi ;;
	"shell getprop ro.build.version.release") echo 10 ;;
	"shell getprop "*) echo "simulado" ;;
	"install -r "*) if [ "$m" = installfail ]; then echo "Failure [INSTALL_FAILED_NO_MATCHING_ABIS]"; exit 1; fi; echo "Performing Streamed Install"; echo "Success" ;;
	"shell pm path "*) echo "package:/data/app/base.apk" ;;
	"logcat -c") ;;
	"logcat -d") echo "I godot   : Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org"
		[ "$m" = crash ] && echo "F libc    : Fatal signal 11 (SIGSEGV), code 1 in tid 99 (dev.formula1000.bootstrap)" ;;
	"shell monkey "*) echo "Events injected: 1" ;;
	"shell pidof "*) [ "$m" = crash ] || echo 4321 ;;
	"exec-out screencap -p") printf 'PNG' ;;
	"uninstall "*) echo Success ;;
esac
exit 0
EOF2
chmod +x "$FAKE/adb"
printf 'apk' >"$TMP/dev.apk"
devrun() { local mode="$1"; shift; T_ADB_MODE="$mode" T_ADB="$FAKE/adb" run "$TMP/o" "$DS" "$TMP/dev.apk" --wait 0 --out "$TMP/dev-$mode" "$@"; }

T_ADB="$TMP/nao/adb" run "$TMP/o" "$DS" "$TMP/dev.apk" --out "$TMP/dev-x"
check "adb ausente: saída 3" eq "$RC" 3
devrun nodevice
check "nenhum aparelho: saída 3" eq "$RC" 3
check "aparelho não autorizado ignorado" has "$TMP/o" "nenhum aparelho em estado 'device'"
devrun two
check "dois aparelhos sem --serial: saída 3" eq "$RC" 3
devrun two --serial SER3
check "serial não autorizado: saída 3" eq "$RC" 3
run "$TMP/o" "$DS" "$TMP/dev.apk" --wait abc
check "--wait inválido: saída 2" eq "$RC" 2
run "$TMP/o" "$DS" "$TMP/nao.apk"
check "APK inexistente: saída 1" eq "$RC" 1

begin "device: aparelho incompatível e falhas de instalação/abertura"
devrun api28
check "API 28: saída 1" eq "$RC" 1
check "API relatada" has "$TMP/o" 'FALHA    api: "28"'
devrun noarm
check "sem arm64: saída 1" eq "$RC" 1
check "ABI relatada" has "$TMP/o" "FALHA    abi"
devrun installfail
check "instalação recusada: saída 1" eq "$RC" 1
check "motivo da instalação" has "$TMP/o" "INSTALL_FAILED_NO_MATCHING_ABIS"
devrun crash
check "app encerrado: saída 1" eq "$RC" 1
check "processo ausente" has "$TMP/o" "FALHA    processo"
check "erro fatal no logcat" has "$TMP/o" "FALHA    logcat"

begin "device: abertura simulada bem-sucedida em Android 10"
devrun ok --serial SER1 --uninstall
check "saída 0" eq "$RC" 0
check "Android 10 identificado" has "$TMP/o" "Android 10: mínimo aprovado"
check "ABERTURA OK" has "$TMP/o" "RESULTADO: ABERTURA OK"
check "registro do aparelho" has "$TMP/dev-ok/aparelho.txt" "api=29"
check "logcat salvo" has "$TMP/dev-ok/logcat.txt" "Godot Engine v4.7.2"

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
	[ -x "$BT/apksigner" ] || echo "[android-tests] build-tools reais ausentes"
else
	echo "[android-tests] parte 2 (integração com SDK real) PULADA: defina F1000_ANDROID_INTEGRATION=1"
fi

echo "[android-tests] RESUMO: $CASES casos, $((PASS + FAIL)) verificações, $PASS aprovadas, $FAIL falhas"
if [ "$FAIL" -eq 0 ]; then echo "[android-tests] RESULTADO: SUCESSO"; exit 0; fi
echo "[android-tests] RESULTADO: FALHA"; exit 1
