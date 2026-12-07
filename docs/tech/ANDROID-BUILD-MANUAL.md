# Manual — compilação e teste do APK Android (Gradle, API 29)

Revisão 1.2 | 07/12/2026 (1.1: correções C01, C02 e C03 da auditoria do PR nº 15; 1.2: resíduos do segundo parecer) | Origem: TEC-001 ([relatório](TEC-001-RELATORIO.md)) | Ferramentas: [`tools/android/`](../../tools/android/README.md)

Este manual é operacional. Os requisitos do APK vêm do [`export_presets.cfg`](../../export_presets.cfg), de [`DEV-001-RELATORIO.md`](../entregas/DEV-001-RELATORIO.md) e de [`DEV-001-AUDITORIA.md`](../entregas/DEV-001-AUDITORIA.md) (P01, P05 e P06). Em divergência, aqueles documentos prevalecem.

## 1. Versões de referência

As versões são as do template oficial do Godot 4.7.2-stable: `android_source.zip`, arquivos `config.gradle` e `gradle-wrapper.properties`. Estão fixadas em `tools/android/android_common.sh`.

| Componente | Versão | Origem e verificação |
| --- | --- | --- |
| Godot | 4.7.2-stable (`4.7.2.stable.official.ed1daf0bf`) | Binário com SHA-512 oficial (o mesmo do CI). O binário Linux extraído tem SHA-256 fixado `8d106cbe…f71e`, conferido antes de cada build |
| Export templates | `Godot_v4.7.2-stable_export_templates.tpz` | SHA-512 oficial `ca4d71c4…4079`. Instalados só os quatro arquivos Android, cada um com SHA-256 fixado (derivado do `.tpz` oficial) |
| OpenJDK | 17 | `javaVersion = VERSION_17` no template; recomendação do Godot |
| Android Gradle Plugin | 8.6.1 | Template |
| Gradle | 8.11.1 (wrapper) | `gradle-8.11.1-bin.zip` baixado pelo `android_setup.sh` para `$ANDROID_WORK/downloads` e conferido contra o SHA-256 oficial `f397b287…151c6` **antes** de qualquer execução; o wrapper da cópia só aceita essa distribuição (`distributionSha256Sum`). O `gradle-wrapper.jar` do template confere com o oficial `e996d452…e637` |
| compileSdk / targetSdk | 36 / 36 | Template (`platforms;android-36`) |
| Build-Tools | 36.1.0 | Template |
| NDK | 29.0.14206865 | Template. Opcional: sem ele, o Gradle não remove os símbolos das bibliotecas |
| Command-line tools | 19.0 (`commandlinetools-linux-13114758`) | SHA-256 `7ec96528…17ee` e SHA-1 oficial do Google |
| Platform-tools | 37.0.3 (versão instalada em 07/12/2026) | `sdkmanager` |
| minSdk | **29** | Preset de referência. **Não reduzir** |

Recursos de rede exigidos na primeira compilação. Depois, o cache do Gradle e o SDK bastam:

| Host | Para quê |
| --- | --- |
| `github.com` e `services.gradle.org` (com seus redirecionamentos) | Templates do Godot (setup) e distribuição do Gradle (setup; o build não baixa a distribuição) |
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
   - Baixa e confere a distribuição do Gradle (`$ANDROID_WORK/downloads/gradle-8.11.1-bin.zip`). Arquivo com SHA-256 diferente é removido e o setup falha.
   - Template já instalado com SHA-256 diferente do fixado faz o setup falhar com a instrução de remoção: ele nunca é substituído em silêncio.
5. **Diagnóstico:** `tools/android/android_doctor.sh`. A última linha precisa ser `RESULTADO: PRONTO`. Cada `FALTA` traz o caminho ou a versão esperada. O diagnóstico confere o SHA-256 do binário do Godot, dos quatro arquivos do template e da distribuição do Gradle, e recusa `init.gradle`, `init.gradle.kts`, `init.d/` e `gradle.properties` no `GRADLE_USER_HOME` (configuração que o Gradle aplicaria a todo build).
6. **Compilação:**
   ```bash
   tools/android/build_android_apk.sh                  # ou --out /pasta/NOVA
   ```
   - Na primeira vez, o Gradle baixa cerca de 1,2 GB de dependências para `$ANDROID_WORK/gradle` (cache de dependências; ver limite PROP-06 no relatório).
   - A saída é sempre um diretório **novo**: o padrão é `$ANDROID_WORK/out/<data>-<pid>/`; um `--out` que já existe (inclusive symlink) é recusado com código 2. Execuções nunca se misturam.
   - Em caso de sucesso, a saída contém:
     - `formula1000-dev-debug-gradle.apk` e `.sha256`;
     - `build-info.txt`: commit da fonte, árvore `limpa` ou `suja`, SHA-256 do manifesto da fonte, versões, SHA-256 do Godot, do template, da distribuição e do `gradle-wrapper.jar`, checksums sobrescritos (vazio fora dos testes) e tempo;
     - `source-manifest.sha256`: SHA-256 de cada arquivo da fonte efetivamente compilada;
     - `RESULTADO.txt` (`RESULTADO=SUCESSO`) e `SHA256SUMS` de todo o conjunto (`cd saída && sha256sum -c SHA256SUMS`);
     - `logs/`: diagnóstico, integridade, wrapper original e usado, importação, exportação Gradle completa, verificação e, se a árvore estiver suja, a lista de alterações.
   - Em caso de falha, a saída contém **só** `logs/` e `RESULTADO.txt` (`RESULTADO=FALHA`, código e motivo). Nenhum APK é publicado.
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

**Isolamento, integridade e publicação (fluxo do `build_android_apk.sh`):**
1. **Caminhos antes de qualquer escrita.** `ANDROID_WORK`, saída, `GRADLE_USER_HOME` e keystore são resolvidos fisicamente (`realpath -m`: symlinks e componentes inexistentes) e recusados se caírem no repositório (código 3).
2. **Diagnóstico** (código 3 se houver `FALTA`).
3. **Integridade antes da execução.** O binário do Godot, os quatro arquivos do template e a distribuição do Gradle são copiados para um diretório privado da execução (`$ANDROID_WORK/run.XXXXXX`, modo 700) e as **cópias** são conferidas contra o SHA-256 fixado. Só as cópias conferidas são executadas ou usadas (código 7 em divergência, antes de o Godot abrir o projeto).
4. **Cópia temporária do projeto** e manifesto SHA-256 da fonte.
5. **Template instalado pelo script** na cópia, a partir do `android_source.zip` conferido (o Godot não recebe `--install-android-build-template`). O `gradle-wrapper.jar` extraído é conferido. O `gradle-wrapper.properties` **da cópia** aponta para a distribuição local conferida (`distributionUrl=file:…`) com `distributionSha256Sum` e extração num diretório novo dentro da cópia: nenhuma distribuição em cache é reutilizada. O daemon do Gradle fica desligado. O template original e o preset não mudam.
6. **Exportação** com configuração isolada do editor (`XDG_*` temporários). O log precisa mostrar `Downloading file:` da cópia conferida; download pela rede é falha (código 7).
7. **Verificação** do APK (código 5 se não conforme).
8. **Publicação.** O conjunto é montado num staging privado ao lado da saída, cada passo é conferido (SHA-256 do APK igual ao verificado, `SHA256SUMS` conferido) e o staging é renomeado para a saída (operação atômica no mesmo sistema de arquivos). O repositório é comparado antes e depois pelo **conteúdo** de cada arquivo não ignorado, pelo estado do Git e pela ausência de `android/`, `build/` e `.godot/exported` (código 6).

Os diretórios temporários são apagados ao final (`--keep-work` preserva o de execução, para diagnóstico).

**Godot só conferido.** Nem o diagnóstico nem o verificador executam o binário de `GODOT` diretamente: executam uma cópia temporária cujo SHA-256 foi conferido.

**Logs.** As linhas de opções da JVM (`Picked up JAVA_TOOL_OPTIONS`…) são redigidas antes de qualquer exibição ou publicação. Se a redação falhar, nenhum log é exibido nem publicado.

**Saída inválida.** Se o `SHA256SUMS` não conferir depois da publicação, a saída perde o APK e recebe `RESULTADO=FALHA` (ou é renomeada para `*.INVALIDO-*`).

**Hipóteses.** Ambiente confiável durante a execução; sem garantia de durabilidade em queda de energia (sem `fsync`): confira a saída com `sha256sum -c SHA256SUMS` antes de usar.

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
tools/android/device_smoke_test.sh "$ANDROID_WORK/out/<data>/formula1000-dev-debug-gradle.apk" [--serial S] [--wait 30] [--stable 10]
```

O script tem duas fases com resultado próprio (`FALHA NA INSTALACAO` ou `FALHA NA ABERTURA`):
1. **Instalação:** API ≥ 29 e `arm64-v8a`; `adb install -r` com código 0 e `Success`; pacote presente (`pm path`); SHA-256 do `base.apk` instalado igual ao do arquivo. Se o aparelho não tiver `sha256sum`, o script avisa que a identidade do APK instalado **não foi comprovada**; a abertura pode ser aprovada, mas `evidencia/resultado.txt` registra `identidade_apk_instalado=nao_comprovada`.
2. **Abertura:**
   - `am force-stop` e confirmação de que não resta processo antigo;
   - horário do aparelho (T0) lido **antes** da abertura;
   - intent LAUNCHER;
   - espera positiva (até `--wait`) por um processo **novo** com PID único; o mesmo PID precisa continuar vivo durante `--stable`;
   - logcat lido só da janela desde T0 (`logcat -d -v threadtime -b main,system,crash -T T0`), **sem apagar o logcat do aparelho**; o comando precisa ter sucesso e as linhas precisam estar no formato threadtime, senão a abertura é dada como não comprovada;
   - nenhum erro fatal do app: `FATAL EXCEPTION`/`Fatal signal`/`SIGSEGV`/`SIGABRT` no PID novo, ou ANR, morte de processo, `Process: <pacote>` e tombstone que citem o pacote. Erros de outros apps não contam;
   - linha `Godot Engine v4.7.2.stable` emitida pelo PID novo.

Toda chamada ao adb tem limite de tempo (`F1000_ADB_TIMEOUT`, padrão 30 s; instalação `F1000_ADB_INSTALL_TIMEOUT`, padrão 300 s) e código de saída conferido. A saída (padrão `$ANDROID_WORK/device/<data>-<pid>/`) é sempre nova e fica fora do repositório:
- `evidencia/` (pode ser anexada ou versionada): `aparelho.txt` com o serial trocado por um hash curto (`aparelho-xxxxxxxxxxxx`), fabricante, modelo, Android, API, ABIs, `ro.build.display.id` e SHA-256 do APK; `logcat-app.txt` só com as linhas do app; `tela.png`; `resultado.txt`;
- `privado/` (**não versionar**): serial, lista de aparelhos, logcat completo da janela (tem linhas de outros apps), saídas brutas do adb.

**Sem os scripts (Windows ou qualquer sistema):**
```bash
adb install -r formula1000-dev-debug-gradle.apk
adb shell am force-stop dev.formula1000.bootstrap
adb shell date +%s                                  # anote T0
adb shell monkey -p dev.formula1000.bootstrap -c android.intent.category.LAUNCHER 1
adb shell pidof dev.formula1000.bootstrap           # repita após 10 s: o PID precisa ser o mesmo
adb logcat -d -v threadtime -T T0.000 > logcat.txt   # não use "logcat -c"; filtre pelo PID antes de anexar
adb exec-out screencap -p > tela.png
```

**O que registrar no relatório da entrega (DEV-010):**
- aparelho (fabricante e modelo), versão do Android e API, build (sem serial nem outros identificadores do aparelho);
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
| `FALTA integridade …: SHA-256 … difere do fixado` | Entrada diferente da versão aprovada (binário do Godot, template ou distribuição do Gradle) | Reinstalar pela fonte oficial (`android_setup.sh`). Não sobrescrever os valores fixados |
| `FALTA gradle user home: configuração que o Gradle aplicaria a todo build` | `init.gradle`, `init.d/` ou `gradle.properties` no `GRADLE_USER_HOME` | Remover ou usar outro `GRADLE_USER_HOME` |
| `a saída já existe` (código 2) | `--out` aponta para um diretório existente | Usar um diretório novo |
| Arquivo novo em `tools/android/` não aparece no `git status` | A linha `android/` do `.gitignore` também casa com `tools/android/` | `git add -f`. Proposta TEC-001-PROP-01 |

## 6. Limpeza

Tudo fica em `$ANDROID_WORK` (SDK, cache do Gradle, distribuição do Gradle, keystore, APKs, registros de aparelho). Uma execução interrompida à força (por exemplo `kill -9`) pode deixar `run.*` em `$ANDROID_WORK` ou `.f1000-staging.*` ao lado da saída; podem ser apagados. Para recomeçar do zero, apague esse diretório. O repositório não recebe nenhum desses arquivos.
