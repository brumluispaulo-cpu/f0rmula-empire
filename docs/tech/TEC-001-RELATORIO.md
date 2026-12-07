# TEC-001 — Infraestrutura de compilação e exportação Android: relatório

**Status:** **APROVADO TECNICAMENTE** pelo ChatGPT no recorte de infraestrutura TEC-001 ([parecer final](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/15#issuecomment-7495448506), SHA `4c1d236`), com as ressalvas do §16. O merge foi autorizado pelo criador, condicionado ao CI verde do SHA documental final e sem novas alterações de código. Rodadas 2 (§14) e 3 (§15) concluídas. As seções 1 a 13 descrevem a rodada 1 e foram atualizadas onde as rodadas seguintes as alteram.
**Entrega:** TEC-001 (linha técnica independente).
**Data:** 07/12/2026.
**Branch:** `tech/001-android-build`. **PR:** nº 15.
**Base:** `main` @ `f5d7b13352fa63e5e2623bd9a77bd230f449146e`, merge do PR nº 9; CI da `main` verde, run 47814048671.
**Executor:** Claude (Claude Code, sessão na nuvem).
**Pendência tratada:** DEV-001-P01, exportação Android com Gradle e minSdk 29 ([DEV-001-AUDITORIA.md](../entregas/DEV-001-AUDITORIA.md)).

## 1. Resumo

- **O APK oficial com Gradle foi gerado.** O preset `Android Debug (Gradle, API 29)` foi usado sem alteração, com o SDK Android oficial e o Gradle 8.11.1 exigido pelo template 4.7.2.
- **Conformidade do APK.** Assinado (v2), `minSdk 29`, `targetSdk 36`, somente `arm64-v8a`, nenhuma `uses-permission`, paisagem, OpenGL ES 3.0 com renderizador `gl_compatibility`, 83.933.347 bytes. As 92 entradas dos nove catálogos foram lidas de dentro do APK pelo leitor de produção.
- **SHA-256 do APK entregue na rodada 2 (vigente):** `2431a1d1237dd11d47ac859b168a5d5422acec3ba63c32388d8723988f5c7da9`, gerado do commit `acb4fb5ad3b4e8ea6b68d8800b07a0269d94f8a7` (cabeça do PR depois do merge da `main`) com árvore limpa (§14.5). O APK da rodada 1 (`2d845349…4333`) fica substituído.
- **O bloqueio anterior (DEV-001, T8) era de rede.** `dl.google.com` era recusado pelo proxy do ambiente (HTTP 403). Com o host liberado, o build passou sem nenhuma alteração no projeto.
- **Instalação e abertura em Android real: NÃO executadas.** Não há aparelho nem aceleração de hardware (KVM) neste ambiente. O emulador oficial recusa a imagem ARM64 em host x86_64, e a imagem x86_64 do Android 10 não aceita APK só arm64 (§6). Foi entregue um procedimento executável (`device_smoke_test.sh`), testado com adb simulado. O critério "instalar e abrir em Android real" do P01, e os itens P05 e P06, **continuam pendentes**.
- **Ferramentas e testes.** Ferramentas em `tools/android/`: diagnóstico, preparação, compilação, verificação e teste em aparelho. A suíte das ferramentas tem 31 casos e 149 verificações aprovadas; 13 das 14 mutações foram detectadas e a restante é equivalente. A regressão do projeto passou com 220/220 testes e 3.333 asserções.
- **Isolamento.** Nenhum arquivo do núcleo, dos catálogos, da UI, do GDD, dos workflows ou dos presets foi alterado. As propostas fora do escopo estão no §10.

## 2. Ambiente e preparação

| Item | Situação inicial | Ação | Situação final |
| --- | --- | --- | --- |
| Godot 4.7.2-stable | Presente (`/root/godot`, SHA-512 conferido) | — | `4.7.2.stable.official.ed1daf0bf` |
| Export templates | Ausentes (pasta vazia) | `.tpz` oficial baixado (1.281.349.702 bytes), SHA-512 conferido com `SHA512-SUMS.txt`, extraídos só `android_*` e `version.txt` | `4.7.2.stable` |
| OpenJDK | Só 21 | `apt-get install openjdk-17-jdk-headless` | 17.0.21.1 (referência). O 21 também existe, e o diagnóstico o trata como aviso |
| Android SDK | Ausente | cmdline-tools 19.0 (SHA-256 e SHA-1 conferidos), `sdkmanager` | platform-tools 37.0.3, build-tools 36.1.0, platforms;android-36 rev. 2, NDK 29.0.14206865 ([lista](evidencias/TEC-001/sdk-pacotes-instalados.txt)) |
| Gradle | Wrapper do template (8.11.1). Havia um Gradle 8.14.3 em `/opt/gradle`, não utilizado | Baixado pelo wrapper | Distribuição com SHA-256 oficial `f397b287…151c6` |
| Rede/proxy | `dl.google.com`: `CONNECT tunnel failed, response 403`. `services.gradle.org`, `maven.google.com`, `repo.maven.apache.org`, `plugins.gradle.org` e GitHub: acessíveis | Criado um ambiente de nuvem **pessoal** ("F-rmula-1000-manager") com `dl.google.com` liberado. A sessão passou a usá-lo, com aprovação do usuário no cartão de confirmação | Todos acessíveis (`01-doctor.log`) |
| Licenças do Android SDK | Não aceitas | Aceitas pelo `sdkmanager --licenses` com **autorização expressa do criador** nesta sessão. O aceite automático tinha sido bloqueado pelo classificador do ambiente até a autorização | `licenses/android-sdk-license` |
| Permissões | Root no contêiner; sem `/dev/kvm`; CPU sem `vmx`/`svm` | — | Emulador indisponível (§6) |
| Disco | 60 GB livres | SDK com NDK e imagens: 9,9 GB; cache do Gradle: 1,2 GB | Tudo fora do repositório (`/root/android-work`) |

**Causa do bloqueio anterior (DEV-001 T8).** O DEV-001 registrou o proxy bloqueando `services.gradle.org`, `maven.google.com` e `dl.google.com`. Nesta sessão só `dl.google.com` estava bloqueado. Os outros hosts estavam liberados para gerenciadores de pacotes. O SDK oficial só é distribuído por `dl.google.com`. Liberado esse host, a primeira exportação Gradle passou sem ajuste.

## 3. Ferramentas (`tools/android/`)

| Arquivo | Função |
| --- | --- |
| `android_common.sh` | Versões fixadas do template 4.7.2 (AGP, Gradle, compile/target SDK, build-tools, NDK, Java), checksums oficiais, requisitos e funções (leitura de INI, verificação do preset) |
| `android_doctor.sh` | Diagnóstico somente leitura, com 9 grupos. Confere as versões fixadas contra o `config.gradle` real do template (para detectar troca de template) e o `gradle-wrapper.jar` contra o checksum oficial |
| `android_setup.sh` | Preparação idempotente. Templates (SHA-512), cmdline-tools (SHA-256 e SHA-1), pacotes do SDK. Exige `--accept-android-sdk-licenses`. Não instala JDK nem Godot. Recusa diretório de trabalho dentro do repositório |
| `build_android_apk.sh` | Fluxo completo descrito no README das ferramentas. Códigos de saída de 0 a 7. Sucesso exige saída 0 do Godot, `BUILD SUCCESSFUL`, ausência de `BUILD FAILED`, `Successfully completed Android gradle build`, APK presente, distribuição do Gradle com checksum oficial, APK conforme e `git status` inalterado |
| `verify_android_apk.sh` | 17 verificações (`05-verify.log`) |
| `device_smoke_test.sh` | Instalação e abertura via adb, com registro do aparelho (§6) |
| `tests/test_android_tools.sh` | Testes (§8) |
| `README.md` | Uso e códigos de saída |

**Preset de referência:** usado como está, `export_presets.cfg` sem diferença. A exportação Gradle passa ao Gradle `export_version_min_sdk=29`, `export_version_target_sdk=36` e `export_enabled_abis=arm64-v8a`, como registra o `04-export-gradle.log`.

## 4. APK gerado

| Campo | Valor |
| --- | --- |
| Arquivo | `formula1000-dev-debug-gradle.apk` (disponibilizado separadamente; não versionado) |
| SHA-256 | Rodada 2 (vigente): `2431a1d1237dd11d47ac859b168a5d5422acec3ba63c32388d8723988f5c7da9`. Rodada 1: `2d845349356c05a60ef7b7f4a447ea6358eb3456e19a72dca66b91f2fe084333` |
| Tamanho | Rodada 2: 83.966.106 bytes (meta ≤ 250 MB; 33,6 % da meta). Rodada 1: 83.933.347 bytes; a diferença vem do conteúdo da `main` incorporado pelo merge (implementação do DEV-005; do DEV-006, a `main` em `f4955ad` traz só a especificação, PR nº 17) |
| Pacote / versão | `dev.formula1000.bootstrap`, versionName `0.0.1-dev.1`, versionCode 1 (identificador provisório preservado) |
| minSdk / targetSdk / compileSdk | **29** / 36 / 36 |
| Arquitetura | `lib/arm64-v8a/` apenas (`libgodot_android.so`, `libc++_shared.so`) |
| Permissões | Nenhuma `uses-permission`. O atributo `android:permission="android.permission.DUMP"` no manifesto é a **proteção** do receptor `androidx.profileinstaller.ProfileInstallReceiver` (exige que quem chama tenha DUMP), não um pedido de permissão do app |
| Orientação | `screenOrientation=0` (landscape); `uses-feature android.hardware.screen.landscape` implícito |
| Renderizador | `uses-feature glEsVersion=0x00030000`; meta-data `org.godotengine.rendering.method=gl_compatibility` |
| Assinatura | APK Signature Scheme v2, keystore de depuração gerado fora do repositório. Certificado `CN=Android Debug, O=Android, C=US`, SHA-256 do certificado `57d76e65…af22` |
| Depuração | `android:debuggable=true` (build debug de teste, como determina o preset) |
| Páginas de 16 KB | `zipalign -c -P 16 4` aprovado; segmentos LOAD das `.so` alinhados em 0x4000 |
| Offline | Sem permissão de rede (`INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE` ausentes), por isso sem acesso à rede |
| Catálogos | 10 arquivos em `assets/data/catalogs/v1/`, byte a byte idênticos aos do repositório. Leitor de produção a partir do APK: `catalogVersion 1.0.0, 92 registros, 5 ofertas iniciais`; `category:f3000.annualCostCapCents = 2500000000` (TYPE_INT) |
| Conteúdo de desenvolvimento | Sem `tests/`, `tools/`, `docs/` e `.github/` nos `assets/` |
| Build | Gradle `BUILD SUCCESSFUL` (`assembleStandardDebug`), 10 s com cache; 29 s na primeira compilação completa (run2) |

Logs completos em [`evidencias/TEC-001/`](evidencias/TEC-001/): console, diagnóstico, importação, exportação Gradle, verificação e `build-info.txt`.

**Redação dos logs.** As linhas `Picked up JAVA_TOOL_OPTIONS/_JAVA_OPTIONS`, que trazem a configuração de proxy da JVM do ambiente de nuvem, foram substituídas por um marcador, e as sequências de cor ANSI foram removidas. Nenhuma outra linha foi alterada.

## 5. Verificação dos catálogos do DEV-004 dentro do APK

1. `verify_android_apk.sh` extrai `assets/` do APK.
2. Compara os dez JSON com `data/catalogs/v1/` (`cmp`).
3. Reempacota `assets/` em ZIP e monta o ZIP com `ProjectSettings.load_resource_pack` num projeto vazio, usando o mesmo `tools/pck_catalog_check.gd` do DEV-004, sem alteração.
4. O leitor executado é o **compilado no APK** (`.gdc`).
5. O sucesso exige saída 0, a linha final de sucesso, nenhum `SCRIPT ERROR` e a contagem `92 registros`.

**Controles negativos** (testes de integração, §8):
- Um APK com `categories.json` adulterado é recusado: catálogo diferente e assinatura inválida.
- Um APK com `lib/x86_64` extra é recusado.
- O template oficial `android_debug.apk` (minSdk 24, quatro ABIs, `com.godot.game`) é recusado.
- Um APK mínimo gerado com `aapt2 link` (permissão INTERNET, retrato, minSdk 24, sem assinatura) é recusado em cada item.

## 6. Emulador Android 10 e teste de abertura

Evidência completa: [`evidencias/TEC-001/emulador-android10.log`](evidencias/TEC-001/emulador-android10.log).

| Tentativa | Resultado |
| --- | --- |
| `emulator -accel-check` (emulador 37.3.10) | `KVM requires a CPU that supports vmx or svm`. Sem `/dev/kvm` |
| AVD `system-images;android-29;default;arm64-v8a` | `FATAL ... Avd's CPU Architecture 'arm64' is not supported by the QEMU2 emulator on x86_64 host` |
| AVD `system-images;android-29;default;x86_64`, `-accel off` | `ERROR ... Software CPU emulation (-accel off) is not supported. A hardware CPU accelerator is required` |
| ABIs da imagem x86_64 API 29 | `ro.product.cpu.abilist=x86_64,x86`. Mesmo com emulação forçada, um APK só `arm64-v8a` não instalaria (sem tradução ARM nessa imagem) |

**Conclusão.** Neste ambiente não é possível instalar nem abrir o APK. A emulação forçada por TCG (`ANDROID_I_WANT_MY_TCG=yes`) não foi tentada: não resolveria a incompatibilidade de ABI e não substituiria o critério do P06, que pede aparelho ou emulador Android 10 que execute o APK.

**Procedimento entregue** (manual §4):
- `device_smoke_test.sh`: aparelho via USB, API ≥ 29, arm64, registro de modelo/Android/build, instalação, abertura pelo LAUNCHER, processo vivo, logcat sem erro fatal, captura de tela.
- Testado só com adb simulado (§8). A linha `Godot Engine v4.7.2.stable` esperada no logcat segue o cabeçalho que o motor imprime ao iniciar e **ainda não foi observada num aparelho real**. Se a primeira execução real mostrar outra forma, o critério deve ser ajustado com essa evidência.
- Alternativa para emulador: host ARM64 com a imagem `arm64-v8a` do Android 10.

## 7. Reprodutibilidade

- **Mesma cópia de projeto, mesmo keystore:** três exportações seguidas geraram o mesmo SHA-256 (`859037e8…2d08`, na investigação inicial).
- **Cópias novas** (`build_android_apk.sh` copia e reimporta o projeto a cada execução): o SHA-256 muda a cada build (run2 a run4 e final).
  - A diferença está só em dois arquivos: `assets/.godot/exported/.../boot.scn` e `assets/assets.sparsepck`.
  - Na cena binária, a seção `node_ids` recebe valores novos a cada importação.
  - O `ui/boot/boot.tscn` versionado não guarda IDs, e re-salvar a cena com `ResourceSaver` numa cópia temporária não os persistiu.
  - Corrigir isso exigiria mexer na cena da UI ou no fluxo de importação, que estão fora do escopo (TEC-001-PROP-03).
- **Consequência:** o SHA-256 identifica **o artefato entregue**, não um build reprodutível bit a bit. A equivalência entre builds se comprova pelo `verify_android_apk.sh`: manifesto, bibliotecas e catálogos idênticos, com a mesma leitura de 92 registros.

## 8. Testes

### 8.1 Ferramentas (`tools/android/tests/test_android_tools.sh`)

**Parte 1, simulada:** sem rede e sem SDK; roda em qualquer Linux. Cobre:
- **Diagnóstico:**
  - dependências ausentes (9 itens);
  - Godot 4.6, JDK 11 e versão ilegível;
  - template com build-tools divergente e `gradle-wrapper.jar` divergente;
  - JDK 21 como aviso;
  - binário sem permissão de execução;
  - preset com `min_sdk 24`, sem Gradle, com `x86_64`, com `INTERNET`, com outro `unique_name`, ausente, duplicado ou com arquivo inexistente;
  - projeto com renderizador `mobile` ou em retrato;
  - argumento inválido.
- **Compilação:**
  - ambiente incompleto e preset inválido interrompem **antes** do Godot;
  - falha do Godot/Gradle;
  - exportação sem Gradle;
  - Gradle sem APK;
  - tempo esgotado;
  - distribuição do Gradle adulterada ou ausente;
  - APK gerado inválido;
  - saída ou diretório de trabalho dentro do repositório;
  - argumentos inválidos;
  - configuração global do editor intocada.
- **Verificação:** uso; arquivo inexistente; arquivo que não é ZIP; ferramenta ausente; `--expect-sha256` sem valor.
- **Preparação:**
  - licenças não aceitas não chamam o `sdkmanager`;
  - JDK ausente ou 11;
  - `.tpz` e cmdline-tools corrompidos são recusados e removidos;
  - diretório de trabalho dentro do repositório é recusado.
- **Aparelho:**
  - adb ausente; nenhum aparelho; aparelho não autorizado; dois aparelhos sem `--serial`;
  - API 28; aparelho sem arm64;
  - instalação recusada; app encerrado com SIGSEGV;
  - abertura simulada bem-sucedida em Android 10.
- **Estático:** shellcheck sem avisos e permissão de execução.

**Parte 2, integração** (`F1000_ANDROID_INTEGRATION=1`), com SDK, JDK e Godot reais:
- template oficial recusado;
- APK mínimo via `aapt2 link` recusado;
- APK real conforme (`--expect-sha256` e divergência);
- APK com catálogo adulterado recusado;
- APK com ABI extra recusado.

**Resultado:** `31 casos, 149 verificações, 149 aprovadas, 0 falhas` ([log](evidencias/TEC-001/tool-tests.log)).

**Falha real observada.** Na primeira compilação com cache do Gradle vazio, o Maven Central respondeu `429 Too Many Requests`. O script reportou `FALHA (código 4)` com o trecho do log, e a nova execução, um minuto depois, passou ([log da falha](evidencias/TEC-001/falha-real-maven-429-export-gradle.log)).

### 8.2 Mutações das ferramentas

Foram aplicadas 14 mutações isoladas ([tabela](evidencias/TEC-001/mutacoes-ferramentas.md)), cada uma desligando uma verificação: minSdk, `BUILD SUCCESSFUL`, preset, permissões, SHA-512 do template, saída dentro do repositório, comparação de catálogos, interrupção pelo diagnóstico, checksum do Gradle, wrapper do Gradle, aceite de licenças, processo vivo e API do aparelho.
- **13 foram detectadas** pela suíte.
- **M11 não foi detectada e é equivalente.** Ela removeu a conferência redundante das pastas `lib/`; a ABI extra continua recusada pelo `native-code` do `aapt2`, que deriva dessas pastas.

### 8.3 Regressão do projeto

`GODOT=… tools/run_tests.sh` na branch passou com exit 0: smoke `SUCESSO`; `34 arquivos, 220 testes, 220 aprovados, 0 falhos, 3333 asserções`; catálogos `SUCESSO`; PCK dos dois presets `SUCESSO`; controle negativo do PCK reprovando como esperado ([log](evidencias/TEC-001/regressao-run_tests.log)).

Nenhum arquivo testado pela suíte foi alterado. O `tools/run_tests.sh` não executa os testes do TEC-001, para não mudar o CI sem aprovação (TEC-001-PROP-04).

## 9. Revisão complementar (REF-001)

Os recursos do CCGS 1.3.0 foram lidos como texto em `/root/ccgs-1.3.0-ref`, fora do repositório, sem instalar o framework nem executar hooks ou scripts.

| Recurso | Aplicação | Achados aplicados |
| --- | --- | --- |
| `security-audit` (categorias 3, 4 e 6) | Scripts de preparação, compilação e verificação | **Cadeia de suprimentos.** O template não fixa `distributionSha256Sum`. A distribuição 8.11.1 baixada e o `gradle-wrapper.jar` foram conferidos contra os checksums oficiais do gradle.org e fixados. Divergência resulta em código 7 ou FALTA (testes e mutações M9/M10). Templates (SHA-512) e cmdline-tools (SHA-256 e SHA-1) conferidos antes do uso; arquivo corrompido é removido. **Segredos:** keystore e senha só fora do repositório; o arquivo de configuração do editor fica em diretório temporário com `chmod 600` e é apagado; os logs não contêm senha (verificado com grep). **Saída de terceiros:** o texto vindo de arquivos externos passa por `f1000_sanitize` antes de ir ao terminal |
| `code-review` | Todos os scripts | Diagnóstico antes do Godot (fail-fast); códigos de saída estáveis e documentados; sucesso exige marcadores positivos, não só a saída 0; testabilidade por injeção de caminhos (variáveis) e dependências simuladas; shellcheck limpo |
| `engine-reference/godot` | Mudanças do Android no 4.5–4.7 | O item "Android 16KB page support" levou à verificação de páginas de 16 KB (zipalign `-P 16` e alinhamento ELF), validada nos dois sentidos: o APK do projeto passa, e as bibliotecas 32 bits e x86 do template geram aviso. As APIs e opções do Godot usadas foram conferidas na documentação oficial 4.7 (`raw.githubusercontent.com/godotengine/godot-docs/4.7/tutorials/export/exporting_for_android.rst`), porque `docs.godotengine.org` não estava acessível |
| `godot-gdscript-specialist` | **Não aplicado** | Nenhum GDScript foi criado ou alterado. A verificação reutiliza `tools/pck_catalog_check.gd` sem modificação |

**Divergência registrada.** A página oficial 4.7 indica build-tools 35.0.1, platform 35 e NDK r28b. O `config.gradle` do template 4.7.2 exige build-tools 36.1.0, compileSdk 36 e NDK 29.0.14206865. O TEC-001 seguiu o template, que é o que o Gradle de fato usa; o diagnóstico confere essas versões no próprio template.

**Risco documentado, não corrigido.** `verify_android_apk.sh` executa o leitor que está dentro do APK. Isso é intencional, porque prova o pacote, mas exige usar a ferramenta só com APKs produzidos pelo build do projeto. Está registrado no README e no cabeçalho do script.

## 10. Propostas fora do escopo (para decisão do ChatGPT e do criador)

| ID | Proposta | Motivo e evidência |
| --- | --- | --- |
| TEC-001-PROP-01 | Trocar `android/` por `/android/` no `.gitignore` | A regra atual ignora `tools/android/` inteira. Os arquivos foram adicionados com `git add -f` (`git check-ignore -v tools/android/android_doctor.sh` → `.gitignore:15:android/`). Sem a mudança, um arquivo novo na pasta pode ficar fora do versionamento sem aviso |
| TEC-001-PROP-02 | Definir `application/config/icon` no `project.godot` | `ERROR: No project icon specified` na exportação (`04-export-gradle.log`). O APK usa o ícone padrão do template |
| TEC-001-PROP-03 | Investigar a persistência dos `node_ids` das cenas (reprodutibilidade bit a bit) | §7 |
| TEC-001-PROP-04 | Job de CI opcional para o build Android (SDK em cache) e para `tools/android/tests/test_android_tools.sh` (parte simulada) | Hoje as ferramentas só rodam localmente. Alterar workflows está fora do escopo |
| TEC-001-PROP-05 | Fixar `distributionSha256Sum` no `gradle-wrapper.properties` do template instalado | **Implementada na rodada 2 só no fluxo isolado**, como autorizou a auditoria (§14.2): o `gradle-wrapper.properties` da cópia temporária recebe a distribuição local conferida e o `distributionSha256Sum`. O template original, o preset e o projeto não mudam. Um `android/` versionado no projeto (fluxo do editor) continua sem o checksum |
| TEC-001-PROP-06 | Verificação das dependências do Gradle (`verification-metadata.xml`) | O cache de dependências (`$GRADLE_USER_HOME/caches/modules-2`: AGP, AndroidX, Kotlin) não é conferido pelo TEC-001. O Gradle confere o que baixa por HTTPS, mas um cache local adulterado seria usado. Fixar os checksums exige um `gradle/verification-metadata.xml` no template ou no projeto (fora do escopo); alternativa operacional: `GRADLE_USER_HOME` novo por build, à custa de baixar ~1,2 GB a cada vez |

## 11. Situação das pendências

| Pendência | Situação após o TEC-001 |
| --- | --- |
| DEV-001-P01 | **Parcialmente atendida.** Atendidos: exportação Gradle do preset com o SDK oficial e o Gradle do template; minSdk 29; só arm64-v8a; nenhuma permissão; versões; SHA-256; logs. **Falta:** instalar e abrir em Android real. Procedimento e script entregues. O encerramento é decisão da auditoria |
| DEV-001-P05 | Pendente (DEV-010): três faixas de aparelho. Procedimento no manual §4 |
| DEV-001-P06 | Pendente (DEV-010): Android 10 / API 29. O emulador é inviável neste ambiente (§6); exige aparelho ou host ARM64 |
| DEV-001-P02 a P04; DEV-002 R01 a R07; DEV-003 R-DEV003-01 a 04; DEV-004 R-DEV004-01 a 05 | Inalteradas |

## 12. Entrega do APK

- O APK não é versionado (`*.apk` no `.gitignore`) e está disponível separadamente, entregue ao criador nesta sessão, com o SHA-256 do §4. Na rodada 2 foi entregue o APK novo (`2431a1d1…7da9`), para o teste físico.
- Não foi publicado em release, artefato de CI nem serviço externo.

## 13. Confirmações

- **Não alterados:** GDD, código do núcleo, catálogos, UI, motor de corrida, workflows, `export_presets.cfg`, `project.godot` e `.gitignore`. Nenhuma branch DEV ou LAB foi tocada.
- **Arquivos novos:** só em `tools/android/` e `docs/tech/`, mais uma linha no registro de uso de `docs/REFERENCIAS-EXTERNAS.md`, como exige o `CLAUDE.md`.
- **Não versionados:** SDK, cache do Gradle, keystore, senhas, APKs e binários.
- **API mínima:** a API 29 foi preservada; nada foi rebaixado.
- **Aceite de licenças:** as licenças do Android SDK foram aceitas com autorização expressa do criador.
- **Ambiente de nuvem:** a sessão passou a usar um ambiente pessoal com `dl.google.com` liberado, aprovado pelo usuário.
- **Merge e próximas entregas:** nenhum merge. Nenhuma outra entrega foi iniciada.

## 14. Rodada 2 — correções do parecer de auditoria (C01, C02, C03)

Parecer: [comentário 7489031161 do PR nº 15](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/15#issuecomment-7489031161), sobre o SHA `89f8116`. Correções no mesmo PR: commit `430e370` (ferramentas e manual), `62320d4` (relatório e evidências) e `acb4fb5`, merge da `main` na branch. O merge foi necessário porque a `main` avançou (implementação do DEV-005 e especificação do DEV-006, PR nº 17; a implementação do DEV-006 não está na `main`) e o PR tinha conflito no registro de uso do REF-001, o que impedia o CI de `pull_request`; o conflito foi resolvido mantendo as linhas das duas linhas de trabalho. Nenhum arquivo do DEV-005 nem da especificação do DEV-006 foi alterado pelo TEC-001. Evidências: [`evidencias/TEC-001/rodada-2/`](evidencias/TEC-001/rodada-2/).

### 14.1 Ferramentas alteradas

Só `tools/android/` e `docs/`. Não foram alterados: GDD, código de produção, catálogos, UI, `export_presets.cfg`, `project.godot`, `.gitignore`, workflows, branches DEV ou LAB.

### 14.2 C01 — integridade do Gradle antes da execução

| Exigência | Implementação | Evidência |
| --- | --- | --- |
| Checksum conferido antes de executar código do Gradle | `android_setup.sh` baixa `gradle-8.11.1-bin.zip` para `$ANDROID_WORK/downloads` e confere o SHA-256 oficial (arquivo divergente é removido). O `android_doctor.sh` confere de novo. O build copia a distribuição, o binário do Godot e os quatro arquivos do template para um diretório privado da execução e confere **as cópias** (código 7 antes de o Godot abrir o projeto). Só as cópias conferidas são usadas | `02-integrity.log`; casos `entradas adulteradas` e `TOCTOU`; mutações R2-M01 e R2-M20 |
| PROP-05 no fluxo isolado, inclusive com cache existente | O template é instalado pelo script na cópia, a partir do `android_source.zip` conferido (sem `--install-android-build-template`). O `gradle-wrapper.properties` da cópia passa a ter `distributionUrl=file:<cópia conferida>`, `distributionSha256Sum=f397b287…` e `distributionBase/zipStoreBase=PROJECT`: a distribuição é sempre extraída num diretório novo dentro da cópia, **nunca** de `$GRADLE_USER_HOME/wrapper/dists`. O `gradle-wrapper.jar` extraído é conferido. O log da exportação precisa mostrar `Downloading file:` da cópia conferida; download pela rede é falha. Daemon do Gradle desligado | `02-gradle-wrapper.properties.original` e `.usado`; `04-export-gradle.log` (linha `Downloading file:/root/android-work/run.…/trusted/gradle-8.11.1-bin.zip`); mutações R2-M02 a R2-M04 |
| Caso negativo antes da execução | (a) distribuição com SHA-256 diferente do fixado: FALTA no diagnóstico e código 3, sem executar o Godot (`negativo-neg-dist.log`); (b) `init.d` no `GRADLE_USER_HOME`: código 3 (`negativo-neg-init.log`); (c) **wrapper real** do Gradle com `distributionSha256Sum` errado: `Verification of Gradle distribution failed!`, nada extraído (`negativo-wrapper-real-sha-errado.log` e caso de integração); (d) cópia privada adulterada depois de copiada (TOCTOU, simulada): código 7 antes do Godot | logs `negativo-*`; `tool-tests.log` |
| Configuração global do Gradle | `init.gradle`, `init.gradle.kts`, `init.d/` e `gradle.properties` no `GRADLE_USER_HOME` são FALTA no diagnóstico | casos `init.d` e `gradle.properties global` |
| Sem segredos nos logs | O build troca as linhas `Picked up JAVA_TOOL_OPTIONS/_JAVA_OPTIONS/JDK_JAVA_OPTIONS` por um marcador em todos os logs antes de exibi-los ou publicá-los, e confere que nenhuma restou (código 7). Senha do keystore só no arquivo de configuração temporário do editor; `grep` sem ocorrências nos logs | caso de sucesso (`segredo-simulado` ausente); mutação R2-M21 |
| Sem binários no git | APK, distribuição, templates, SDK e caches ficam em `$ANDROID_WORK` | `git status` |

**Limite declarado (nova proposta TEC-001-PROP-06, §10).** As dependências Maven do Gradle em `$GRADLE_USER_HOME/caches/modules-2` não são conferidas pelo TEC-001. O build usa esse cache como confiável.

### 14.3 C02 — publicação segura, integridade e rastreabilidade

| Defeito apontado | Correção |
| --- | --- |
| APK copiado para o nome final antes do verificador | O APK fica no diretório privado de execução até ser verificado. Só depois vai para o staging; o SHA-256 no staging tem de ser igual ao do arquivo verificado e ao relatado pelo verificador (R2-M07, R2-M09) |
| Saídas `.sha256` e `build-info` não conferidas | Cada escrita é conferida (`|| fail 7`); valores vazios no `build-info` são falha; `SHA256SUMS` de todo o conjunto é gerado e conferido com `sha256sum -c` no staging e de novo depois de publicado |
| `mkdir` da saída antes da rejeição de caminho interno | A validação vem antes de qualquer escrita. `ANDROID_WORK`, saída, `GRADLE_USER_HOME` e keystore são recusados se caírem no repositório |
| `inside_repo` falhava com diretório inexistente e symlink | `f1000_phys` usa `realpath -m`, que resolve symlinks e aceita componentes inexistentes (R2-M06; casos: saída por symlink, saída inexistente dentro do repositório, `GRADLE_USER_HOME` inexistente dentro do repositório, `ANDROID_WORK` por symlink) |
| `repo_state` só comparava texto do status | O snapshot combina `git status --porcelain`, o SHA-256 do **conteúdo** de cada arquivo rastreado ou não ignorado e a presença de `android/`, `build/` e `.godot/exported`. Uma alteração de conteúdo durante o build dá código 6 (R2-M08) |
| Mistura com execuções anteriores | Política explícita: a saída é sempre um diretório novo. Saída existente, inclusive symlink, é recusada com código 2 sem tocar nela. Padrão: `$ANDROID_WORK/out/<data>-<pid>` |
| Staging | Diretório `mktemp` (modo 700) ao lado da saída; publicação por `mv -T` (rename atômico no mesmo sistema de arquivos). Em falha, só `logs/` e `RESULTADO.txt` (`RESULTADO=FALHA`) são publicados, nunca um APK (R2-M10). Diretórios temporários removidos ao final |
| Proveniência | `build-info.txt` registra commit, árvore `limpa` ou `suja` (com a lista em `logs/00-arvore-suja.txt`), SHA-256 do manifesto da fonte (`source-manifest.sha256`, um SHA-256 por arquivo compilado), SHA-256 do Godot, do template, da distribuição e do wrapper, e checksums sobrescritos (vazio no build real) |

Testes: falha do verificador (código 5), verificador sem linha final (5), SHA relatado diferente (7), falha de hash no staging (7), falha de gravação de log (7), repositório alterado (6), falhas do Gradle (4); em cada uma, `RESULTADO=FALHA`, nenhum APK e nenhum resto de staging ou execução.

### 14.4 C03 — robustez do teste em aparelho

| Exigência | Implementação |
| --- | --- |
| Não apagar o log global; janela por PID e pacote | Sem `logcat -c`. O horário do aparelho (T0, `date +%s`) é lido antes da abertura; o logcat lido é `logcat -d -v threadtime -b main,system,crash -T T0.000`. Erro fatal conta só no PID novo (`FATAL EXCEPTION`, `Fatal signal`, `SIGSEGV`, `SIGABRT`, `SIGBUS`, `SIGILL`) ou em linhas que citam o pacote (ANR, `Process … has died`, `Process: <pacote>,`, tombstone `>>> <pacote> <<<`). A linha `Godot Engine v4.7.2.stable` tem de vir do PID novo (R2-M12 a R2-M14b) |
| Status do adb, logs válidos, timeout | Toda chamada ao adb passa por `timeout` (30 s; instalação 300 s) e tem o código conferido. `adb devices` com falha ou travado, e aparelho que não responde a `getprop`, são "ambiente indisponível" (código 3). O logcat precisa sair com 0 e ter linhas no formato threadtime; vazio ou ilegível é "abertura não comprovada" (R2-M17, R2-M19) |
| Espera positiva | Até `--wait` segundos (padrão 30) por um PID; depois o **mesmo** PID precisa continuar vivo por `--stable` segundos (padrão 10) (R2-M15) |
| Instalação separada da abertura | Fases com resultado próprio (`FALHA NA INSTALACAO` / `FALHA NA ABERTURA`). A instalação exige código 0 e `Success`, pacote presente e SHA-256 do `base.apk` igual ao do arquivo (aviso se o aparelho não tiver `sha256sum`) |
| Não confundir processo antigo com novo | `am force-stop` antes da abertura; o script confirma que não resta processo antigo e recusa um PID igual ao antigo ou ambíguo (R2-M16) |
| Identificadores anonimizados | `evidencia/aparelho.txt` usa um hash curto do serial e `ro.build.display.id` (não o fingerprint); `evidencia/logcat-app.txt` só tem linhas do app. Serial, lista de aparelhos e logcat completo ficam em `privado/`, que não deve ser versionado (R2-M18) |

Testes com adb simulado: log indisponível, log vazio e log fora do formato; `adb devices` com falha e travado; `getprop` sem resposta; instalação recusada, travada e com código ≠ 0 apesar de `Success`; APK instalado diferente; outro app com `FATAL EXCEPTION`, `SIGSEGV` e ANR (aprovado); app com SIGSEGV, `FATAL EXCEPTION` e ANR (reprovado); processo antigo que não encerra; PID antigo; dois PIDs; início tardio dentro do prazo; processo que morre na janela de estabilidade; `pidof` com falha; linha do motor de outro processo; relógio inválido.

**Teste físico: NÃO realizado.** Não há aparelho nem emulador ARM64 neste ambiente (§6). O formato `-T <segundos>.<ms>` do logcat e o uso de `sha256sum` e `pidof` no aparelho seguem a ajuda do logcat e do toybox do Android 10, mas **não foram observados num aparelho real**. A primeira execução física confirma ou ajusta esses pontos.

### 14.5 APK da rodada 2

- Gerado por `build_android_apk.sh` a partir do commit `acb4fb5ad3b4e8ea6b68d8800b07a0269d94f8a7` (cabeça do PR, com a `main` incorporada), árvore limpa. Ele contém o conteúdo de produção da `main` em `f4955ad` (inclusive a implementação do DEV-005; do DEV-006 há só a especificação, que não entra no APK); o TEC-001 não altera esse conteúdo.
- SHA-256 `2431a1d1237dd11d47ac859b168a5d5422acec3ba63c32388d8723988f5c7da9`, 83.966.106 bytes.
- Um primeiro APK da rodada 2, gerado de `430e370` antes do merge (`f3373635…6292`), foi substituído por este e não deve ser usado.
- `verify_android_apk.sh`: CONFORME (minSdk 29, targetSdk 36, só arm64-v8a, nenhuma permissão, paisagem, `gl_compatibility`, páginas de 16 KB, catálogos idênticos, 92 registros lidos do APK).
- Gradle `BUILD SUCCESSFUL` com a distribuição local conferida.
- Manifesto da fonte `5b15f256…17845`.
- Logs, `build-info.txt`, `SHA256SUMS` e `RESULTADO.txt` em `evidencias/TEC-001/rodada-2/`. Os arquivos ali são cópias dos publicados; `03-import.log` e `04-export-gradle.log` só tiveram as sequências de cor ANSI removidas, por isso não conferem com o `SHA256SUMS` original. Os demais conferem.
- O SHA-256 continua mudando a cada build de cópia nova (§7, PROP-03).

### 14.6 Testes, mutações e regressão

- `test_android_tools.sh` com integração e o APK da rodada 2, na cabeça do PR: **37 casos, 349 verificações, 349 aprovadas, 0 falhas** ([log](evidencias/TEC-001/rodada-2/tool-tests.log)). A parte simulada sozinha tem 31 casos e 318 verificações. Shellcheck sem avisos.
- Mutações da rodada 2: 22 aplicadas, todas detectadas; R2-M05 é equivalente (barrada pela segunda guarda) ([tabela](evidencias/TEC-001/rodada-2/mutacoes-ferramentas.md)).
- A suíte encontrou um defeito real durante a rodada: um `exit` dentro de um bloco `{ }` encerrava o build sem publicar a falha; foi trocado por um subshell.
- Regressão `tools/run_tests.sh` na cabeça do PR (com a `main` incorporada): exit 0; 48 arquivos, 298 testes, 298 aprovados, 4.801 asserções; catálogos e PCK com `SUCESSO` ([log](evidencias/TEC-001/rodada-2/regressao-run_tests.log)).

### 14.7 Revisão complementar (REF-001), rodada 2

Recursos lidos como texto em `/root/ccgs-1.3.0-ref`, sem instalar o framework nem executar hooks.

| Recurso | Aplicação | Achados e decisões |
| --- | --- | --- |
| `security-audit` (cadeia de suprimentos, exposição de dados, validação de entrada) | Build, setup, diagnóstico e teste em aparelho | Aplicados: conferência das cópias contra TOCTOU; recusa de init scripts no `GRADLE_USER_HOME`; redação das opções da JVM nos logs (o proxy do ambiente aparecia em `Picked up JAVA_TOOL_OPTIONS`); anonimização do serial; recusa de caminhos fora da lista `A-Z a-z 0-9 / . _ -` no `ANDROID_WORK`, que entra na URL `file:` do wrapper. Não aplicado (fora do escopo): conferência do cache de dependências, PROP-06 |
| `code-review` | Todos os scripts alterados | Corrigidos: `exit` em bloco `{ }`; saída de falha que poderia substituir um diretório criado durante a execução (agora nada é publicado); guarda para caminho de saída vazio. Mantido de propósito: a segunda guarda de saída existente (R2-M05) |
| `engine-reference/godot` | Exportação Android do 4.7 | O fluxo sem `--install-android-build-template` usa o template já instalado em `android/build` com `android/.build_version` igual à versão do editor, como a documentação oficial 4.7 descreve para builds Gradle; validado pelo build real |
| `godot-gdscript-specialist` | Não aplicado | Nenhum GDScript criado ou alterado |

## 15. Rodada 3 — resíduos do segundo parecer (C01, C02) e ajustes documentais

Parecer: [comentário 7491510682 do PR nº 15](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/15#issuecomment-7491510682), sobre o SHA `94abff8`. Só ferramentas (`tools/android/`) e documentação mudaram; o código, o preset e a fonte de produção não mudaram. Por isso o APK **não foi regenerado**: o APK vigente continua o `2431a1d1…7da9` (§14.5). Evidências: [`evidencias/TEC-001/rodada-3/`](evidencias/TEC-001/rodada-3/).

### 15.1 C01 residual — nenhum binário do Godot é executado sem conferência

| Ponto | Correção |
| --- | --- |
| `android_doctor.sh` executava `GODOT --version` antes de conferir a integridade | Nova função `f1000_verified_godot`: copia o binário para um diretório temporário (fora do repositório), confere o SHA-256 da **cópia** e só então a executa. Binário divergente vira FALTA com "binário NÃO executado" |
| O verificador voltava ao binário externo | `verify_android_apk.sh` usa a mesma função (cópia conferida no seu diretório temporário); o build passa a ele o Godot conferido da execução |
| Teste negativo | Executável adulterado que criaria um marcador se executado: o marcador não aparece no diagnóstico, no build (código 3) nem no verificador (caso de integração). Mutação R3-M01 detectada |

PROP-06 (cache Maven confiável) segue como limitação explícita, sem mudança.

### 15.2 C02 residual — redação antes de qualquer exibição e saída inválida nunca fica como sucesso

| Ponto | Correção |
| --- | --- |
| Diagnóstico e verificador exibidos antes da redação | Toda exibição passa por `show_log`, que redige todos os logs antes de mostrar qualquer linha |
| `fail` ignorava erro de redação | Redação com falha fechada: se algum arquivo não puder ser redigido ou restar uma linha de opções da JVM, nenhum log é exibido nem publicado; a saída recebe só `RESULTADO.txt` (FALHA, com o motivo "redação dos logs falhou") |
| `SHA256SUMS` divergente depois de publicar deixava APK e `RESULTADO=SUCESSO` | A saída, criada pela própria execução, é invalidada: APK, `.sha256` e `SHA256SUMS` removidos e `RESULTADO=FALHA`; se isso falhar, ela é renomeada para `*.INVALIDO-*`; em último caso, apagada. Saída preexistente continua recusada sem ser tocada |
| Testes | Segredo simulado no diagnóstico e no verificador (sucesso e falha): ausente do console e dos logs publicados; `sed` simulado que falha: código 7, sem segredo e sem logs; `sha256sum -c` simulado que falha só na saída publicada: código 7, sem APK, `RESULTADO=FALHA`. Mutações R3-M02 a R3-M04 detectadas |

**Hipóteses registradas.**
- **Ambiente confiável:** quem executa e o sistema local não são adversários durante a execução. As conferências detectam entradas adulteradas antes do uso, mas não protegem contra um processo com os mesmos privilégios alterando arquivos entre a conferência e o uso dentro do diretório privado da execução.
- **Sem garantia de durabilidade elétrica:** a publicação é atômica em relação a outras execuções (rename no mesmo sistema de arquivos), mas o script não força a gravação no disco (`fsync`). Uma queda de energia logo após a publicação pode deixar a saída incompleta; nesse caso, `sha256sum -c SHA256SUMS` na saída a denuncia.

### 15.3 C03 — ajuste de texto, sem ampliar o escopo

- Quando o aparelho não oferece `sha256sum`, o script diz "SHA-256 do APK instalado NÃO comprovado" e, se a abertura passar, informa à parte que a identidade do binário não foi comprovada.
- O `evidencia/resultado.txt` traz `identidade_apk_instalado=comprovada|nao_comprovada`, separado de `resultado=ABERTURA OK`. Mutação R3-M05 detectada.
- A robustez do C03 foi comprovada **só com adb simulado**. Não houve teste físico; a validação física continua pendente (P01 parcial, P05 e P06 pendentes).

### 15.4 Regressões direcionadas

- Suíte das ferramentas com integração (SDK, JDK e Godot reais, APK `2431a1d1…7da9`): **42 casos, 382 verificações, 382 aprovadas** ([log](evidencias/TEC-001/rodada-3/tool-tests.log)); só a parte simulada: 35 casos, 348 verificações. Shellcheck limpo.
- Mutações direcionadas R3-M01 a R3-M05: todas detectadas ([tabela](evidencias/TEC-001/rodada-3/mutacoes-ferramentas.md)).
- Diagnóstico real: `PRONTO`, com a versão lida da cópia conferida do Godot.
- `tools/run_tests.sh` não foi refeito localmente porque nenhum arquivo coberto por ele mudou; o CI do PR o executa.

### 15.5 Revisão complementar (REF-001), rodada 3

`code-review` e `security-audit` lidos como texto, aplicados só aos trechos alterados: execução apenas de binário conferido, redação com falha fechada e invalidação da saída. `engine-reference/godot` e `godot-gdscript-specialist`: não aplicáveis (nenhuma API do motor nem GDScript mudou).

### 15.6 Inalterados

PROP-01 a 04 e PROP-06 seguem como propostas. DEV-001-P01 continua parcial; P05 e P06 pendentes. Não foram alterados GDD, presets, `project.godot`, `.gitignore`, workflows nem código de produção. Sem merge e sem TEC-002.

## 16. Aprovação e ressalvas

**Parecer final:** [comentário 7495448506](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/15#issuecomment-7495448506), sobre o SHA `4c1d236d46cd6075fb920011f3ed1f672b8ed68a` (CI 47912258615 com sucesso).
- **Aprovado tecnicamente no recorte de infraestrutura do TEC-001.** C01 residual e C02 foram aceitos no ambiente confiável declarado. O C03 mantém a distinção entre identidade do APK instalado e abertura, sem teste físico.
- **Autorização do criador:** merge do PR nº 15 depois do CI verde no SHA documental final, sem novas alterações de código, seguido da regressão da `main`. O TEC-002 não deve ser iniciado até ter especificação.

**APK vigente, não regenerado:** 83.966.106 bytes, SHA-256 `2431a1d1237dd11d47ac859b168a5d5422acec3ba63c32388d8723988f5c7da9`, gerado da fonte `acb4fb5`. Essa fonte contém a especificação do DEV-006, não o código do DEV-006.

**Ressalvas e pendências preservadas:**
- **DEV-001-P01 parcialmente atendida.** Falta instalar e abrir o APK em Android real.
- **DEV-001-P05 e P06 pendentes:** três faixas de aparelho; Android 10 / API 29.
- **Sem teste físico.** A robustez do `device_smoke_test.sh` foi comprovada só com adb simulado.
- **Redação dos logs** limitada aos padrões cobertos: linhas `Picked up JAVA_TOOL_OPTIONS`, `_JAVA_OPTIONS` e `JDK_JAVA_OPTIONS`.
- **Hipóteses:** ambiente confiável durante a execução; sem garantia de durabilidade em queda de energia (sem `fsync`).
- **Cache de dependências Maven do Gradle não verificado** (TEC-001-PROP-06).
- **TEC-001-PROP-01 a 04 e PROP-06** seguem como propostas, não aplicadas.
- **Revisão do auditor:** estática e seletiva (código, relatório e CI). O auditor não executou SDK, Godot nem o APK.

