# DEV-002 — Relatório de implementação

Status: IMPLEMENTADO — aguardando auditoria técnica | Alvo: v0.1.0 | Data: 06/12/2026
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
