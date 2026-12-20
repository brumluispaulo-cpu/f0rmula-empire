# DEV-010 — Relatório de entrega: implementação (F3) do APK de teste v0.1.0

Status: **implementado, parecer FEM-CCH favorável em `1a76172` (D1 decidida pelo criador: opção b, aplicada); aguardando CI, reauditoria e autorização.** Sem APK, sem merge | Alvo: v0.1.0 | Data: 20/12/2026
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
| PEND-DEV010-02 | A linha 63 do `README.md` ainda chama `dev.formula1000.bootstrap` de `applicationId` provisório. A §7 permitia corrigir (item opcional), mas a instrução do criador não incluiu isso | Correção documental opcional, numa entrega futura ou na do nome |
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
