# TEC-ANDROID-READY — Relatório da preparação do ambiente Android

Revisão 1.2 | 09/12/2026 (1.1: reexecução da tarefa, integridade das dependências, §7; 1.2: campos pendentes da 1.1 preenchidos com os resultados comprovados, após o parecer do ChatGPT no PR nº 58) | Branch `tech/android-ready` (a partir da `main` `1cff3aa`) | Executor: FEM-CCD (Claude Code) | Status: **ambiente desta sessão PRONTO para a futura compilação** (`android_doctor.sh` com saída 0; cadeia de ferramentas e dependências Maven conferidas, §7).

A revisão 1.1 responde à segunda emissão da tarefa TEC-ANDROID-READY, que acrescentou o objetivo 9 (integridade das dependências) e pediu o percentual de prontidão. A tarefa já tinha sido executada (revisão 1.0, mesmo PR nº 58, sem parecer novo). O ambiente preparado continuava na sessão. Por isso a reexecução revalidou o estado, fechou a lacuna da AR-03 e atualizou este relatório no mesmo PR exclusivo, sem refazer a instalação.

Esta tarefa **não**:
- gerou APK;
- alterou código, presets ou `project.godot`;
- interferiu no PR nº 43;
- fez merge.

Também não gravou keystore nem credenciais.

**Referências:**
- PR nº 45: prontidão;
- PR nº 48: D01–D09;
- PR nº 49: preparação anterior;
- PR nº 53: especificação DEV-010, revisão 1.2, §8;
- PR nº 55: PD-01–PD-16, com o aceite das licenças pela PD-08 em `01e0cdee`.

Evidências: [`evidencias/ANDROID-READY/`](evidencias/ANDROID-READY/).

## 1. Resultado por objetivo

| Nº | Objetivo | Resultado | Evidência |
| --- | --- | --- | --- |
| 1 | Ambiente real | Ubuntu 24.04.5 x86_64; 42 GiB livres; sem KVM; `JAVA_TOOL_OPTIONS` (proxy e truststore) e `_JAVA_OPTIONS` definidos pela sessão | `01-ambiente.txt` |
| 2 | Godot 4.7.2 e templates | ✅ SHA-512 do zip igual ao do `smoke.yml`; SHA-256 do binário `8d106cbe…f71e` igual ao fixado; `4.7.2.stable.official.ed1daf0bf`. Templates conferidos pelo doctor (SHA-256 fixados) | `01`, `06` |
| 3 | OpenJDK 17 | ✅ 17.0.21.1 (`openjdk-17-jdk-headless` 17.0.21.1+2-1~24.04.1) | `01` |
| 4 | Servidores oficiais | ✅ **Caminho A disponível.** `services.gradle.org`, `dl.google.com`, `maven.google.com`, `plugins.gradle.org` e `github.com` acessíveis desde o início.<br>`repo.maven.apache.org` respondeu **429** (limite de requisições do servidor, não recusa do proxy) no doctor inicial e **OK** no final. Nenhuma restrição contornada | `01`, `02`, `06` |
| 5 | Gradle, SDK, NDK e Build Tools | ✅ Instalados:<br>• Gradle 8.11.1 (SHA-256 oficial);<br>• cmdline-tools 19.0 (`commandlinetools-linux-13114758`, SHA-256 `7ec96528…`);<br>• `build-tools;36.1.0`;<br>• `platforms;android-36` (rev. 2);<br>• `platform-tools` 37.0.3;<br>• `ndk;29.0.14206865`.<br>Todos fora do repositório, em `~/.cache/f1000-android` | `03`, `05` |
| 6 | Aceite restrito das licenças | ✅ Pelo procedimento da revisão 1.2 §8, passo 5 (detalhado no §2). Só `android-sdk-license` foi apresentada e aceita | `04`, `05` |
| 7 | `android_doctor.sh` | ✅ **RESULTADO: PRONTO**, saída 0, nenhuma FALTA e nenhum AVISO. O inicial tinha 9 FALTA e 1 AVISO de rede (429) | `02`, `06` |
| 8 | Testes das ferramentas Android sem APK | ✅ `test_android_tools.sh`, parte simulada: 35 casos, 348 verificações, 348 aprovadas, 0 falhas, com shellcheck 0.11.0. A parte 2 (integração) exige um APK real (`F1000_TEST_APK`) e **não foi executada**, por restrição da tarefa | `08` |
| — | Regressão do projeto (passo 7 do §8) | ✅ `tools/run_tests.sh`: 72 arquivos, 424 testes, 8551 asserções, 0 falhas, igual à contagem do CI da `main`. Smoke, catálogos e PCK com SUCESSO; o `[pck] FALHA` do log é o controle negativo esperado | `07` |
| 9 | Impedimentos restantes | §3 | — |
| 9 (2ª emissão) | Integridade das dependências | Rev. 1.1, §7.2: a cadeia de ferramentas está 100 % conferida; no Maven, 537 de 548 confirmados no repositório oficial, nenhuma divergência e 11 sem confirmação (AR-09) | `10`, `11` |
| 10 | Procedimento Windows/WSL2 | A rede **não** ficou bloqueada. O procedimento consta mesmo assim (§4), porque a PD-06 pode exigir o build na máquina do criador | — |

## 2. Aceite restrito das licenças (PD-08)

| Passo | Execução | Resultado |
| --- | --- | --- |
| 5a | `tools/android/android_setup.sh`, sem opção | Como esperado: templates já conferidos; Gradle e cmdline-tools baixados e conferidos por hash; parada na etapa de licenças com `RESULTADO: FALHA` ("licenças do Android SDK não aceitas; nenhum pacote do SDK instalado") |
| 5b | `sdkmanager --sdk_root=$ANDROID_SDK_ROOT platform-tools "build-tools;36.1.0" "platforms;android-36" "ndk;29.0.14206865"`, com um respondedor que lê o identificador de cada licença apresentada e responde `y` só a `android-sdk-license` e `N` a qualquer outra (script fora do repositório) | Uma única licença apresentada: `android-sdk-license`, texto datado de "January 16, 2019". Resposta `y`. Saída 0. **Não** foi usado `--accept-android-sdk-licenses` nem `sdkmanager --licenses` (I13) |
| 5c | `ls $ANDROID_SDK_ROOT/licenses/` | Só `android-sdk-license` |

O texto integral da licença ficou no log local, fora do repositório (SHA-256 registrado em `04`). A evidência versionada traz o identificador, a pergunta e a resposta.

## 3. Impedimentos e pendências restantes

| ID | Pendência | Tipo | Encaminhamento |
| --- | --- | --- | --- |
| AR-01 | **Ambiente efêmero.** SDK, NDK e Gradle (cerca de 3,2 GB em `~/.cache/f1000-android`) se perdem quando o contêiner for recolhido. A sessão de build precisa refazer o §8, com a política de rede da própria sessão | Operacional | Repetir o §8 da especificação. Leva alguns minutos e é idempotente. O aceite restrito se repete com o mesmo respondedor |
| AR-02 | **Keystore (PD-06).** O ambiente remoto não tem armazenamento seguro autorizado para um keystore estável e sua senha. Senha não se pede por chat | **Impedimento** para assinar com a chave estável nesta sessão | Build no computador do criador (caminho B, §4) ou mecanismo seguro autorizado pelo criador. Sem isso, só seria possível uma chave nova por sessão, contrária à PD-06 |
| AR-03 | ~~Cache Maven do Gradle ainda vazio e dependências não conferidas~~ **Resolvida nesta sessão na rev. 1.1 (§7.2):** o cache foi aquecido (311 componentes, 548 artefatos, todos com SHA-256 igual ao da metadata). 537 dos 548 tiveram o SHA-1 conferido com o publicado pelo repositório oficial, sem nenhuma divergência. Os 11 restantes não puderam ser confirmados por causa do limite do Maven Central (AR-09). Continua valendo para outra sessão: o cache se perde com o contêiner (AR-01), e o build propriamente dito continua sem `verification-metadata.xml` no repositório (TEC-001-PROP-06, PD-15). Ver AR-09 e AR-10 | Limitação residual | Na sessão do DEV-010, repetir o §7.2 ou usar a metadata gerada aqui como referência (AR-10) |
| AR-04 | Parte 2 de `test_android_tools.sh` (APK real, template recusado, catálogo e ABI adulterados, wrapper com hash errado) | Pendente | Na sessão do DEV-010, depois do build (`F1000_ANDROID_INTEGRATION=1`) |
| AR-05 | DEV-009 (PR nº 43) aberto e não integrado. Decisões (PRs nº 48 e 55) e especificação DEV-010 (PR nº 53) abertos | **Impedimento** de processo (C01, C02) | Integração e autorização do criador; CI verde da `main` no SHA do build |
| AR-06 | Variáveis da JVM vindas da sessão: `JAVA_TOOL_OPTIONS` (proxy e truststore) e `_JAVA_OPTIONS` (`-XX:DisableIntrinsic=_base64_encodeBlock,_base64_decodeBlock`) | Informativo | Não remover. Registrar no `build-info.txt` e no relatório do DEV-010 (complementa a A06 do PR nº 49) |
| AR-07 | Teste físico (D09, PD-11), Android 10 e as pendências R19 | **Impedimento** do ambiente (sem aparelho nem KVM) | Aparelho do criador |
| AR-08 | Artes aprovadas (PD-05, D07) e `applicationId` `com.formulaempire.manager` (PD-03, sem reserva garantida) | Pendente da DEV-010 | Fora desta tarefa |
| AR-09 | **Limite de requisições do Maven Central** (`repo.maven.apache.org`). Na rev. 1.1 o servidor respondeu 429 várias vezes, e uma vez 404 na sondagem do doctor (aviso transitório, §7.1). A primeira resolução do Gradle falhou por 429 em dois jars; a segunda, com `--max-workers=1`, passou. É limite do servidor para o endereço de saída compartilhado, não recusa do proxy. Por esse limite, 11 artefatos Kotlin (`org.jetbrains.kotlin` 1.9.20 e 2.1.21, `kotlinx` atomicfu 0.17.3) ficaram sem a confirmação independente do SHA-1 (respostas 429 ou 404 no `.sha1`, evidência `11` §4). Para eles vale só a conferência local cache = metadata. O índice `search.maven.org` está bloqueado pela política de rede da sessão (403 do proxy) e não foi contornado | Risco operacional | No build, reexecutar sem espelho, com `--max-workers=1` se houver 429. Não usar espelho não oficial. No caminho B (§4), a rede doméstica não divide o limite: lá, refazer a conferência dos 11 artefatos com o mesmo método da evidência `11` |
| AR-10 | `platform-tools` não tem versão fixada na especificação. O Google publicou a 37.0.4 depois da instalação (feita com a 37.0.3). Uma sessão nova instalará outra revisão | Achado fora do escopo, para decisão do criador | Propor ao criador fixar a revisão do `platform-tools` (como já se faz com build-tools e NDK) e, eventualmente, versionar uma `verification-metadata.xml` do Gradle. Nenhuma das duas mudanças foi feita aqui |

A A02 do PR nº 49 (shellcheck 0.9.0) não se manifestou nesta sessão: a imagem já trazia o 0.11.0.

## 4. Procedimento reproduzível no computador do criador (caminho B: Windows 10/11 com WSL2)

Este procedimento usa os mesmos scripts. A exportação manual pelo editor do Windows não é alternativa (especificação §8). Nada aqui grava no repositório o keystore, a senha ou o SDK.

1. **WSL2 com Ubuntu 24.04** (PowerShell como administrador): `wsl --install -d Ubuntu-24.04`. Reiniciar e criar o usuário Linux.
2. **No Ubuntu (WSL)**, trabalhar no sistema de arquivos Linux (`~/`), não em `/mnt/c`, por desempenho e permissões:

   ```bash
   sudo apt-get update && sudo apt-get install -y openjdk-17-jdk-headless unzip zip curl git xz-utils
   export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
   git clone https://github.com/brumluispaulo-cpu/F-rmula-1000-manager.git ~/fem && cd ~/fem
   git checkout <SHA da main autorizado para o build>
   ```

3. **Godot 4.7.2**, conferido pelo SHA-512 do `smoke.yml`:

   ```bash
   mkdir -p ~/godot && cd ~/godot
   curl -fsSLO https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
   echo "$(grep -m1 GODOT_SHA512 ~/fem/.github/workflows/smoke.yml | awk '{print $2}')  Godot_v4.7.2-stable_linux.x86_64.zip" | sha512sum -c -
   unzip -q Godot_v4.7.2-stable_linux.x86_64.zip && export GODOT=~/godot/Godot_v4.7.2-stable_linux.x86_64
   cd ~/fem
   ```

4. **shellcheck 0.11.0**, se o `apt` trouxer o 0.9.0. Usar o binário oficial do GitHub, com SHA-256 `8c3be12b…7198` (PR nº 49 §4), fora do repositório.
5. **Templates, Gradle e cmdline-tools:** `tools/android/android_setup.sh --templates-only`, depois `tools/android/android_setup.sh` (sem opção). É esperado parar nas licenças.
6. **Licenças, pelo próprio criador:**

   ```bash
   S=~/.cache/f1000-android/sdk
   "$S/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$S" platform-tools "build-tools;36.1.0" "platforms;android-36" "ndk;29.0.14206865" 2>&1 | tee ~/sdk-aceite.log
   ```

   Ler a licença e responder `y` só a `android-sdk-license`. Se aparecer outra, responder `N` e consultar a coordenação. Depois: `ls "$S/licenses/"`.
7. **Diagnóstico e testes:**
   - `tools/android/android_doctor.sh`: esperado `PRONTO`, saída 0;
   - `tools/run_tests.sh`: contagem igual à do CI;
   - `tools/android/tests/test_android_tools.sh`: 0 falhas.
8. **Keystore estável de teste (PD-06),** criado uma vez e guardado só nessa máquina, fora do clone:

   ```bash
   keytool -genkeypair -v -keystore ~/fem-keys/fem-test.keystore -alias fem-test -keyalg RSA -keysize 2048 -validity 10000
   ```

   - A senha é digitada no prompt e nunca vai para o chat nem para arquivos versionados.
   - O uso no build segue o §9 da especificação (`F1000_DEBUG_KEYSTORE` e variáveis da sessão local).
   - A impressão SHA-256 do certificado (`keytool -list -v`) é o único dado publicável.
9. **Compilação:** só com a autorização do DEV-010, pelos passos de build e verificação da especificação, fora desta tarefa.
10. **Aparelho:** o `adb` do WSL2 não enxerga USB sem ponte. Instalar o APK pelo Windows (`platform-tools` do Windows) ou usar `usbipd-win` para ligar o aparelho ao WSL e rodar `tools/android/device_smoke_test.sh`.

**Limitação:** este procedimento não foi executado num Windows real. Ele reproduz no WSL2 os mesmos comandos validados aqui em Ubuntu 24.04 x86_64.

## 5. Testes efetivamente executados nesta sessão

| Comando | Resultado |
| --- | --- |
| `sha512sum` do zip do Godot e `sha256sum` do binário | Iguais aos fixados |
| `tools/android/android_doctor.sh`, inicial | INCOMPLETO: 9 FALTA e 1 AVISO (429), saída 1 |
| `tools/android/android_setup.sh`, sem opção | FALHA esperada nas licenças, saída 1 |
| `sdkmanager` com aceite restrito | Saída 0; respostas `[('android-sdk-license', 'y')]` |
| `sdkmanager --list_installed` | Quatro pacotes nas versões especificadas |
| `tools/android/android_doctor.sh`, final | PRONTO, saída 0 |
| `tools/run_tests.sh` | SUCESSO: 424 testes, 8551 asserções |
| `tools/android/tests/test_android_tools.sh`, parte 1 | SUCESSO: 35 casos, 348 de 348 verificações |
| **Rev. 1.1:** `android_doctor.sh` | PRONTO, saída 0, 56 OK, nenhum AVISO (evidência `09`) |
| **Rev. 1.1:** `test_android_tools.sh`, parte 1 | SUCESSO: 35 casos, 348 de 348 (evidência `12`) |
| **Rev. 1.1:** `tools/run_tests.sh` | SUCESSO: 424 testes, 8551 asserções, 0 falhas (evidência `13`) |
| **Rev. 1.1:** resolução Gradle sem compilar e conferência de integridade | §7.2 (evidências `10` e `11`) |

Não executados:
- exportação do Godot e build do APK;
- `verify_android_apk.sh`;
- parte 2 das ferramentas;
- `device_smoke_test.sh`;
- testes em aparelho.

## 6. Revisão complementar (REF-001)

A mudança é documental e de evidências. Nenhum script, preset ou código foi alterado. O respondedor do aceite ficou fora do repositório. Por isso o `code-review` não se aplica.

Os recursos CCGS foram consultados como texto em `/root/ccgs-1.3.0-ref`. Eixo `security-audit` (cadeia de suprimentos e segredos):
- todos os downloads foram conferidos por hash fixado ou pelos checksums do repositório do Google, via `sdkmanager`;
- a verificação TLS foi mantida, sem espelho e sem contornar o proxy;
- nenhum keystore nem senha;
- o aceite das licenças ficou limitado à PD-08.

Na rev. 1.1 o mesmo eixo `security-audit` foi aplicado à categoria "Dependency and Supply Chain" do pacote: inventário das dependências (§7.2, 312 componentes) e verificação da origem de cada uma no repositório oficial. A busca de CVEs conhecidas por dependência não foi feita, porque está fora do objetivo 9 (integridade). Fica como recomendação para o DEV-010, sem identificador novo, porque não bloqueia a compilação.

## 7. Revisão 1.1: revalidação e integridade das dependências

Executado em 09/12/2026, no commit `420e7d6`, com a `main` ainda em `1cff3aa`. Nenhum PR referenciado (nº 43, 45, 48, 49, 53, 55) tinha sido integrado. O PR nº 58 não tinha parecer de auditoria.

### 7.1 Revalidação

| Verificação | Resultado | Evidência |
| --- | --- | --- |
| `android_doctor.sh` | PRONTO, saída 0: 56 OK, nenhuma FALTA e nenhum AVISO. Numa execução intermediária, `repo.maven.apache.org` deu AVISO transitório (HTTP 404 na sondagem), e a mesma URL respondeu 200 em seguida | `09` |
| `test_android_tools.sh`, parte 1 | SUCESSO: 35 casos, 348 de 348 verificações, 0 falhas | `12` |
| `tools/run_tests.sh` | SUCESSO: 72 arquivos, 424 testes, 8551 asserções, 0 falhas (igual ao CI da `main`) | `13` |

### 7.2 Integridade (objetivo 9)

| Item | Método | Resultado | Evidência |
| --- | --- | --- | --- |
| Godot, 4 arquivos dos templates, `gradle-wrapper.jar`, distribuição do Gradle 8.11.1 | SHA-256 contra os valores fixados em `android_common.sh` (doctor) | ✅ Todos iguais | `10` |
| cmdline-tools `13114758` | SHA-1 e SHA-256 do zip contra os fixados | ✅ Iguais | `10` |
| OpenJDK 17 (`openjdk-17-jdk-headless` e `-jre-headless` 17.0.21.1) | `dpkg --verify` | ✅ Nenhum arquivo com checksum divergente. Só três documentos ausentes, que a imagem exclui por `path-exclude=/usr/share/doc/*` | `10` |
| `build-tools;36.1.0`, `platforms;android-36` rev. 2, `ndk;29.0.14206865` | Novo download do zip oficial; SHA-1 contra o publicado em `repository2-3.xml`; comparação arquivo a arquivo (SHA-256) com o instalado | ✅ SHA-1 confere; 168, 11 342 e 9 692 arquivos idênticos | `10` |
| `platform-tools` 37.0.3 | O XML atual só lista a 37.0.4 (AR-10); comparação do zip oficial da 37.0.3 com o instalado | ✅ 12 arquivos idênticos. O SHA-1 da 37.0.3 foi conferido pelo `sdkmanager` na instalação | `10` |
| Dependências Maven do template Gradle (AGP 8.6.1, Kotlin, AndroidX) | Cópia do `android_source.zip` conferido numa pasta temporária fora do repositório, com o wrapper apontando para a distribuição local conferida, como faz o `build_android_apk.sh`. Execução de `gradlew --write-verification-metadata sha256,sha1 help`, que resolve as configurações **sem compilar**, e de uma tarefa que só resolve o `aapt2:8.6.1-11315950:linux`, que o AGP baixa durante a compilação. Depois, o SHA-1 de cada artefato foi comparado com o `.sha1` publicado pelo repositório de origem (Google Maven, Maven Central, Gradle Plugin Portal), e o SHA-256 do cache com a metadata | ⚠️ **Sem divergências, conferência independente parcial.** O cache tem os 548 artefatos de 311 componentes, todos com SHA-256 igual ao da metadata. **537 de 548 (98,0 %)** têm SHA-1 igual ao publicado pelo repositório oficial: 215 no Google Maven, os demais no Maven Central e no Plugin Portal. **0 divergências.** 11 artefatos Kotlin ficaram sem confirmação, porque o Maven Central respondeu 429 ou 404 ao `.sha1` em quatro passadas (AR-09) | `11` |

Nenhum APK foi gerado, nenhum preset ou arquivo do repositório foi alterado para isso, e o `GRADLE_USER_HOME` (`~/.cache/f1000-android/gradle`) continua sem init scripts nem `gradle.properties` globais, como o doctor confirma. A `verification-metadata.xml` gerada ficou fora do repositório. A evidência `11` traz o SHA-256 dela (`e8ba4b0b…26cc1`) e o método para gerá-la de novo. Versioná-la é decisão do criador (AR-10).

### 7.3 Percentual de prontidão

Critério: cada componente exigido pela especificação do DEV-010 (revisão 1.2, §8) para gerar o APK nesta sessão conta como um item. Os itens que não dependem do ambiente aparecem à parte.

| Nº | Item do ambiente | Situação |
| --- | --- | --- |
| 1 | Godot 4.7.2 conferido | ✅ |
| 2 | Templates de exportação 4.7.2 conferidos | ✅ |
| 3 | OpenJDK 17 | ✅ |
| 4 | Gradle 8.11.1 (distribuição e wrapper) conferido | ✅ |
| 5 | cmdline-tools | ✅ |
| 6 | `build-tools;36.1.0` | ✅ |
| 7 | `platforms;android-36` | ✅ |
| 8 | `platform-tools` | ✅ |
| 9 | `ndk;29.0.14206865` | ✅ |
| 10 | Licença `android-sdk-license` aceita (PD-08), e só ela | ✅ |
| 11 | Dependências Maven resolvidas e em cache | ✅ |
| 12 | Integridade das dependências conferida | ⚠️ Parcial: a cadeia de ferramentas está 100 % conferida; no Maven, 537 de 548 confirmados, nenhuma divergência e 11 sem confirmação (AR-09). Não conta como concluído |
| 13 | `android_doctor.sh` PRONTO | ✅ |
| 14 | Testes das ferramentas sem APK e regressão do projeto | ✅ |

Regra da contagem: um item só conta quando está inteiramente cumprido e comprovado.

**Ambiente desta sessão: 13 de 14 itens, 93 %.** O único item incompleto é o 12, por causa dos 11 artefatos Maven sem confirmação. Nenhum componente falta e nada diverge: o ambiente gera o build tal como está.

Itens de fora do ambiente que ainda impedem gerar o APK v0.1.0:
- keystore estável da PD-06 (AR-02);
- integração dos PRs nº 43, 48, 53 e 55 e autorização formal do DEV-010 (AR-05);
- artes aprovadas e `applicationId` (AR-08).

Contando esses 3 itens, a prontidão para a geração do APK v0.1.0 é **13 de 17 itens, 76 %**. O teste físico (AR-07) vem depois da geração e não entra na conta.
