# Contratos técnicos

Revisão 1.5 | 01/01/2027 (1.5: decisões das rivais, disputa, transferência e reposição do mercado, DEV-025B parte 1; 1.4: `people:history` e campos novos de `people:payroll` e `market:quote`, DEV-028A; 1.3: consultas internas e módulo `rivals`, DEV-025A; 1.2: turno em passos, avanço, resumo, pendências e `people:identify`, DEV-030A; 1.1: porta de salvamento e `validateRestored`, DEV-026A) | Origem: DEV-002 | Fonte normativa: ARQUITETURA-TECNICA.md, 032A.04–14, 029E.2.03, 029F.17–19, 031B.01.
Este documento descreve contratos técnicos. Ele não cria regras de jogo, econômicas ou esportivas.

## 1. Camadas e direção das dependências

```
core/contracts/result.gd          (base, sem dependências)
        ^
core/domain/values/               int64, money, stable_id, plain_data
        ^
core/contracts/                   command, query, schema_envelope, ports/*
        ^                 ^
core/application/      simulation/    rng_pm48271 (implementa random_source_port), logical_clock
        ^
ui/ (contratos + aplicação)    ui/composition/ (futuro: único ponto que instancia adaptadores)
modules/, persistence/: dependem só de core (result, domain, contracts); vazios no DEV-002 (persistence/catalogs/: leitor de catálogos do DEV-004)
tests/, tools/: podem depender de tudo; nunca são referenciados pelo runtime
```

As regras abaixo são verificadas por `tools/dependency_checker.gd` (teste T02):

| Camada | Pode depender de |
| --- | --- |
| core.result | — |
| core.domain | core.result |
| core.contracts | core.result, core.domain |
| core.application | core.result, core.domain, core.contracts |
| simulation | core.result, core.domain, core.contracts |
| modules | core.result, core.domain, core.contracts. Um módulo não acessa outro módulo concreto |
| persistence | core.result, core.domain, core.contracts |
| ui | core.result, core.contracts, core.application |
| ui.composition | todas as camadas de runtime (ponto de composição) |
| tests, tools | qualquer camada |

O verificador também barra outras três situações. Primeiro, ciclos entre arquivos. Segundo, referências `res://` a `.gd`/`.tscn` inexistentes. Terceiro, nas camadas puras (core, simulation e, desde a DEV-011, modules), o uso de APIs de cena, entrada, tempo, IO, rede, renderização, threads e aleatoriedade global: `Node`, `Control`, `SceneTree`, `Input`, `Timer`, `FileAccess`, `DirAccess`, `HTTPRequest`, `RenderingServer`, `DisplayServer`, `OS`, `Time`, `Engine`, `JSON`, `load`, `randi`/`randf`/`randomize`/`seed`, `RandomNumberGenerator`, `Thread` etc. O uso de `preload` é permitido.

**Plataforma (DEV-011, ORG-D01, D-CORE).** `JavaClassWrapper`, `JavaClass`, `JNISingleton` e `JavaScriptBridge` são proibidos em todo `core/` (inclusive arquivos fora das subcamadas), `simulation/` e `modules/`. Dependência de plataforma só em `ui/composition/` e `persistence/`.

A cena de abertura do DEV-001 não instancia serviços. O primeiro ponto de composição real é `ui/composition/career_composition.gd` (DEV-005). Ele não é chamado no boot nem por telas e é o único que conhece o leitor de produção e o RNG concreto.

**Construção dinâmica (DEV-005 / R05).** Em todas as camadas de runtime (`core/*`, `simulation`, `modules`, `persistence`, `ui`, `ui/composition`), o verificador barra:

- `ClassDB`, `Expression`, `GDScript`, `ResourceLoader`, `load`, `load_threaded_request`, `set_script`;
- `str_to_var`, `bytes_to_var_with_objects`, `dict_to_inst`, `inst_to_dict`, `instance_from_id`, `Engine.get_singleton` e `get_script().new`;
- chamadas indiretas óbvias por nome em string: `Callable(x, "load")` e `call`, `callv`, `call_deferred` ou `callp` com `"load"`, `"instantiate"`, `"set_script"`, `"new"`, `"execute"`, `"parse"` e similares, inclusive `&"nome"`.

Comentários e strings (inclusive multilinha `"""..."""`) não geram falso positivo. `preload` estático e chamadas `handler.call(ctx, cmd)` continuam permitidos. `tests/` e `tools/` não são afetados. **Limite:** não é sandbox. Nomes montados em tempo de execução (ex.: `"lo" + "ad"`) não são detectáveis estaticamente.

## 2. Result

`core/contracts/result.gd`. Campos: `is_ok: bool`, `code: String`, `value: Variant`, `context: Dictionary` (técnico) e `message_key: String` (chave de tradução futura, DEV-009).

| Código | Uso |
| --- | --- |
| OK | sucesso |
| INVALID_ARGUMENT | entrada inválida (tipo, formato, faixa, divisor zero) |
| NOT_FOUND | recurso inexistente (slot, catálogo) |
| INVALID_STATE | operação incompatível com o estado atual (ex.: relógio pausado) |
| CONFLICT | sequência lógica fora de ordem, registro duplicado |
| NOT_IMPLEMENTED | tipo de comando/consulta sem manipulador, versão de esquema desconhecida, porta sem implementação |
| INTERNAL_ERROR | violação de contrato por um manipulador (ex.: estado não simples) |
| OVERFLOW | operação int64 ou contador que transbordaria |

Erros de entrada esperados devolvem `Result`, sem crash. Uma falha não altera estado, sequência nem RNG. Erros de programação (erros de script) não são capturados nem ocultados.

**Sem `assert` como guarda (DEV-005 / R03).**

- `Result.failure` com código `OK` ou desconhecido devolve INTERNAL_ERROR com `{reason: "invalid_result_code", requested_code}`. Não há assert, que some em release.
- `Result.is_wellformed(v)` confere script, código conhecido, `is_ok` coerente com o código e os tipos de `context` e `message_key`.
- Nas fronteiras (manipuladores, validador, portas de catálogo e RNG, restauração do RNG), um Result malformado vira INTERNAL_ERROR (`handler_malformed_result`, `validator_malformed_result`, `catalog_port_malformed_result`, `random_port_malformed_result`).
- O código de runtime não contém `assert(` (verificado pelo T08 do DEV-005).

## 3. Comandos, consultas e sessão

- **Command** (`core/contracts/command.gd`). `Command.create(type, payload = {}, sequence = 0) -> Result`. O `type` é um StableId. O `payload` é um Dictionary de dados simples, copiado na criação. `sequence` 0 = atribuída pela sessão; ≥ 1 = precisa ser a próxima sequência esperada. `payload()` devolve uma cópia.
- **Query** (`core/contracts/query.gd`). `Query.create(type, params = {}) -> Result`. `params()` devolve uma cópia.
- **Integridade (DEV-002-C05).** `type` e `sequence` são somente leitura depois da criação. Uma escrita é ignorada e marca o objeto como adulterado (`is_tampered()`). Como o GDScript não tem campos privados, a sessão revalida todo comando e toda consulta com `Command.validate` e `Query.validate`. Essas funções recusam com INVALID_ARGUMENT: objeto nulo, objeto de outro script, objeto adulterado, objeto criado com `new()` sem `create` e campos internos inválidos.
- **CommandDispatcher** (`core/application/command_dispatcher.gd`) faz roteamento por tipo. `register_command(type, Callable)` e `register_query(type, Callable)`. Um registro duplicado gera CONFLICT.
  - Manipulador de comando: `func(context, command) -> Result`. O `context` é `{"state": cópia de trabalho, "random": DrawScope}`. O valor de sucesso é o novo estado (Dictionary simples). O manipulador precisa ser determinístico.
  - **DrawScope (DEV-005 / R04)** (`core/application/draw_scope.gd`):
    - expõe só `next_int(bound) -> Result` e `next_unit_float() -> Result`, sem `capture`, `restore`, `next_state` nem getter da fonte;
    - a sessão chama `close()` logo depois do retorno do manipulador, antes de avaliá-lo, em todo caminho;
    - um invólucro retido devolve INVALID_STATE (`draw_scope_closed`) sem consumir nada;
    - `next_int` exige bound `int` ≥ 1 (senão INVALID_ARGUMENT) e um resultado em [0, bound); `next_unit_float`, um resultado em [0, 1). Fora disso: INTERNAL_ERROR (`random_port_value_out_of_range`), DEV-005-C02;
    - não é sandbox: o GDScript não tem campos privados.
  - Manipulador de consulta: `func(state_copy, query) -> Result`. O valor de sucesso é um DTO simples. A consulta não recebe RNG.
- **ApplicationSession** (`core/application/application_session.gd`). `create(initial_state, dispatcher, random, confirmed_sequence = 0, validator = Callable()) -> Result`.
  - **Validador (DEV-005)**:
    - `Callable(state) -> Result` opcional, aplicado na criação e antes de confirmar cada comando;
    - vazio mantém o comportamento técnico do DEV-002; a carreira sempre injeta o seu;
    - falha do validador significa rollback, sem commit parcial.
  - **Reentrância (DEV-005, C01)**: `execute`, `query` e `capture_snapshot` chamados durante uma operação em curso devolvem INVALID_STATE (`reentrant_call`), sem consumir RNG. Isso vale para chamadas vindas do manipulador, do validador ou de callbacks das portas (captura ou restauração do RNG).
    - A guarda cobre a transação inteira e é liberada em todos os caminhos.
    - Um retorno interno malformado vira INTERNAL_ERROR (`session_internal_failure`).
  - **Rollback (DEV-005, C02)**: depois de `restore_state` com sucesso, a captura efetiva é comparada à anterior. Se divergir, a sessão bloqueia com `restore_result: "mismatch"`.
    - **R-DEV005-03 (DEV-006)**: a captura anterior é copiada defensivamente logo após `capture_state`, e a comparação usa `ExactCompare` (`core/domain/values/exact_compare.gd`), com tipos exatos: `int` ≠ `float`, `String` ≠ `StringName`, tipo de chave incluído.
  - **`capture_snapshot() -> Result` (DEV-005)**:
    - devolve `{state, confirmedSequence, rng}` em cópias;
    - sessão bloqueada gera INVALID_STATE, e a recuperação vem por `recovery_info()`;
    - `snapshot()` continua existindo como cópia técnica do estado, para a recuperação do DEV-002.
  - `execute(command)`: revalida o comando e executa sobre uma cópia. Em sucesso, confirma o estado e avança a sequência uma vez. Em qualquer falha, restaura o RNG capturado e descarta a cópia.
  - **Sequência (DEV-002-C01)**: a próxima sequência é calculada com soma int64 verificada. Com `last_sequence = INT64_MAX`, o comando recebe OVERFLOW sem alterar estado, sequência ou RNG.
  - **Rollback verificado (DEV-002-C02)**: o resultado de `restore_state` é verificado em todos os caminhos de falha (manipulador com erro, retorno nulo, estado não simples). Se a restauração falhar, `execute` devolve INTERNAL_ERROR (`reason: random_rollback_failed`, com `original_code` e `expected_random_state`) e a sessão fica **bloqueada** (`is_blocked()`). Daí em diante, `execute` e `query` devolvem INVALID_STATE (`session_blocked`). O estado e a sequência confirmados continuam íntegros. Recuperação segura: criar uma nova sessão com `snapshot()` e `last_sequence()` e uma fonte aleatória restaurada para `expected_random_state`.
  - `query(q)`: entrega uma cópia ao manipulador e devolve a cópia do DTO validado.
  - `snapshot()`: devolve uma cópia profunda.
  - Nenhum `Node` ou objeto interno é devolvido.
- **Dados simples** (`core/domain/values/plain_data.gd`): null, bool, int, float finito, String, StringName e Array/Dictionary destes. As chaves podem ser String, StringName ou int. São proibidos Object, Callable, NaN e Inf. Isso garante cópias profundas sem referências mutáveis compartilhadas.

## 4. Portas

São definidas em `core/contracts/ports/`. Adaptadores são injetados e nunca instanciados no domínio. As classes base respondem NOT_IMPLEMENTED. As fakes existem somente em `tests/fixtures/`.

| Porta | Assinatura | Sucesso | Erros | Propriedade dos dados |
| --- | --- | --- | --- | --- |
| CatalogReaderPort | `read_catalog(catalog_id: String) -> Result`; `catalog_version() -> String` (DEV-005; base `""`, que não é versão válida) | envelope `{schemaVersion, payload}` validado | INVALID_ARGUMENT, NOT_FOUND, INVALID_STATE, NOT_IMPLEMENTED | o chamador recebe uma cópia própria |
| SnapshotStorePort | `write_snapshot(slot_id: String, snapshot: Variant, origin: String = "") -> Result` (DEV-026A; antes, um Dictionary) | `{generation, commit}` | INVALID_ARGUMENT (`snapshot_not_validated` se não é um `ValidatedSnapshot`), INVALID_STATE, INTERNAL_ERROR, NOT_IMPLEMENTED; escrita tudo-ou-nada. `origin`: slot de onde a sessão veio | o conteúdo já é travado; a porta não o altera |
| SnapshotStorePort | `read_snapshot(slot_id: String) -> Result` | cópia do envelope | INVALID_ARGUMENT, NOT_FOUND, INVALID_STATE, NOT_IMPLEMENTED | o chamador recebe uma cópia própria |
| TimePort (DEV-011, DEV-013) | `now() -> Result`; `now_instant() -> Result`; `position() -> Result` | `{season, month, day}`; o mesmo com `hour`; `{instant, phase}` | NOT_IMPLEMENTED (base), INVALID_ARGUMENT | cópia |
| RandomSourcePort | `capture_state() -> Dictionary`, `restore_state(Dictionary) -> Result`, `next_int(bound) -> Result`, `next_unit_float() -> Result` (DEV-005 / R03; antes `float`) | ver §7 | INVALID_ARGUMENT, NOT_IMPLEMENTED (a base devolve NOT_IMPLEMENTED, nunca um 0 falso) | o estado capturado é uma cópia |

As implementações de produção são o leitor de catálogo (DEV-004, abaixo) e o armazenamento (DEV-008).

**Leitor de catálogo de produção (DEV-004)**: `persistence/catalogs/catalog_file_reader.gd`, que estende `CatalogReaderPort` sem alterar a assinatura da porta, de `Result`, de `SchemaEnvelope`, de `StableId` nem de `Money`.

- **Abertura:** `open_default() -> Result` lê o manifest e os 35 catálogos da allowlist em `res://data/catalogs/v2/`. A sequência é JSON estrito, envelope, esquema e referências. O leitor só é devolvido se o conjunto inteiro for válido.
- **Falhas na abertura:** `INVALID_STATE` (arquivo ausente, corrompido ou grande demais, tipo, faixa, referência ou manifest incoerente) ou `NOT_IMPLEMENTED` (versão de esquema positiva desconhecida). Nunca há leitor parcial, e um leitor já publicado é imutável.
- **Fonte de teste:** `open_with_source(source)` aceita uma fonte com `read_bytes(file_name, max_bytes) -> Result`. Fontes alternativas existem só em `tests/fixtures/catalogs/`, e a UI não recebe caminhos.
- **`read_catalog(catalog_id)`:** contrato da porta, com cópia profunda própria. `INVALID_ARGUMENT` para ID inválido e `NOT_FOUND` para catálogo inexistente.
- **Extras documentados:** `get_record(catalog_id, record_id) -> Result` (cópia; `INVALID_ARGUMENT` ou `NOT_FOUND`), `catalog_version() -> String` e `catalog_ids() -> Array[String]`. Nenhum consumidor é obrigado a usar o adaptador concreto.
- **Diagnóstico:** `{reason, catalogId, recordId, field, file}`, sem conteúdo do arquivo.
- **Divisão de camadas:** a validação de esquema e de referências é pura e fica em `core/domain/catalogs/`. O JSON e o IO ficam no adaptador.

Formato, esquemas e conteúdo: [CATALOGOS.md](CATALOGOS.md).

## 5. IDs estáveis e envelope de esquema

- **Âncoras absolutas (DEV-002-C03)**: as validações por expressão regular (StableId, `Money.parse_decimal` e `Int64.parse_canonical_string`) usam `\A … \z`. Com `$`, o PCRE2 aceitaria uma quebra de linha final. LF, CRLF, CR, espaços, tabulações e NUL são rejeitados no início, no meio e no fim.
- **StableId** (`core/domain/values/stable_id.gd`):
  - String não vazia, com até 128 caracteres.
  - Segmentos `[A-Za-z0-9][A-Za-z0-9_.-]*`, separados por `:` (namespace).
  - Sensível a maiúsculas/minúsculas e opaco: a comparação é exata (`equals`), sem normalização.
  - Nunca vem de índice de lista, relógio ou aleatoriedade, e é independente do nome exibido.
  - IDs de catálogo são autorados (DEV-004). IDs de entidades de carreira usarão um contador persistível (DEV-005).
- **SchemaEnvelope** (`core/contracts/schema_envelope.gd`): formato `{"schemaVersion": int > 0, "payload": Dictionary simples}`, sem campos extras.
  - Versão ausente, não inteira, zero ou negativa gera INVALID_ARGUMENT.
  - Versão fora da lista suportada pelo leitor gera NOT_IMPLEMENTED.
  - O envelope de entrada nunca é modificado nem descartado.
  - `schemaVersion` não se confunde com a versão do app (SemVer) nem com a do GDD.
  - Migrações e formato de save definitivo ficam para o DEV-008.

## 6. Números

- **Dinheiro**: int64 em centavos do dólar do jogo (032A.10), nunca float.
  - `Money.from_cents(v, allow_negative)` aceita somente int; até `1.0` é rejeitado.
  - `Money.parse_decimal(text, allow_negative)` aceita o formato técnico `[-]dígitos[.d|.dd]`, com ponto como separador. Rejeita `+`, espaços, vírgula, expoente e 3ª casa decimal. A conversão é exata em toda a faixa int64.
  - `Money.to_decimal_string(cents)` produz o texto canônico com duas casas. A localização para o jogador é da UI (DEV-009).
  - `Money.add` e `Money.subtract` têm verificação de overflow.
  - `Money.apply_ratio(amount, numerator, denominator, rounding)` calcula `amount × numerator ÷ denominator`. O produto intermediário é verificado e o denominador zero é rejeitado.
- **Políticas de arredondamento**: sempre informadas por quem chama, sem padrão.

  | Política | Comportamento |
  | --- | --- |
  | `TRUNCATE` | em direção a zero |
  | `FLOOR` | em direção a −∞ |
  | `CEIL` | em direção a +∞ |
  | `HALF_AWAY_FROM_ZERO` | mais próximo; empate se afasta de zero |
  | `HALF_EVEN` | mais próximo; empate vai para o par |

  Nenhuma política econômica universal foi escolhida. Juros, inflação e tetos não foram implementados.
- **Int64** (`core/domain/values/int64.gd`): `add`, `subtract`, `multiply` e `negate` detectam overflow antes da operação, já que o `int` do GDScript transborda silenciosamente. Também há texto canônico: `to_canonical_string` e `parse_canonical_string` (sem `+`, zeros à esquerda ou `-0`; faixa estrita).
- **Atributos contínuos**: float de dupla precisão. NaN e Inf são rejeitados nas fronteiras (dados simples). Não há arredondamento interno sem regra explícita (031B.01).
- **Risco JSON**: o parser JSON do Godot converte números em float. Valores acima de 2^53 − 1 perdem precisão; isso foi demonstrado no teste T06 com 2^53 + 1. Valores int64 fora da faixa exata devem ser serializados como **texto decimal canônico** e validados estritamente.
- **DEV-002-R02, resolvida somente para catálogos (DEV-004)**:
  - **Decodificador:** os catálogos usam um decodificador JSON estrito próprio (`persistence/catalogs/strict_json_parser.gd`), e não `JSON.parse`. Ele rejeita chave duplicada, vírgula final, comentários, `-0`, zeros à esquerda, fração e expoente, inteiro acima de 2^53 − 1, controles crus e UTF-8 inválido.
  - **Chaves:** são sempre String, e a fronteira lógica de catálogo rejeita chave `int` ou `StringName` sem coerção.
  - **Inteiros pequenos:** número JSON canônico.
  - **Dinheiro:** string decimal canônica de int64 em centavos, decodificada por `Int64.parse_canonical_string` e `Money.from_cents` e devolvida como `int`.
  - **PlainData:** o `PlainData` genérico do DEV-002 não mudou.
  - **Saves:** a regra de chaves e o formato **ainda não estão resolvidos para saves**, o que continua no DEV-008.

## 7. RNG determinístico — pm48271-v1

`simulation/rng_pm48271.gd` implementa RandomSourcePort. É uma proposta técnica delegada (DEV-002 §6).

- **Algoritmo**: Park–Miller com multiplicador 48271 e módulo 2147483647. A recorrência é `state' = state × 48271 mod 2147483647`, com o estado em [1, 2147483646]. O produto é menor que 2^47, então a aritmética int64 é exata em qualquer plataforma.
- **Seed**: inteiro em [1, 2147483646]. Zero, negativo, valor ≥ módulo ou tipo não inteiro gera INVALID_ARGUMENT. A seed nunca é substituída silenciosamente.
- **Vetor dourado (seed 1)**: `48271, 182605794, 1291394886, 1914720637, 2078669041`, conferido por cálculo independente. Seed máxima 2147483646: primeiro valor `2147435376`.
- **`next_int(bound)`**: aceita bound inteiro em [1, 2147483646]. Usa amostragem por rejeição sobre `x = state − 1` (domínio 0..2147483645), com `limit = 2147483646 − (2147483646 mod bound)`. Aceita `x < limit` e devolve `x mod bound`, sem viés de módulo. Um bound inválido falha sem consumir estado.
- **`next_unit_float()`**: um avanço, `(state − 1) / 2147483646`, em [0, 1). Desde o DEV-005 devolve `Result.success(float)`; o valor e o consumo não mudaram.
- **Estado capturável**: `{"schemaVersion": 1, "algorithm": "pm48271-v1", "state": int}`. `restore_state` valida tudo antes de alterar.
- **Limitações**: não é criptográfico. Não promete independência estatística entre seeds adjacentes. A escolha estatística, o consumo e a segregação de streams serão avaliados antes do motor esportivo. Não são usados `randi`, `randf`, `randomize`, relógio, FPS nem hash de plataforma. Não há threads nesta entrega.

## 8. Relógio lógico

`simulation/logical_clock.gd`:

- Contador inteiro de ticks ≥ 0. **1 tick = 500 ms simulados** (029E.2.03, 029F.18).
- `advance(count)` aceita somente int ≥ 0; 0 não faz nada. Rejeita negativo, float, texto e nulo (INVALID_ARGUMENT).
- `MAX_TICKS = INT64_MAX ÷ 500`: assim `simulated_ms()` sempre cabe em int64. Passar desse limite gera OVERFLOW sem alteração.
- Pausado, o relógio não gera ticks (INVALID_STATE).
- Não usa delta gráfico, FPS nem relógio de parede. Velocidade (1/2/4/8x) e delegação decidem **quantos** ticks pedir, nunca o tamanho do tick. O mesmo contrato servirá aos motores assistido e delegado.
- Estado capturável: `{"schemaVersion": 1, "ticks": int, "paused": bool}`.

## 9. Registro técnico de replay

O formato abaixo é provado em fixture (`tests/fixtures/replay_fixture.gd`, teste T09):

```
{
  "schemaVersion": 1,
  "rng": {"algorithm": "pm48271-v1", "seed": int},
  "commands": [{"tick": int, "sequence": int, "type": String, "payload": Dictionary}],
  "endTick": int
}
```

- **Ordem de processamento**: explícita por `(tick, sequence)`. Não depende da ordem do array, da iteração de dicionários, do escalonamento de tarefas, do relógio ou do FPS.
- **Estado final observável**: estado da sessão, estado do RNG, estado do relógio e resultado por comando.
- **O que T09 prova**: mesma seed e mesmos comandos produzem o mesmo resultado, com qualquer tamanho de lote de avanço (1, 2, 3, 7, 100). A restauração intermediária, com estado, RNG, relógio e `confirmed_sequence`, continua de forma idêntica.
- **O que não se afirma**: equivalência de corrida real, nem determinismo de float entre plataformas. O motor esportivo terá especificação própria.

## 10. Opções descartadas

- **Autoload global, service locator, barramento universal de eventos e ECS**: proibidos pela especificação e desnecessários.
- **`class_name` em todos os scripts**: evitado para não criar nomes globais. Usa-se `preload` em constantes.
- **`RandomNumberGenerator` do Godot (PCG32)**: o algoritmo interno não é contratual entre versões do motor. Por isso foi descartado em favor do pm48271-v1, versionado e verificável.
- **Addons de teste (GUT/GdUnit)**: violariam "sem dependências externas". Foi usado um runner próprio mínimo (`tests/run_tests.gd`).
- **Dinheiro em float ou decimal de ponto flutuante**: proibido (032A.10).

## 11. Carreira (DEV-005 e DEV-006)

O estado lógico (v2 desde o DEV-006), o rascunho, a criação da equipe (`career:get_creation_quote` e `career:confirm_creation`), os comandos `career:set_draft` e `career:clear_draft`, as consultas `career:get_state` e `career:get_creation_options`, os IDs de entidades, o snapshot lógico em memória e a composição estão em [ESTADO-DA-CARREIRA.md](ESTADO-DA-CARREIRA.md).

**`career:get_catalog_names` (DEV-027A).** Sem parâmetros, só leitura, em qualquer fase:

```
{"names": {"<código>": {"namePtBr": "…", "nameEn": "…"}, …}}
```

- Todo item nomeado do catálogo; patrocinador tem um só nome, repetido nos dois idiomas. Não traz pessoas, equipes nem os prenomes e sobrenomes de `person_names`.
- Montada uma vez, quando a sessão abre os catálogos; devolve cópia. Parâmetro enviado: `INVALID_ARGUMENT`.
- Código repetido: vale o primeiro na ordem dos catálogos, com `push_error`.
- As telas não a chamam direto: usam `ui/screens/catalog_names.gd`, que mostra "—" para código sem nome.

**Runner (DEV-005 / R-DEV004-07).** `tools/run_tests.sh` executa cada etapa Godot por `tools/run_stage.sh`:

- **Timeouts configuráveis:**
  - `RUN_TIMEOUT_IMPORT` 600 s, `RUN_TIMEOUT_SMOKE` 180 s, `RUN_TIMEOUT_TESTS` 3600 s e `RUN_TIMEOUT_CATALOGS` 180 s;
  - a etapa 5 mantém o `PCK_STEP_TIMEOUT`.
- **Critério de aprovação** de cada etapa:
  - código 0;
  - marcador de sucesso como última linha de resultado;
  - nas etapas `scan` (importação, smoke e catálogos), nenhum `SCRIPT ERROR`.
- **Suíte de testes** (modo `captured`): ela conta os próprios erros pelo Logger (DEV-002-C04). Os erros intencionais dos autotestes aparecem no log e não reprovam; o critério é o marcador `[tests] RESULTADO: SUCESSO`.
- **Logs** completos são mostrados e guardados. Nada é suprimido (R-DEV004-01 continua aberto).
- **Evidência (DEV-005-C03).** Reprovam também, inclusive com marcador `-` e comando com código 0:
  - modo diferente de `scan`/`captured`;
  - timeout não numérico;
  - diretório de log indisponível;
  - falha do `tee` (os dois status do pipe são conferidos);
  - log ausente ou vazio.

## 12. Módulos de jogo (DEV-011)

Contratos da [DEV-011 §5](entregas/DEV-011.md). Os módulos de produção são `commercial` (§15), `economy` (§14), `facilities` (§17) e `calendar` (§13), e a lista fica em `ui/composition/production_modules.gd`. Os módulos de exemplo ficam em `tests/fixtures/modules/`.

### 12.1 Descritor e registro

`core/contracts/module_descriptor.gd` valida e normaliza o descritor. Só `initialSection`, `allocatesIds` e `validateRestored` podem faltar (vazio, `false` e vazio). `core/application/module_registry.gd` monta o registro inteiro ou nada, e ele não muda depois.

| Situação | Código e motivo |
| --- | --- |
| Módulo repetido | CONFLICT `duplicate_module_id` |
| Tipo de comando, consulta ou evento que já é de `career` | CONFLICT `already_registered` (conferido antes da regra de namespace) |
| Tipo fora do namespace do módulo | INVALID_ARGUMENT `type_outside_namespace` |
| Dependência ausente; evento sem publicador | NOT_FOUND `unknown_dependency`; `event_without_publisher` |
| Ciclo; lista fora da ordem topológica | INVALID_ARGUMENT `dependency_cycle`; `order_not_topological` |

A ordem canônica é a da lista. É ela que decide a entrega dos eventos.

`validateRestored(view)` (SEC-020-A) confere, ao abrir um save e ao capturar um, o que uma seção não consegue provar sozinha. Recebe a mesma visão de uma consulta (`career`, `section`, `ask`), depois que todas as seções passaram em `validateSection`, e não roda a cada comando. Recusa por INVALID_STATE deixa a cópia corrompida; se alguma seção foi gerada ou convertida por este build, sai INTERNAL_ERROR `section_conversion_invalid` e a cópia é preservada. Antes das conferências dos módulos, o núcleo recusa obrigação cujo `requester` não é módulo registrado (`unknown_requester`, DEV-026A).

`ModuleRegistry.build(descriptors, base_owners)`: o segundo argumento diz qual módulo responde por cada grupo de campos do estado-base. O padrão é `CareerState.BASE_OWNERS`: `date` → `calendar`, `reputation` → `commercial`, `finance` → `economy`, `facilities` → `facilities` e `categoryId` → ninguém. Só testes informam outro valor.

### 12.2 Comando de módulo

Manipulador: `func(ctx, command) -> Result`. Assinante: `func(ctx, event) -> Result`. O `ctx` é `{career, section, random, time, ask}`. São cópias, menos os lançamentos do razão, somente leitura (§12.3), e o conteúdo da seção, que se troca mas não se edita (abaixo). O retorno é `{section, events, baseOps?}`:

- `section`: os dados da própria seção. A versão é carimbada pela sessão;
- `events`: rascunhos `{type, payload}`. `source`, `ordinal` e `at` são impostos pela transação, e `at` é a data depois dos `baseOps` do emissor;
- `baseOps`: pedidos ao estado-base. O módulo nunca devolve o estado-base.

| Pedido | Campos | Responsável |
| --- | --- | --- |
| `advance_date` | `date` (igual ou posterior à atual) | `date` |
| `set_category` | `categoryId` | `categoryId` (sem responsável em produção) |
| `set_reputation` | `reputation` (0 a 1.000 décimos) | `reputation` |
| `post_ledger` | `kind`, `referenceId`, `amountCents` | `finance` |
| `end_career` | `at`: instante de hoje | `careerEnd`; uma vez só (§16.4) |
| `add_facility` | `id`, `facilityId`, `costCents` | `facilities` |
| `remove_facility` | `id` (só opcionais) | `facilities` |
| `set_facility_level` | `id`, `level`, `costCents` | `facilities` |
| `allocate_id` | `namespace` | módulo com `allocatesIds: true` |

- Saldo, número, data e ordem dos lançamentos são calculados pela sessão.
- Um `costCents` maior que zero exige, na mesma transação, um `post_ledger` de mesmo valor negativo com a mesma referência. Sem ele: INVALID_STATE `cost_without_debit`, e nada é confirmado.
- O módulo prevê o ID com `EntityIdAllocator` sobre `ctx.career.nextEntitySequence` e pede `allocate_id` antes de usá-lo.
- Chave extra, pedido desconhecido ou de quem não responde pelo campo: INTERNAL_ERROR `module_outcome_invalid`, com `cause`.

**Escrita na seção (PERF-025).** O módulo devolve só o que altera. `ctx.section` é uma cópia do **primeiro nível**: atribuir, criar ou apagar um campo é livre. O que está dentro dos campos é o próprio estado da sessão, somente leitura:

| Em vez de | Escrever |
| --- | --- |
| `section["items"].append(x)` | `section["items"] += [x]` |
| `section["items"][0]["a"] = 1` | trocar o item numa lista nova: `duplicate()` da lista e `merged({"a": 1}, true)` do item |
| `section["map"]["k"] = v` | `section["map"] = section["map"].merged({"k": v}, true)` |

Escrever dentro de um campo é erro do motor e nunca altera o estado. Um método (`append`, `erase`...) é ignorado e o comando **segue sem a mudança**. A atribuição, **no binário de editor e debug**, onde foi provada, interrompe a função em que está (no próprio manipulador, o comando falha com INTERNAL_ERROR). No APK de release isso não foi provado: a atribuição pode ser ignorada como o método, sem erro (PEND-PERF025-09). Quem acusa é o erro do motor, que reprova qualquer teste. Itens mantidos devem continuar os mesmos objetos: recriá-los é permitido, mas custa conferência e cópia.

### 12.3 Transação e eventos

`core/application/module_transaction.gd`, chamado pela `ApplicationSession`, que continua dona das guardas, do RNG, da confirmação e do rollback:

1. manipulador, seção, `baseOps`, eventos no fim da fila;
2. fila FIFO; cada evento vai aos assinantes na ordem canônica, com o mesmo tratamento;
3. conferência dos custos e validação composta;
4. confirmação única, ou rollback de estado, seções, sequência e RNG.

**Cópia e validação só do que muda (PERF-011).** Regras, erros e resultados são os mesmos; muda o trabalho por comando:

- O estado confirmado fica travado contra escrita (`PlainData.seal`). O comando trabalha sobre as mesmas partes e copia só as que altera: da seção devolvida, o que não é o mesmo objeto no mesmo lugar (`section_merge.gd`, PERF-025), estado-base quando há `baseOps`, e no razão só a lista, nunca os lançamentos. Módulos, consultas e resultados continuam recebendo cópias livres, menos os lançamentos do razão e a seção (§12.2 e §12.4).
- **Razão compartilhado (PERF-014).** Em `career.finance.ledger` recebido por manipulador, assinante, consulta de módulo ou `validateSection`, e no `state` devolvido por `execute`, a **lista** é cópia livre, mas cada **lançamento** é o próprio objeto confirmado, somente leitura. Escrever nele é erro do motor e não altera nada; para mudar um, usar `duplicate()`. `career:get_state` e `capture_snapshot` continuam devolvendo tudo livre.
- Na confirmação, `CareerSnapshot.proves_change` compara o estado novo com o confirmado. Só o que é o **mesmo objeto** dispensa conferência; nenhuma lista do que o comando "disse" ter alterado é usada. Estado-base alterado é conferido inteiro, menos os lançamentos já conferidos, e nesse caso toda `validateSection` roda de novo, porque recebe o estado-base.
- **Validador (PERF-025).** `validateSection(data, view)` recebe a seção somente leitura em todos os níveis. `view.approved` é `{section, career}` do último estado confirmado, já aprovado por ele, ou null quando nada foi provado: carga, criação, captura e `validate_composite`. Serve só para não conferir de novo o que é o **mesmo objeto**; o resultado tem de ser o da conferência inteira. Usá-lo é opcional. O `economy` o usa em `Obligations.check_change`, `LedgerKinds.first_unexpected` e `Loans.is_unaffected`.
- Se a prova falhar por qualquer motivo, vale `validate_composite`, integral, que decide e dá o erro. Carga, criação e `capture_snapshot` continuam validando tudo.

O limite `MAX_EVENTS_PER_COMMAND` é técnico (INVALID_STATE `event_limit_exceeded`). O valor é proposta da DP-04.

`execute` passa a devolver `{sequence, state, events}`. `state` continua sendo o estado-base, sem seções nem prova. `career.team_created {teamId, categoryId}` sai uma vez, na confirmação da criação.

### 12.4 Consultas

`func(view, query) -> Result`, com `view = {career, section, ask}`. `ask.call(tipo, params)` só alcança módulos declarados em `dependsOn` (senão INVALID_STATE `undeclared_dependency`), responde sobre a cópia de trabalho atual e deixa de responder quando a transação termina (`ask_closed`).

**Seção por referência (PERF-019).** Em toda consulta de módulo, pública, por `ask` ou `calendar:now`, `view.section` é a própria seção da sessão, somente leitura em todos os níveis, e não uma cópia. Escrever nela é erro e nunca altera o estado:

- atribuição (`section["x"] = 1`): erro do motor, a consulta é interrompida e devolve INTERNAL_ERROR `handler_returned_null`;
- método que altera (`append`, `erase`, `sort_custom`...): erro do motor, a chamada é ignorada e a consulta segue.

Para calcular com uma lista própria, usar `duplicate()`, `filter` ou `map`; `duplicate()` raso libera só o primeiro nível. `career` continua como na §12.3. Comando e assinante seguem a §12.2, `validateSection` só lê (§12.3), e a resposta da consulta sai livre, mesmo que contenha partes da seção.

### 12.5 Tempo

`core/domain/time/sim_date.gd` é a fonte única da tabela de dias por mês, da validação e da comparação de datas. `sim_instant.gd` acrescenta a hora, a soma de horas, o dia da semana e a posição (§13). `TimePort` é implementada por `career_state_time_source.gd` sobre a data do estado-base e a posição que o `calendar` informa.

## 13. Calendário gerencial (DEV-013)

Especificação: [DEV-013](entregas/DEV-013.md). Código: `modules/calendar/calendar_module.gd`, `core/domain/time/sim_instant.gd` e `core/application/time/turn_service.gd`.

### 13.1 Instante e posição

- **Instante:** `{season, month, day, hour}`, com hora inteira de 0 a 23. Um dia tem 24 h, a temporada tem 365 dias e 1/1 da temporada 1 é segunda-feira. A semana continua de uma temporada para a outra.
- **Posição:** `{instant, phase}`, onde `phase` é a última fase processada naquele instante (`""` = nenhuma). Ordena pelo instante e depois pela fase.
- **Fases**, na ordem em que rodam no mesmo instante: `income`, `payroll`, `maintenance`, `installment`, `construction`, `monthly_decision`, `notice`. `race_weekend`, `session` e `transport` estão reservadas e são recusadas.

A lista de fases e a comparação ficam no `core`, porque todo módulo que agenda precisa delas e um módulo não importa outro.

### 13.2 Como um módulo entrega vencimentos

O calendário não guarda agenda. Cada módulo com vencimentos:

1. entra em `DEPENDS_ON` de `calendar_module.gd` e vem antes do `calendar` na lista de produção;
2. responde a `<moduleId>:next_due` (parâmetros `{}`) com `null` ou com a **menor posição ainda pendente** e todos os seus itens nela: `{at, phase, items: [{key, mandatory}]}`. Os itens vêm em ordem de `key`, sem repetição;
3. assina `calendar.due`, trata só os itens com o próprio `module` e os marca como processados na mesma transação;
4. antes de guardar um item novo, chama `SimInstant.check_schedule(ctx.time.position().value, posição do item)` e devolve a falha como está. O item precisa ser **estritamente posterior** à posição atual, seja qual for a origem: comando, assinante ou cascata;
5. em `initialSection`, que só conhece a data, agenda a partir da 0h do dia seguinte. Item da própria abertura nasce ao tratar `career.team_created`;
6. emite no máximo uma cobrança agregada por fase, para não estourar o limite de eventos.

### 13.3 `calendar:step {limit}`

Processa **um** par (instante, fase) por transação. Assim, a cascata de uma fase termina antes de a fase seguinte ser consultada.

| Situação | Efeito |
| --- | --- |
| Há posição pendente até o limite | A data e a hora vão para ela, a fase é gravada, e saem `calendar.due {at, phase, items: [{module, key, mandatory}]}` e `calendar.stepped {reached, phase, items, mandatoryHit}` |
| Nada pendente até o limite | Avança até o limite e sai só `calendar.stepped`, com `phase: null` e `items: []` |

| Recusa | Código e motivo |
| --- | --- |
| Carreira sem equipe | INVALID_STATE `career_not_created` |
| Limite anterior a agora | INVALID_STATE `limit_in_past` |
| Limite depois de 31/12 23h da temporada atual | INVALID_STATE `season_turn_not_available` |
| `next_due` ausente, com falha ou malformado | INTERNAL_ERROR `next_due_failed`; `next_due_invalid` |
| Vencimento em posição já passada | INTERNAL_ERROR `due_in_past` |
| Fase reservada | INTERNAL_ERROR `phase_blocked` |

`calendar:now` (parâmetros `{}`) devolve a posição. A transação usa essa consulta para montar `ctx.time`. Um `calendar` registrado sem ela, ou com resposta que não bate com a data do estado-base, falha com INTERNAL_ERROR `calendar_now_missing` ou `calendar_now_invalid`. Sem `calendar` registrado, a posição é a 0h da data, sem fase.

### 13.4 Turno

`TurnService.new(session).advance(hours)`, de 1 a 72 horas (padrão 72). Repete passos até o limite, e para antes no primeiro vencimento obrigatório, depois de concluir as fases daquele instante. O limite é cortado em 31/12 23h. Não grava em disco.

Sucesso: `{from, to, stoppedBy, steps}`.

- `stoppedBy`: `limit`, `mandatory`, `season_end` ou `career_ended` (§16.4). `season_end` prevalece em 31/12 23h, mesmo com obrigatório; o obrigatório continua visível em `steps`.
- `steps`: os `calendar.stepped` com fase, na ordem.

Falha antes do primeiro passo (horas inválidas, carreira sem equipe, sessão bloqueada, chamada reentrante): o erro original. Falha num passo: os anteriores continuam valendo, e o contexto traz `turn`, com `stoppedBy: "error"`. Se um assinante recusou o vencimento, a falha vira INTERNAL_ERROR `due_processing_refused`, com `{code, context}` em `cause`: uma regra de negócio que recusa um vencimento prenderia a carreira naquele instante.

**Em passos (DEV-030A).** `begin(hours) -> Result(Turn)` e, no `Turn`: `step() -> bool` (um passo; true no fim), `reached()` e `result()`, o mesmo de `advance`, que só repete `step`. Entre dois passos a sessão está íntegra.

## 14. Economia (DEV-014)

Especificação: [DEV-014](entregas/DEV-014.md). Código: `modules/economy/economy_module.gd` e as regras puras de `core/domain/economy/`, que recebem os dados de **uma** equipe e servem ao jogador e à IA.

### 14.1 Pedidos

Só o `economy` lança no razão. Outro módulo publica um pedido, e a entrega que o cria acrescenta o evento em `EconomyModule.REQUESTS` (só os que já têm publicador, porque o registro recusa assinatura sem ele). Hoje: `commercial.income_requested`, os cinco do `facilities`, três do `people` e três da `academy` (cobrança, registro e cancelamento).

| Evento do módulo | Payload |
| --- | --- |
| `<m>.charge_requested` | `{kind, amountCents, referenceId, key, ifAffordable?}` |
| `<m>.income_requested` | `{kind, amountCents, referenceId, key}` |
| `<m>.obligation_requested` | `{kind, key, voluntary, ifAffordable?, installments: [{amountCents, dueAt, phase, stopsTurn}]}` |
| `<m>.obligation_replaced` | o mesmo do registro; cancela as pendentes e registra as novas |
| `<m>.obligation_cancelled` | `{key}` |

- Valores positivos em centavos; o sinal vem do tipo. `key` de compromisso é um ID estável (§5).
- A recusa do `economy` desfaz a transação inteira, inclusive o que o módulo pedinte já fez.
- **Dentro de `calendar.due` nada pode ser recusado por regra de negócio.** Compromisso assumido vira obrigação antes; opcional leva `ifAffordable: true`, e quem pediu só aplica o efeito ao receber a confirmação com a mesma `key`.
- Compromisso recorrente registra todos os vencimentos até 31/12 num só evento.
- Substituir confere só o acréscimo; reduzir nunca é recusado. Cancelar sem parcela pendente não tem efeito; substituir sem compromisso anterior vale como registro.

| Resposta | Payload |
| --- | --- |
| `economy.charged`, `economy.received` | `{key, entry, amountCents}` |
| `economy.charge_declined` | `{key, reason}` |
| `economy.obligation_registered` | `{key, ids}`; também a multa de rescisão adiada, no lugar de `economy.charged` |
| `economy.due_processed` | `{at, phase, paid, overdue}`, listas de IDs; um por fase |
| `economy.overdue_settled` | `{paid}` |
| `economy.recovered` | `{at}`: não resta vencida |

| Recusa | Código e motivo |
| --- | --- |
| Acima do caixa livre; acima da margem do teto | INVALID_STATE `insufficient_free_cash`; `cap_margin_exceeded` |
| Tipo que depende de resultado oficial | NOT_IMPLEMENTED `official_result_required` |
| Vencimento em posição já passada | INVALID_STATE `schedule_in_past` |
| Compromisso já registrado | INVALID_STATE `duplicate_commitment` |

### 14.2 Contas

- **Caixa livre** = caixa − obrigações em aberto (pendentes e vencidas) até 31/12 da temporada atual. Pode ficar negativo por compromisso obrigatório; o caixa, nunca.
- **Margem livre** = teto da categoria − gasto − reserva, por temporada. Vencida conta na temporada corrente.
- **Tipos:** tabela fechada em `ledger_kinds.gd`: sinal, classe do teto, fase e se pode ser obrigatório. Tipo novo entra com a entrega que o usa. `contract_termination`, `transfer_fee` e `transfer_income` são só imediatos e ficam fora do teto: pedidos como parcela, são recusados com `unknown_phase`.
- **Multa adiada (DEV-021C):** com ao menos uma conta vencida, de qualquer valor, tipo ou módulo, a cobrança de `contract_termination` não exige caixa livre nem lança no razão. O `economy` registra uma obrigação não voluntária, na fase `payroll` (`deferredPhase` da tabela), que vence à 0h do dia 1 do mês seguinte e segue as regras comuns de vencimento e atraso. A parcela é uma a mais que a maior ainda aberta do contrato. O pagamento cita o ID da obrigação; à vista, o do contrato. A decisão é só de `Obligations.deferred_until`, usada pela cobrança e pela consulta. Nenhum outro tipo é adiado.
- **No vencimento:** paga na ordem vencimento, fase e número do ID; a que não cabe vira vencida, grava o aviso que para o turno e não impede as menores.
- **Quitação das vencidas:** depois de entrada de dinheiro e depois de cada fase, da mais antiga, integral, guardando antes o dinheiro das que vencem no mesmo instante.
- **Referência no razão:** investidor, equipe ou ID já alocado de `EntityIdAllocator.LEDGER_NAMESPACES`.

### 14.3 Consultas

| Consulta | Saída |
| --- | --- |
| `economy:balance` | caixa, caixa livre, somas pendente e vencida |
| `economy:cap` | teto, gasto, reservado e margem livre da temporada atual |
| `economy:obligations` | lista em ordem de pagamento |
| `economy:projection {until}` | §16.2 |
| `economy:can_charge {kind, amountCents, totalUntilSeasonEndCents?}` | `{allowed, reason, freeCashCents, freeMarginCents, deferredUntil}`; `deferredUntil` é o vencimento da multa de rescisão que seria adiada, com `allowed: true`; `null` = à vista, e sempre nos outros tipos |
| `economy:movements {season, month}` | `[{day, kind, count, amountCents}]`: uma linha por dia e tipo, da mais nova à mais antiga; a soma é a variação do caixa no mês. Mesmos meses de `economy:monthly_report` (DEV-027B) |
| `economy:next_due` | §13.2 |

### 14.4 Recorte do catálogo

A composição abre o catálogo antes de montar o registro e entrega ao descritor um recorte somente leitura: teto por categoria e classes dentro do teto (`CostCap.slice_from`) e, em `credit`, juros, prazos, limite, mínimo, máximo de ativos e marcos do atraso (`CreditRules.slice_from`). Um módulo nunca abre o catálogo.

## 15. Comercial (DEV-015)

Especificação: [DEV-015](entregas/DEV-015.md). Código: `modules/commercial/commercial_module.gd` e as regras puras de `core/domain/commercial/`, que recebem os dados de **uma** equipe e servem ao jogador e à IA. Seção: [ESTADO-DA-CARREIRA.md §13](ESTADO-DA-CARREIRA.md).

### 15.1 Comandos

`commercial:accept_offer {offerId}` e `commercial:decline_offer {offerId}`. Não há contraproposta, nem comando de reputação ou de investidor.

| Recusa | Código e motivo |
| --- | --- |
| Payload fora da forma | INVALID_ARGUMENT `invalid_payload` |
| Oferta inexistente, já usada ou retirada | NOT_FOUND `unknown_offer` |
| Antes da equipe | INVALID_STATE `career_not_created` |
| Vencida; espaço ocupado; marca já contratada | INVALID_STATE `offer_expired`; `slot_occupied`; `sponsor_already_contracted` |

O aceite retira todas as ofertas do espaço e as da mesma marca. Se o `economy` recusar o recebimento, nada muda.

### 15.2 Eventos

| Evento | Payload |
| --- | --- |
| `commercial.income_requested` | `{kind, amountCents, referenceId, key}` (§14.1); um por contrato |
| `commercial.offers_generated` | `{at, offerIds}` |
| `commercial.sponsor_signed` | `{contractId, slotId, sponsorId, season1ValueCents}` |
| `commercial.installments_paid` | `{at, items: [{contractId, installment, amountCents}]}`; um por instante |
| `commercial.reputation_changed` | `{eventId, fromTenths, toTenths}` |

**Origens de reputação.** `CommercialModule.REPUTATION_SOURCES` liga o tipo de um evento de outro módulo a um registro de `catalog:reputation`. Em produção liga só `economy.insolvency_declared` a `insolvency_not_settled` (−10). A entrega que publicar outro evento acrescenta a linha; evento dormente no catálogo é recusado (`reputation_event_dormant`) e desfaz a transação.

### 15.3 Contas

- **Multiplicador** em pontos-base = 7.500 + 5 × décimos de reputação.
- **Oferta** = referência do espaço na categoria × multiplicador. Valor da temporada 1 = anual × meses restantes ÷ 12, contando o mês da oferta.
- **Pagamento** = assinatura + parcela do mês no aceite; as demais no dia 1, fase `income`; a parte final de 15% fica no contrato, dormente (GP-06).
- **Arredondamento:** centavo mais próximo. O resto das parcelas vai para a última; o da divisão, para a parte final.
- **Sorteio:** por oferta, o patrocinador e depois a duração, na ordem dos espaços, entre candidatos em ordem do texto do ID. Sem candidato, não há sorteio.

### 15.4 Consultas

| Consulta | Saída |
| --- | --- |
| `commercial:reputation` | `{tenths, points, band, multiplierBp, activeEventIds}` |
| `commercial:offers` | `{catalogMissing, nextOffersAt, slots: [{slotId, offers}]}`. `nextOffersAt`: a próxima geração, ou `null`. Cada oferta traz `endSeason` e `plan` `{dueNowCents, installments, installmentCents, lastInstallmentCents, finalShareCents}`, o que o aceite faria hoje; `installments` não conta a parcela do ato (DEV-027B) |
| `commercial:contracts` | contratos da seção, com `endSeason` e `remainingCents`, as parcelas que faltam nesta temporada (DEV-027B) |
| `commercial:investor` | investidor da criação, com `settlement: "dormant"` |
| `commercial:scheduled_income {until}` | `[{at, kind, referenceId, amountCents}]` a receber até a data, inclusive |
| `commercial:guaranteed_revenue {season}` | `{season, amountCents}`: transmissão + contratos, sem a parte final. Só a temporada atual (`season_not_available`) |
| `commercial:next_due` | §13.2 |

### 15.5 Recorte do catálogo

`CommercialSlice.build` entrega ao descritor os espaços, as referências por categoria, as regras de reputação e os IDs dos patrocinadores ativos (`null` sem `catalog:sponsors`: nenhuma oferta e `catalogMissing: true`). Recusa `multiplier_not_exact` se o multiplicador por ponto não for múltiplo de 10.

Ordem dos módulos em produção: `commercial` → `economy` → `calendar`. O `economy` declara `dependsOn: ["commercial"]`; o `commercial` não depende de ninguém.

## 16. Fluxo de caixa, empréstimos e insolvência (DEV-016, DEV-017)

Especificação: [DEV-016-017](entregas/DEV-016-017.md). Código: `core/domain/economy/` (`recurring`, `cashflow`, `loan_schedule`, `loans`, `team_credit`, `delinquency`, `credit_rules`, `economy_effect`), aplicado pelo módulo `economy`. Seção e save: [ESTADO-DA-CARREIRA.md §12](ESTADO-DA-CARREIRA.md).

### 16.1 Vencimentos recorrentes

`Recurring.monthly_schedule({amountCents, startAt, kind, includeCurrentDay?}) -> {immediateCents, installments}`. Quem é dono da folha ou da manutenção publica `immediateCents` como cobrança e `installments` como compromisso (§14.1).

- **Folha** (tipos da fase `payroll`): no ato, `valor × (dias do mês − dia + 1) ÷ dias do mês`, no centavo mais próximo; depois, o valor cheio no dia 1, às 0h, até 31/12.
- **Manutenção:** nada no ato; o valor cheio a partir do dia 1 seguinte. Com `includeCurrentDay: true`, só aqui, o início à 0h de um dia 1 inclui esse dia (DEV-018 §4.3); quem pede responde por a fase `maintenance` ainda não ter passado.
- Outro tipo: INVALID_ARGUMENT `kind_not_recurring`.

**Folha agregada das rivais (PERF-025, DP-01).** `PayrollAggregate.of(contracts, now, key) -> [{kind, immediateCents, commitment}]` soma os contratos `{kind, monthlyCents, startAt}` por classe salarial: um pedido de compromisso por classe, com uma parcela por mês. Os totais mensais são os mesmos dos contratos um a um, com o arredondamento de cada contrato no ato. É regra pura, **ainda não ligada a módulo**: quem a liga é a DEV-025. A folha do jogador continua por contrato.

### 16.2 Relatório e projeção

- `economy:monthly_report {season, month}`, do mês da criação ao atual: caixa inicial e final, receitas e despesas por tipo, despesas por classe do teto, financiamento, patrimônio e teto com o gasto acumulado. **Receitas − despesas + financiamento + patrimônio = variação do caixa.** Patrimônio (`assets`) é a venda de instalação e a devolução de obra cancelada, que não são receita (DEV-018). Os juros das parcelas pagas são a despesa `loan_interest`; principal recebido, principal pago e quitação ficam no financiamento. Pendente, vencida, dívida, reserva, margem e estágio só existem no mês atual; nos outros, `null`.
- `economy:projection {until}`: `{guaranteedOnly: true, days: [{date, balanceCents}]}`, de hoje até no máximo 31/12 desta temporada (`until_out_of_range`). Conta só `commercial:scheduled_income` e as obrigações registradas.

### 16.3 Empréstimos

| Comando ou consulta | Efeito ou saída |
| --- | --- |
| `economy:take_loan {amountCents, termMonths}` | principal no caixa, que antes de tudo quita vencidas; parcelas até 31/12 viram obrigações |
| `economy:repay_loan {loanId}` | paga o saldo, sem juros do mês nem futuros, e cancela as parcelas pendentes |
| `economy:loan_quote {amountCents, termMonths}` | parcela, juros totais, cronograma, disponível, `allowed` e `reason` |
| `economy:debt_limit` | `{baseCents, limitCents, debtCents, availableCents}` e as regras: `debtLimitBp`, `minimumPrincipalCents`, `termsMonths`, `monthlyInterestBp`, `activeLoans`, `maxActiveLoans` (DEV-027B) |
| `economy:loans` | por empréstimo: saldo, parcela, pagas, juros pagos e futuros, próximas parcelas e `repayReason`, por que a quitação seria recusada hoje, ou `null` (DEV-027B) |

- **Parcela fixa:** `floor(P × i ÷ (1 − (1 + i)^−n) + 0,5)` em `float64`, com potência por multiplicação repetida, nunca `pow`. Juros de cada mês em inteiros, sobre o saldo; a última parcela fecha o saldo. A primeira vence no dia 1 do mês seguinte.
- **Limite:** dívida (soma dos saldos) mais o principal novo até 30% de `commercial:guaranteed_revenue`; igual é aceito. Caixa livre negativo não impede: as parcelas são obrigatórias.
- **Máximo:** 20 empréstimos ativos (`maxActiveLoans` no catálogo). Quitado ou pago até o fim, o empréstimo libera a vaga. O motivo vem antes do limite de dívida.
- **Tipos `loan_*`:** só o `economy` lança; pedido de outro módulo é recusado (`internal_kind`).

| Recusa | Código e motivo |
| --- | --- |
| Prazo fora do catálogo; valor abaixo do mínimo | INVALID_ARGUMENT `term_not_available`; `below_minimum_principal` |
| Já há 20 ativos; acima do limite | INVALID_STATE `loan_limit_reached`; `debt_limit_exceeded` |
| Quitação: inexistente; já quitado; parcela vencida; sem caixa | NOT_FOUND `unknown_loan`; INVALID_STATE `loan_already_repaid`, `overdue_installments`, `insufficient_free_cash` |

Evento: `economy.loan_taken {loanId, principalCents, termMonths, installmentCents}`.

### 16.4 Atraso, crise e fim de carreira

A idade do atraso são os dias entre a data do vencimento mais antigo em aberto e hoje. `economy:delinquency` devolve estágio, dias, vencimento mais antigo, próximo marco, vencidas e `endedAt`. Também `nextStage` (`crisis`, `insolvent` ou `null`), `daysToNextStage` e `nextEndsCareer`, verdadeiro só na crise da Empire Bronze (DEV-027B).

| Estágio | Dias | Efeito |
| --- | --- | --- |
| `alert` | até 89 | aviso |
| `crisis` | 90 a 119 | `development`, `marketing` e `facility_purchase` voluntários recusados com `financial_crisis`; troca de compromisso sem acréscimo continua permitida |
| `insolvent` | 120 ou mais | mesmos bloqueios; na Bronze, fim de carreira |

- Às 0h dos dias 90 e 120, na fase `notice`, o marco (`milestone`) para o turno. No mesmo instante do aviso de vencida, os dois saem no mesmo passo.
- No dia 120, a insolvência só é declarada depois das fases do instante e da tentativa de quitação: `economy.insolvency_declared {at, oldestDueAt}`, `end_career` e reputação −10, na mesma transação.
- `TurnService` devolve **sucesso** com `stoppedBy: "career_ended"`, sem o passo que concluiria o instante. O comando de módulo seguinte é recusado num único ponto, `ModuleTransaction`.
- Silver e Gold ficam insolventes sem fim de carreira até a PEND-016-01.

## 17. Instalações (DEV-018)

Especificação: [DEV-018](entregas/DEV-018.md). Código: `modules/facilities/` e as regras puras de `core/domain/facilities/`, que recebem os dados de **uma** equipe e servem ao jogador e à IA. Seção: [ESTADO-DA-CARREIRA.md §14](ESTADO-DA-CARREIRA.md).

### 17.1 Comandos

| Comando | Efeito |
| --- | --- |
| `facilities:order_build {facilityId}` | constrói um tipo que a equipe não tem; paga tudo no pedido |
| `facilities:order_upgrade {instanceId}` | obra para o nível seguinte; paga tudo no pedido |
| `facilities:sell_level {instanceId}` | vende o nível mais alto por 60% do que ele custou; o nível 1 leva a instalação |
| `facilities:cancel_work {workId}` | devolve 50% do custo, qualquer que seja o avanço |

| Recusa | Código e motivo |
| --- | --- |
| Payload fora da forma; antes da equipe | INVALID_ARGUMENT `invalid_payload`; INVALID_STATE `career_not_created` |
| Tipo, instalação ou obra inexistente | NOT_FOUND `unknown_facility`; `unknown_instance`; `unknown_work` |
| Construir o que já tem; nível máximo; obra em andamento | INVALID_STATE `facility_owned`; `max_level`; `work_in_progress` |
| Venda com obra; obrigatória no mínimo da categoria; vagas ocupadas | INVALID_STATE `activity_in_progress`; `below_category_minimum`; `capacity_occupied` |
| Caixa ou crise, só em obra nova | as do `economy` (§14.1, §16.4) |

### 17.2 Obras

- **Prazo:** conclusão à 0h do dia do pedido mais os dias do nível, na fase `construction`, obrigatória: para o turno. Pode cair na temporada seguinte.
- **Até lá** vale o nível anterior, em capacidade e em manutenção.
- **Custo zero na conclusão:** `add_facility` e `set_facility_level` vão com `costCents: 0`, porque o débito foi no pedido, em `facility_purchase` com referência ao `workId`.

### 17.3 Manutenção

- Valor mensal = base do tipo × nível em operação. Um compromisso obrigatório por instalação, com `key` = `instanceId`.
- **Mudança de nível ou remoção:** as parcelas futuras passam ao valor novo desde o dia 1 seguinte. A de hoje, se a fase `maintenance` ainda não passou, fica com o valor já registrado. Sem nenhuma parcela, o pedido é `obligation_cancelled`, porque substituir por lista vazia é recusado.

### 17.4 Eventos

| Evento | Payload |
| --- | --- |
| `facilities.work_completed` | `{workId, instanceId, level}` |
| `facilities.capacity_reduced` | `{instanceId, facilityId, level}`; `level` 0 = removida |
| `facilities.charge_requested`, `income_requested`, `obligation_*` | pedidos ao `economy` (§14.1) |

**Vagas ocupadas:** o `facilities` não conhece quem ocupa as vagas. O módulo que as ocupa assina `facilities.capacity_reduced` e recusa com INVALID_STATE `capacity_occupied`; a venda inteira é desfeita. Ele pode depender do `facilities`, nunca o contrário.

### 17.5 Consultas

| Consulta | Saída |
| --- | --- |
| `facilities:list` | `[{instanceId, facilityId, level, maxLevel, monthlyMaintenanceCents, levelCostsCents, workId}]` |
| `facilities:quote {facilityId}` ou `{instanceId}` | `{facilityId, instanceId, level, work, workReason, saleCents, saleReason}`. `work`: `{targetLevel, costCents, buildDays, completesAt, monthlyMaintenanceCents}` da próxima obra. Não informa `capacity_occupied` |
| `facilities:works` | as obras da seção, cada uma com `cancelRefundCents` |
| `facilities:capacity` | `[{instanceId, facilityId, level, staff, engineers, fundedYouths}]`. Os mecânicos do pit ficam fora da garagem |
| `facilities:overview` | uma linha para cada tipo do catálogo, tenha a equipe a instalação ou não: `{facilityId, instanceId, level, maxLevel, monthlyMaintenanceCents, capacity, work, next, nextReason, missingCents, sale, saleReason}`. `level` 0 = não tem; `missingCents` = o que falta de caixa livre para a próxima obra, ou 0. Não informa `capacity_occupied` (DEV-027B) |
| `facilities:next_due` | §13.2 |

## 18. Pessoas e mercado (DEV-019+020 a DEV-025B)

Especificações: [DEV-019+020](entregas/DEV-019-020.md), [DEV-021+022](entregas/DEV-021-022.md) e [DEV-023+024](entregas/DEV-023-024.md). Código: `modules/people/`, `modules/market/` e as regras puras de `core/domain/people/` e `core/domain/market/`, que recebem os dados de equipes e servem ao jogador e à IA. Seções: [ESTADO-DA-CARREIRA.md §15](ESTADO-DA-CARREIRA.md).

### 18.1 Comandos

`market:offer {personId, role, monthlyCents, durationSeasons}`: envia uma proposta. Nada é cobrado no envio. `role` é `titular` ou `reserve`, obrigatório para piloto e jovem e proibido para funcionário.

| Recusa | Código e motivo |
| --- | --- |
| Payload fora da forma; antes da equipe | INVALID_ARGUMENT `invalid_payload`; INVALID_STATE `career_not_created` |
| Pessoa que não existe; já contratada **pela própria equipe**; com proposta pendente do jogador | INVALID_ARGUMENT `person_not_found`; INVALID_STATE `person_unavailable`; `offer_already_pending` |
| Equipe da pessoa já perdeu alguém no mês da resposta (DEV-025B) | INVALID_STATE `team_loss_limit` |
| Duração fora de 1 a 5; valor zero ou negativo; valor que não cabe na conta | INVALID_ARGUMENT `invalid_duration`; `amount_not_positive`; `salary_out_of_range` |
| Sem vaga hoje para a função; elenco já com 2 pilotos do papel | INVALID_STATE `capacity_exceeded`; `roster_full` |
| Papel ausente, desconhecido ou informado para funcionário | INVALID_ARGUMENT `invalid_role` |
| Jovem com menos de 18 anos na data do envio | INVALID_STATE `underage` |

**Pessoa de outra equipe (DEV-025B).** Aceita a mesma proposta. Se ela vier, a equipe nova paga à antiga a multa de rescisão do instante (§18.6).

**Jovem.** A partir dos 18, recebe proposta como piloto, financiado ou não. A faixa salarial sai da média interna dos 16 atributos: a do centro mais próximo, e a menor no empate (`driver_band.gd`). A do envio fica na proposta e vale na resposta. Aceita a proposta, o `people` troca o jovem por piloto na mesma transação, com atributos, `progress` e `gainsThisSeason`.

`people:terminate {contractId}`: rescinde o contrato de um funcionário ou piloto. A multa é 25% do que falta pagar até 31/12 da última temporada, com o dia da rescisão e o mês parcial incluídos e um só arredondamento. Na mesma transação, o `people` cancela a folha pendente e depois pede a cobrança da multa; por isso o caixa preso na folha pode pagá-la. Se o `economy` recusar, nada muda. O salário vencido continua devido. A pessoa fica livre.

**Com conta vencida (DEV-021C)**, a multa não exige caixa livre: vira obrigação do próximo dia 1 (§14.2). O pedido e o histórico são os mesmos, e `penaltyCents` é a multa devida, paga ou não. Rescindir não quita nem reinicia o atraso.

| Recusa | Código e motivo |
| --- | --- |
| Payload fora da forma; antes da equipe | INVALID_ARGUMENT `invalid_payload`; INVALID_STATE `career_not_created` |
| Contrato que não existe | INVALID_ARGUMENT `contract_not_found` |
| Sem conta vencida, caixa livre menor que a multa, já com a folha liberada | `insufficient_free_cash`, na causa |

### 18.2 Resposta

- **Quando:** 0h do dia seguinte ao envio, na fase `notice`. Não para o turno. Proposta de 31/12 fica pendente, porque o turno para antes de 1/1.
- **Conferência única:** quem aceita precisa caber inteiro. A parte imediata e as folhas até 31/12 são comparadas com o caixa livre e, se a função conta no teto, com a margem. Também tem de haver vaga ou, para piloto, lugar no elenco.
- **Várias no mesmo instante:** em ordem de ID da proposta, somando o que já foi aceito pela mesma equipe. As propostas por uma mesma pessoa são decididas juntas, na vez da primeira.
- **Disputa** (DEV-025B, com as rivais): vence o maior escore, de salário, reputação e duração, vezes um fator de 0,9 a 1,1 sorteado por proposta. Para piloto, o salário do escore é sempre comparado com o pedido de titular, mas cada proposta precisa cobrir o pedido do próprio papel (40% para a reserva). Empate: menor ID de equipe. Se a vencedora não puder pagar, a próxima é avaliada, sem novo sorteio.
- **Contrato atual (DEV-025B, D9):** quem já tem contrato compara a proposta com ele, com o salário, a reputação da equipe e o tempo que falta, sob o mesmo sorteio. Fica se o contrato vencer ou empatar.
- **Perda por mês (D6):** nenhuma equipe perde mais de uma pessoa por mês, nem o jogador. Passado o limite, as propostas seguintes são recusadas com `team_loss_limit`.
- **Motivos de recusa:** `person_unavailable`, `below_asking`, `outbid`, `stayed_with_team`, `team_loss_limit`, `insufficient_free_cash`, `cap_margin_exceeded`, `capacity_exceeded`, `roster_full` e `calculation_failed`. Este último cobre qualquer falha de consulta, sorteio ou conta: a resposta nunca interrompe o turno.
- **Crise:** não bloqueia salário, mas a conta vencida reduz o caixa livre.

### 18.3 Eventos

| Evento | Payload |
| --- | --- |
| `market.people_generated` | `{people: [{name, bornDay, countryId, functionId, band}], drivers: [{name, bornDay, countryId, band, values, potentials, valueOffsets, potentialOffsets}], youths: [o mesmo, sem band]}`; o `people` aloca os IDs. **Interno:** `CareerSession.execute` o retira da resposta (`INTERNAL_EVENTS`) |
| `market.offer_sent` | `{offerId, personId, role, monthlyCents, durationSeasons, respondsAt}` |
| `market.person_hired` | `{personId, teamId, functionId, role, monthlyCents, durationSeasons, bandAtSend}`; a última é a faixa do jovem no envio, `null` para os demais |
| `people.charge_requested`, `people.obligation_requested` | pedidos ao `economy` (§14.1): a parte imediata e a folha obrigatória, com `key` = ID do contrato. Na rescisão, `charge_requested` leva a multa |
| `people.obligation_cancelled` | `{key}`: a folha pendente do contrato rescindido |

| `market.answers_due` | `{at, teamIds, originIds}`: pede às rivais o que a resposta precisa saber delas. **Interno** |
| `market.person_moved` | contratação em que alguma rival participa: a transferência entre duas equipes ou a pessoa livre que assina com uma rival. **Interno** |
| `market.people_replenished` | as pessoas que entram no dia 1, na forma de `people_generated`, sem jovens. **Interno** |
| `people.move_applied` | o que a rival paga, recebe e passa a dever. **Interno** |
| `people.income_requested` | ao `economy`: a multa que o jogador recebe (`transfer_income`) |

A recusa não tem evento: fica em `market:offers`. O `people` assina `facilities.capacity_reduced` e recusa com `capacity_occupied` a venda que deixaria gente sem vaga (§17.4).

### 18.4 Consultas

| Consulta | Saída |
| --- | --- |
| `people:staff` | funcionários contratados por departamento, com contrato e `attributes` bloqueados |
| `people:capacity` | `[{groupId, functionIds, capacity, occupied, free}]`. Grupos: `research_centers`, fábrica, garagem, sede e centro de treinamento |
| `people:payroll` | `{monthlyCents, staffMonthlyCents, byKind, departments: [{departmentId, kind, monthlyCents}]}`; `kind` diz se conta no teto. Os pilotos são a linha `salary_driver` de `byKind`. `staffMonthlyCents` é o total sem pilotos (DEV-028A) |
| `people:drivers` | elenco, titulares antes: a pessoa, `role`, `band`, `contractId`, `monthlyCents`, `startDate`, `endSeason` e `attributes: [{attributeId, value, potential, gain}]`, só **estimativas**; `gain` é quanto a estimativa do valor subiu na temporada (DEV-028B) |
| `people:roster` | `[{role, capacity, occupied, free}]`, titulares antes: as vagas de piloto da equipe do jogador (DEV-028B) |
| `people:driver_bands` | `[{bandId, order}]`: as faixas salariais de piloto na ordem do catálogo. Não depende da carreira (DEV-028B) |
| `people:terminate_quote {contractId}` | `{contractId, personId, penaltyCents, cancelledPayrollCents, overdueCents, freeCashCents, freeCashAfterCents, blockedBy, dueAt}`. `blockedBy` null = aceita; `dueAt` null = multa à vista, senão o vencimento dela. `freeCashAfterCents` é o `freeCashCents` de `economy:balance` depois da rescisão: a multa que vence em 1/1 não entra nele |
| `people:free {functionId?}`, `people:hiring {personIds}` | internas, para o `market`; `hiring` omite a pessoa contratada por rival, como quem não existe (DEV-025A) |
| `people:bidding {personIds, at}`, `people:contracted {at, teamIds?}` | internas (DEV-025B): contrato, pedido e multa de quem está em disputa; contratados de cada equipe, sem potencial |
| `people:identify {personIds}` | `[{personId, name, functionId}]`, na ordem pedida; `functionId` vazio para piloto e jovem. Contratados, inclusive por rival (DEV-025B), e livres. Código desconhecido fica de fora. Nenhum valor interno nem estimativa (DEV-030A) |
| `people:history {personId}` ou `{kind: "staff" \| "driver"}` | `[{at, kind: "hired" \| "terminated" \| "transferred", personId, name, functionId, role, contractId, monthlyCents, endSeason, penaltyCents}]`, da mais nova para a mais antiga, inclusive de quem saiu. Só da equipe do jogador; pessoa desconhecida responde lista vazia. `penaltyCents` nulo na contratação (DEV-028A). Na transferência a uma rival, é a multa recebida (DEV-025B) |
| `people:youths` | interna, para a `academy`: `[{personId, name, age, countryId, attributes, band, titularMonthlyCents, reserveMonthlyCents}]`; as três últimas são `null` antes dos 18 |
| `market:list {functionId?}` | profissionais livres, com faixa, salário pedido e `offerPending` |
| `market:list {kind: "driver"}` | pilotos livres, com faixa, `titularMonthlyCents`, `reserveMonthlyCents`, `attributes` como em `people:drivers` e `offerPending` |
| `market:targets {teamId}` | os contratados de uma rival com os campos de `market:list`, sem o potencial, e o papel do piloto. Equipe que não é rival: `unknown_rival_team` (DEV-025B) |
| `market:notices` | quem o jogador perdeu neste mês: `[{kind: "person_lost", personId, teamId, amountCents, dueAt}]` (DEV-025B) |
| `market:offers` | `{pending, answers}`, só as do jogador, com `role`; cada resposta com `accepted` e `reason` (null se aceita) |
| `market:quote {personId, role?, monthlyCents?, durationSeasons?}` | `role` só para piloto; sem salário ou duração valem o pedido e a menor duração. Custo de contratar a partir de amanhã, vagas ou lugares no elenco, folha antes e depois, caixa livre, margem e `blockedBy`, que olha só esta proposta. **DEV-028A:** `monthlyCents`, `durationSeasons`, `endSeason`, `topMonthlyCents` (o teto da tela: menor salário que chega ao limite da razão sobre o pedido **do papel**; no reserva, 150% do pedido de reserva, DEV-028B D-03), `minSeasons`, `maxSeasons`, `pendingOffers`, `freeVacanciesWithPending` e `blockedWithPending`, que preveem a resposta com as pendentes na frente. **DEV-025B:** `feeCents`, a multa devida à equipe atual, 0 se a pessoa está livre. A disputa não é prevista. Recusas do comando: `invalid_duration`, `amount_not_positive`, `salary_out_of_range` |
| `market:next_due` | §13.2 |

### 18.5 Sorteio próprio

O `market` não usa `ctx.random`. O estado inicial é uma conta inteira sobre os bytes de `<careerId>|market` (`market_stream.gd`), e o gerador vem de uma fábrica injetada na composição. Consequências: o mercado depende da carreira, não da semente comum, e usá-lo não muda nenhum outro sorteio. Separa o consumo, sem prometer independência estatística entre os fluxos.

**Nome de pessoa gerada.** Toda pessoa gerada usa `core/domain/people/person_names.gd`: `libraries` monta as bibliotecas a partir do catálogo e `draw` devolve país e nome com exatamente três sorteios, nesta ordem: país, prenome e sobrenome. O sobrenome é sorteado só entre os permitidos para aquele prenome (CONT-002 rev. 2.1; DEV-021+022 §4.2), na forma feminina onde o país a tem e o prenome é dos 15 últimos, então não há repetição de sorteio. A idade é o quarto sorteio, de quem chama.

**Pilotos.** Depois dos 105 profissionais, no mesmo fluxo, nascem 30 pilotos, 6 por faixa: quatro sorteios de identidade e, para cada um dos 16 atributos, valor, ganho até o potencial, desvio do valor e desvio do potencial. A estimativa é o valor mais o desvio, entre 0 e 100; a do potencial nunca fica abaixo da do valor.

**Jovens.** Depois dos pilotos, no mesmo fluxo, nascem 12 jovens de 16 ou 17 anos, com os mesmos sorteios de um piloto: valor de 25 a 45 e potencial de 10 a 40 pontos acima, até 100.

**Reposição (DEV-025B, D7).** À 0h do dia 1, de fevereiro a dezembro, no mesmo fluxo, cada faixa volta a 3 funcionários por função e 6 pilotos, sem passar de 15 por função e 30 pilotos livres (`market_replenish.gd`). Roda depois da revisão das rivais e das respostas do instante.

### 18.6 Transferência

`core/domain/people/transfer.gd`: `resolve(section, teamFrom, teamTo, contract, offer, instant, slice)` devolve a seção nova e os pedidos `{from, to}` das duas equipes. `sign_free` faz o mesmo para quem está livre. A de origem recebe `transfer_income`, igual à multa de rescisão do instante, e cancela a folha pendente; a de destino paga `transfer_fee`, do mesmo valor, e contrata. A pessoa muda de seção e tem um contrato só. Os pedidos do lado do jogador vão ao `economy`; o lado da rival vai em `people.move_applied`, e ela lança por conta própria. Na origem, a folha sai antes de a multa entrar.

## 19. Academia de jovens pilotos (DEV-023+024)

Especificação: [DEV-023+024](entregas/DEV-023-024.md). Código: `modules/academy/` e as regras puras de `core/domain/academy/` e `core/domain/drivers/`. Seção: [ESTADO-DA-CARREIRA.md §16](ESTADO-DA-CARREIRA.md). A `academy` depende de `economy`, `facilities` e `people` e vem antes do `calendar`.

### 19.1 Comandos

| Comando | Efeito |
| --- | --- |
| `academy:fund {personId, priorities}` | Financia o jovem: US$ 15.000 por mês, fora do teto de gastos. Cobra no ato a parte do mês que falta, com o dia de hoje, e registra as mensalidades do dia 1, fase `payroll`, até 31/12 |
| `academy:set_priorities {personId, priorities}` | Troca os até 3 prioritários; progresso e limite anual ficam |
| `academy:end_funding {personId}` | Encerra sem multa nem crédito. Cancela as pendentes; a vencida continua devida |
| `academy:set_filter {minimums: [{attributeId, minEstimate}]}` | Substitui o filtro: até 3 mínimos, sobre a estimativa do valor atual. Vazio mostra todos |
| `academy:watch {personId}`, `academy:unwatch {personId}` | Põe e tira um jovem da lista de observação, de até 24 |

| Recusa | Motivo |
| --- | --- |
| Payload fora da forma; antes da equipe | INVALID_ARGUMENT `invalid_payload`; INVALID_STATE `career_not_created` |
| Financiar | `not_youth`, `out_of_age`, `already_funded`, `no_vacancy`, nesta ordem; depois os prioritários; por fim `cash_unavailable`, com o motivo do `economy` em `cause` |
| Prioritários | `too_many_priorities`, `priority_unknown`, `priority_repeated` |
| Trocar prioritários ou encerrar sem financiamento | `not_funded` |
| Filtro | `filter_too_many`, `filter_shape`, `filter_attribute_unknown`, `filter_value_out_of_range`, `filter_attribute_repeated` |
| Lista de observação | `not_youth`, `already_watched`, `watchlist_full`; `not_watched` |

O caixa livre tem de cobrir a entrada **e** as mensalidades até 31/12. As recusas de regra são INVALID_STATE.

### 19.2 Evolução

No dia 1, fase `notice`, depois de o `economy` processar a folha e sem parar o turno. Para cada financiado com o mês pago, a `academy` publica um pedido de treino, e o `people` o aplica. Mês não pago não treina e não é recuperado; a fração do mês de entrada espera o primeiro mês pago.

`core/domain/drivers/evolution.gd`, conta inteira, com os valores do começo do mês para os 16 atributos:

`ganho = limite anual × peso × aprendizado × proximidade × fração do mês`

- **Limite anual** pela idade em 1/1: 6, 4, 3, 2 ou 1 ponto. **Peso:** 80% nos prioritários e 40% nos demais.
- **Aprendizado:** 75% mais 0,5% por ponto do atributo de aprendizado. **Proximidade:** 10% por ponto que falta até o potencial, entre 20% e 100%.
- **Travas:** nunca passa do que falta do limite anual nem do potencial. O ponto sobe quando a fração completa.
- Declínio, aposentadoria, geração anual e a ordem do fechamento (`season_aging.gd`) são regras puras, **sem ligação** até a entrega da virada (Q02, PEND-024-01).

### 19.3 Eventos

| Evento | Payload |
| --- | --- |
| `academy.charge_requested`, `academy.obligation_requested`, `academy.obligation_cancelled` | pedidos ao `economy` (§14.1), tipo `academy_fee`, com `key` = ID do financiamento |
| `academy.training_requested` | `{personId, priorities, monthFractionBp}`. **Interno** (`INTERNAL_EVENTS`) |

Assina `market.person_hired`: quem assinou perde o financiamento, sem compensação, e sai da lista de observação. Assina `facilities.capacity_reduced` e recusa com `capacity_occupied` a venda que deixaria jovem financiado sem vaga.

### 19.4 Consultas

| Consulta | Saída |
| --- | --- |
| `academy:list {onlyFilter?, onlyWatched?}` | jovens em ordem de ID: a linha de `people:youths`, `watched` e `funding`, `{since, priorities, paidFeesCents, monthPaid}` ou `null`. Só **estimativas**. Os dois parâmetros juntos valem os dois; `onlyFilter` exige todos os mínimos |
| `academy:capacity` | `{level, capacity, occupied, free, maxCapacity, isMaximum}`; as vagas param em 4, no nível 4 do centro |
| `academy:quote {personId}` | `{personId, monthlyCents, entryCents, untilSeasonEndCents, freeCashCents, evolvesThisSeason, blockedBy}`; `evolvesThisSeason` falso = só treina depois da virada |
| `academy:next_due` | §13.2 |

### 19.5 Regras puras para a DEV-025

- `priority.gd`: proposta de um rival abre um prazo único de 7 dias para a financiadora. Contraproposta dentro do prazo fica com ela; recusa ou prazo vencido libera o rival. O último instante ainda vale.
- `academy_fees.gd::compensation`: 150% das mensalidades efetivamente pagas.

## 20. Avanço, resumo e pendências (DEV-030A)

Especificação: [DEV-030A](entregas/DEV-030A.md). Código em `core/application/`, sem tela e sem gravar em disco.

**`time/advance_run.gd`.** `AdvanceRun.open(session, "turn" | "month") -> Result(AdvanceRun)`; `step() -> bool` (true no fim), `request_stop()`, `position()` e `result()`:

`{from, to, stoppedBy, reasons, steps, summary}`

- A decisão é só no fim de cada turno. `reasons` traz todos os motivos dele, do mais forte ao mais fraco, e `stoppedBy` é o primeiro: `error`, `career_ended`, `season_end`, `mandatory`, `answer`, `offers`, `stopped`, `limit`.
- `month` termina às 23h do último dia do mês; já nele, do mês seguinte.
- `request_stop` nunca corta o turno em curso.
- `summary` é `null` se a leitura falhou depois do último passo. O avanço continua valendo.

**`time/turn_summary.gd`.** Compara duas fotografias, antes e depois do avanço inteiro, só com consultas: `cash` (com `income` e `expense` por tipo), `overdue`, `answers`, `offers`, `works` e `mandatory`.

**`notices/pending_items.gd`.** `read(session) -> Result(dados)` e `list(dados) -> [{id, level, kind, args, target: {area, tab, itemId}}]`, calculadas na hora, sem guardar nada. Assunto novo: uma função em `_subjects`. `contract_notice(today, end_season) -> {days, level}` é a única conta de dias até o fim de um contrato; as telas de contrato a usam.

**`time/season_notice.gd`.** `is_over(now)` e `passes_end(at, now)`: 31/12 às 23h ainda está dentro da temporada.

## 21. Rivais (DEV-025A, DEV-025B)

Especificações: [DEV-025A](entregas/DEV-025A.md) e [DEV-025B](entregas/DEV-025B.md). Código: `modules/rivals/` e `core/domain/rivals/`. Seção: [ESTADO-DA-CARREIRA.md §17](ESTADO-DA-CARREIRA.md). O módulo não tem comandos. As rivais contratam, melhoram instalações e perdem gente; recuperação financeira e academia são do segundo PR da DEV-025B.

### 21.1 Regras

- Assina `career.team_created` e gera as 41 equipes na mesma transação. Num save anterior, gera no primeiro vencimento próprio, à 0h do dia seguinte.
- Em `calendar.due`, processa as rivais que têm algo vencido na posição, em ordem de catálogo. Nenhum vencimento delas para o turno.
- `core/domain/rivals/rival_team.gd` liga uma equipe às regras puras `team_economy.gd`, `team_commercial.gd` e `team_facilities.gd`. Não existe fórmula econômica em `rivals`.
- `rival_payroll.gd::replace(at, rules, contracts, now)` troca a folha pendente depois de uma entrada ou saída, sem perder nem repetir a parcela do dia 1. Quem rescinde troca a folha **antes** de cobrar a multa.

- **Revisão mensal (DEV-025B).** À 0h do dia 1, de fevereiro a dezembro, em ordem de catálogo, cada rival decide a obra do mês e as propostas (`rival_review.gd`, `rival_budget.gd`, `rival_works.gd`, `rival_hiring.gd`). Os números vêm de `rival_decision_rules`.
- Pessoa contratada por outra equipe é avaliada pela faixa e pelos valores estimados, nunca pelo potencial. A rival também não lê valor interno, proposta do jogador nem caixa de outra equipe.
- As propostas dela passam pela mesma conferência da do jogador (`TeamMarket`), e as obras, pela mesma ordem (`TeamFacilities`).

**A ordem do dia 1:** contas e salários; revisão (`rivals`); propostas registradas e respostas do instante (`market`); reposição. As propostas da revisão são respondidas à 0h do dia 2.

### 21.2 Evento

| Evento | Payload |
| --- | --- |
| `rivals.people_generated` | `{people, drivers}`, com equipe, papel, salário e valores internos. **Interno** (`INTERNAL_EVENTS`). O `people` aloca os IDs; segunda geração é recusada com `rivals_already_generated` |

| `rivals.month_decided` | `{orders: [{teamId, kind, targetId, maxCents, reason}]}`. **Interno** |
| `rivals.offers_requested` | `{offers}`: as propostas do mês, para o `market`. **Interno** |
| `rivals.offer_context` | `{at, teams}`: o que a resposta precisa saber das rivais envolvidas: caixa livre, margem, reputação e vagas. **Interno** |

### 21.3 Consultas

| Consulta | Saída |
| --- | --- |
| `rivals:teams {categoryId}` | `[{teamId, name, categoryId, managementProfileId, reputationTenths, countryId, primaryColor, secondaryColor, symbolId, liveryId}]`; vazia antes do nascimento |
| `rivals:team {teamId}` | o mesmo, `foundedYear`, `historyPtBr`, `historyEn`, `drivers: [{personId, name, age, role, attributes: [{attributeId, value}]}]`, só **estimativas** e sem potencial, e `financialStatus`: `healthy`, `attention` ou `crisis`, e `null` fora da categoria do jogador. Antes do nascimento, `rivals_not_born` |
| `rivals:next_due` | §13.2, com um item só, `rivals` |
| `people:team_rosters {teamIds}` | **interna**, para o `rivals`: contratos e linhas de piloto com estimativas |

**Consulta interna.** `CareerSession.INTERNAL_QUERIES` lista as que só outro módulo pode fazer, por `ask`. De fora, a resposta é a de um tipo que não existe (`unknown_query`).

### 21.4 Nome da equipe do jogador

A cotação e a confirmação recusam com `team_name_taken` (campo `draft.name`) o nome de uma rival, sem distinguir maiúsculas de minúsculas. A regra vale só ao criar: um save com nome igual continua abrindo.
