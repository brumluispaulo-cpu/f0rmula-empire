# DEV-010 — Relatório de entrega: implementação (F3) do APK de teste v0.1.0

Status: **F3 integrada na `main` em `5a07237`** (#110, HEAD `edd7785`, parecer FEM-CCH favorável, D1-b aplicada). **F4 (§18, rev. 1.5): APK 0.1.0 compilado e entregue em 21/12/2026, na 3ª tentativa, no commit `1a504fb`, §9.** Aguardando auditoria. **F5 (§10, 22/12/2026): matriz C/A/N do teste físico das versões 0.1.0 a 0.1.2; aceite parcial, com os itens não testados listados para o criador** | Alvo: v0.1.0 | Data: 20–21/12/2026
Branch: `dev/010-apk-v0.1.0` | Base: `main` @ `9d0b0d6` (PR nº 106 integrado; especificação DEV-010 rev. 1.4 integrada em `9667a66`) | Executor: Claude
Especificação: [DEV-010.md](DEV-010.md), §7 | Autorização: criador, 20/12/2026 (FEM-CCD, F3 da ORG-005)

## 1. Resumo

| Item | Situação |
| --- | --- |
| Escopo | Só itens da §7: versão 0.1.0, pacote `com.motorsportempire.manager` (D1, opção b: ver §7), `min_sdk="33"` no preset 0, `F1000_MIN_SDK="33"`, asserções e fixtures dos testes, textos das ferramentas Android |
| Fora, por instrução do criador | Troca do nome exibido (`package/name` e as quatro chaves de marca da §3). Vai numa entrega separada, já com o nome Motorsport Empire (§5, PEND-DEV010-01) |
| Mantidos (I26) | `application/config/name="Fórmula 1000"` e o nome do preset 0, `Android Debug (Gradle, API 29)` |
| Proibições da §7 | Nenhum arquivo em `core/`, `simulation/`, `persistence/`, `data/`, `ui/` ou `localization/`. Regras, permissões e filtros sem mudança. Nenhuma lógica de script alterada |
| Testes | `run_tests.sh` **465/465** (10.132 asserções); `test_android_tools.sh` **348/348**; shellcheck 0.11.0 sem avisos em `tools/android/` |
| APK | **Não gerado.** A F4 depende de autorização específica (C05 a C10) |

## 2. Alterações

| Arquivo | Alteração | Item da §7 |
| --- | --- | --- |
| `export_presets.cfg` | Presets 0 e 1: `version/name` de `"0.0.1-dev.1"` para `"0.1.0"` (`version/code=1` já estava assim e fica, PD-09); `package/unique_name` de `dev.formula1000.bootstrap` para `com.motorsportempire.manager` (D1-b; a especificação previa `com.formulaempire.manager`). Só no preset 0: `gradle_build/min_sdk` de `"29"` para `"33"`. `package/name` continua `"Fórmula 1000 DEV"` (PEND-DEV010-01) | Linha `export_presets.cfg` |
| `project.godot` | Só `application/config/version` de `"0.0.1-dev.1"` para `"0.1.0"` (REQ-13, PD-04). `config/name` e as outras chaves não mudam | Linha `project.godot` |
| `tests/integration/test_t11_scope_regression.gd`, `test_dev004_t10_scope_export.gd`, `test_dev003_t10_scope.gd` | Só a asserção de `min_sdk` do preset 0: esperado `"33"`, mensagem citando a D04-R. O nome do preset e as demais asserções de escopo continuam | Linha dos testes de escopo |
| `tools/android/android_common.sh` | `F1000_PACKAGE="com.motorsportempire.manager"`, `F1000_MIN_SDK="33"` e o texto `"API mínima 33 (não reduzir)"` | Linha `android_common.sh` |
| `tools/android/device_smoke_test.sh` | Texto informativo: `(Android 13: mínimo aprovado, D04-R)`. A comparação `-ge "$F1000_MIN_SDK"` não muda | Linha `device_smoke_test.sh` |
| `tools/android/tests/test_android_tools.sh` | Só fixtures: pacote nas linhas 272, 694, 702–706, 833–834 e 882; `min_sdk` original 29→33 nas linhas 269 e 515 (a mutação para `"24"` continua); aparelho simulado 29/10→33/13 nas linhas 656 e 658 (o modo `api28` continua recusado); `api=33` (847); texto esperado "Android 13: mínimo aprovado" (841); rótulo do caso da linha 838 (N1). Nenhuma verificação removida: 348 antes e depois | Linha `test_android_tools.sh` |
| `tools/android/verify_android_apk.sh` (linha 4), `tools/android/android_doctor.sh` (linha 2) | Só comentários: "minSdk 33" e "API mínima 33, D04-R". O comentário da linha 3 do `build_android_apk.sh` cita o nome do preset e fica (I26) | Parágrafo de comentários "API 29" |

Não foram aplicados, por instrução do criador ("só a lista"): as quatro chaves de localização, `package/name`, a asserção "nome de trabalho" do `test_dev007_t02_menu.gd` (que depende das chaves e continua passando sem mudança) e a linha opcional do `README.md`.

## 3. Testes e evidências

Ambiente: sessão na nuvem, Linux. Godot 4.7.2-stable oficial: zip conferido pelo SHA-512 do `smoke.yml`, binário com SHA-256 `8d106cbe…f71e` (REQ-01). shellcheck 0.11.0 oficial (versão fixada pelo projeto).

| Teste | Resultado | Evidência |
| --- | --- | --- |
| `GODOT=… tools/run_tests.sh` | Saída 0. Smoke OK; **465 testes, 465 aprovados, 10.132 asserções**, 0 erros e 0 avisos fora de testes; 92 registros; PCK dos dois presets; controle negativo detectado | [`run-tests-resumo.log`](evidencias/DEV-010/run-tests-resumo.log) |
| `tools/android/tests/test_android_tools.sh` (shellcheck 0.11.0 no PATH) | Saída 0. **35 casos, 348/348**. Parte 2 (SDK real) pulada: depende de rede e SDK (C05) | [`android-tools-resumo.log`](evidencias/DEV-010/android-tools-resumo.log) |
| `shellcheck -x tools/android/*.sh tools/android/tests/*.sh` | Saída 0, sem avisos | idem |
| `android_doctor.sh --no-network` | Todas as linhas `config` OK, inclusive `gradle_build/min_sdk: 33` e `package/unique_name: com.motorsportempire.manager`. Resultado INCOMPLETO, como esperado: a sessão não tem JDK, SDK nem templates | [`doctor-config.log`](evidencias/DEV-010/doctor-config.log) |
| Regra do Godot para `min_sdk` | `export_plugin.cpp` da tag 4.7.2-stable, o mesmo arquivo da §4 (SHA-256 `b00c8a24…aa07f8`): mínimo 24 (`DEFAULT_MIN_SDK_VERSION`), `target_sdk` não pode ser menor que `min_sdk` (o padrão é 36), valor passado ao Gradle por `-Pexport_version_min_sdk`. O valor 33 é aceito | [`godot-min-sdk.log`](evidencias/DEV-010/godot-min-sdk.log) |

O runner reporta 21 instâncias ObjectDB e 11 recursos em uso no encerramento, as mesmas contagens da ressalva R-DEV010-GODOT-01 (§14 da especificação). Não houve mudança.

Batem com a reconferência 1.4 da §7: 465/465 e 348/348. A diferença é que esta implementação não troca as chaves de marca nem a asserção "nome de trabalho", e o resultado é o mesmo.

## 4. Critérios de aceitação e testes físicos

AC-01 a AC-16 e F00 a F21 exigem o APK. **Não foram executados.** Ficam para a F4, que depende de C05 a C10 e da autorização operacional do criador com o SHA a compilar (C09). O SHA-256 do APK, a impressão do certificado e o caminho A/B da §12 não se aplicam a esta fase.

## 5. Pendências e itens a decidir

| ID | Item | Situação |
| --- | --- | --- |
| **PEND-DEV010-01** | **Rótulo do APK.** A §3, a §7 e o REQ-13 preveem `package/name="Formula Empire Manager"` e as quatro chaves de marca. A decisão de 17/12/2026 (Motorsport Empire, registrada pelo PR nº 104) substituiu esse nome, e o criador mandou deixar a troca para uma entrega separada. Por isso o rótulo continua `Fórmula 1000 DEV` e as chaves continuam com o nome de trabalho | **A decidir pelo criador antes da F4:** compilar o APK v0.1.0 com o rótulo atual, ou integrar antes a entrega do nome (Motorsport Empire). Nos dois casos, o REQ-13 e a AC correspondente da especificação precisam de ajuste documental |
| **N2** (parecer FEM-CCH no PR nº 53) | Falta um caso-limite em API 32 no `test_android_tools.sh`: hoje só o modo `api28` testa a recusa abaixo do mínimo | **A decidir, não implementado.** Seria um modo `api32` no `adb` simulado e um caso esperando a recusa (`o APK exige API ≥ 33`). Isso amplia a §7 (verificação nova) e precisa de autorização |
| OBS-DEV010-01 | `shellcheck 0.11.0` acusa SC2164 em `tools/run_tests.sh:15` (`cd` sem `\|\| exit`). O arquivo é anterior a esta entrega e fica fora de `tools/android/` e da §7. A verificação do `test_android_tools.sh` não o cobre | Só registro, para decisão do criador. Não corrigido |
| PEND-DEV010-02 | A linha 62 do `README.md` chamava `dev.formula1000.bootstrap` de `applicationId` provisório | **Corrigida em 20/12/2026** (§8): agora cita `com.motorsportempire.manager` (D1-b). Só essa linha; sem mudança de marca |
| I27 | Registro normativo da D04-R nos documentos técnicos e históricos (TEC-001, P06 e outros) | Continua fora desta entrega. A tabela de precedência já foi corrigida pelo PR nº 106 |
| C04 | PR desta entrega com CI verde e parecer de auditoria | Em andamento |
| C05–C10, F4 | Ambiente, licenças, keystore, doctor 0, autorização com SHA, aparelho | Não iniciados |

## 6. Revisão complementar (REF-001)

**Limitação:** o zip CCGS 1.3.0 não estava disponível nesta sessão, então nenhum arquivo do pacote foi lido. A revisão seguiu os eixos que o CLAUDE.md atribui a `code-review`, `godot-gdscript-specialist` e `engine-reference/godot`. Para a API do motor, a fonte foi o código oficial do Godot 4.7.2-stable (instrução 8).

| Eixo | Conferência | Achado e tratamento |
| --- | --- | --- |
| `code-review` (escopo) | `git diff --name-only origin/main`: 10 arquivos, todos listados na §7. Nenhum caminho proibido | Sem achado |
| `code-review` (conformidade com a §7) | A §7 pede que as mensagens dos testes de escopo e o texto do `device_smoke_test.sh` citem a D04-R. A simulação da rev. 1.4 só dizia "decisão de 20/12/2026" | **Corrigido:** as três mensagens e o texto passam a citar a D04-R. Testes refeitos: 465/465 e 348/348 |
| `code-review` (cobertura) | Contagem de verificações do `test_android_tools.sh`: 348 antes e depois. A mutação para `min_sdk="24"` e o modo `api28` continuam recusados. Nenhuma ocorrência de "Android 10" sobra em `tools/android/` | Sem achado. Falta o caso-limite em API 32 (N2), que fica para decisão |
| `godot-gdscript-specialist` | As três mudanças em GDScript são só literais (`"33"` e a mensagem) em `t.eq` já tipados. Não há API nova, mudança de tipo ou efeito em runtime | Sem achado |
| `engine-reference/godot` | `gradle_build/min_sdk` no Godot 4.7.2: inteiro ≥ 24 e ≤ `target_sdk`; vazio usa 24 (preset 1, N3). `package/unique_name` já foi conferido na §4 | Sem achado |
| Shell (`shellcheck` 0.11.0) | `tools/android/` sem avisos | SC2164 em `tools/run_tests.sh`, anterior e fora do escopo: OBS-DEV010-01 |

Nenhuma recomendação que amplie o escopo foi aplicada.

## 7. Decisão D1 do criador: identificador do pacote (20/12/2026)

**Origem.** Parecer FEM-CCH no PR nº 110 (HEAD `1a76172`, favorável), item D1. Decisão do criador em 20/12/2026, 19:29 (BRT), registrada no PR: **opção (b)**. O `applicationId` passa a ser `com.motorsportempire.manager` antes do primeiro APK, por causa da marca Motorsport Empire (17/12/2026). A PD-03 e a §4 da especificação previam `com.formulaempire.manager`. Esta decisão substitui o valor só para o identificador. A especificação é histórica e não é reescrita aqui.

**Aplicação**, só nos pontos indicados pelo criador:
- `export_presets.cfg`: `package/unique_name` nos presets 0 e 1;
- `tools/android/android_common.sh`: `F1000_PACKAGE`;
- `tools/android/tests/test_android_tools.sh`: as fixtures que escrevem o pacote por extenso (linhas 272, 694, 702–706, 833–834 e 882);
- este relatório.

Nenhum teste GDScript cita o pacote. `package/name`, `config/name` e o nome do preset 0 não mudam.

**Forma, pelas regras de `is_package_name_valid` do Godot 4.7.2 (§4 da especificação).** `com.motorsportempire.manager` tem três segmentos, só letras minúsculas, cada um começando com letra, sem `$genname`. Passa em todas as regras. A disponibilidade em loja não foi verificada, com os mesmos limites da §4.

**Testes refeitos após a troca:**
- `run_tests.sh`: **465/465**, 10.132 asserções;
- `test_android_tools.sh`: **348/348**;
- shellcheck 0.11.0 sem avisos em `tools/android/`;
- `android_doctor.sh`: `OK config package/unique_name: com.motorsportempire.manager`.

Evidências em `evidencias/DEV-010/`, regeneradas.

**Busca de resíduos.** `git grep formulaempire -- ':!docs'` não acha nada. Dentro de `docs/`, o identificador antigo só aparece em documentos históricos, que ficam como estão:
- `DEV-010.md`, a especificação rev. 1.4;
- `DEV-010-DECISOES-COMPLEMENTARES.md`, a PD-03;
- `evidencias/DEV-010-spec/`, as simulações e o doctor da especificação;
- a seção 2 deste relatório, onde o valor antigo é citado como o previsto pela especificação.

O registro normativo da troca na especificação ou nas decisões (PD-03) fica para o criador decidir, junto com o I27.

## 8. F4 — preparação do ambiente (20/12/2026, sem build)

Autorização do criador de 20/12/2026 (FEM-CCD): preparar o ambiente sobre a `main` `5a07237` (C05, C06, C08) e corrigir a PEND-DEV010-02. **Não foram feitos:** keystore (C07), build, assinatura ou APK do jogo. A marca (DEV-011) não foi tocada. Evidências em [`evidencias/DEV-010/F4-preparacao/`](evidencias/DEV-010/F4-preparacao/).

**Caminho A:** esta sessão na nuvem, Ubuntu 24.04 x86_64, com o SDK em `~/.cache/f1000-android/sdk`. O ambiente é efêmero e se perde quando a sessão termina (§8.5).

### 8.1 Versões ([`versoes.log`](evidencias/DEV-010/F4-preparacao/versoes.log))

| Componente | Versão e conferência |
| --- | --- |
| JDK | OpenJDK 17.0.21.1 (pacote `openjdk-17-jdk-headless` do Ubuntu). A imagem trazia só o 21 |
| Godot | 4.7.2-stable oficial; zip pelo SHA-512 do `smoke.yml`, binário SHA-256 `8d106cbe…f71e` (REQ-01) |
| Templates | `Godot_v4.7.2-stable_export_templates.tpz` conferido por SHA-512 (`android_setup.sh`): `android_source.zip`, `android_debug.apk`, `android_release.apk`, `version.txt` |
| Gradle | `gradle-8.11.1-bin.zip`, SHA-256 `f397b287…e151c6` (o oficial fixado) |
| cmdline-tools | 19.0 (`commandlinetools-linux-13114758_latest.zip`, conferido por SHA-256 e SHA-1) |
| SDK | `platform-tools` 37.0.3, `build-tools;36.1.0`, `platforms;android-36` (rev. 2), `ndk;29.0.14206865` |
| shellcheck | 0.11.0 oficial, só na sessão (PD-15) |

### 8.2 C05 — rede ([`rede-c05.log`](evidencias/DEV-010/F4-preparacao/rede-c05.log))

| Host da §8 | Resultado |
| --- | --- |
| `github.com` e redirecionamentos de release | OK: templates e distribuição do Gradle baixados e conferidos |
| `services.gradle.org` | OK. Redireciona para `github.com/gradle/gradle-distributions`. O proxy recusa `downloads.gradle.org`, mas ele não é usado |
| `dl.google.com`, `maven.google.com`, `plugins.gradle.org` | OK (200) |
| `repo.maven.apache.org` (e `repo1.maven.org`) | **Intermitente.** Alterna entre 200 e **HTTP 429** do Cloudflare da Sonatype: "Your ip has exceeded rate limits". É limite de taxa do próprio site sobre o IP de saída compartilhado da sessão, não recusa do proxy |

**C05: cumprida com ressalva.** O doctor saiu sem aviso de rede na segunda execução. Na primeira, avisou do 429 (ambos os logs anexados). **Risco para o build:** o Gradle baixa dependências do Maven Central na F4, e um 429 durante o build faz a compilação falhar. Nada foi contornado: sem espelho, sem cache trazido de fora, sem desligar TLS (§8). Se o 429 persistir na F4, o caminho B (computador do criador) evita o IP compartilhado.

### 8.3 C06 — licenças ([`setup-5a.log`](evidencias/DEV-010/F4-preparacao/setup-5a.log), [`sdkmanager-licencas.log`](evidencias/DEV-010/F4-preparacao/sdkmanager-licencas.log))

- **5a.** `tools/android/android_setup.sh`, sem opção. Instalou e conferiu templates, Gradle e cmdline-tools, e parou como previsto: `FALHA: licenças do Android SDK não aceitas; nenhum pacote do SDK instalado` / `RESULTADO: FALHA`. A opção `--accept-android-sdk-licenses` **não** foi usada (I13).
- **5b.** `sdkmanager` com só os quatro pacotes do TEC-001.
  - Primeira execução com resposta `N`, para ler as licenças: apareceu **uma única licença, `android-sdk-license`**, que cobre os quatro pacotes.
  - Segunda execução com `y` a essa licença, amparada na PD-08 (o criador já declarou o aceite), com `N` preparado para qualquer outra. Nenhuma outra apareceu.
  - Os quatro pacotes foram instalados.
- **5c.** `$ANDROID_SDK_ROOT/licenses/` contém **só `android-sdk-license`**.

**C06: cumprida**, dentro do alcance da PD-08.

### 8.4 C08 — doctor ([`doctor-saida0.log`](evidencias/DEV-010/F4-preparacao/doctor-saida0.log))

`tools/android/android_doctor.sh`, com `JAVA_HOME` (JDK 17), `ANDROID_SDK_ROOT` e `GODOT`, sobre a `main` `5a07237`: **saída 0, `RESULTADO: PRONTO`, 0 avisos**. A única linha não-OK é `INFO kvm: /dev/kvm ausente`: não há emulador neste host, o que não é requisito. **C08: cumprida.**

### 8.5 Testes do ambiente ([`testes.log`](evidencias/DEV-010/F4-preparacao/testes.log))

- `run_tests.sh` na `main` `5a07237`: **465/465**, 10.132 asserções, saída 0 (§8, passo 7).
- `test_android_tools.sh` com `F1000_ANDROID_INTEGRATION=1` e o SDK real: **38 casos, 366/366** (§8, passo 8).
  - Os três casos de integração rodaram: recusa do template oficial, recusa de um APK-fixture mínimo e o wrapper real do Gradle, que aceita só o SHA-256 fixado.
  - O APK-fixture é um manifesto de teste gerado pelo `aapt2` num diretório temporário, sem código do jogo e sem assinatura, feito para ser recusado. Não é build do jogo.
  - Os casos com APK real ficaram pulados, porque `F1000_TEST_APK` não foi definido.

### 8.6 O que falta para C07, C09 e C10

| Condição | Falta |
| --- | --- |
| **C07** keystore | O criador escolhe o alias (K1, K2) e registra a concordância com a exposição transitória da senha (K5) **antes** de qualquer assinatura. Keystore e senha ficam só no mecanismo local da §9, nunca no chat, no PR ou nos logs. Ponto decisivo: esta sessão é efêmera e na nuvem, e a §8 diz que, no caminho B, o keystore não sai do computador do criador. Num keystore **estável**, o criador precisa decidir onde ele vive: na sessão (caminho A; ele se perde com a sessão, a menos que haja um mecanismo seguro autorizado) ou no computador dele (caminho B; o build assinado acontece lá, I16) |
| **C09** autorização operacional | Comentário do criador no PR de implementação autorizando a sessão de build e **citando o SHA a compilar**: hoje `5a07237`, ou o SHA que resultar se #112 (CI), DEV-011 (marca, opção A) ou esta correção do README entrarem antes |
| **C10** aparelho | Aparelho do criador com Android 13+ (API 33) e um computador com `adb` para F00–F21. Esta sessão não tem aparelho nem `/dev/kvm`: os testes físicos são no computador do criador |
| Decisão pendente | PEND-DEV010-01 (rótulo `Fórmula 1000 DEV` × DEV-011 antes da F4). Define o SHA da C09 |

### 8.7 Se a F4 for feita no computador do criador (caminho B)

Linux ou WSL2 com Ubuntu 24.04, a partir de um clone da `main` no SHA autorizado:
1. `sudo apt install openjdk-17-jdk-headless`; Godot 4.7.2-stable oficial conferido pelo SHA-512 do `smoke.yml`; shellcheck 0.11.0 se for rodar os testes das ferramentas.
2. `export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64`.
3. `tools/android/android_setup.sh` (5a: termina em FALHA nas licenças, como esperado).
4. `"$HOME/.cache/f1000-android/sdk/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$HOME/.cache/f1000-android/sdk" "platform-tools" "build-tools;36.1.0" "platforms;android-36" "ndk;29.0.14206865" 2>&1 | tee sdkmanager.log`. Ler e responder `y` só a `android-sdk-license`; a qualquer outra, `N`.
5. `ls "$HOME/.cache/f1000-android/sdk/licenses/"` e `tools/android/android_doctor.sh` até `RESULTADO: PRONTO` sem aviso.
6. Parar aí: C07 (§9) e C09 antes do build.

## 9. F4 — compilação do APK 0.1.0 (21/12/2026, DEV-010 §18)

Autorização C09 do criador (FEM-CCD, 21/12/2026): compilar no SHA `1a504fb` da `main` (#116 integrado; DEV-010-M integrada em `e20d5c0`), conforme a §18 da revisão 1.5, **com concordância expressa ao recorte do K5 da 18.2**. Maven: até 3 tentativas com 15 min de intervalo. Entrega nesta conversa. Caminho A, sessão na nuvem do Claude Code.

### 9.1 Resultado

| Item | Valor |
| --- | --- |
| Resultado | **SUCESSO na 3ª tentativa** (`build_android_apk.sh` saída 0, `RESULTADO=SUCESSO`) |
| Commit (C09, AC-01) | `1a504fb2b47cab7febfbaf1c62bde15537c43eb9`, árvore limpa; CI da `main` [50716996119](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50716996119) verde |
| APK | `formula1000-dev-debug-gradle.apk` (nome do gerador, §12), **84.124.980 bytes** |
| **SHA-256 do APK** | **`7340cf7c72372b670e436e2bfb2a295e00cd9c7b527b36f65f25ca16e000b491`** |
| Certificado | alias `motorsportempire-teste-010`, `CN=Motorsport Empire Teste`, RSA 2048, válido de 21/12/2026 a 08/05/2054. **Chave não estável, descartada** (18.2) |
| **SHA-256 do certificado (K2 = AC-05)** | **`E5:6E:30:6F:F5:52:89:70:61:0A:9D:35:B8:BC:81:64:1E:F8:A5:47:6C:A3:8F:57:67:8E:76:FC:7C:60:8E:35`** |
| Manifesto da fonte | `c6e1b5219ebfe650029b321c75799289ea86c2848240057b5e095a182c9f19dc` |
| Entrega (PD-14, 18.3) | APK e `.sha256` enviados como arquivo na conversa da sessão do build, a partir de uma cópia conferida pelo `SHA256SUMS` |

### 9.2 Tentativas (18.3: falha por 429 é falha da §10; `versionCode` inalterado)

| # | Início (UTC) | Resultado | Causa | Evidência |
| --- | --- | --- | --- | --- |
| 1 | 02:54 | FALHA, código 4, sem APK | HTTP 429 do `repo.maven.apache.org` em 4 artefatos do classpath do Gradle (`kotlin-stdlib-1.9.20`, `kotlin-klib-commonizer-api-2.1.21`, `jimfs-1.1`, `dagger-2.28.3`). O doctor da execução avisou 429 | [`tentativa-1/`](evidencias/DEV-010/F4-build/tentativa-1/) (`RESULTADO.txt`, `logs/`) |
| 2 | 03:11 | FALHA, código 4, sem APK | HTTP 429 em 2 artefatos do runtime (`kotlinx-coroutines-android-1.6.4`, `kotlin-stdlib-2.1.21`); o classpath já resolvia pelo cache | [`tentativa-2/`](evidencias/DEV-010/F4-build/tentativa-2/) |
| 3 | 03:27 | **SUCESSO** (Gradle em 54 s) | — | [`tentativa-3/`](evidencias/DEV-010/F4-build/tentativa-3/) |

Cada tentativa gerou uma chave nova (impressões das falhas em `tentativa-N/03-k2.txt`), apagada ao fim. Nenhuma tentativa precisou do host `central.sonatype.com` (A4).

### 9.3 Procedimento (18.2, invocação única)

O roteiro [`roteiro-build_f4.sh.txt`](evidencias/DEV-010/F4-build/roteiro-build_f4.sh.txt) roda os oito passos da 18.2 numa só invocação em segundo plano:
1. senha por `openssl rand -hex 24`, só em variável;
2. `keytool -genkeypair … -storepass:env/-keypass:env`;
3. K2;
4. build sem `--keep-work`;
5. §10.5;
6. §10.6, com a senha retirada do subprocesso;
7. AC-03 a AC-07, AC-12 a AC-14;
8. K6 sobre a saída, a cópia de entrega e as evidências, depois `unset` e remoção do keystore.

`set +x` e `umask 077`. Nenhum comando ou saída registrado contém a senha. Depois de cada tentativa: `LIMPEZA: senha retirada do ambiente; keystore e temporários da chave removidos`, sem diretório de execução residual.

### 9.4 Critérios AC-01 a AC-14

| ID | Resultado | Evidência (em `tentativa-3/`) |
| --- | --- | --- |
| AC-01 | OK: `commit=1a504fb…`, `arvore=limpa` | `build-info.txt` |
| AC-02 | OK: `verify_android_apk.sh` **CONFORME**. Assinatura v2, pacote `com.motorsportempire.manager`, minSdk 33, targetSdk 36, nenhuma permissão, só arm64-v8a, GLES 3.0, 84 MB ≤ 250 MB, 92 registros. **Orientação:** a atividade `MAIN`/`LAUNCHER` é o alias `com.godot.game.GodotAppLauncher`, com `targetActivity` `com.godot.game.GodotApp`, e esta tem `android:screenOrientation=0` (paisagem) | `05-verify.log`, `07-badging.txt`, `07-xmltree.txt` (linhas 40–58) |
| AC-03 | OK: `versionCode='1' versionName='0.1.0'` (primeiro APK entregue) | `07-badging.txt` |
| AC-04 | OK: `application-label:'Motorsport Empire'` (também em todas as localidades) | `07-badging.txt` |
| AC-05 | OK: `apksigner` saída 0, `Verified using v2 scheme: true`, 1 signatário. Impressão `e56e306f…7c608e35` **igual** à do K2 | `07-apksigner.txt`, `03-k2.txt` |
| AC-06 | OK, temporário: ícone e splash padrão do motor (PD-05). O aviso aparece como `ERROR: No project icon specified…` no log, sem impedir a exportação | `04-build.log` |
| AC-07 | OK: `sha256sum --strict -c SHA256SUMS` saída 0. O SHA-256 isolado bate com o `.sha256`, o `build-info.txt`, o `RESULTADO.txt`, o `SHA256SUMS` e o `05-verify.log` | `08-sha256sums-check.txt`, `SHA256SUMS`, `RESULTADO.txt` |
| AC-08 | OK: Godot 4.7.2 (SHA-256 `8d106cbe…f71e`), JDK 17.0.21.1, build-tools 36.1.0, android-36, NDK 29.0.14206865, AGP 8.6.1, Gradle 8.11.1, hashes da distribuição, do wrapper e do template | `build-info.txt` |
| AC-09 | OK: `run_tests.sh` em `1a504fb`, saída 0, **469/469** (10.359 asserções); CI `smoke` da `main` verde | [`run-tests-1a504fb.log`](evidencias/DEV-010/F4-build/run-tests-1a504fb.log) |
| AC-10 | OK: `test_android_tools.sh` com integração, 38 casos, **366/366** | `06-android-tools.log` |
| AC-11 | Informativo: `páginas 16 KB: segmentos LOAD … alinhados em ≥ 0x4000` e `zipalign -c -P 16 4` aprovado | `ac11-16kb.txt`, `05-verify.log` |
| AC-12 | OK: NDK presente; nenhum `Unable to strip` nos logs | `logs/` |
| AC-13 | OK: inspeção K6 de arquivos (nenhum keystore, `.tres`, `.properties` ou `editor_settings` na saída nem na cópia) e **busca literal com saída 0** sobre a saída, a cópia de entrega e as evidências; `git status` limpo; nenhum keystore no Git | `saida-roteiro.log`, `10-k6-arquivos.txt` (vazio) |
| AC-14 | OK: manifesto de fontes sem `tests/experiments` nem diagnóstico TEC-002.1; cena principal `res://ui/composition/app_root.tscn`; o verificador confirma `sem tests/, tools/, docs/ ou .github/` | `05-verify.log`, `saida-roteiro.log` |

C08: doctor com saída 0 e `RESULTADO: PRONTO` antes do build ([`doctor-c08.log`](evidencias/DEV-010/F4-build/doctor-c08.log)). Os doctors das tentativas 1 e 2 avisaram 429, confirmando a A3: o critério de parada é o build. C06: a mesma sessão do #113, com `licenses/` contendo só `android-sdk-license`.

### 9.5 Ocorrência no roteiro (não no APK) e decisão de entrega

Na tentativa 3, **uma** conferência do roteiro marcou FALHA: `AC-02 minSdk 33 e targetSdk 36`. O padrão procurava `^sdkVersion:'33'`, como o comando da §11, mas o `aapt2` do build-tools 36.1.0 imprime `minSdkVersion:'33'` (`07-badging.txt`, linha 3). O APK está conforme nesse ponto por três fontes: o `verify_android_apk.sh` (`OK minSdk: 33`), o `badging` e o `xmltree` (`minSdkVersion(0x0101020c)=33`).

Por desenho, o roteiro removeu a cópia de entrega ao ver a falha. Depois da análise, a cópia foi refeita a partir da saída publicada e intacta, e conferida pelo `SHA256SUMS` original (`11-entrega-recopia.txt`: APK, `.sha256`, `build-info.txt` e `RESULTADO.txt` OK). Os bytes são os mesmos que a busca K6 já tinha inspecionado na saída e na primeira cópia.
- Não houve 4ª compilação, nem nova chave.
- Pendência **PEND-DEV010-F4-01**: a linha `grep -E "^package:|^application-label|^sdkVersion|…"` da §11 deve aceitar `minSdkVersion`, já que o `aapt2` 36.1.0 não imprime `sdkVersion`. Correção documental, para decisão do criador.

### 9.6 Evidências ([`evidencias/DEV-010/F4-build/`](evidencias/DEV-010/F4-build/))

- Os logs vêm dos diretórios de saída, cópias derivadas com uma redação: os caminhos absolutos da sessão foram trocados por `<scratchpad>` e `<repo>`. Por isso os arquivos de `logs/` não batem byte a byte com o `SHA256SUMS`. A conferência do original está em `08-sha256sums-check.txt` e `11-entrega-recopia.txt`.
- Nada de senha, keystore ou temporário do editor. Os arquivos acrescentados depois da busca K6 (`saida-roteiro.log` e `11-entrega-recopia.txt`) são saídas do próprio roteiro, que nunca imprime a senha.

### 9.7 Pendências e próximos passos

| ID | Item |
| --- | --- |
| C10 / 18.4–18.5 | Instalação no Realme RMX5070 pelo celular (F00 primeiro; desinstalar `dev.formula1000.bootstrap`; conferir o SHA-256 acima, ou registrar como declarado) e a matriz C/A/N, com o criador |
| PEND-DEV010-F4-ADB | Itens N da 18.5 (AC-15; F10, F11, F14, F18, F21; partes de F01 e F08) |
| PEND-DEV010-F4-01 | Padrão `sdkVersion` → `minSdkVersion` no comando da §11 (9.5) |
| R-C05-429 | Maven Central com 429 intermitente: 2 de 3 tentativas falharam. O cache Gradle da sessão é efêmero |
| N2, OBS-DEV010-01, I27 | Continuam a decidir |

### 9.8 Revisão complementar (REF-001)

O zip CCGS continua indisponível (limitação registrada). Eixos usados como texto: `security-audit` (senha e keystore), `code-review` (roteiro fora do repositório) e `engine-reference/godot`.

| Eixo | Conferência | Resultado |
| --- | --- | --- |
| `security-audit` | Senha só em variável, entregue por `:env`. Nunca no argv do `keytool`, em comando registrado ou em saída. K6 com saída 0 nas três tentativas. Keystore em diretório `700` fora do repositório, removido; `umask 077` | Sem achado |
| `code-review` | shellcheck 0.11.0 sem avisos no roteiro; `bash -n` OK | Um defeito: padrão `sdkVersion` (9.5), registrado |
| `engine-reference/godot` | O aviso de ícone do 4.7.2 sai como `ERROR:` sem impedir a exportação; a atividade de entrada é um alias (`GodotAppLauncher` → `GodotApp`) | Coerente com a AC-02 e a AC-06 |

## 10. F5 — aceite da fundação: matriz C/A/N do teste físico (22/12/2026)

Entrega documental. Não muda código, não gera APK e não faz merge.

**Fonte.** O registro contínuo do criador (Google Doc), lido em 22/12/2026. Entram as entradas de teste físico de 21/12/2026: 0.1.0 (com capturas), 0.1.1 às 18:05, a sessão das 20:20 e 0.1.2 às 22:00. Também entram as decisões das 18:54, 23:30 e 23:36. Nada foi reexecutado pelo executor. Esta seção só organiza o que o criador relatou.

**Aparelhos e versões.**

| Versão | Código | Commit | Teste físico |
| --- | --- | --- | --- |
| 0.1.0 | 1 | `1a504fb` | 21/12, com capturas |
| 0.1.1 | 2 | relatório no #124 | 21/12, 18:05, relato |
| 0.1.2 | 3 | `fd3ac44` | 21/12, 22:00, relato |

O aparelho de aceite é o Realme RMX5070 (§9.7). A captura do F00, com modelo e versão do Android, não consta do registro.

**Legenda.**

- **C**: executado no celular, conforme a 18.5. A coluna "Evidência" diz se houve captura ou só relato no registro.
- **R**: executado e reprovado. O defeito ficou registrado.
- **A**: aproximado.
- **N**: não executável sem `adb`.
- **—**: não consta do registro.

A sessão das 20:20 não indica a versão instalada; está entre o teste da 0.1.1 (18:05) e o da 0.1.2 (22:00). **O criador confirma qual era.**

### 10.1 Matriz por tema (versões 0.1.0 a 0.1.2)

| # | Tema | 0.1.0 | 0.1.1 | 20:20 (versão a confirmar) | 0.1.2 | Evidência | Situação |
| --- | --- | --- | --- | --- | --- | --- | --- |
| T01 | Abertura e menu `Motorsport Empire` em paisagem | C | — | — | — | Capturas 0.1.0 | Conforme |
| T02 | Tutorial bloqueado com motivo | C | — | — | — | Capturas 0.1.0 | Conforme |
| T03 | Configurações: idioma, texto, 30/60 FPS, volumes com aviso de sons futuros, gravação | C | — | — | — | Capturas 0.1.0 | Conforme. O achado UX-UI-01 ("Sem alterações" em três linhas) foi corrigido na 0.1.1 (#121); a revalidação física não consta |
| T04 | Criação: nome, país, símbolo, pintura, infraestrutura, resumo com custos e caixa | C | — | — | — | Capturas 0.1.0 (Elite: 30 mi − 3,9 mi = 26,1 mi) | Conforme. O achado UX-UI-02 ("✓ Remover") foi corrigido na 0.1.1 (#121); a revalidação física não consta |
| T05 | Nomes longos e curtos | — | — | C | — | Relato | Sem falhas |
| T06 | Estruturas: todas e nenhuma | — | — | C | — | Relato | Sem falhas |
| T07 | Investidores por reputação (UX-INV-01) | R (cinco livres) | **C** | — | — | Relato 18:05: Ambicioso e Elite bloqueados com requisito 30/50, atual 10 | **Aprovado na 0.1.1** |
| T08 | Cor da equipe | R (BUG-COR-01: cor não gravava; UX-COR-01: campo texto) | R (BUG-COR-02: aceitou `#FFFFFFFF`, erro de maiúsculas indevido, sem grade) | — | **C** | Relato 22:00: grade de amostras aprovada | **Aprovado na 0.1.2.** BUG-COR-01 e BUG-COR-02 encerrados em validação física |
| T09 | Criação e exclusão de várias carreiras | — | — | C | — | Relato | Sem falhas |
| T10 | Fechar e reabrir o app; Continuar retoma | C (retoma a criação em andamento) | — | C | — | Capturas 0.1.0 e relato | Sem falhas. O método de fechar (recentes ou Forçar parada) não consta |
| T11 | Rolagem vertical (UX-UI-04) | — | — | R (barra estreita para o dedo) | — | Relato 20:20, esclarecido às 20:28 | Corrigido na `main` (#128, `085ea52`). **Não está em nenhum APK**: o C11 foi suspenso às 23:36. Revalidação física no próximo build |
| T12 | Teclado do nome em paisagem (UX-UI-03) | — | R (teclado flutuante e pequeno no canto, cobrindo parte da tela) | — | — | Relato 18:05 | **Aberto**, sem entrega (§10.3) |

### 10.2 Roteiro F00–F21 (18.5): o que está coberto e o que falta

Cada linha diz o que o registro cobre e o que **ainda não foi testado**, para o criador conferir.

| ID | Classe 18.5 | Coberto pelo registro | Ainda não testado (a conferir) | Bloqueia |
| --- | --- | --- | --- | --- |
| F00 | C | — | Captura de "Sobre o dispositivo" e "Versão" (modelo, Android ≥ 13, RAM) | Sim |
| F01 | Parcial | — | Pacote antigo `dev.formula1000.bootstrap` ausente; SHA-256 do arquivo baixado conferido ou declarado, nas três versões. A identidade do instalado é N | Sim |
| F02 | C | Menu `Motorsport Empire` em paisagem (T01) | Rótulo exato no launcher e nos recentes; ícone e splash padrão; abertura a frio | Sim |
| F03 | C | Uso em paisagem (T01) | Lançar em retrato; girar nos dois sentidos; recortes; modo imersivo; segundo plano e volta | Sim |
| F04 | C | Tutorial bloqueado (T02) | Continuar indisponível com motivo sem carreira; Créditos abre e volta | Sim |
| F05 | C | — | Voltar em cada tela, inclusive diálogo e Configurações; sem perda de progresso sem confirmação; módulo futuro bloqueado com motivo | Sim |
| F06 | C | Nome, país, símbolo, pintura, investidor, infraestrutura (T04–T08); cor e investidor aprovados | IME e colar; cursor; nomes inválidos com mensagem traduzida; chegada ao Início com o escolhido; teclado (UX-UI-03, aberto) | Sim |
| F07 | C | Fechar, reabrir e Continuar (T10) | Salvar, depois **Forçar parada** pelas informações do app, depois Continuar, conferindo nome, cores, investidor e painel | Sim |
| F08 | Parcial | Várias carreiras criadas (T09) | Cinco slots ocupados; três saves no slot 1 pela interface. A contagem de `copy_*.f1s` e de `write.tmp` é N | Sim |
| F09 | C | Exclusão de carreiras (T09) | Excluir o slot 3: cancelar preserva, confirmar remove só o slot 3 | Sim |
| F10 | N | — | Exige `adb` | Sim |
| F11 | N | — | Exige `adb` | Sim |
| F12 | A | — | Fechar pelos recentes durante o save, cinco vezes, e conferir a carreira | Sim |
| F13 | C | Preferências gravadas (T03) | Três tamanhos de texto; Aplicar e Cancelar (Cancelar não grava); aplicar preferência não grava a carreira | Sim |
| F14 | N | — | Exige `adb` | Sim |
| F15 | C | — | Modo avião em F04–F13 | Sim |
| F16 | A | — | Três aberturas a frio cronometradas, com mediana (meta ≤ 5 s informativa) | Medir |
| F17 | A | — | Três cargas e três saves cronometrados (metas ≤ 3 s e ≤ 2 s informativas) | Medir |
| F18 | N | — | `dumpsys meminfo`; memória por app nas opções do desenvolvedor, se houver | Medir |
| F19 | A | — | Fluidez em 30 e 60 FPS, dois minutos cada, por observação | Medir |
| F20 | C, quando viável | — | 30 e 60 minutos no Início, com bateria e temperatura antes e depois | Quando viável |
| F21 | N | — | Fixture v1 | Quando viável |
| AC-15 | N | — | `device_smoke_test.sh` exige `adb` | — |

Os itens F02–F09, F12, F13 e F15–F20 já cobertos pela 0.1.0 ou pela 0.1.1 dependem de código que mudou depois (criação de equipe, cor, investidores, rolagem). O executor recomenda conferi-los no **último APK disponível**, a 0.1.2, ou no próximo build com o UX-UI-04, quando o C11 for retomado.

### 10.3 Pendências abertas

| ID | Item | Situação |
| --- | --- | --- |
| PEND-DEV010-F4-ADB | Itens N: AC-15, F10, F11, F14, F18, F21, a identidade do instalado (F01) e a contagem de arquivos (F08) | Aberta. Exige um computador com `adb`. A 18.5 diz que a DEV-010 só se fecha com ela cumprida ou com outra decisão do criador |
| PEND-APK-012-01 | Cópia do APK 0.1.2 no Drive ("02 - ANDROID"). O conector recusa arquivos acima de cerca de 7 MB, e o APK tem 84 MB | Aberta, com o criador. Só o `.sha256.txt` foi enviado (#127) |
| UX-UI-03 | Teclado do nome flutuante e pequeno no canto, em paisagem, cobrindo parte da tela (teste da 0.1.1, 18:05) | Aberta, sem especificação nem entrega. Pode depender do teclado e do modo do aparelho; precisa ser reproduzida antes de decidir a correção |
| UX-UI-04 (validação) | A correção está na `main` (`085ea52`), mas não em APK | Revalidação física no próximo build (C11 suspenso às 23:36) |
| PEND-DEV010-F4-01 | Padrão `sdkVersion` no comando da §11 (9.5) | Aberta |
| R-C05-429 | Maven Central com 429 intermitente | Observação |
| PEND-INV-01/02, PEND-COR-01-01, PEND-COR-02-02, PEND-UX-UI-04-01 | Pendências das entregas 0.1.1 e 0.1.2 | Abertas, fora do roteiro F |

PEND-COR-02-01 (paleta) foi decidida às 18:54.

### 10.4 Situação do aceite

- **Temas pedidos pelo criador:** criação e exclusão de carreiras, fechar e reabrir, nomes, estruturas, cor e investidores. Todos estão **conformes no aparelho**, em alguma versão entre a 0.1.0 e a 0.1.2. Cor e investidores foram aprovados expressamente.
- **Roteiro F00–F21:**
  - itens C obrigatórios: a maior parte segue **sem registro**, e o executor não tem como dar por executado o que não consta;
  - itens N: aguardam a PEND-DEV010-F4-ADB.
- **Conclusão:** a F4 continua em **aceite parcial**, como na 18.5. O fechamento da DEV-010 é decisão do criador. As opções são estas:
  1. conferir os itens da §10.2 no último APK;
  2. cumprir a PEND-DEV010-F4-ADB com computador;
  3. aceitar a fundação com essas pendências registradas.
- **Defeitos:** o defeito obrigatório reprovado na 0.1.0 (F06/F07, cor) foi tratado como BUG-COR-01. Depois veio o BUG-COR-02, e ambos foram encerrados em validação física na 0.1.2. Não se abriu um `R-DEV010-NN` separado; o criador pode pedir esse registro, se quiser.

### 10.5 Revisão complementar (REF-001)

- **Natureza:** revisão documental. A mudança é só documental, por isso não se aplicou o `code-review`.
- **Limitação:** o zip CCGS está indisponível nesta sessão.
- **Conferências feitas:**
  - legenda e classes da 18.5;
  - critérios da §13;
  - fidelidade de cada célula ao texto do registro contínuo.
- **Regra das células:** nenhuma célula marcada como C deixa de ter uma entrada correspondente no registro. O que não consta ficou como "—".
