# TEC-ANDROID-READY — Relatório da preparação do ambiente Android

Revisão 1.3 | 09/12/2026 (1.1: reexecução da tarefa, integridade das dependências, §7; 1.2: campos pendentes da 1.1 preenchidos com os resultados comprovados, após o parecer do ChatGPT no PR nº 58; 1.3: encerramento definitivo, §8: 11 artefatos restantes, keystore, caminhos de build, versões, verificação Gradle, roteiro do DEV-010 e comandos do criador) | Branch `tech/android-ready` (a partir da `main` `1cff3aa`) | Executor: FEM-CCD (Claude Code) | Status: **ambiente desta sessão PRONTO para a futura compilação** (`android_doctor.sh` com saída 0; cadeia de ferramentas e dependências Maven conferidas, §7).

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
| 3ª emissão (rev. 1.3) | Encerramento definitivo, objetivos 1–10 | §8: integridade 548/548 (§8.1); ambiente disponível (§8.2); keystore K-A (§8.3); caminho B recomendado (§8.4, §8.5); versões (§8.6); verificação Gradle V0/V1 (§8.7); roteiro E1–E12 (§8.8); comandos do criador (§8.9); decisões DC-01–DC-06 (§8.10); prontidão (§8.11) | `14`, `15` |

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
| AR-02 | **Keystore (PD-06).** O ambiente remoto não tem armazenamento seguro autorizado para um keystore estável e sua senha. Senha não se pede por chat | **Impedimento** para assinar com a chave estável nesta sessão | Build no computador do criador (caminho B, §4) ou mecanismo seguro autorizado pelo criador. Sem isso, só seria possível uma chave nova por sessão, contrária à PD-06. **Rev. 1.3:** solução recomendada K-A e caminho B (§8.3, §8.4), dependendo de DC-01 e DC-02 |
| AR-03 | ~~Cache Maven do Gradle ainda vazio e dependências não conferidas~~ **Resolvida nesta sessão na rev. 1.1 (§7.2):** o cache foi aquecido (311 componentes, 548 artefatos, todos com SHA-256 igual ao da metadata). 537 dos 548 tiveram o SHA-1 conferido com o publicado pelo repositório oficial, sem nenhuma divergência. Os 11 restantes não puderam ser confirmados por causa do limite do Maven Central (AR-09). Continua valendo para outra sessão: o cache se perde com o contêiner (AR-01), e o build propriamente dito continua sem `verification-metadata.xml` no repositório (TEC-001-PROP-06, PD-15). Ver AR-09 e AR-10 | Limitação residual | Na sessão do DEV-010, repetir o §7.2 ou usar a metadata gerada aqui como referência (AR-10) |
| AR-04 | Parte 2 de `test_android_tools.sh` (APK real, template recusado, catálogo e ABI adulterados, wrapper com hash errado) | Pendente | Na sessão do DEV-010, depois do build (`F1000_ANDROID_INTEGRATION=1`) |
| AR-05 | DEV-009 (PR nº 43) aberto e não integrado. Decisões (PRs nº 48 e 55) e especificação DEV-010 (PR nº 53) abertos | **Impedimento** de processo (C01, C02) | Integração e autorização do criador; CI verde da `main` no SHA do build |
| AR-06 | Variáveis da JVM vindas da sessão: `JAVA_TOOL_OPTIONS` (proxy e truststore) e `_JAVA_OPTIONS` (`-XX:DisableIntrinsic=_base64_encodeBlock,_base64_decodeBlock`) | Informativo | Não remover. Registrar no `build-info.txt` e no relatório do DEV-010 (complementa a A06 do PR nº 49) |
| AR-07 | Teste físico (D09, PD-11), Android 10 e as pendências R19 | **Impedimento** do ambiente (sem aparelho nem KVM) | Aparelho do criador |
| AR-08 | Artes aprovadas (PD-05, D07) e `applicationId` `com.formulaempire.manager` (PD-03, sem reserva garantida) | Pendente da DEV-010 | Fora desta tarefa |
| AR-09 | **Limite de requisições do Maven Central** (`repo.maven.apache.org`). Na rev. 1.1 o servidor respondeu 429 várias vezes, e uma vez 404 na sondagem do doctor (aviso transitório, §7.1). A primeira resolução do Gradle falhou por 429 em dois jars; a segunda, com `--max-workers=1`, passou. É limite do servidor para o endereço de saída compartilhado, não recusa do proxy. Por esse limite, na rev. 1.1, 11 artefatos Kotlin (`org.jetbrains.kotlin` 1.9.20 e 2.1.21, `kotlinx` atomicfu 0.17.3) ficaram sem a confirmação independente do SHA-1 (respostas 429 ou 404 no `.sha1`, evidência `11` §4). Para eles vale só a conferência local cache = metadata. O índice `search.maven.org` está bloqueado pela política de rede da sessão (403 do proxy) e não foi contornado. **Rev. 1.3:** os 11 foram conferidos pelo `.md5` oficial e 9 deles também por assinatura PGP; a JetBrains não publica `.sha1` para eles (§8.1) | Risco operacional | No build, reexecutar sem espelho, com `--max-workers=1` se houver 429. Não usar espelho não oficial. No caminho B (§4), a rede doméstica não divide o limite: lá, refazer a conferência dos 11 artefatos com o mesmo método da evidência `11` |
| AR-10 | `platform-tools` não tem versão fixada na especificação. O Google publicou a 37.0.4 depois da instalação (feita com a 37.0.3). Uma sessão nova instalará outra revisão | Achado fora do escopo, para decisão do criador | Propor ao criador fixar a revisão do `platform-tools` (como já se faz com build-tools e NDK) e, eventualmente, versionar uma `verification-metadata.xml` do Gradle. Nenhuma das duas mudanças foi feita aqui. **Rev. 1.3:** avaliação no §8.6 e no §8.7; recomendação: registrar as versões (DC-04) e usar a verificação V0 na v0.1.0 (DC-05) |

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
8. **Keystore estável de teste (PD-06).** Segue a §9 da especificação (K1–K7) e o §8.3 deste relatório. A revisão 1.0 trazia aqui um comando com o tipo padrão, o alias `fem-test` e senha implícita. Ele foi substituído na rev. 1.3, porque divergia do K1 (PKCS12, arquivo `f1000-teste.keystore`, alias escolhido pelo criador):

   ```bash
   mkdir -p ~/fem-keys && chmod 700 ~/fem-keys && cd ~/fem-keys
   keytool -genkeypair -storetype PKCS12 -keystore f1000-teste.keystore -alias <alias> -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Formula Empire Manager Teste"
   chmod 600 f1000-teste.keystore
   keytool -list -v -keystore f1000-teste.keystore -alias <alias> | grep -E "^Alias|SHA256:"
   ```

   - Sem `-storepass` nem `-keypass`: o `keytool` pede a senha no prompt, sem eco.
   - A senha nunca vai para o chat, para arquivos ou para o histórico.
   - Só o alias e a linha `SHA256:` são publicáveis.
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
| **Rev. 1.3:** `.md5` oficial e `gpg --verify` dos 11 artefatos restantes, mais 2 âncoras | 11 de 11 MD5; 9 de 11 PGP válidas; 0 divergências (evidência `14`) |
| **Rev. 1.3:** `android_doctor.sh` de disponibilidade, depois do reinício da sessão | PRONTO, saída 0, 56 OK (evidência `15`) |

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

Na rev. 1.3 a mudança continua documental, e por isso o `code-review` segue não aplicável. O eixo `security-audit` foi aplicado à gestão de segredos (keystore: §8.3, opções K-A a K-D, conferidas com a §9 da especificação e com a PD-06) e à cadeia de suprimentos (assinaturas PGP, §8.1). A revisão documental corrigiu o §4, passo 8, cujo comando de keystore divergia do K1 da especificação (tipo, nome do arquivo e alias), e conferiu os comandos do §8.9 contra o uso declarado em `build_android_apk.sh`, `verify_android_apk.sh`, `device_smoke_test.sh` e `test_android_tools.sh`.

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
| 12 | Integridade das dependências conferida | ⚠️ Parcial: a cadeia de ferramentas está 100 % conferida; no Maven, 537 de 548 confirmados, nenhuma divergência e 11 sem confirmação (AR-09). Não conta como concluído. **Rev. 1.3: concluído (§8.1, §8.11)** |
| 13 | `android_doctor.sh` PRONTO | ✅ |
| 14 | Testes das ferramentas sem APK e regressão do projeto | ✅ |

Regra da contagem: um item só conta quando está inteiramente cumprido e comprovado.

**Ambiente desta sessão: 13 de 14 itens, 93 %.** O único item incompleto é o 12, por causa dos 11 artefatos Maven sem confirmação. Nenhum componente falta e nada diverge: o ambiente gera o build tal como está.

Itens de fora do ambiente que ainda impedem gerar o APK v0.1.0:
- keystore estável da PD-06 (AR-02);
- integração dos PRs nº 43, 48, 53 e 55 e autorização formal do DEV-010 (AR-05);
- artes aprovadas e `applicationId` (AR-08).

Contando esses 3 itens, a prontidão para a geração do APK v0.1.0 é **13 de 17 itens, 76 %**. O teste físico (AR-07) vem depois da geração e não entra na conta.

## 8. Revisão 1.3: encerramento definitivo

Antes de começar, foi verificado o que já estava cumprido, para não repetir trabalho:
- Não houve reinstalação. O ambiente da sessão continuava presente depois do reinício do processo.
- Não houve nova resolução Gradle: o cache e a metadata da rev. 1.1 foram reaproveitados.
- `run_tests.sh` e `test_android_tools.sh` não foram repetidos: o código não mudou desde as evidências `12` e `13`, e esta revisão é só documental.

Foram executados apenas:
- a conferência dos 11 artefatos pendentes;
- um `android_doctor.sh` de disponibilidade.

### 8.1 Integridade dos 11 artefatos restantes (objetivo 1)

**Causa.** A listagem oficial do Maven Central mostra que a JetBrains publica, para esses arquivos, só `.md5` e `.asc` (assinatura PGP), sem `.sha1`. O 404 da rev. 1.1 era real (`x-amz-error-code: NoSuchKey`), não falha de rede.

**Conferência.**
- **11 de 11** conferem com o `.md5` oficial.
- **9 de 11** têm também assinatura PGP válida das chaves "Kotlin Release" (`2FBA29D0…9A87`) ou "Kotlin Libraries Release" (`BC900CD2…349D`).
- Os 2 jars sem assinatura obtida (`kotlin-stdlib-jdk7` e `-jdk8` 1.9.20) receberam 429 ou 404 do CDN no `.asc`, e para eles vale só o MD5.

**Chaves.** Vieram do `keyserver.ubuntu.com`. Não se achou página oficial acessível com as impressões: `keys.openpgp.org`, `search.maven.org` e `android.googlesource.com` estão bloqueados pela política de rede e não foram contornados. A âncora de confiança é que cada chave também assina um artefato cujo SHA-1 foi confirmado contra o `.sha1` oficial: `kotlin-stdlib-1.9.21-all.jar` e `kotlinx-coroutines-core-1.8.1.jar`.

**Total.** As **548 de 548** dependências Maven conferem com checksums publicados pelo repositório oficial: 537 por SHA-1 e 11 por MD5. **0 divergências.** O MD5 é fraco contra adulteração deliberada, e por isso a assinatura foi acrescentada onde estava disponível. Evidência `14`.

### 8.2 Disponibilidade do ambiente (objetivo 2)

Depois do reinício do processo da sessão, o `android_doctor.sh` voltou **PRONTO**, com saída 0: 56 OK, nenhuma FALTA e nenhum AVISO (evidência `15`).

Em disco ficam cerca de 3,7 GB fora do repositório:
- SDK e NDK, 2,9 GB;
- cache Gradle, 568 MB;
- downloads conferidos, 288 MB.

O ambiente continua **efêmero** (AR-01): some quando o contêiner for recolhido.

Observação nova: o `java` padrão do PATH desta imagem é o OpenJDK 21. Os scripts usam o `JAVA_HOME` (17), que o doctor confere. Quem compilar deve exportar `JAVA_HOME` sempre.

### 8.3 Keystore estável de teste: solução segura (objetivo 3)

| Opção | Avaliação | Situação |
| --- | --- | --- |
| **K-A. Computador do criador**, pasta offline, duas cópias offline e senha num gerenciador de senhas | Cumpre a PD-06 e a §9 (K1–K7). Não depende de rede nem de terceiros | **Recomendada** |
| K-B. GitHub Actions Secrets ou artefato no GitHub | A §9 proíbe o keystore em qualquer parte do GitHub (repositório, issue, PR, Actions, Secrets, release, gist) | Excluída |
| K-C. Configuração da nuvem desta sessão | Variáveis de ambiente ficam em texto simples, legíveis por qualquer comando da sessão. Os "network secrets" são cabeçalhos HTTP para hosts, não arquivos. A PD-06 manda não presumir armazenamento seguro remoto | Excluída |
| K-D. Cofre externo (gerenciador de segredos de nuvem) entregando arquivo e senha a uma sessão remota | Seria o "mecanismo seguro autorizado" da §9 (K4). Exige conta, credencial, novo host na rede e decisão do criador. É desproporcional para um keystore de teste | Não recomendada para a v0.1.0 |

**Armazenamento (K-A):**
- **Local de uso:** `~/fem-keys/f1000-teste.keystore` dentro do Ubuntu do WSL2.
  - Permissões: diretório `700`, arquivo `600`.
  - Fora do clone do repositório e fora de pastas sincronizadas (OneDrive, Google Drive).
  - Não em `/mnt/c`.
- **Cópias (K3):** duas, offline, por exemplo um pendrive e um segundo meio físico.
- **Senha:** só num gerenciador de senhas do criador, nunca no mesmo arquivo nem na mesma pasta das cópias.
- **Publicável:** só o alias e a linha `SHA256:` do certificado (K2), no PR de implementação.

**Reutilização a cada build:**
- K4 e K5 da especificação.
- Senha lida com `read -rs`, só na memória do terminal.
- Build sem `--keep-work`.
- Conferência da impressão antes e depois (AC-05).
- K6 ao final: `grep` da senha nos artefatos e `unset`.

**Perda ou vazamento:** K7.

### 8.4 Compilação remota × local (objetivo 4)

| Critério | Caminho A: sessão remota (esta) | **Caminho B: computador do criador (WSL2)** | Híbrido: build remoto e reassinatura local |
| --- | --- | --- | --- |
| Ambiente | Pronto e conferido (doctor 56 OK), mas efêmero | A preparar uma vez (§4, cerca de 4 GB de downloads) | Remoto pronto; no computador, só JDK 17 e build-tools (`apksigner`) |
| Keystore estável | **Não disponível**: K4 não satisfeito, AR-02 | No próprio computador (K-A) | No próprio computador |
| Conformidade com a especificação | Não cumpre C07 nem AC-05 sem K4 | **Cumpre** §8–§12 | **Não previsto:** exige revisar a §9, a §10 e a §12. O `build-info.txt` e o `verify_android_apk.sh` passariam a valer para outro APK |
| Rede | Maven Central com limite (AR-09) | Rede doméstica, sem o limite compartilhado | Remoto |
| Esforço do criador | Nenhum, mas não assina | Maior: preparação mais comandos por build | Médio: baixar o APK e rodar um comando de assinatura |
| Decisão nova do criador | Um mecanismo K-D | Nenhuma | Revisão da especificação |

**Recomendação:** **caminho B** para a v0.1.0. É o único que cumpre a especificação vigente sem decisão nova. O híbrido fica como opção de decisão do criador (DC-03), útil se a preparação no WSL2 se mostrar difícil.

### 8.5 Como o criador recebe o APK (objetivo 5)

No caminho B o APK já nasce no computador do criador, e nada trafega pela conversa além das evidências (§12 da especificação). O procedimento mais simples, recomendado:
1. O build grava tudo em `~/fem-out/v0.1.0-vc1/`, um diretório novo e fixo, passado com `--out`.
2. Para instalar e conferir a abertura (AC-15), o `device_smoke_test.sh` faz a instalação. O aparelho fica visível no WSL2 com o `usbipd-win` (`usbipd bind` e `usbipd attach --wsl`, no PowerShell como administrador).
3. Se o `usbipd-win` não funcionar, há uma alternativa sem WSL:
   - copiar o APK para o Windows: `cp ~/fem-out/v0.1.0-vc1/formula1000-dev-debug-gradle.apk /mnt/c/Users/<usuário>/Downloads/`;
   - conferir com `Get-FileHash -Algorithm SHA256`;
   - instalar com o `adb install` do platform-tools para Windows.

   Nesse caso, a AC-15 precisa ser executada pelo `device_smoke_test.sh` assim que a ponte funcionar, ou fica registrada como desvio. Não foi testado em Windows real.
4. Para a auditoria vão para a conversa: `build-info.txt`, `SHA256SUMS`, `.sha256`, `RESULTADO.txt`, `logs/` e as saídas da verificação. Nunca o keystore.

No híbrido (DC-03), o APK iria pela conversa (PD-14), com o Google Drive como alternativa, e seria conferido por `Get-FileHash` antes de instalar.

### 8.6 Fixação das versões das ferramentas (objetivo 6)

| Componente | Situação atual | Avaliação e recomendação |
| --- | --- | --- |
| Godot 4.7.2, templates, distribuição do Gradle 8.11.1, `gradle-wrapper.jar`, cmdline-tools | Fixados por hash (`android_common.sh`) | Adequado. Manter |
| AGP 8.6.1 e plugin Kotlin 2.1.21 | Fixados pelo `android_source.zip`, conferido por hash | Adequado. Manter |
| `build-tools;36.1.0`, `ndk;29.0.14206865` | Versão fixada; SHA-1 conferido pelo `sdkmanager` com o XML do Google | Adequado |
| `platforms;android-36` | Versão fixada, revisão não (hoje rev. 2) | Uma revisão nova do Google pode entrar sem aviso. Recomendação: registrar a revisão no relatório do DEV-010. Fixar exigiria mudar o script |
| `platform-tools` | Sem versão (AR-10). O `sdkmanager` só oferece a mais recente (37.0.4 hoje; instalada a 37.0.3) | Não entra no APK: só o `device_smoke_test.sh` usa o `adb`. Recomendação: **registrar, não fixar**. Fixar exigiria baixar o zip direto com hash (37.0.3: SHA-256 `21454814…50d1`), mudança de ferramenta que a PD-15 não autoriza |
| OpenJDK 17 | Pacote da distribuição; patch variável (17.0.21.1 aqui) | O AGP 8.6.1 aceita qualquer 17. Recomendação: registrar no `build-info.txt` (AC-08 já exige) e sempre exportar `JAVA_HOME` (§8.2) |
| shellcheck | 0.11.0 recomendado (A02 do PR nº 49) | Usar o binário oficial conferido se o `apt` trouxer o 0.9.0 |

**Conclusão:** os componentes que entram no APK já estão fixados. As únicas folgas (revisão do `android-36`, `platform-tools` e patch do JDK) são de baixo impacto. Para a v0.1.0 basta **registrá-las**. Fixá-las seria mudança de ferramenta, fora da PD-15 (DC-04).

### 8.7 Verificação permanente das dependências Gradle (objetivo 7)

| Opção | Como | Prós | Contras |
| --- | --- | --- | --- |
| **V0. Conferência antes do build** | Repetir o método do §7.2 e do §8.1 (resolução sem compilar e checksums oficiais) no dia do build, com o SHA-256 da metadata no relatório | Sem mudança de código; já comprovado aqui | Não impede o build se algo mudar; depende de disciplina |
| V1. `verification-metadata.xml` versionada | Guardar a metadata (311 componentes) e fazer o `build_android_apk.sh` copiá-la para a cópia do template. O Gradle passa a recusar qualquer artefato com hash diferente | Proteção automática e permanente | Muda script além do que a §7 da especificação permite. Um build real pode resolver artefatos que `help` e `aapt2` não cobriram e falhar fechado na primeira vez. Precisa de atualização a cada mudança de AGP ou Kotlin |
| V2. V1 com assinaturas PGP | `verify-signatures` e chaveiro | A mais forte | A maioria dos artefatos do Google Maven não publica `.asc`, o que exige exceções e manutenção maiores |

**Recomendação:**
- **V0 para a v0.1.0**, mantendo a limitação da PD-15 registrada.
- **V1 depois da v0.1.0**, como tarefa técnica própria e só com autorização do criador (DC-05). A metadata gerada aqui (SHA-256 `e8ba4b0b…26cc1`) pode servir de ponto de partida.

Nada foi implementado.

### 8.8 Roteiro definitivo do DEV-010 (objetivo 8)

| Etapa | Responsável | Ação | Portão |
| --- | --- | --- | --- |
| E1 | Codex, ChatGPT e criador | Concluir, auditar e integrar o DEV-009 (PR nº 43); CI verde na `main` | C01 |
| E2 | ChatGPT e criador | Auditar e integrar os PRs nº 48, 55 e 53. Decidir o destino deste PR nº 58 (DC-06) | C02, C03 |
| E3 | Criador | Responder às decisões do §8.10 | — |
| E4 | Criador | Autorizar a implementação do DEV-010 | Autorização |
| E5 | Executor (sessão remota; não precisa de keystore) | Branch `dev/010-apk-v0.1.0` a partir da `main`, limitada à §7 da especificação. Contagens esperadas: `run_tests.sh` igual ao CI; `test_android_tools.sh` 348 de 348 depois da troca das fixtures. PR, CI e auditoria | C04 |
| E6 | Criador (opcional) | Entregar as artes; o executor valida com `validate_art.py`. Sem artes, recursos padrão (PD-05) | AC-06 |
| E7 | Criador | Preparar o WSL2 (§4, passos 1 a 7); doctor PRONTO | C05, C06, C08 |
| E8 | Criador | Keystore K1–K3 (§8.3); publicar alias e `SHA256:` no PR de implementação | C07 |
| E9 | Criador | Autorizar o build citando o SHA auditado | C09 |
| E10 | Criador | Build e verificação (§8.9, bloco 3) | AC-01 a AC-14 |
| E11 | Criador | Aparelho: `device_smoke_test.sh` e testes F da §13 | C10, AC-15, AC-16 |
| E12 | Criador, depois executor | Enviar as evidências pela conversa. O executor confere AC-01 a AC-16 e publica o `DEV-010-RELATORIO.md`. Depois: auditoria do ChatGPT e autorização de merge | Parecer |

### 8.9 Comandos que o criador executará (objetivo 9)

**Bloco 1, preparação, uma vez:** §4, passos 1 a 7. No passo 6, o criador responde `y` só à `android-sdk-license`.

**Bloco 2, keystore, uma vez:** §4, passo 8. Depois, as cópias offline (K3).

**Bloco 3, a cada build,** no terminal do Ubuntu (WSL2):

```bash
cd ~/fem && git fetch origin && git checkout <SHA autorizado em C09>
git status --porcelain                      # esperado: nada
export GODOT=~/godot/Godot_v4.7.2-stable_linux.x86_64
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_SDK_ROOT=~/.cache/f1000-android/sdk
tools/android/android_doctor.sh             # esperado: RESULTADO: PRONTO

export F1000_DEBUG_KEYSTORE=~/fem-keys/f1000-teste.keystore F1000_DEBUG_KEYSTORE_USER=<alias>
read -rs F1000_DEBUG_KEYSTORE_PASS && export F1000_DEBUG_KEYSTORE_PASS   # senha sem eco
OUT=~/fem-out/v0.1.0-vc1                    # diretório novo; não pode existir
tools/android/build_android_apk.sh --out "$OUT"
APK="$OUT/formula1000-dev-debug-gradle.apk"
tools/android/verify_android_apk.sh "$APK"
F1000_ANDROID_INTEGRATION=1 F1000_TEST_APK="$APK" tools/android/tests/test_android_tools.sh
BT="$ANDROID_SDK_ROOT/build-tools/36.1.0"
"$BT/aapt2" dump badging "$APK" | grep -E "^package:|^application-label|^sdkVersion|^targetSdkVersion|^native-code|uses-permission"
"$BT/apksigner" verify --print-certs "$APK" | grep -i "SHA-256"   # igual ao SHA256 do K2 (AC-05)
(cd "$OUT" && sha256sum -c SHA256SUMS)
grep -rlF -- "$F1000_DEBUG_KEYSTORE_PASS" "$OUT"; echo "ocorrências: $?"   # esperado: nada listado e 1
unset F1000_DEBUG_KEYSTORE_PASS
tools/android/device_smoke_test.sh "$APK"   # aparelho ligado via usbipd-win (§8.5)
```

Atenção: se `F1000_DEBUG_KEYSTORE` não estiver exportada, o `build_android_apk.sh` gera e usa uma chave descartável. A comparação do `apksigner` com o K2 (AC-05) detecta esse erro. Um APK com impressão diferente não é entregue.

**Bloco 4, ponte USB** (PowerShell do Windows como administrador; uma vez por sessão do aparelho):

```powershell
winget install --exact dorssel.usbipd-win
usbipd list
usbipd bind --busid <BUSID>
usbipd attach --wsl --busid <BUSID>
```

No Ubuntu do WSL2, o `adb` pode exigir permissão no dispositivo USB (regras udev ou `adb` como root) depois do `attach`. Os blocos 1 a 4 não foram executados num Windows real.

### 8.10 Decisões necessárias do criador

| ID | Decisão | Recomendação do executor |
| --- | --- | --- |
| DC-01 | Confirmar o **caminho B** (computador do criador, WSL2) para o build da v0.1.0 | Confirmar |
| DC-02 | Confirmar o **armazenamento K-A** do keystore e escolher o **alias** (I17 da especificação) | Confirmar; alias livre |
| DC-03 | Usar ou não o **híbrido** (build remoto e reassinatura local), que exige revisar a especificação | Não, para a v0.1.0 |
| DC-04 | Fixar o `platform-tools`, a revisão do `android-36` e o JDK, ou só registrá-los | Só registrar |
| DC-05 | Autorizar, depois da v0.1.0, a tarefa técnica da verificação permanente V1 | Avaliar depois da v0.1.0 |
| DC-06 | Destino deste PR nº 58: integrar como registro, ou manter aberto como referência sem merge | Decisão do criador; o PR é só documental |

### 8.11 Prontidão atualizada

Com o §8.1, o **item 12** da tabela do §7.3 (integridade das dependências) passa a **concluído**: 548 de 548 conferidos com checksums oficiais e nenhuma divergência. O peso menor do MD5 nos 11 casos está registrado. Os demais itens seguem como no §7.3, e o §8.2 reconfirmou o doctor.

- **Ambiente desta sessão: 14 de 14 itens, 100 %.**
- **Prontidão para gerar o APK v0.1.0: 14 de 17 itens, 82 %.** Os 3 itens restantes estão fora do ambiente: keystore (AR-02), integração dos PRs e autorização do DEV-010 (AR-05), artes e `applicationId` (AR-08).

Observação: o ambiente remoto estar 100 % pronto não o torna o caminho do build, porque o keystore fica no caminho B (§8.4). Para o caminho B, a prontidão do computador do criador é 0 % até ele executar os blocos 1 e 2 do §8.9.
