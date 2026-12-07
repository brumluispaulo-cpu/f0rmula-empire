# DEV-002 — Relatório de implementação

Status: **APROVADO TECNICAMENTE** na 2ª auditoria do ChatGPT (commit auditado `f696058`, parecer em [DEV-002-AUDITORIA.md](DEV-002-AUDITORIA.md)) | Alvo: v0.1.0 | Data: 06/12/2026
Status anteriores: IMPLEMENTADO (`7d271e4`) → CORREÇÕES SOLICITADAS (1ª auditoria) → CORREÇÕES C01–C05 IMPLEMENTADAS (`f696058`)
Histórico: entrega original `7d271e4` → auditoria do ChatGPT (correções solicitadas, merge não autorizado) → correções nesta mesma branch e PR (§13). As seções 1–12 registram a entrega original e foram mantidas.
Branch: `dev/002-modular-architecture` | Base: `main` @ `286f74a5e52c361c96369063a35b5d027e71d365` (merge do PR nº 2, especificação DEV-002)
Executor: Claude | Especificação: [DEV-002.md](DEV-002.md) rev. 1.0
O GDD, o registro de decisões, a arquitetura, o plano, os parâmetros aprovados e os requisitos Android não foram alterados. Não há gameplay, menus, catálogos, carreira, saves, rede nem dependências externas.

## 1. Pré-condições

| Item | Situação |
| --- | --- |
| DEV-001 integrado e CI verde | Sim: merge `fa08a31`, CI `smoke` aprovado |
| PR documental nº 2 | CI aprovado em `8d760e9`; revisão documental registrada no PR (comentário 7468145706); merge commit `286f74a` com autorização do criador; CI `smoke` aprovado na `main` |
| Toolchain | Godot 4.7.2.stable.official.ed1daf0bf (SHA-512 conferido no DEV-001), sem alteração |

## 2. Arquivos

Mapa em relação aos nomes sugeridos na especificação (§8):

| Sugerido | Entregue |
| --- | --- |
| core/contracts/ | `result.gd`, `command.gd`, `query.gd`, `schema_envelope.gd`, `ports/catalog_reader_port.gd`, `ports/snapshot_store_port.gd`, `ports/random_source_port.gd` |
| core/application/ | `command_dispatcher.gd`, `application_session.gd` |
| core/domain/ ou core/values/ | `core/domain/values/`: `int64.gd`, `money.gd`, `stable_id.gd`, `plain_data.gd` |
| simulation/ | `rng_pm48271.gd`, `logical_clock.gd` |
| tests/unit/ | `test_t02_dependencies.gd`, `test_t05_ids_envelope.gd`, `test_t06_money.gd`, `test_t07_rng.gd`, `test_t08_logical_clock.gd` |
| tests/integration/ | `test_t03_t04_command_query.gd`, `test_t09_replay.gd`, `test_t11_scope_regression.gd` |
| tests/fixtures/ | `technical_fixture.gd`, `replay_fixture.gd`, `fake_snapshot_store.gd`, `fake_catalog_reader.gd` |
| (runner) | `tests/run_tests.gd`, `tests/support/test_context.gd` |
| tools/run_tests.sh | `tools/run_tests.sh` (novo); `tools/run_smoke.sh` mantido sem alteração |
| (verificação T02) | `tools/dependency_checker.gd` |
| .github/workflows/smoke.yml | Atualizado: workflow `tests`, job `smoke` (nome mantido); executa `tools/run_tests.sh` |
| docs | `docs/CONTRATOS-TECNICOS.md`, `docs/PADROES-DE-CODIGO.md`, `docs/entregas/DEV-002-RELATORIO.md` |

Outros arquivos:
- **Modificados**: `README.md` e os READMEs de `core/`, `simulation/`, `tests/` e `tools/`.
- **Criado**: `docs/.gdignore`. O Godot importava a imagem de evidência do DEV-001 (gerando um `.jpg.import`); agora `docs/` não é importado.
- **Gerados**: arquivos `.uid` do Godot 4.7, um por script.
- **Sem alteração**: `ui/`, `project.godot`, `export_presets.cfg`, `tests/smoke/`, `tools/run_smoke.sh` e todos os documentos normativos. Isso foi verificado por `git diff` contra a `main`, sem diferença.

## 3. Mapa de dependências

```
result.gd  <-  domain/values  <-  contracts (+ports)  <-  application
                                          ^
                                     simulation (rng implementa random_source_port; clock)
ui -> contracts, application     |  tests/tools -> qualquer camada  |  runtime -/-> tests/tools
```

A tabela completa de permissões está em [CONTRATOS-TECNICOS.md §1](../CONTRATOS-TECNICOS.md). A aplicação usa o RNG somente pela porta `random_source_port`, sem depender de `simulation/`. Não há ciclos: o T02 analisou 33 arquivos `.gd`/`.tscn`, 15 deles do núcleo e da simulação.

## 4. Contratos e assinaturas

As assinaturas completas estão em [CONTRATOS-TECNICOS.md](../CONTRATOS-TECNICOS.md) §2–9. Resumo:

- `Result.success(value)` e `Result.failure(code, context, message_key)`, com 8 códigos estáveis: OK, INVALID_ARGUMENT, NOT_FOUND, INVALID_STATE, CONFLICT, NOT_IMPLEMENTED, INTERNAL_ERROR e OVERFLOW.
- `Command.create(type, payload, sequence)` e `Query.create(type, params)`. Ambos copiam a entrada e devolvem cópias.
- `CommandDispatcher.register_command/register_query(type, Callable)`.
- `ApplicationSession.create(state, dispatcher, random, confirmed_sequence)`, com `execute`, `query` e `snapshot`. A execução é atômica: na falha, restaura o RNG e descarta a cópia de trabalho.
- `StableId.validate/equals/namespace_of` e `SchemaEnvelope.make/validate`.
- `Money.from_cents/parse_decimal/to_decimal_string/add/subtract/apply_ratio` e `Int64.add/subtract/multiply/negate/to_canonical_string/parse_canonical_string`.
- `Rng.create(seed)`, com `next_state/next_int/next_unit_float/capture_state/restore_state`.
- `LogicalClock.advance/ticks/simulated_ms/set_paused/capture_state/restore_state`.
- Portas: `read_catalog`, `write_snapshot/read_snapshot` e a porta da fonte aleatória.

## 5. RNG efetivo e vetores

- **Algoritmo**: `pm48271-v1`, exatamente o proposto na especificação. Park–Miller com multiplicador 48271 e módulo 2147483647; estado em [1, 2147483646].
- **Vetor dourado (seed 1)**: `48271, 182605794, 1291394886, 1914720637, 2078669041`. Conferido três vezes: pelo teste, por recorrência independente no teste e por Python fora do Godot.
- **Seed máxima 2147483646**: primeiro valor `2147435376`, conferido em Python.
- **`next_int`**: amostragem por rejeição. Uma rejeição real foi provada com bound 2^30+1 e seed 2147483646 (primeira saída descartada).
- **`next_unit_float`**: `(state−1)/2147483646`, com máximo `2147483645/2147483646 < 1` testado.

## 6. Políticas numéricas

- Dinheiro em int64 de centavos, sem float.
- Entrada decimal estrita `[-]d+[.d|.dd]`.
- Arredondamento sempre explícito: TRUNCATE, FLOOR, CEIL, HALF_AWAY_FROM_ZERO ou HALF_EVEN.
- Overflow verificado antes de cada operação, inclusive no produto intermediário.
- Divisor zero é rejeitado.
- **Risco JSON demonstrado**: `JSON.parse_string("9007199254740993")` devolve float e perde o valor. A solução é texto decimal canônico, preservado em todo o int64 (MIN e MAX testados).

## 7. Testes — resultados reais

Ambiente: Linux x86_64, Godot 4.7.2.stable.official.ed1daf0bf, headless. Comando completo: `GODOT=godot tools/run_tests.sh` (importação a partir de `.godot/` limpo, smoke e testes) → **exit 0**.

| ID | Esperado | Obtido | Status |
| --- | --- | --- | --- |
| T01 | Importação limpa sem erro; smoke DEV-001 12/12 | Importação exit 0, sem ERROR/WARNING; smoke 12/12 OK, `RESULTADO: SUCESSO` | APROVADO |
| T02 | Sem ciclos nem imports proibidos; checagem falha com violação introduzida e restaurada | 8 testes, 10 asserções. Projeto real sem violações. Violações sintéticas detectadas: core→ui, aplicação→simulação, FileAccess/randi/Node, ciclo, módulo→módulo, runtime→tests, referência inexistente. **Violação real introduzida** (`preload` de `simulation/logical_clock.gd` em `command_dispatcher.gd`) → `test_project_has_no_violations` FALHOU, exit 1; restaurado → aprovado | APROVADO |
| T03 | Válido altera uma vez; inválido não muda estado/RNG/seq; consulta sem efeitos | Válido: contador +5, uma entrada de log, sequência 1, RNG intocado quando não usado e avanço único quando usado. Oito rejeições (argumento, tipo, sequência fora de ordem, nulo, falha após consumir RNG) deixaram estado, sequência e RNG idênticos. Consultas repetidas e uma consulta que tenta mutar não alteram nada | APROVADO |
| T04 | Modificação externa, inclusive aninhada, não altera o estado interno | DTO de consulta, snapshot, payload de comando e estado inicial alterados por fora (arrays e dicionários aninhados) → estado interno intacto | APROVADO |
| T05 | Rejeita ID vazio/inválido e versão zero/negativa/desconhecida; identidade mantida após renomear | 17 IDs inválidos rejeitados; comparação exata e sensível a caixa; versões 0, −1, 1.0, "1" → INVALID_ARGUMENT; versão 2 → NOT_IMPLEMENTED; envelope rejeitado intacto; ID `fixture:alpha` mantido após mudar o nome exibido | APROVADO |
| T06 | Conversões exatas, rejeições, overflow, divisor zero, arredondamentos ±, empate, limite int64, texto | 11 testes, 161 asserções: 0, 0.01, −0.01, MAX, MIN; 3ª casa, vírgula, `+`, espaço, expoente rejeitados; MAX+1 e MIN−1 → OVERFLOW; divisor zero; 5 políticas com ±2.5, ±3.5, −1/3, denominador negativo; ida e volta texto/centavos; risco JSON e preservação textual | APROVADO |
| T07 | Vetor dourado, repetição, limites, seed/estado inválidos sem mutação, captura/restauração, decimal | 9 testes, 149 asserções: vetor dourado; 1000 valores repetidos para 3 seeds; seeds 1 e 2147483646 aceitas; 0, −1, 2^31−1, 2^31, 1.0, "1", null rejeitadas; bounds 1 e máximo; rejeição comprovada; 8 snapshots inválidos sem mutação; restauração continua igual; 5000 decimais em [0,1) | APROVADO |
| T08 | 0/1/múltiplos ticks; 1 tick = 500 ms; lotes equivalentes; inválidos e overflow sem alteração; pausa | 7 testes, 36 asserções: 1 tick = 500 ms, 10 ticks = 5000 ms; 120×1 = 1×120 = 7+13+50+50; −1, 1.0, 0.5, "1" e null rejeitados sem mudança; overflow em MAX_TICKS e em soma int64; pausa → INVALID_STATE sem ticks | APROVADO |
| T09 | Mesmos estado/seed/comandos produzem a mesma saída; restauração intermediária igual; ordem estável | 6 testes, 24 asserções: duas execuções idênticas; lotes 1/2/3/7/100 equivalentes; array embaralhado produz o mesmo resultado (ordem (tick, sequence)); inverter a sequência lógica muda o resultado; parada após 4 comandos e restauração em objetos novos levam ao mesmo final; seed diferente difere | APROVADO |
| T10 | Importação + smoke + testes em CI, exit 0; falha induzida ≠ 0 e restaurada; contagens reais | Local: exit 0 (8 arquivos, **64 testes, 64 aprovados, 517 asserções**; smoke 12/12). Falha induzida no smoke → exit 1 na etapa 2. Falha induzida em teste (TICK_MS=1000) → exit 1 na etapa 3 (63/64). Restaurado → exit 0. CI em `bceb869`: success, com as mesmas contagens (§8) | APROVADO |
| T11 | Cena DEV-001 sem módulos simulados; sem segredos, dependências ou rede; presets e GDD preservados | 5 testes, 24 asserções: cena com exatamente 4 nós e o texto original; sem autoloads e sem `addons/`; preset Gradle com min SDK 29 (P01) e preset interno preservados, arm64, permissões desativadas, sem senhas; sem classes de rede ou padrões de segredo no runtime; `modules/`, `persistence/`, `data/`, `localization/` e `assets/` só com README; documentos normativos sem diff | APROVADO |

**Validação adicional por mutação.** Seis defeitos foram introduzidos e depois restaurados; todos foram detectados:

| Defeito induzido | Detectado em |
| --- | --- |
| Multiplicador 16807 | T07 (4 testes) e T03 |
| Sessão sem rollback do RNG | T03 |
| `snapshot()` devolvendo referência | T04 |
| HALF_EVEN errado | T06 (2 testes) |
| TICK_MS 1000 | T08 |
| Dependência proibida | T02 |

Trecho do log final:
```
[smoke] RESULTADO: SUCESSO
[tests] RESUMO: 8 arquivos, 64 testes, 64 aprovados, 0 falhos, 517 asserções
[tests] RESULTADO: SUCESSO
== tools/run_tests.sh: SUCESSO
```

## 8. CI

Workflow `tests` / job `smoke` (`.github/workflows/smoke.yml`): baixa o Godot 4.7.2, confere o SHA-512 e executa `tools/run_tests.sh`.

| Commit | Execução | Resultado |
| --- | --- | --- |
| `bceb869` (implementação) | [job 146322264296](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/47725356062/job/146322264296) | **success** |

Trecho do log do CI (`bceb869`): `Godot_v4.7.2-stable_linux.x86_64.zip: OK` · `4.7.2.stable.official.ed1daf0bf` · `[smoke] RESULTADO: SUCESSO` · `[tests] RESUMO: 8 arquivos, 64 testes, 64 aprovados, 0 falhos, 517 asserções` · `== tools/run_tests.sh: SUCESSO`.

O commit seguinte, que atualiza este relatório, é apenas documental. O CI do SHA final aparece no PR.

## 9. Decisões técnicas delegadas

1. **Algoritmo do RNG**: pm48271-v1, sem alteração da proposta.
2. **RNG por porta**: `random_source_port` em `core/contracts/ports/`. Assim a aplicação não depende de `simulation/`, respeitando a tabela §3.
3. **Execução atômica**: cópia de trabalho do estado + captura e restauração do RNG; confirma só no sucesso. Estado e DTOs restritos a dados simples, com cópia profunda nas fronteiras.
4. **Sequência lógica**: 0 = atribuída pela sessão; ≥ 1 = precisa ser a próxima, senão CONFLICT. `confirmed_sequence` em `create` permite retomar de um snapshot (prova no T09). O contador persistível definitivo é do DEV-005.
5. **Relógio**: `advance(0)` é válido (sem efeito). `MAX_TICKS = INT64_MAX ÷ 500`, para que os ms simulados sempre caibam. A pausa é um flag do relógio; velocidade e delegação ficam externas.
6. **IDs**: ASCII `[A-Za-z0-9_.-]`, segmentos separados por `:`, até 128 caracteres. A restrição a ASCII evita ambiguidades de normalização Unicode.
7. **Envelope**: versão desconhecida → NOT_IMPLEMENTED; versão malformada → INVALID_ARGUMENT; campos extras são rejeitados.
8. **Arredondamento**: cinco políticas explícitas, sem padrão.
9. **Runner de testes próprio**, sem addons; um teste sem asserções conta como falha.
10. **Não criei `ui/composition/`** por ainda não haver serviço de produção a compor. A regra para essa pasta já existe no verificador.
11. **`docs/.gdignore`** impede que o Godot importe documentação e evidências.

## 10. Limitações e riscos

- **Desempenho**: não foi medido; não há carga relevante nesta entrega. As metas do 029F continuam pendentes.
- **Determinismo**: provado só para inteiros e para a fixture. O determinismo de float entre plataformas não foi testado nem é afirmado. O motor esportivo precisará de especificação e testes próprios.
- **RNG**: não é criptográfico. A qualidade estatística, a segregação de streams e a independência entre seeds não foram avaliadas (fica para antes do motor esportivo).
- **Verificador de dependências**: é estático, por texto (`res://` e identificadores). Referências dinâmicas montadas em tempo de execução não seriam detectadas, e por isso `load` é proibido nas camadas puras.
- **Android**: nenhum APK novo; não é necessário para o DEV-002. Os testes rodaram em Linux, desktop headless.

## 11. Pendências do DEV-001 (preservadas)

| ID | Pendência | Prazo |
| --- | --- | --- |
| P01 (alta) | Exportar o APK com Gradle e min SDK 29 | Até DEV-010 |
| P02 | Seguir o procedimento manual de proteção da `main` (seguido nesta entrega) | Contínuo |
| P03 | Conferir o targetSdk 36 | Antes de distribuir |
| P04 | Definir o applicationId | **Recomendo defini-lo antes do DEV-008**, pois o diretório `user://` dos saves no Android depende do pacote; trocar depois exigiria migrar saves |
| P05 | Testar nas três faixas Android | Até DEV-010 |
| P06 (alta) | **Validação específica em Android 10 (API 29) no DEV-010** | DEV-010 |

## 12. Confirmações

- O GDD, os parâmetros e os requisitos Android não foram alterados.
- Não foi implementado gameplay, moeda, equipe, piloto, calendário, catálogo ou save.
- O DEV-003 não foi iniciado.
- O merge não será feito antes da auditoria técnica do ChatGPT e da autorização operacional do criador.

## 13. Correções da auditoria (DEV-002-C01 a C05)

Auditoria do ChatGPT sobre `7d271e4`: **correções solicitadas, merge não autorizado**. Procedimento seguido:

1. Reproduzir cada caso em `7d271e4`.
2. Escrever os testes de regressão e confirmar que eles **falham** antes da correção: 10 falhas e 1 suíte sem carregar, nos testes de C01, C02, C03 e C05.
3. Corrigir apenas o solicitado.
4. Reexecutar tudo.
5. Desfazer cada correção para confirmar que os testes a detectam (mutação).

### 13.1 Esperado × obtido

| ID | Esperado | Reprodução em `7d271e4` | Correção | Obtido após a correção | Status |
| --- | --- | --- | --- | --- | --- |
| C01 | Soma int64 verificada na sequência; no máximo, rejeição sem alterar estado, sequência ou RNG | `confirmed_sequence = INT64_MAX` + comando válido → `OK`, sequência passou para `INT64_MIN` (wrap) e o estado mudou | `application_session.gd`: `Int64.add(_last_sequence, 1)`; overflow → `OVERFLOW (sequence_overflow)` antes de qualquer efeito | `INT64_MAX - 1` → aceita uma vez até `INT64_MAX`; o comando seguinte → `OVERFLOW`; estado, sequência e RNG idênticos (2 testes) | APROVADO |
| C02 | Resultado de `restore_state` verificado em todos os rollbacks; em falha, erro interno explícito e sessão bloqueada; teste com porta defeituosa só em fixture | Porta cujo `restore_state` falha: a sessão devolveu `INVALID_STATE`, o RNG ficou avançado (1 → 2) e a sessão seguiu aceitando comandos | `_rollback()` verifica a restauração; em falha: `INTERNAL_ERROR (random_rollback_failed, original_code, expected_random_state)` e bloqueio. Sessão bloqueada → `execute` e `query` devolvem `INVALID_STATE (session_blocked)` | Os três caminhos de rollback (erro, nulo, estado não simples) → erro interno + bloqueio. Estado e sequência confirmados intactos. Rollback bem-sucedido não bloqueia. Recuperação por nova sessão a partir do snapshot demonstrada (4 testes, fake `tests/fixtures/faulty_random_source.gd`) | APROVADO |
| C03 | Validação estrita com término absoluto; testar LF, CRLF, espaços e caracteres adicionais | `StableId("abc\n")`, `Money("1.00\n")` e `Int64("5\n")` aceitos (o `$` do PCRE2 casa antes do `\n` final) | Âncoras `\A … \z` em `stable_id.gd`, `money.gd` e `int64.gd` | LF, CRLF, CR, LF duplo, espaço, tabulação e NUL como sufixo, e LF, CRLF, espaço e tabulação como prefixo, todos rejeitados nos três validadores e nos tipos de Command e Query (4 testes) | APROVADO |
| C04 | Erro de execução do GDScript não pode gerar falso positivo; teste negativo com erro após asserção aprovada → saída ≠ 0; restaurar e reexecutar | Teste com asserção aprovada + acesso a chave inexistente → `SCRIPT ERROR` no log, mas `PASS`, `RESULTADO: SUCESSO`, **exit 0** | Runner captura os erros do motor via `Logger` (`OS.add_logger`, Godot 4.5+), por teste, com escopos aninhados (`tests/support/error_capture.gd`, `suite_runner.gd`). Erro de execução ou `push_error` reprova o teste; erro fora de testes reprova a execução | **Ponta a ponta**: erro induzido em `test_t08::test_zero_ticks_is_noop` após asserção aprovada → `FAIL`, motivo citado, `tools/run_tests.sh` **exit 1**; restaurado → **exit 0**, 83/83. **Autoteste permanente** (`test_c04_runner_errors.gd`, 3 testes): suíte de prova com erro após asserção, erro antes de asserção e `push_error` → FAIL; teste limpo → PASS; sem contaminação entre testes; suíte inexistente → FAIL | APROVADO |
| C05 | Proteger ou revalidar Command e Query na sessão; testar objetos modificados após a criação e objetos criados sem validação | `command.type` alterado após `create` e `Command.new()`/`Query.new()` chegaram ao despacho sem revalidação | `type`/`sequence` somente leitura (setter marca `is_tampered()`). `Command.validate` e `Query.validate` (script, adulteração e campos) chamados na fronteira de `execute` e `query` | Tipo ou sequência alterados → recusa; troca para um tipo **registrado** → recusa; `_payload`/`_params` internos alterados para dados não simples → recusa; `new()` sem `create` e nulos → recusa; sessão inalterada em todos os casos (6 testes) | APROVADO |

### 13.2 Validação por mutação das correções

Cada correção foi desfeita isoladamente, a suíte foi executada e o código foi restaurado:

| Mutação | Testes que falharam |
| --- | --- |
| C01: soma sem verificação | 2 |
| C02: resultado do restore ignorado | 3 |
| C03: `$` em StableId / Money / Int64 | 2 / 1 / 1 |
| C04: runner ignora erros capturados | 1 (autoteste) |
| C05: sem revalidação de Command | 4 |

Todas foram detectadas. As seis mutações da entrega original (§7) continuam cobertas pelos mesmos testes.

### 13.3 Resultado consolidado

`GODOT=godot tools/run_tests.sh` a partir de `.godot/` limpo → **exit 0**:

```
[smoke] RESULTADO: SUCESSO                                   (12/12, DEV-001)
[tests] RESUMO: 12 arquivos, 83 testes, 83 aprovados, 0 falhos, 632 asserções, 0 erros fora de testes, 0 avisos
[tests] RESULTADO: SUCESSO
```

T01–T11 reexecutados e aprovados: os 64 testes originais foram mantidos sem alteração de asserções. Há 19 testes novos: C01/C02 (6), C03 (4), C04 (3) e C05 (6). O log contém 5 linhas `SCRIPT ERROR` **intencionais**, todas do autoteste C04: a suíte de prova roda duas vezes e há o carregamento da suíte inexistente. Elas são precedidas por um aviso no log.

### 13.4 Arquivos alterados nas correções

| Tipo | Arquivos |
| --- | --- |
| Código | `core/application/application_session.gd` (C01, C02, C05), `core/contracts/command.gd` e `query.gd` (C05), `core/domain/values/stable_id.gd`, `money.gd` e `int64.gd` (C03) |
| Runner | `tests/run_tests.gd` (reescrito sobre `tests/support/suite_runner.gd` e `error_capture.gd`) |
| Testes novos | `tests/integration/test_c01_c02_session_guards.gd`, `tests/unit/test_c03_strict_validation.gd`, `tests/unit/test_c04_runner_errors.gd`, `tests/integration/test_c05_contract_integrity.gd` |
| Fixtures novas | `tests/fixtures/faulty_random_source.gd`, `tests/fixtures/runner_probe_suite.gd` |
| Docs | `docs/CONTRATOS-TECNICOS.md` (§3, §5), `docs/PADROES-DE-CODIGO.md`, `tests/README.md`, este relatório |

O GDD, os parâmetros, os requisitos Android, a arquitetura, a cena DEV-001, os presets, o smoke e o CI não foram alterados.

### 13.5 Revisão complementar (Claude Code Game Studios 1.3.0, opção B aprovada)

- **Recursos usados**: skill `code-review`, agente `godot-gdscript-specialist` e `engine-reference/godot`. Referência fixada: CCGS 1.3.0, SHA-256 `4e948fecedb11816dfa43b28b09730d2c9ab173c120dd510000de293faaadfd9`.
- **Conferência com a documentação oficial**: o comportamento de `assert` (só em builds de debug) foi conferido na documentação oficial do Godot. A API `Logger` foi verificada empiricamente no 4.7.2.
- **Achados**: registrados no PR nº 3, no comentário da revisão complementar. A parte A confirmou C01–C05 por reprodução. A parte B trouxe as observações novas R01–R07: desempenho das cópias de estado (medir no DEV-005), chaves int em JSON (DEV-004/008), `assert` como guarda, RNG no contexto do manipulador, formas dinâmicas no verificador, tamanho de funções e `@abstract`.
- **Recomendações aplicadas**: nenhuma das R01–R07, por estarem fora do escopo autorizado. A decisão da auditoria, com prazos, está em §14.
- **Desvio do roteiro da skill**: o revisor de motor independente (subagente) não foi iniciado. A independência é garantida pela auditoria do ChatGPT.
- **Escopo**: a revisão não substitui a auditoria do ChatGPT.

## 14. Parecer final e encaminhamentos

A 2ª auditoria do ChatGPT **aprovou tecnicamente** o DEV-002 no commit `f696058`: 83/83 testes, 632 asserções, smoke 12/12, CI aprovado, C01–C05 aceitas e escopo preservado. O parecer completo está em [DEV-002-AUDITORIA.md](DEV-002-AUDITORIA.md).

Encaminhamentos das observações da revisão complementar. **Nenhuma foi implementada nesta entrega.**

| ID | Encaminhamento | Prazo |
| --- | --- | --- |
| R01 | Medir desempenho (cópias de estado) contra o 029F.07 | DEV-005 |
| R02 | Resolver compatibilidade JSON (chaves `int`/`StringName`) | DEV-004 e DEV-008 |
| R03 | Eliminar dependência de `assert` em validações de produção | Até DEV-005 |
| R04 | Proteger o consumo do RNG pelos manipuladores | DEV-005 |
| R05 | Aprimorar o verificador de dependências (formas dinâmicas) | DEV-005 |
| R06 | Tamanho e complexidade de funções | Melhoria contínua |
| R07 | `@abstract` nas portas | Avaliação futura, sem obrigatoriedade |

As pendências P01–P06 do DEV-001 continuam preservadas (§11).

