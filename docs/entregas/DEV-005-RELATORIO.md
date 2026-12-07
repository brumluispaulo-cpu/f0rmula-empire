# DEV-005 — Relatório de entrega: Estado central da carreira

Status: IMPLEMENTADO — aguardando auditoria técnica do ChatGPT | Alvo: v0.1.0 | Data: 07/12/2026
Branch: `dev/005-career-state` | Base: `main` @ `9d0a78a` (especificação integrada; PR nº 11) | Executor: Claude

## 1. Resumo

Fundação funcional de uma sessão de carreira em memória, conforme [DEV-005.md](DEV-005.md):

- estado central v1 validado (identidade, data/temporada, catálogo e rascunho de criação da equipe);
- IDs de entidade com contador único;
- snapshot lógico com restauração e replay;
- composição real com o leitor do DEV-004 e o RNG pm48271-v1;
- pendências técnicas resolvidas: R01, R03, R04, R05 (DEV-002) e R-DEV004-07.

**Não implementado nesta entrega** (fica para DEV-006, 007 e 008 e para a 0.2.0):

- telas, menus, slots, arquivos de save e migrações;
- calendário, economia, contratos, adversários, pilotos, carros e corrida;
- criação final da equipe.

Contrato normativo: [docs/ESTADO-DA-CARREIRA.md](../ESTADO-DA-CARREIRA.md).

**Resultado:** **284/284 testes** (os 220 anteriores preservados + 64 novos), **4.707 asserções**, smoke 12/12, 9 catálogos e 92 registros, PCK dos dois presets com controle negativo, e **7 mutações** detectadas. CI no SHA final: §10.

## 2. Revisão documental e integração da especificação

- **PR nº 11:**
  - revisão documental registrada (comentário 7486683837);
  - CI do PR: run 47815173956, verde;
  - merge commit `9d0a78a` com a sua autorização;
  - CI na `main`: run 47852908731, verde.
- **Observações da revisão:**
  - a especificação cita "Codex LAB-002" e a instrução operacional cita "Codex LAB-003". As áreas `tests/experiments/` e `docs/labs/` foram tratadas como intocáveis;
  - `tools/android/` e `docs/tech/` (TEC-001) e o workflow do CI não foram tocados;
  - LAB-001 e LAB-002 não foram integrados.

## 3. Implementação

| Requisito | Onde | Observações |
| --- | --- | --- |
| §2 Estado v1 e validação | `core/domain/career/career_state.gd` | Chaves e tipos exatos; defaults imutáveis no setup; rascunho null; `team`/`finance` null e `facilities` []; fases ≠ `setup_pending` recusadas |
| §2 Proprietário único | `core/application/career/career_session.gd` | A fachada delega à `ApplicationSession`; o índice de catálogo fica fora do estado; sem singleton |
| §3 Catálogo pela porta | `career_catalog_loader.gd`, `core/domain/career/career_catalog.gd` | `catalog_version()` na porta (base `""`); o payload é revalidado com o contrato do DEV-004 (CatalogSchema + SetValidator + ContentRules) |
| §3 Composição | `ui/composition/career_composition.gd` | `create_new(career_id, seed)` e `restore(snapshot)`: leitor e RNG próprios, sem seed por relógio |
| §4 Comandos e consultas | `core/application/career/career_handlers.gd` | `career:set_draft`, `career:clear_draft`, `career:get_state`, `career:get_creation_options` |
| §5 IDs | `core/domain/career/entity_id_allocator.gd` | `<ns>:<n>`, Int64 verificado, OVERFLOW sem emitir; allowlist `team`, `facility_instance` |
| §5 Snapshot | `core/domain/career/career_snapshot.gd`, `ApplicationSession.capture_snapshot()` | Validação estrita; restauração em instância nova; sessão bloqueada sem snapshot enganoso |

**Validação pós-comando.** A `ApplicationSession` ganhou um validador opcional (`Callable(state) -> Result`), aplicado na criação e antes de cada confirmação. Sem validador, o comportamento técnico do DEV-002 é o mesmo. A carreira sempre injeta o seu.

**Códigos de erro.**

| Situação | Código |
| --- | --- |
| Entrada inválida | INVALID_ARGUMENT |
| Estado ou catálogo incoerente | INVALID_STATE |
| Referência inexistente | NOT_FOUND |
| Sequência fora de ordem | CONFLICT |
| Versão não suportada | NOT_IMPLEMENTED |
| Transbordamento | OVERFLOW |
| Violação interna de manipulador ou porta | INTERNAL_ERROR |

Cada erro traz um `reason` estável e o caminho em `field`, sem copiar valores arbitrários. A tabela completa está em ESTADO-DA-CARREIRA §2–§4.

## 4. Pendências técnicas tratadas

### R03 — sem `assert` como guarda

- **`Result.failure`:** com `OK` ou com código desconhecido, devolve INTERNAL_ERROR `{reason: invalid_result_code, requested_code}`. O assert foi removido.
- **`Result.is_wellformed(v)`:** confere script, código, coerência `is_ok`/código e tipos. É aplicado nas fronteiras: manipulador de comando e de consulta, validador, porta de catálogo, porta RNG (no DrawScope) e `restore_state`.
- **`RandomSourcePort.next_unit_float() -> Result`** (opção autorizada pela §6):
  - a porta base devolve NOT_IMPLEMENTED em vez de `assert` + `0.0`;
  - o pm48271-v1 devolve `Result.success(float)` com o mesmo valor e o mesmo consumo, conferido no T08 contra a fórmula e contra o valor dourado da seed 1;
  - consumidores atualizados: porta, `rng_pm48271.gd`, a fake `faulty_random_source.gd` e o T07 (1 asserção a mais, porque `ok_value` = ok + eq).
- **Verificação sem assert:** os caminhos são testados diretamente (T08), e o T08 também prova que **não existe `assert(`** em `core/`, `simulation/`, `persistence/`, `ui/` e `modules/`.
- **Build release real:** não foi executado (limitação, §9).

### R04 — RNG com escopo

- **O que o manipulador recebe:** `context["random"]` é um `DrawScope` (`core/application/draw_scope.gd`), com só `next_int` e `next_unit_float`, ambos em Result. Não há capture, restore, next_state nem getter da fonte.
- **Fechamento:** a sessão chama `close()` logo após o retorno do manipulador, antes de avaliá-lo, e limpa o `context`. Um invólucro retido devolve INVALID_STATE (`draw_scope_closed`) sem consumir RNG. Isso foi testado nos caminhos de sucesso, falha, `null`, Result malformado e estado não simples.
- **Reentrância:** `execute`, `query` e `capture_snapshot` dentro de um manipulador devolvem INVALID_STATE (`reentrant_call`) sem consumir RNG (testado com closure).
- **Fonte malformada ou fora de faixa:** gera INTERNAL_ERROR.
- **Rollback falho:** bloqueia a sessão como no DEV-002-C02.
- **Limite:** não é sandbox (o GDScript não tem privacidade forte). Protege contra vazamento acidental pela API.

### R05 — dependências dinâmicas

- **Ampliação do `tools/dependency_checker.gd`:** em todas as camadas de runtime, barra:
  - `ClassDB`, `Expression`, `GDScript`, `ResourceLoader`, `load`, `load_threaded_request` e `set_script`;
  - `str_to_var`, `bytes_to_var_with_objects`, `dict_to_inst`, `inst_to_dict`, `instance_from_id`, `Engine.get_singleton` e `get_script().new`;
  - chamadas indiretas por nome em string: `Callable(x, "load")` e `call`, `callv`, `call_deferred` e `callp` com nomes proibidos, inclusive `&"..."`.
- **Strings multilinha:** passaram a ser esvaziadas antes da remoção de comentários, evitando falsos positivos e falsos cortes por `#`.
- **Preservado:** `preload` estático, `handler.call(ctx, cmd)`, `get_script() == SELF`, identificadores como `load_index`, e `tests/` e `tools/` livres.
- **Limite:** nomes montados em tempo de execução não são detectáveis estaticamente (documentado).

### R-DEV004-07 — robustez do runner

- **`tools/run_stage.sh` (novo):**
  - timeout com kill em cada etapa Godot;
  - exige código 0 e que a **última** linha de resultado seja o marcador de sucesso;
  - no modo `scan` (importação, smoke, catálogos), reprova `SCRIPT ERROR` mesmo com código 0;
  - no modo `captured` (suíte), os erros intencionais dos autotestes C04 aparecem no log e não reprovam. O critério é o marcador da própria suíte, que só sai com 0 falhas e 0 erros fora de testes.
- **Logs:** completos, com `tee`, guardados em `RUN_LOG_DIR`. Nada é suprimido.
- **`tools/run_tests.sh`:** as etapas 1–4 usam `run_stage`, com timeouts configuráveis (`RUN_TIMEOUT_IMPORT` 600, `RUN_TIMEOUT_SMOKE` 180, `RUN_TIMEOUT_TESTS` 1200, `RUN_TIMEOUT_CATALOGS` 180). A etapa 5 mantém os próprios timeouts.
- **O que não mudou:** o workflow do CI e `tools/android/` não foram tocados, e o timeout não resolve a R-DEV004-01.
- **Prova (T12):** um Godot falso (`tests/fixtures/runner/fake_godot.sh`) aplicado ao runner real (`run_tests.sh` + `run_stage.sh`):
  - reprovam: código 1, travamento (morto em ~2 s), marcador ausente, marcador de falha e `SCRIPT ERROR` com código 0;
  - o modo `captured` tolera erros intencionais;
  - controle positivo por etapa; o controle positivo do runner completo é a execução real (§7).

### R01 — medição de cópias

Ver §6. Não houve otimização (sem gargalo no estado real); os próximos passos ficaram registrados.

## 5. Testes T01–T13

| Teste | Arquivo | Cobertura |
| --- | --- | --- |
| T01 | suíte completa + runner | 220 testes preservados, smoke 12/12, 92 registros, dois PCK + controle negativo |
| T02 | `tests/integration/test_dev005_t02_init.gd` (8) | Composição real, defaults com tipo exato, fase pendente sem recursos, seeds e careerIds inválidos, portas nula/base, versão vazia/desconhecida, catálogo injetado defeituoso (5 casos), erro e Result malformado da porta, nenhuma sessão parcial, RNG intacto |
| T03 | `tests/unit/test_dev005_t03_state.gd` (7) | Campos ausentes/extras, chave int/StringName, tipos exatos, NaN, Object, profundidade, ciclo, data (29/02, mês 13, dia 0), defaults, contador, fase, versão, careerId, saldo/equipe/instalações inseridos, referências do rascunho, validação pós-comando e atomicidade |
| T04 | `tests/integration/test_dev005_t04_commands.gd` (7) | Patch de um e de vários campos, null, clear e no-op, tudo-ou-nada, nomes/cores/referências inválidos, 10 investidores bloqueados, sequência explícita/automática/conflito, 7 comandos fictícios NOT_IMPLEMENTED, sem RNG nem IDs |
| T05 | `tests/integration/test_dev005_t05_queries.gd` (4) | DTO, 32/8/4/5/14, capitais e metas 029A.02, int64, ordem autorada, sem efeitos colaterais, isolamento ao mutar o retorno |
| T06 | `tests/unit/test_dev005_t06_ids.gd` (5) | Formato e namespace, 200 IDs únicos, continuidade, fronteira INT64, lote tudo-ou-nada, setup sem alocação, restauração |
| T07 | `tests/integration/test_dev005_t07_snapshot.gd` (6) | Forma, conteúdo e cópia; restauração nova e replay equivalente; 15 snapshots inválidos; sessão viva intacta; RNG verificado; sessão bloqueada sem snapshot normal + `recovery_info` |
| T08 | `tests/unit/test_dev005_t08_r03.gd` (7) | Código inválido, `is_wellformed`, portas base, RNG dourado/float, manipulador e porta malformados, nenhum `assert(` no runtime |
| T09 | `tests/integration/test_dev005_t09_r04.gd` (6) | Contexto só com o invólucro, invólucro fechado nos 5 caminhos, erro de sorteio com rollback, fonte malformada/fora de faixa, reentrância, sessões independentes |
| T10 | `tests/unit/test_dev005_t10_r05.gd` (4) | 10 construções dinâmicas, 5 indiretas, exemplos legítimos, regras antigas e projeto limpo |
| T11 | `tests/integration/test_dev005_t11_benchmark.gd` (3) | Benchmark executa, 4 operações, métricas, rótulo sintético, dados determinísticos (42 equipes, 126 vagas) |
| T12 | `tests/integration/test_dev005_t12_runner.gd` (6) | Controle positivo, 6 falhas de etapa, timeout, modo `captured`, runner completo nas 5 guardas, ligação das etapas |
| T13 | `tests/integration/test_dev005_t13_flow.gd` (1) | Fluxo completo com catálogo real: opções, rascunho, limpar, snapshot, restaurar, repetir e equivalência; sem estado final de carreira |

**Ajustes em testes antigos** (nenhum teste removido ou enfraquecido):

- **DEV-004-T10** (autorizado pela §7): `test_runtime_does_not_use_tests_or_ui_composition` agora permite a composição de catálogo **somente** em `ui/composition/career_composition.gd`. Também passou a exigir que esse seja o único arquivo da pasta e que nenhum outro arquivo de runtime (boot e telas) o referencie.
- **DEV-003-T10** (**desvio a avaliar**: a §7 autoriza ajustar "exclusivamente" o DEV-004-T10):
  - **Por que foi preciso:** o `test_ui_dependencies_and_purity` trata todo `res://ui/` como componente de interface e proíbe `persistence`/`simulation`. A §2 da especificação manda pôr a composição em `ui/composition/`, então o teste falharia com qualquer implementação conforme.
  - **O ajuste:** a pasta `ui/composition/` foi excluída **só desse laço**. As regras dela continuam no verificador (camada `ui.composition`) e no DEV-004-T10. Fica para decisão da auditoria.
- **T07 (DEV-002):** 3 linhas adaptadas a `next_unit_float() -> Result`, mesmos valores.

**Contagem de asserções dos 220 testes anteriores:** 3.333 na `main` e 3.522 agora. A diferença vem de testes que percorrem os arquivos de runtime e passaram a encontrar mais arquivos:

| Teste | Antes | Agora | Motivo |
| --- | --- | --- | --- |
| DEV-004-T10 `test_runtime_does_not_use_tests_or_ui_composition` | 115 | 294 | Uma asserção por referência de runtime (mais arquivos e mais referências) |
| DEV-003-T10 `test_preview_isolated_from_runtime` | 46 | 55 | Percorre os arquivos de runtime |
| T07 `test_unit_float_range` | 5 | 6 | `ok_value` (ok + eq) |

Os 64 testes novos somam 1.185 asserções.

## 6. R01 — benchmark (`tools/benchmark/`)

- **Comando:**

  ```
  godot --headless --path . --script res://tools/benchmark/run_session_benchmark.gd -- 100
  ```

- **Ambiente:** Godot 4.7.2-stable (official), Linux, Intel Xeon @ 2.30 GHz, 2 núcleos (sessão na nuvem).
- **Protocolo:** 10 repetições de aquecimento e **100 por operação**.
- **Tamanho dos dados:** medido com `var_to_bytes`; "registros" = Dictionaries.
- **Dados sintéticos:** **rotulados como SINTÉTICOS**, sem regra de negócio nem catálogo real. O comando só altera um contador, então o que se mede é o custo da infraestrutura: cópias, validação de dado simples, validador e snapshot.

| Cenário | Tamanho | execute (med / p95 / máx, µs) | query | capture_snapshot | restore |
| --- | --- | --- | --- | --- | --- |
| Carreira real (DEV-005) | 548 B | 148 / 192 / 200 | 55 / 79 / 103 | 17 / 17 / 35 | 27.777 / 63.712 / 69.703 |
| SINTÉTICO 42×3 vagas, 1×20 histórico | 94 KB, 1.093 reg. | 9.184 / 14.223 / 15.131 | 740 / 967 / 1.281 | 790 / 1.141 / 1.271 | 6.940 / 8.095 / 10.259 |
| SINTÉTICO 42×3, 10×20 | 702 KB, 9.031 reg. | 83.152 / 133.010 / 206.369 | 6.038 / 6.813 / 6.903 | 6.235 / 8.116 / 8.732 | 59.694 / 77.432 / 90.573 |
| SINTÉTICO 42×3, 30×20 | 2,05 MB, 26.671 reg. | 274.300 / 346.804 / 408.120 | 28.170 / 42.818 / 45.086 | 28.365 / 45.095 / 55.745 | 213.092 / 261.530 / 268.451 |

- **Memória estática:** 25,7 MiB antes e depois (monitor `MEMORY_STATIC`). Não foi possível isolar a memória por operação.
- **Cópias por operação:**

| Operação | Cópias profundas | Validações de dado simples |
| --- | --- | --- |
| `execute` | 4: contexto, confirmação, entrada do validador, estado no retorno | 1, do estado completo, mais o validador da carreira |
| `query` | 2: entrada e DTO | 1, do DTO |
| `capture_snapshot` | 2: estado e RNG | — |

- **Decomposição** (sintético 702 KB, sonda isolada): `duplicate(true)` ≈ 9,7 ms e `PlainData.validate` ≈ 43,6 ms. A validação em GDScript é ~50% do custo de `execute`.
- **Restauração real:** ~28 ms, dominados por `open_default` (leitura e decodificação dos 10 JSON) mais a revalidação do índice.
- **Decisão: sem otimização nesta entrega.** O estado real custa 0,15 ms por comando, sem gargalo, e a correção e o isolamento têm prioridade.
- **Próximos passos registrados** (para quando o estado crescer, DEV-006 e 0.2.0, contra o orçamento do 029F.07):
  1. o validador recebe o candidato sem cópia extra, se o contrato "validador puro" for aceito;
  2. o retorno de `execute` sem o estado completo, consultando sob demanda (mudança de contrato do DEV-002);
  3. validação incremental ou por fronteira, em vez de reprocessar o estado inteiro;
  4. reutilizar o índice de catálogo entre restauração e criação na mesma composição.
- **O que não foi medido:** o avanço de três dias do 029F.07 não foi simulado nem afirmado.

## 7. Execução, runner e mutações

**Runner real local:**

```
[runner] OK: etapa 'import' | 'smoke' | 'tests' | 'catalogs'
[tests] RESUMO: 46 arquivos, 284 testes, 284 aprovados, 0 falhos, 4707 asserções, 0 erros fora de testes, 0 avisos
[pck] verify_catalog_pck.sh: SUCESSO
== tools/run_tests.sh: SUCESSO
```

**Mutações** (cada uma aplicada isoladamente, com a suíte executada e o código restaurado em seguida):

| ID | Mutação | Testes que falharam |
| --- | --- | --- |
| M1 | Estado inválido: validador aceita `finance` preenchido | 3 (T03 ×2, T07) |
| M2 | RNG vazado: `context["random"]` recebe a fonte real | 2 (T09) |
| M3 | Rollback desligado: `restore_state` não chamado | 10 (DEV-002-C02 ×4, T03, T07, T08, T09, DEV-002-T03/T04, …) |
| M4 | Contador sem verificação de overflow | 2 (T06) |
| M5 | Verificador sem regra de dependência dinâmica | 2 (T10) |
| M6 | `Result.failure(OK)` aceito | 1 (T08) |
| M7 | Runner sem detecção de `SCRIPT ERROR` (sucesso falso) | 2 (T12) |

Depois de restaurar, a suíte voltou a 284/284.

## 8. Revisão complementar (REF-001)

- **Recursos usados** (lidos como texto, de uma cópia extraída fora do repositório): `code-review`, `security-audit`, `godot-gdscript-specialist`, `engine-reference/godot` e `perf-profile`. Nenhum hook ou script foi executado.
- **Limitação:** o zip não está disponível nesta sessão, então o SHA-256 **não foi reconferido** (a mesma limitação do DEV-004). A cópia extraída contém mais arquivos do que os oito recursos, mas só os autorizados foram lidos.
- **`perf-profile`** (antes da implementação): orientou o protocolo do benchmark (orçamento 029F.07 como referência, sem afirmar cumprimento) e a separação de custos por operação (§6).
- **`code-review`, fase 4** (métodos ≤ 40 linhas): três funções minhas passavam do limite (`ApplicationSession.execute` 46, `CareerCatalog._index` 67, `CareerState.validate` 41). Foram refatoradas em `_commit_or_rollback`, `_initial_offers`, `_creation_options`, `_named` e `_check_scalars`, sem mudança de comportamento (a suíte e as asserções ficaram idênticas). As funções longas preexistentes do `catalog_schema` continuam na R-DEV004-02.
- **`godot-gdscript-specialist`:** tipagem dos manipuladores (`Command`/`Query`) e uso de `Variant` só nas fronteiras que validam o tipo.
- **`engine-reference/godot`** e sondagem no binário 4.7.2:
  - `Callable.bind` acrescenta os argumentos no final;
  - um erro de execução dentro de um `Callable.call` faz a chamada devolver `null` e o chamador continuar. Isso sustenta o fechamento do escopo e a liberação de `_busy` em todo caminho;
  - String e StringName colidem como chave de `Dictionary` (DEV-004-C03), por isso o estado exige `typeof == TYPE_STRING`.
- **`security-audit`** (validação de entrada, categoria 3; dados de save, categoria 1, aplicada ao snapshot lógico):

| Achado | Gravidade | Situação |
| --- | --- | --- |
| Snapshot validado integralmente antes de qualquer uso (sem desserialização cega) | — | OK |
| Inteiros com limites | — | OK |
| Sem `str_to_var` nem execução dinâmica (R05) | — | OK |
| **R-DEV005-01:** o nome do rascunho aceita caracteres Unicode de formatação/bidi (ex.: U+202E, de largura zero), permitindo falsificação visual | LOW | Regra final de nome é do DEV-006. Não corrigido |
| **R-DEV005-02:** `PlainData.validate` percorre o snapshot inteiro antes da validação estrita. Um snapshot muito grande custa O(n) | LOW | Limites de tamanho físico no DEV-008. Não corrigido |

## 9. Limitações e testes não executados

- **Build release:** não foi feito. A ausência de dependência de assert foi provada por teste direto dos caminhos e pela varredura de `assert(` (T08).
- **Android:** APK oficial/Gradle e aparelho físico continuam pendentes (P01/P05/P06 até o DEV-010; TEC-001 é independente).
- **Unicidade de `careerId` entre carreiras:** depende de slots e IDs do DEV-008.
- **Benchmark:** medido numa máquina de nuvem com 2 núcleos; os números são relativos e não representam o aparelho Android.

## 10. Pendências

- **Resolvidas nesta entrega:** R01 (medição; otimização não necessária agora), R03, R04, R05 e R-DEV004-07.
- **Novas, não implementadas, para decisão:**
  - R-DEV005-01 (nome com caracteres de formatação, DEV-006);
  - R-DEV005-02 (limite de tamanho do snapshot, DEV-008);
  - o ajuste mínimo no DEV-003-T10 (§5), para validação da auditoria.
- **Preservadas:**
  - R02 e R-DEV004-06 (DEV-008);
  - P01–P06 (Android até o DEV-010);
  - R06/R07;
  - R-DEV003-01 a 04;
  - R-DEV004-01 a 05 (NUL antes do DEV-010, sem supressão).

## 11. Arquivos

**Novos:**

- `core/domain/career/{career_state, career_catalog, entity_id_allocator, career_snapshot}.gd`;
- `core/application/career/{career_session, career_handlers, career_catalog_loader}.gd` e `core/application/draw_scope.gd`;
- `ui/composition/career_composition.gd`;
- `tools/run_stage.sh` e `tools/benchmark/{session_benchmark, run_session_benchmark}.gd`;
- `tests/fixtures/career/{career_fixtures, wrapped_catalog_reader}.gd` e `tests/fixtures/runner/fake_godot.sh`;
- 12 arquivos `test_dev005_t02…t13`;
- `docs/ESTADO-DA-CARREIRA.md` e este relatório.

**Alterados:**

- `core/contracts/result.gd`, `core/contracts/ports/{random_source_port, catalog_reader_port}.gd`, `core/application/application_session.gd` e `simulation/rng_pm48271.gd`;
- `tools/{dependency_checker.gd, run_tests.sh}`;
- `tests/fixtures/faulty_random_source.gd`, `tests/unit/test_t07_rng.gd` e `tests/integration/{test_dev003_t10_scope, test_dev004_t10_scope_export}.gd`;
- `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md` e os READMEs de `core/`, `ui/` e `tools/`.

**Não alterados:** dados, GDD, boot, paleta, presets, workflow, `tools/android/` e `docs/tech/`.

## 12. CI

Registrado no PR após o push (SHA e runs).
