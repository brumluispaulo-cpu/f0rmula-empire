# Manual — compilação e teste do APK Android (Gradle, API 29)

Revisão 1.0 | 07/12/2026 | Origem: TEC-001 ([relatório](TEC-001-RELATORIO.md)) | Ferramentas: [`tools/android/`](../../tools/android/README.md)

Este manual é operacional. Os requisitos do APK vêm do [`export_presets.cfg`](../../export_presets.cfg), de [`DEV-001-RELATORIO.md`](../entregas/DEV-001-RELATORIO.md) e de [`DEV-001-AUDITORIA.md`](../entregas/DEV-001-AUDITORIA.md) (P01, P05 e P06). Em divergência, aqueles documentos prevalecem.

## 1. Versões de referência

As versões são as do template oficial do Godot 4.7.2-stable: `android_source.zip`, arquivos `config.gradle` e `gradle-wrapper.properties`. Estão fixadas em `tools/android/android_common.sh`.

| Componente | Versão | Origem e verificação |
| --- | --- | --- |
| Godot | 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) | Binário com SHA-512 oficial (o mesmo do CI) |
| Export templates | `Godot_v4.7.2-stable_export_templates.tpz` | SHA-512 oficial `ca4d71c4…4079`. Instalados só os quatro arquivos Android |
| OpenJDK | 17 | `javaVersion = VERSION_17` no template; recomendação do Godot |
| Android Gradle Plugin | 8.6.1 | Template |
| Gradle | 8.11.1 (wrapper) | Distribuição conferida contra o SHA-256 oficial `f397b287…151c6`. O `gradle-wrapper.jar` do template confere com o oficial `e996d452…e637` |
| compileSdk / targetSdk | 36 / 36 | Template (`platforms;android-36`) |
| Build-Tools | 36.1.0 | Template |
| NDK | 29.0.14206865 | Template. Opcional: sem ele, o Gradle não remove os símbolos das bibliotecas |
| Command-line tools | 19.0 (`commandlinetools-linux-13114758`) | SHA-256 `7ec96528…17ee` e SHA-1 oficial do Google |
| Platform-tools | 37.0.3 (versão instalada em 07/12/2026) | `sdkmanager` |
| minSdk | **29** | Preset de referência. **Não reduzir** |

Recursos de rede exigidos na primeira compilação. Depois, o cache do Gradle e o SDK bastam:

| Host | Para quê |
| --- | --- |
| `github.com` (e o redirecionamento de `services.gradle.org`) | Templates do Godot e distribuição do Gradle |
| `dl.google.com` | Command-line tools e pacotes do SDK |
| `maven.google.com`, `repo.maven.apache.org`, `plugins.gradle.org` | Dependências do Gradle (AGP, AndroidX, Kotlin) |

## 2. Linux (referência; validado em Ubuntu 24.04 x86_64)

1. **Pacotes do sistema:**
   ```bash
   sudo apt-get install -y openjdk-17-jdk-headless unzip zip curl
   ```
2. **Godot 4.7.2-stable.** Baixe `Godot_v4.7.2-stable_linux.x86_64.zip` da release oficial e confira o SHA-512 (o valor está em `.github/workflows/smoke.yml`).
3. **Variáveis:**
   ```bash
   export GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64
   export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
   export ANDROID_WORK=$HOME/.cache/f1000-android      # trabalho, cache, keystore, APKs (fora do repositório)
   export ANDROID_SDK_ROOT=$ANDROID_WORK/sdk
   ```
4. **Preparação:**
   ```bash
   tools/android/android_setup.sh --accept-android-sdk-licenses
   ```
   - A opção `--accept-android-sdk-licenses` registra o aceite das licenças do Android SDK. É uma decisão de quem executa. Sem a opção, o script mostra como lê-las e não instala nenhum pacote do SDK.
   - `--without-ndk` dispensa o NDK, cerca de 2,4 GB.
5. **Diagnóstico:** `tools/android/android_doctor.sh`. A última linha precisa ser `RESULTADO: PRONTO`. Cada `FALTA` traz o caminho ou a versão esperada.
6. **Compilação:**
   ```bash
   tools/android/build_android_apk.sh                  # ou --out /outra/pasta
   ```
   - Na primeira vez, o Gradle baixa cerca de 1,2 GB para `$ANDROID_WORK/gradle`.
   - Em `$ANDROID_WORK/out/<data>/` ficam:
     - `formula1000-dev-debug-gradle.apk`;
     - `.sha256`;
     - `build-info.txt`, com as versões, o commit e o tempo;
     - `logs/`: diagnóstico, importação, exportação Gradle completa e verificação.
7. **Verificação avulsa de um APK:**
   ```bash
   tools/android/verify_android_apk.sh caminho.apk [--expect-sha256 HEX]
   ```
8. **Testes das ferramentas:** `tools/android/tests/test_android_tools.sh`. Para incluir a integração com o SDK real:
   ```bash
   F1000_ANDROID_INTEGRATION=1 F1000_TEST_APK=caminho.apk tools/android/tests/test_android_tools.sh
   ```

**Keystore de depuração:**
- Se `F1000_DEBUG_KEYSTORE` não for definido, o build cria uma vez `$ANDROID_WORK/keystore/debug.keystore`, com o padrão Android `androiddebugkey`/`android`, e reutiliza esse arquivo.
- O keystore nunca vai para o repositório (`*.keystore` está no `.gitignore`, e o script recusa caminhos dentro dele).
- Para usar outro keystore, defina `F1000_DEBUG_KEYSTORE`, `F1000_DEBUG_KEYSTORE_USER` e `F1000_DEBUG_KEYSTORE_PASS`.

**Isolamento:**
- O build usa uma cópia temporária do projeto. O diretório `android/` gerado pelo Gradle fica só nela.
- A configuração do editor é própria (`XDG_CONFIG_HOME`/`XDG_DATA_HOME` temporários). As configurações globais do Godot do usuário não são lidas nem alteradas.
- O script confere que o estado do `git status` não mudou durante a compilação (código 6).

## 3. Windows

As ferramentas são scripts Bash. Há dois caminhos.

**A. Recomendado: WSL2 (Ubuntu 24.04).** Dentro do WSL, siga a seção 2 sem mudanças, com o Godot **Linux** x86_64 e o SDK **Linux** instalados no sistema de arquivos do WSL (por exemplo `~/.cache/f1000-android`), não em `C:\`. O APK gerado pode ser copiado para o Windows (`/mnt/c/...`). Este é o mesmo procedimento validado no Linux.

**B. Nativo, pelo editor (sem os scripts):**
1. Instale o OpenJDK 17 (Temurin) e o Godot 4.7.2-stable para Windows, conferindo o SHA-512 em `SHA512-SUMS.txt` da release.
2. Baixe `commandlinetools-win-13114758_latest.zip` de `dl.google.com/android/repository/`. Extraia em `%LOCALAPPDATA%\f1000-android\sdk\cmdline-tools\latest`.
3. No PowerShell:
   ```powershell
   $env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17..."
   $sdk = "$env:LOCALAPPDATA\f1000-android\sdk"
   & "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" --sdk_root=$sdk --licenses      # leia e aceite
   & "$sdk\cmdline-tools\latest\bin\sdkmanager.bat" --sdk_root=$sdk "platform-tools" "build-tools;36.1.0" "platforms;android-36" "ndk;29.0.14206865"
   ```
4. No editor, instale os export templates pelo arquivo `.tpz` oficial (Editor → Manage Export Templates → Install from File).
5. Em Editor Settings → Export → Android, aponte **Java SDK Path** para o JDK 17 e **Android SDK Path** para `$sdk`. O keystore de depuração é criado pelo editor.
6. Use Project → Install Android Build Template. Depois, Project → Export → `Android Debug (Gradle, API 29)` → Export Project (debug). **Não altere o preset.** A pasta `android/` criada na raiz é ignorada pelo Git e não deve ser versionada.
7. Verifique o APK com as ferramentas do SDK:
   ```powershell
   $bt = "$sdk\build-tools\36.1.0"
   & "$bt\apksigner.bat" verify --verbose formula1000-dev-debug-gradle.apk
   & "$bt\aapt2.exe" dump badging formula1000-dev-debug-gradle.apk | Select-String "package:|minSdkVersion|targetSdkVersion|native-code|uses-permission"
   Get-FileHash -Algorithm SHA256 formula1000-dev-debug-gradle.apk
   ```
   O resultado esperado tem:
   - `minSdkVersion:'29'`;
   - `native-code: 'arm64-v8a'`;
   - nenhuma linha `uses-permission`;
   - o pacote `dev.formula1000.bootstrap`.

   A conferência dos 92 registros exige `verify_android_apk.sh` (caminho A).

> O caminho B não foi executado no TEC-001 (o ambiente é Linux). Ele segue a documentação oficial do Godot 4.7 e deve ser registrado na primeira execução real.

## 4. Teste em aparelho físico (P01, P05 e P06)

**Preparação do aparelho:**
- Android 10 (API 29) ou superior, ARM 64 bits.
- Opções do desenvolvedor → Depuração USB ativada. Autorize o computador quando o aparelho pedir.

**Execução:**
```bash
"$ANDROID_SDK_ROOT/platform-tools/adb" devices            # o aparelho precisa aparecer como "device"
tools/android/device_smoke_test.sh "$ANDROID_WORK/out/<data>/formula1000-dev-debug-gradle.apk" [--serial S] [--wait 20]
```

O script grava em `$ANDROID_WORK/device/<data>/`:
- `aparelho.txt`: fabricante, modelo, Android, API, ABIs, fingerprint do build e SHA-256 do APK;
- `install.txt`, `launch.txt`, `logcat.txt` e `tela.png`.

O resultado `ABERTURA OK` exige quatro condições:
- instalação com `Success`;
- intent LAUNCHER entregue;
- processo vivo após a espera;
- logcat sem `FATAL EXCEPTION`, `Fatal signal`, `SIGSEGV`, `SIGABRT` ou ANR, e com a linha de inicialização `Godot Engine v4.7.2.stable`.

**Sem os scripts (Windows ou qualquer sistema):**
```bash
adb install -r formula1000-dev-debug-gradle.apk
adb shell monkey -p dev.formula1000.bootstrap -c android.intent.category.LAUNCHER 1
adb shell pidof dev.formula1000.bootstrap
adb logcat -d > logcat.txt
adb exec-out screencap -p > tela.png
```

**O que registrar no relatório da entrega (DEV-010):**
- aparelho (fabricante e modelo), versão do Android e API, fingerprint do build;
- SHA-256 do APK;
- resultado da instalação e da abertura;
- orientação observada (paisagem);
- tela (`tela.png`) e trecho relevante do logcat;
- para o P05, uma linha por faixa do 029F.20 (básico, intermediário, avançado). O P06 exige um aparelho **Android 10 / API 29**.

**Emulador:**
- O APK contém só arm64-v8a.
- Num host x86_64, o emulador oficial recusa imagens ARM64 ("CPU Architecture 'arm64' is not supported by the QEMU2 emulator on x86_64 host").
- A imagem x86_64 do Android 10 (`ro.product.cpu.abilist=x86_64,x86`) não oferece arm64-v8a, então o APK não instala.
- Para Android 10 em emulador, use um **host ARM64** (por exemplo Apple Silicon) com `system-images;android-29;default;arm64-v8a`, ou um aparelho físico. Evidência: [`evidencias/TEC-001/emulador-android10.log`](evidencias/TEC-001/emulador-android10.log).

## 5. Problemas conhecidos

| Sintoma | Causa | Ação |
| --- | --- | --- |
| `CONNECT tunnel failed, response 403` em `dl.google.com` | Política de rede do ambiente | Liberar o host (seção 1). O `android_doctor.sh` aponta o host bloqueado |
| `Received status code 429 ... repo.maven.apache.org` e `BUILD FAILED` | Limite de requisições do Maven Central na primeira resolução de dependências | Repetir. O cache do Gradle reaproveita o que já foi baixado. Ocorreu uma vez no TEC-001 ([log](evidencias/TEC-001/falha-real-maven-429-export-gradle.log)) |
| `Unable to strip the following libraries` | NDK ausente | Instalar `ndk;29.0.14206865` (aviso, não erro) |
| `ERROR: No project icon specified` | `project.godot` sem `application/config/icon`. O export usa o ícone padrão do template | Não bloqueia o APK. Proposta TEC-001-PROP-02 (fora do escopo) |
| `We recommend using a newer Android Gradle plugin to use compileSdk = 36` | Combinação AGP 8.6.1 com compileSdk 36 definida no template oficial | Aviso do template; nada a fazer no projeto |
| SHA-256 do APK muda entre compilações de cópias novas | `node_ids` da cena exportada (`boot.scn`) são gerados a cada importação nova | O conteúdo verificado (catálogos, manifesto, bibliotecas) é idêntico. Ver relatório §7 e TEC-001-PROP-03 |
| Arquivo novo em `tools/android/` não aparece no `git status` | A linha `android/` do `.gitignore` também casa com `tools/android/` | `git add -f`. Proposta TEC-001-PROP-01 |

## 6. Limpeza

Tudo fica em `$ANDROID_WORK` (SDK, cache do Gradle, keystore, APKs, registros de aparelho). Para recomeçar do zero, apague esse diretório. O repositório não recebe nenhum desses arquivos.
